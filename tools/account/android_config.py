"""Install only the Android client matching the package into the selected build variant."""
import json
from pathlib import Path

def install(source, destination, package, cloud_transactions=False):
    if not source:
        destination.unlink(missing_ok=True)
        return
    data = json.loads(Path(source).read_text(encoding="utf-8"))
    matches = [c for c in data["client"] if c["client_info"]["android_client_info"]["package_name"] == package]
    if len(matches) != 1:
        raise ValueError("Firebase Android client must match the exact application ID")
    client = matches[0]
    web = next((c["client_id"] for c in client["oauth_client"] if c["client_type"] == 3), None)
    if not web or not client["api_key"]:
        raise ValueError("Supply a Firebase Android config with Google web OAuth enabled")
    destination.parent.mkdir(parents=True,exist_ok=True)
    destination.write_text(json.dumps({"project":data["project_info"]["project_id"],"web":web,
        "cloud_transactions":cloud_transactions, "key":client["api_key"][0]["current_key"],"app":client["client_info"]["mobilesdk_app_id"]}), encoding="utf-8")
