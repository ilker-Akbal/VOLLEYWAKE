"""Google Play Android Publisher API adapter. All calls use application default credentials."""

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


class GooglePlay:
    ROOT = "https://androidpublisher.googleapis.com/androidpublisher/v3/applications/"

    def __init__(self, package=PACKAGE):
        import google.auth
        import requests
        from google.auth.exceptions import GoogleAuthError
        from google.auth.transport.requests import AuthorizedSession

        credentials, _ = google.auth.default(
            scopes=["https://www.googleapis.com/auth/androidpublisher"]
        )
        self.http = AuthorizedSession(credentials)
        self.network_errors = (requests.RequestException, GoogleAuthError, OSError)
        self.package = package
        self.url = self.ROOT + quote(package, safe="")

    def request(self, method, path, **kwargs):
        try:
            response = self.http.request(method, self.url + path, timeout=10, **kwargs)
        except self.network_errors:
            raise StoreError("platform_unavailable", 503) from None
        if response.status_code in (404, 410):
            raise StoreError("unknown_token", 422)
        if not response.ok:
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
        offer = line.get("productOfferDetails", {})
        if offer.get("quantity", 1) != 1:
            raise StoreError("unsupported_quantity", 422)
        # This adapter deliberately accepts license-test purchases only.
        if not isinstance(data.get("testPurchaseContext"), dict):
            raise StoreError("license_test_required", 403)
        state = data.get("purchaseStateContext", {}).get("purchaseState", "UNKNOWN")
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
        )

    def finalize(self, token, product, consume):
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
        while True:
            body = self.request("GET", "/purchases/voidedpurchases", params=params)
            for item in body.get("voidedPurchases", []):
                yield item["purchaseToken"]
            page = body.get("tokenPagination", {}).get("nextPageToken")
            if not page:
                break
            params["token"] = page
