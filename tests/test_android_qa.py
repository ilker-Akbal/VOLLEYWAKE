import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
from android_qa import PKG, choose_device, package_crashes, pss_kb, export_session, sample
from playtest_cases import write


class AndroidChecks(unittest.TestCase):
    def test_inventory_and_ambiguous_targets(self):
        rows = "List of devices attached\nemulator-1 device product:x\nphone2 offline\n"
        self.assertIsNone(choose_device(rows, None, False))
        with self.assertRaises(ValueError):
            choose_device(rows, None, True)
        self.assertEqual(choose_device(rows,"emulator-1",True),"emulator-1")
        with self.assertRaises(ValueError):
            choose_device(rows,"phone2",True)

    def test_empty_and_unauthorized(self):
        self.assertIsNone(choose_device("List of devices attached\n",None,False))
        with self.assertRaises(ValueError):
            choose_device("a unauthorized\n",None,True)
        self.assertEqual(choose_device("a device model:foo\n",None,True),"a")

    def test_crash_filter_keeps_only_named_process(self):
        data = "\n".join(["E/AndroidRuntime( 42): FATAL EXCEPTION: main",
            "E/AndroidRuntime( 42): Process: other.app, PID: 42", "E/AndroidRuntime( 42): do-not-keep",
            "E/AndroidRuntime( 43): FATAL EXCEPTION: main", f"E/AndroidRuntime( 43): Process: {PKG}, PID: 43",
            "E/AndroidRuntime( 43): test-stack", "F/DEBUG   ( 51): *** ***",f"F/DEBUG   ( 51): pid: 43 >>> {PKG} <<<",
            "F/DEBUG   ( 51): app-native", "F/DEBUG   ( 51): *** ***","F/DEBUG   ( 51): >>> other.app <<<","F/DEBUG   ( 51): other-native"])
        clean = package_crashes(data)
        self.assertIn("test-stack", clean)
        self.assertIn("app-native", clean)
        self.assertNotIn("other", clean)
        self.assertNotIn("do-not-keep", clean)

    def test_pss_and_missing_oem_measurements(self):
        self.assertEqual(pss_kb("TOTAL PSS: 323400   TOTAL RSS: 800000"), 323400)
        self.assertEqual(pss_kb("    TOTAL   987   20   200"), 987)
        class Device:
            def shell(self, *args, **opts):
                return {"meminfo":"TOTAL PSS: 222","battery":" temperature: 310", "thermalservice":"permission denied"}.get(args[1],"")
        with patch("android_qa.time.monotonic", return_value=13):
            stats=sample(Device(),10)
        self.assertEqual(stats,{"elapsed_s":3,"process_pss_kib":222,"reported_battery_c":31.0,"thermal_status":None})

    def test_only_approved_basename_export_and_callback_summary(self):
        class Fake:
            def __init__(self,data):
                self.data=data
                self.calls=[]
            def call(self,*args):
                self.calls.append(args)
                return self.data
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            rows=[(0,0,"session_start",{"schema":2}), (1,1,"engine_frames",{"count":4,"sum_us":60000,"p95_us":18000,"max_us":21000}),
                  (2,1,"engine_frames",{"count":1,"sum_us":20000,"p95_us":20000,"max_us":20000}),(3,1,"session_end",{})]
            device=Fake(write(root/"source.csv",rows).read_bytes())
            for name in ("../session-0001.csv","*","session-0001.csv;id","session-0001.csv/backup"):
                with self.assertRaises(ValueError):
                    export_session(device,name,root,"qa","unknown")
            self.assertFalse(device.calls)
            for _ in range(2):
                report=export_session(device,"session-0001.csv",root,"qa","unknown")
            self.assertEqual(device.calls, [("exec-out","run-as",PKG,"cat","files/playtests/session-0001.csv")]*2)
            self.assertEqual(report["intervals"],5)
            self.assertEqual(report["mean_callback_ms"],16)
            self.assertEqual(len(list((root/"qa").glob("qa-*.csv"))),1)
            self.assertFalse((root/"human").exists())
