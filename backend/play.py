"""Google Play Android Publisher API adapter. Explicit service identities and disjoint receipt classes."""

from dataclasses import dataclass
from urllib.parse import quote

from .catalog import PRODUCTS

PACKAGE = "com.gerigonder.arcade"


class StoreError(Exception):
    def __init__(self, state, status=400):
        super().__init__(state)
        self.state, self.status = state, status


@dataclass(frozen=True)
class Receipt:
    package: str
    product: str
    owner: str
    state: str
    finalized: bool = False
    realm: str = "mock"


class GooglePlay:
    ROOT = "https://androidpublisher.googleapis.com/androidpublisher/v3/applications/"

    realm = "license"

    def __init__(self, realm, credentials_file, principal, package=PACKAGE):
        import json
        import threading
        from pathlib import Path

        import requests
        from google.auth.exceptions import GoogleAuthError
        from google.auth.transport.requests import AuthorizedSession
        from google.oauth2 import service_account

        if realm not in ("license", "production") or not principal:
            raise ValueError("explicit Play realm and principal required")
        info = json.loads(Path(credentials_file).read_bytes())
        if (
            info.get("type") != "service_account"
            or info.get("client_email") != principal
            or not principal.endswith(".iam.gserviceaccount.com")
            or info.get("token_uri") != "https://oauth2.googleapis.com/token"
        ):
            raise ValueError("unexpected Play identity")
        self.realm = realm
        self.local = threading.local()

        def session():
            if not hasattr(self.local, "http"):
                credentials = service_account.Credentials.from_service_account_info(
                    info, scopes=["https://www.googleapis.com/auth/androidpublisher"]
                )
                self.local.http = AuthorizedSession(credentials, refresh_timeout=5)
            return self.local.http

        self.session = session
        self.network_errors = (requests.RequestException, GoogleAuthError, OSError)
        self.package = package
        self.url = self.ROOT + quote(package, safe="")

    def request(self, method, path, **kwargs):
        try:
            response = self.session().request(
                method,
                self.url + path,
                timeout=(3, 6),
                max_allowed_time=12,
                allow_redirects=False,
                **kwargs,
            )
        except self.network_errors:
            raise StoreError("platform_unavailable", 503) from None
        if response.status_code in (404, 410):
            raise StoreError("unknown_token", 422)
        if not 200 <= response.status_code < 300:
            raise StoreError("platform_unavailable", 503)
        return response.json() if response.content.strip() else {}

    def lookup(self, token):
        data = self.request(
            "GET", "/purchases/productsv2/tokens/" + quote(token, safe="")
        )
        items = data.get("productLineItem", [])
        if len(items) != 1:
            raise StoreError("invalid_product", 422)
        line = items[0]
        if not isinstance(line, dict):
            raise StoreError("invalid_product", 422)
        offer = line.get("productOfferDetails", {})
        if (
            not isinstance(offer, dict)
            or "rentOfferDetails" in offer
            or "preorderOfferDetails" in offer
        ):
            raise StoreError("unsupported_offer", 422)
        if line.get("productId") not in PRODUCTS:
            raise StoreError("invalid_product", 422)
        if (
            type(offer.get("quantity", 1)) is not int
            or offer.get("quantity", 1) != 1
            or type(offer.get("refundableQuantity", 1)) is not int
            or offer.get("refundableQuantity", 1) not in (0, 1)
        ):
            raise StoreError("unsupported_quantity", 422)
        test = "testPurchaseContext" in data
        if (test and not isinstance(data["testPurchaseContext"], dict)) or test != (
            self.realm == "license"
        ):
            raise StoreError("receipt_realm_mismatch", 403)
        state = data.get("purchaseStateContext", {}).get("purchaseState", "UNKNOWN")
        if state == "PURCHASED" and offer.get("refundableQuantity") == 0:
            raise StoreError("refunded_quantity", 409)
        final = (
            data.get("acknowledgementState") == "ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED"
            if PRODUCTS.get(line.get("productId"), {}).get("kind") == "permanent"
            else offer.get("consumptionState") == "CONSUMPTION_STATE_CONSUMED"
        )
        return Receipt(
            self.package,
            line["productId"],
            data.get("obfuscatedExternalAccountId", ""),
            state,
            final,
            self.realm,
        )

    def finalize(self, token, product, consume):
        if self.realm == "production":
            raise StoreError("production_checkout_disabled", 403)
        receipt = self.lookup(token)
        if receipt.product != product or receipt.state != "PURCHASED":
            raise StoreError("not_purchased", 409)
        if not receipt.finalized:
            action = "consume" if consume else "acknowledge"
            path = "/purchases/products/{}/tokens/{}:{}".format(
                quote(product, safe=""), quote(token, safe=""), action
            )
            self.request("POST", path, json={} if not consume else None)

    def voids(self, start_ms, end_ms):
        params = {
            "startTime": start_ms,
            "endTime": end_ms,
            "type": 0,
            "maxResults": 1000,
        }
        seen_pages = set()
        while True:
            body = self.request("GET", "/purchases/voidedpurchases", params=params)
            for item in body.get("voidedPurchases", []):
                yield item["purchaseToken"]
            page = body.get("tokenPagination", {}).get("nextPageToken")
            if not page:
                break
            if page in seen_pages or len(seen_pages) >= 1000:
                raise StoreError("void_pagination_incomplete", 503)
            seen_pages.add(page)
            params["token"] = page
