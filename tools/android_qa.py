"""Device-scoped operations for GeriGonder's local Android debug kit (Python stdlib)."""
import argparse
import csv
import hashlib
import io
import math
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

PKG = "com.gerigonder.arcade"
ACTIVITY = PKG + "/com.godot.game.GodotAppLauncher"
ROOT = Path(__file__).resolve().parents[1]
SESSION = re.compile(r"session-[0-9]{4,}\.csv", re.ASCII)


def command(args, *, optional=False):
    try:
        result = subprocess.run([str(a) for a in args], capture_output=True, timeout=120, check=False)
    except (OSError, subprocess.TimeoutExpired) as exc:
        if optional:
            return b""
        raise ValueError(f"Could not run {Path(args[0]).name}: {exc}") from exc
    if result.returncode:
        if optional:
            return b""
        message = (result.stderr or result.stdout).decode("utf-8", "replace").strip()
        raise ValueError(f"{Path(args[0]).name} failed ({result.returncode}): {message}")
    return result.stdout


def decode(data):
    return data.decode("utf-8", "replace").strip()


def sdk_roots():
    paths = [os.getenv("ANDROID_SDK_ROOT"), os.getenv("ANDROID_HOME")]
    if os.getenv("LOCALAPPDATA"):
        paths.append(Path(os.environ["LOCALAPPDATA"]) / "Android/Sdk")
    return [Path(p) for p in paths if p]


def find_adb(explicit):
    if explicit:
        return explicit
    candidates = [root / "platform-tools/adb.exe" for root in sdk_roots()]
    return next((p for p in candidates if p.is_file()), shutil.which("adb") or "adb")


def choose_device(listing, serial, action):
    devices = {}
    for line in listing.splitlines():
        match = re.match(r"^(\S+)\s+(device|offline|unauthorized|recovery|sideload|bootloader|no permissions)\b", line)
        if match:
            devices[match[1]] = match[2]
    if serial and devices.get(serial) != "device":
        raise ValueError("Selected serial is unavailable or not authorized. Check adb devices -l.")
    if serial:
        return serial
    if len(devices) > 1:
        if action:
            raise ValueError("Multiple targets are attached. Select exactly one with -Serial.")
        return None
    online = next((key for key, state in devices.items() if state == "device"), None)
    if action and online is None:
        raise ValueError("No authorized online device. Connect/unlock the intended target and approve USB debugging.")
    return online


def verify_apk(apk, explicit):
    if not apk.is_file():
        raise ValueError(f"APK missing: {apk}")
    roots = [ROOT / "build/phase-3/android-sdk", *sdk_roots()]
    options = [p for r in roots if (r / "build-tools").is_dir() for p in (r / "build-tools").iterdir()
               if re.fullmatch(r"\d+\.\d+\.\d+", p.name)]
    candidates = [explicit] if explicit else sorted(options, key=lambda p: tuple(map(int, p.name.split("."))), reverse=True)
    required = ["aapt.exe", "apksigner.bat", "lib/apksigner.jar", "zipalign.exe"]
    tools = next((p for p in candidates if all((p / name).is_file() for name in required)), None)
    if not tools:
        raise ValueError("Complete Android Build-Tools required. Use -BuildTools to select the directory.")
    manifest = decode(command([tools / "aapt.exe", "dump", "badging", apk]))
    package = re.search(r"^package: name='([^']+)' versionCode='([^']+)' versionName='([^']+)'", manifest, re.M)
    tree = decode(command([tools / "aapt.exe", "dump", "xmltree", apk, "AndroidManifest.xml"]))
    if not package or package[1] != PKG or '"com.godot.game.GodotAppLauncher"' not in tree:
        raise ValueError("Unexpected APK package or launcher activity.")
    signature = decode(command([tools / "apksigner.bat", "verify", "--verbose", apk]))
    if not all(re.search(fr"Verified using v{v} scheme .*: true", signature) for v in (2, 3)):
        raise ValueError("Missing APK v2/v3 signature.")
    command([tools / "zipalign.exe", "-c", "-P", "16", "4", apk])
    target = re.search(r"targetSdkVersion:'(\d+)'", manifest)
    print(f"Verified {PKG} {package[3]} ({package[2]}), target={target[1] if target else '?'}, "
          f"v2+v3, 16 KiB alignment, Build-Tools {tools.name}; SHA256={hashlib.sha256(apk.read_bytes()).hexdigest()}")


class Device:
    def __init__(self, adb, serial):
        self.prefix = [adb, "-s", serial]

    def call(self, *args, optional=False):
        return command([*self.prefix, *args], optional=optional)

    def shell(self, *args, optional=False):
        return decode(self.call("shell", *args, optional=optional))

    def properties(self):
        fields = {"model": "ro.product.model", "manufacturer": "ro.product.manufacturer", "android": "ro.build.version.release",
                  "api": "ro.build.version.sdk", "abi": "ro.product.cpu.abi", "qemu": "ro.kernel.qemu",
                  "boot_qemu": "ro.boot.qemu", "hardware": "ro.hardware"}
        out = {key: self.shell("getprop", prop, optional=True) or None for key, prop in fields.items()}
        out["display"] = self.shell("wm", "size", optional=True) or None
        out["density"] = self.shell("wm", "density", optional=True) or None
        out["page_size"] = self.shell("getconf","PAGE_SIZE",optional=True) or None
        return out


