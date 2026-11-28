"""Read-only App Store Connect check for both processed and still-processing build numbers."""
import base64
import json
import os
import re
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

def main():
    number=os.environ["BUILD_NUMBER"]
    if not re.fullmatch("[1-9][0-9]{1,3}",number) or int(number)<14: raise ValueError("Invalid build number")
    bundle=json.loads(os.environ.pop("IOS_PUBLISHER_CONFIG"))["bundle_id"]
    access=token()
    apps=list(rows(access,"/v1/apps",{"filter[bundleId]":bundle,"limit":2}))
    if len(apps)!=1: raise SystemExit("Expected one registered application for the publisher bundle")
    app=apps[0]["id"]
    builds=rows(access,"/v1/builds",{"filter[app]":app,"filter[version]":number,"fields[builds]":"version","limit":200})
    if next(builds,None): raise SystemExit("Build "+number+" already exists in App Store Connect")
    uploads=rows(access,"/v1/apps/"+app+"/buildUploads",{"fields[buildUploads]":"cfBundleShortVersionString,cfBundleVersion,platform","limit":200})
    if any(str(u["attributes"].get("cfBundleVersion"))==number for u in uploads):
        raise SystemExit("Build "+number+" already appears in the app upload history")
    message="App Store Connect confirmed no build or upload for number "+number+" at "+time.strftime("%Y-%m-%d %H:%M UTC",time.gmtime())+"."
    print(message)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"],"a",encoding="utf8") as out:out.write(message+"\n")

if __name__=="__main__":
    main()
