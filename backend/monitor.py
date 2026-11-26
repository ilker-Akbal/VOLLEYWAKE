"""Emit a local structured ALARM on readiness failure and a recovery event when it clears."""

import json
import time
import urllib.request


def probe():
    try:
        with urllib.request.urlopen("http://api:8765/readyz", timeout=4) as reply:
            return json.load(reply).get("state") == "ready"
    except (OSError, ValueError):
        return False


if __name__ == "__main__":
    previous = None
    while True:
        ready = probe()
        if ready != previous or not ready:
            print(
                json.dumps(
                    {
                        "event": "monitor_ok" if ready else "commerce_alarm",
                        "severity": "info" if ready else "error",
                    }
                ),
                flush=True,
            )
        previous = ready
        time.sleep(30)