def pss_kb(data):
    match = re.search(r"\bTOTAL PSS:\s*(\d+)", data) or re.search(r"^\s*TOTAL\s+(\d+)\s", data, re.M)
    return int(match[1]) if match else None


def surface_intervals(output):
    times=sorted({int(parts[1]) for line in output.splitlines()
                  if len(parts:=line.split())==3 and all(p.isdigit() for p in parts) and 0<int(parts[1])<2**62})
    ms=sorted((b-a)/1e6 for a,b in zip(times,times[1:]) if b>a)
    if not ms: return None
    return {"n":len(ms),"mean_fps":1000*len(ms)/sum(ms),"p50_ms":ms[math.ceil(len(ms)*0.50)-1],
            "p95_ms":ms[math.ceil(len(ms)*0.95)-1],"p99_ms":ms[math.ceil(len(ms)*0.99)-1],"max_ms":ms[-1],
            "over_16_67":sum(v>1000/60 for v in ms)/len(ms)}

def surface(dev):
    layers=dev.shell("dumpsys","SurfaceFlinger","--list",optional=True).splitlines()
    layer=next((line for line in layers if PKG in line and "SurfaceView" in line and "(BLAST)" in line and "BBQ" not in line),"")
    if not layer: return None
    layer=layer.removeprefix("RequestedLayerState{").split(" parentId")[0].rstrip("}")
    if "'" in layer: return None
    return surface_intervals(dev.shell("dumpsys","SurfaceFlinger","--latency","'"+layer+"'",optional=True))

def sample(dev, start):
    mem = dev.shell("dumpsys", "meminfo", PKG, optional=True)
    thermal = dev.shell("dumpsys", "thermalservice", optional=True)
    battery = dev.shell("dumpsys", "battery", optional=True)
    status = re.search(r"Thermal Status:\s*(\d+)", thermal, re.I)
    temp = re.search(r"^\s*temperature:\s*(-?\d+)\s*$", battery, re.M)
    return {"elapsed_s": round(time.monotonic() - start, 3), "process_pss_kib": pss_kb(mem),
            "thermal_status": int(status[1]) if status else None,
            "reported_battery_c": int(temp[1]) / 10 if temp else None}


def package_crashes(data):
    # logcat -v brief supplies the emitting PID. A native debugger may write on a different
    # PID from the dying process. Select only marked records in its own crash block.
    buckets = {}
    keep = []
    for line in data.splitlines():
        match = re.match(r"^[A-Z]/(\S+?)\s*\(\s*(\d+)\):\s?(.*)", line)
        if not match:
            continue
        tag, pid, message = match.groups()
        key = (tag, pid)
        begins = "FATAL EXCEPTION" in message or message.startswith("*** ***")
        if begins and key in buckets:
            keep.append(buckets.pop(key))
        block = buckets.setdefault(key, [])
        block.append(line)
    keep.extend(buckets.values())
    marker = re.compile(r"(?:Process:\s*" + re.escape(PKG) + r"(?:,|$)|>>>\s*" + re.escape(PKG) + r"\s*<<<)")
    return "\n".join(line for block in keep if any(marker.search(x) for x in block) for line in block)


def export_session(dev, name, data_dir, source, assistance):
    if not SESSION.fullmatch(name):
        raise ValueError("Approval must name one session-0001.csv style basename.")
    blob = dev.call("exec-out", "run-as", PKG, "cat", "files/playtests/" + name)
    events = list(csv.DictReader(io.StringIO(blob.decode("utf-8-sig"), newline="")))
    if not events or events[0].get("event") != "session_start" or "detail_json" not in events[0]:
        raise ValueError("Approved file is not a GeriGonder journal.")
    destination = data_dir / source
    if source == "human":
        destination /= assistance
    destination.mkdir(parents=True, exist_ok=True)
    prefix = source + "-" if source in ("qa", "synthetic") else ""
    dest = destination / (prefix + name[:-4] + "-" + hashlib.sha256(blob).hexdigest()[:20] + ".csv")
    if dest.exists():
        if dest.read_bytes() != blob:
            raise ValueError("Export collision.")
    else:
        with dest.open("xb") as handle:
            handle.write(blob)
    blocks = []
    unreadable = 0
    for row in events:
        if row["event"] == "engine_frames":
            try:
                d = json.loads(row["detail_json"])
            except (ValueError, TypeError):
                d = None
            if isinstance(d, dict) and all(type(d.get(k)) is int and d[k] > 0 for k in ("count", "sum_us", "p95_us", "max_us")):
                blocks.append({k: d[k] for k in ("count", "sum_us", "p95_us", "max_us")})
            else:
                unreadable += 1
    n = sum(d["count"] for d in blocks)
    print(f"Approved CSV: {dest}; closed={events[-1]['event'] == 'session_end'}")
    return {"approved_file": name, "intervals": n, "mean_callback_ms": sum(d["sum_us"] for d in blocks) / (1000*n) if n else None,
            "blocks": blocks, "unreadable_blocks": unreadable, "method": "Foreground Godot run callback intervals. Per-block p95 is not a pooled p95 or display FPS."}


