"""Read-only App Store Connect check for both processed and still-processing build numbers."""
import base64
import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec, utils

HOST = "https://api.appstoreconnect.apple.com"

def b64(data):
    return base64.urlsafe_b64encode(data).rstrip(b"=")

def token():
    header = {"alg":"ES256","kid":os.environ.pop("ASC_KEY_ID"),"typ":"JWT"}
    issued = int(time.time())-5
    payload = {"iss":os.environ.pop("ASC_ISSUER_ID"),"iat":issued,"exp":issued+300,"aud":"appstoreconnect-v1"}
    message = b".".join(b64(json.dumps(d,separators=(",",":")).encode()) for d in (header,payload))
    key = serialization.load_pem_private_key(base64.b64decode(os.environ.pop("ASC_API_KEY_P8_BASE64")),None)
    if not isinstance(key,ec.EllipticCurvePrivateKey) or not isinstance(key.curve,ec.SECP256R1):
        raise ValueError("Expected an App Store Connect P-256 team key")
    r,s = utils.decode_dss_signature(key.sign(message,ec.ECDSA(hashes.SHA256())))
    return (message+b"."+b64(r.to_bytes(32,"big")+s.to_bytes(32,"big"))).decode()

class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self,*args):
        return None

def rows(access, path, params):
    url = HOST+path+"?"+urllib.parse.urlencode(params)
    opener=urllib.request.build_opener(NoRedirect)
    while url:
        parsed=urllib.parse.urlsplit(url)
        if parsed.scheme!="https" or parsed.netloc!="api.appstoreconnect.apple.com":
            raise ValueError("Unexpected App Store Connect pagination host")
        request=urllib.request.Request(url,headers={"Authorization":"Bearer "+access,"Accept":"application/json"})
        try:
            with opener.open(request,timeout=25) as response: page=json.load(response)
        except urllib.error.HTTPError as exc:
            raise SystemExit("App Store Connect denied the read-only query (HTTP "+str(exc.code)+")") from None
        yield from page["data"]
        url=page.get("links",{}).get("next")

def registered_sign_in(access, bundle):
    ids = list(rows(access, "/v1/bundleIds", {"filter[identifier]": bundle, "fields[bundleIds]": "identifier", "limit": 2}))
    if len(ids) != 1 or ids[0]["attributes"]["identifier"] != bundle:
        return "Sign in with Apple capability could not be matched to the registered App ID."
    path = "/v1/bundleIds/" + urllib.parse.quote(ids[0]["id"], safe="") + "/bundleIdCapabilities"
    capabilities = rows(access, path, {"fields[bundleIdCapabilities]": "capabilityType", "limit": 200})
    enabled = any(row["attributes"]["capabilityType"] == "SIGN_IN_WITH_APPLE" for row in capabilities)
    return "Registered App ID has Sign in with Apple enabled." if enabled else "Registered App ID has no Sign in with Apple capability."


def main():
    number=os.environ["BUILD_NUMBER"]
    if not re.fullmatch("[1-9][0-9]{1,3}",number) or int(number)<14: raise ValueError("Invalid build number")
    bundle=json.loads(os.environ.pop("IOS_PUBLISHER_CONFIG"))["bundle_id"]
    access=token()
    apps=list(rows(access,"/v1/apps",{"filter[bundleId]":bundle,"limit":2}))
    if len(apps)!=1: raise SystemExit("Expected one registered application for the publisher bundle")
    app=apps[0]["id"]
    if sys.argv[1:] == ["--status"]:
        path = "/v1/builds"
        params = {"filter[app]":app, "filter[version]":number, "fields[builds]":"version,processingState,expired", "limit":200}
        state = "AWAITING_PROCESSING"
        for attempt in range(5):
            matches = [row["attributes"] for row in rows(access,path,params) if row["attributes"].get("version")==number]
            if matches:
                state = matches[0].get("processingState") or "AWAITING_PROCESSING"
                if state not in {"PROCESSING","VALID","INVALID","FAILED","AWAITING_PROCESSING"}:
                    raise ValueError("Unknown Apple build processing state")
                if state in {"VALID","INVALID","FAILED"}: break
            if attempt < 4: time.sleep(15)
        message = f"App Store Connect processing state for build {number}: {state}"
        print(message)
        if os.environ.get("GITHUB_STEP_SUMMARY"):
            with open(os.environ["GITHUB_STEP_SUMMARY"],"a",encoding="utf8") as out: out.write(message+"\n")
        if state in {"INVALID","FAILED"}: raise SystemExit("Apple rejected the delivered build")
        return
    builds=rows(access,"/v1/builds",{"filter[app]":app,"filter[version]":number,"fields[builds]":"version","limit":200})
    if next(builds,None): raise SystemExit("Build "+number+" already exists in App Store Connect")
    uploads=rows(access,"/v1/apps/"+app+"/buildUploads",{"fields[buildUploads]":"cfBundleShortVersionString,cfBundleVersion,platform","limit":200})
    if any(str(u["attributes"].get("cfBundleVersion"))==number for u in uploads):
        raise SystemExit("Build "+number+" already appears in the app upload history")
    message="App Store Connect confirmed no build or upload for number "+number+" at "+time.strftime("%Y-%m-%d %H:%M UTC",time.gmtime())+"."
    if os.environ.get("CHECK_CAPABILITY") == "true":
        try:
            message += "\n" + registered_sign_in(access, bundle)
        except SystemExit as exc:
            # Some team keys may read builds without access to the developer program.
            # The signed archive still enforces the capability in its actual profile.
            message += "\nSign in with Apple capability lookup unavailable. " + str(exc)
    print(message)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"],"a",encoding="utf8") as out:out.write(message+"\n")

if __name__=="__main__":
    main()