def main():
    ap = argparse.ArgumentParser()
    for opt in ("verify", "install", "launch", "collect", "list", "performance"):
        ap.add_argument("--" + opt, action="store_true")
    ap.add_argument("--apk", type=Path, required=True)
    ap.add_argument("--output", type=Path, required=True)
    ap.add_argument("--data", type=Path, required=True)
    ap.add_argument("--build-tools", type=Path)
    ap.add_argument("--adb")
    ap.add_argument("--serial")
    ap.add_argument("--source", choices=["unclassified", "human", "qa", "synthetic"], default="unclassified")
    ap.add_argument("--assistance", choices=["unknown", "assisted", "unassisted"], default="unknown")
    ap.add_argument("--approved", action="append", default=[])
    ap.add_argument("--duration", type=int, default=0)
    ap.add_argument("--interval", type=int, default=10)
    args = ap.parse_args()
    try:
        if args.interval < 1 or args.duration < 0 or any(not SESSION.fullmatch(n) for n in args.approved):
            raise ValueError("Invalid sample interval, duration or approved session basename.")
        adb = find_adb(args.adb)
        print(decode(command([adb, "version"])).splitlines()[0])
        listing = decode(command([adb, "devices", "-l"]))
        print(listing)
        action = args.performance or args.install or args.launch or args.collect or args.list or args.approved or args.duration
        serial = choose_device(listing, args.serial, action)
        if args.verify or args.install or (not action and args.apk.is_file()):
            verify_apk(args.apk, args.build_tools)
        if not serial:
            print("Use -Serial to select an attached target." if listing.count("\n") else "No connected device.")
            return
        dev = Device(adb, serial)
        props = dev.properties()
        print(json.dumps(props, ensure_ascii=False))
        out = None
        if args.performance or args.collect or args.launch or args.approved or args.duration:
            args.output.mkdir(parents=True, exist_ok=True)
            out = Path(tempfile.mkdtemp(prefix="capture-", dir=args.output))
            (out / "device.json").write_text(json.dumps(props, indent=2), encoding="utf-8")
            print("Diagnostics:", out.resolve())
        if args.install:
            response = decode(dev.call("install", "-r", args.apk.resolve()))
            if "Success" not in response:
                raise ValueError("APK installation failed: " + response)
            print(response)
        if args.launch:
            response = dev.shell("am", "start", "-W", "-n", ACTIVITY)
            (out / "launch.txt").write_text(response, encoding="utf-8")
            if not re.search(r"^Status:\s*ok\s*$", response, re.M):
                raise ValueError("Activity launch failed: " + response)
            print(response)
        if args.list:
            names = dev.shell("run-as", PKG, "ls", "files/playtests", optional=True)
            print("Available local sessions:", ", ".join(n for n in names.splitlines() if SESSION.fullmatch(n)) or "(none visible)")
        if args.performance or args.collect or args.duration:
            start = time.monotonic()
            samples = []
            while True:
                item = sample(dev, start)
                if args.performance: item["surface_present_intervals"] = surface(dev)
                samples.append(item)
                remaining = start + args.duration - time.monotonic()
                if remaining <= 0:
                    break
                time.sleep(min(remaining, args.interval))
            (out / "samples.json").write_text(json.dumps(samples, indent=2), encoding="utf-8")
            pid = dev.shell("pidof", "-s", PKG, optional=True)
            status = {"app_log": "no running PID", "crash_buffer": "unavailable"}
            if pid.isdecimal():
                try:
                    app_log = dev.call("logcat", "-b", "main", "-b", "system", "-d", "--pid=" + pid, "-v", "brief")
                    (out / "app.log").write_bytes(app_log)
                    status["app_log"] = "read"
                except ValueError:
                    status["app_log"] = "unavailable"
            try:
                crashdata = decode(dev.call("logcat", "-d", "-b", "crash", "-v", "brief"))
                crashes = package_crashes(crashdata)
                (out / "crashes.log").write_text(crashes, encoding="utf-8")
                status["crash_buffer"] = "matching records" if crashes else "read, no matching records"
            except ValueError:
                pass
            (out / "capture-status.json").write_text(json.dumps(status, indent=2), encoding="utf-8")
            gfx = dev.shell("dumpsys", "gfxinfo", PKG, "framestats", optional=True)
            (out / "android-ui-framestats.txt").write_text(gfx, encoding="utf-8")
            print(f"Collected {len(samples)} sample(s). gfxinfo describes Android UI, not game playback FPS.")
        if args.approved:
            frames = [export_session(dev, n, args.data, args.source, args.assistance) for n in dict.fromkeys(args.approved)]
            (out / "engine-intervals.json").write_text(json.dumps(frames, indent=2), encoding="utf-8")
    except (ValueError, OSError, csv.Error) as exc:
        ap.exit(2, str(exc) + "\n")


if __name__ == "__main__":
    main()
