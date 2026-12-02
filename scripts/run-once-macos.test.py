"""Integration test. Requires a macOS GUI session and takes just over one minute."""

import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time
import unittest


@unittest.skipUnless(sys.platform == "darwin", "requires launchd")
class DetachedInstallTest(unittest.TestCase):
    def test_success_and_failure_each_run_once(self):
        launcher = Path(__file__).with_name("run-once-macos.py").resolve()
        domain = f"gui/{os.getuid()}"
        subprocess.run(["/bin/launchctl", "print", domain], check=True, stdout=subprocess.DEVNULL)
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp).resolve()
            jobs = []
            try:
                for code in (0, 23):
                    record = root / f"invocations with spaces {code}"
                    command = [
                        sys.executable, str(launcher), "/bin/sh", "-c",
                        'echo invoked >> "$1"; exit "$2"', "stand-in", str(record), str(code),
                    ]
                    result = subprocess.run(
                        command, env={**os.environ, "TMPDIR": str(root)},
                        check=True, capture_output=True, text=True,
                    )
                    directory = Path(result.stdout.strip())
                    self.assertEqual(directory.parent, root)
                    service = f"{domain}/com.kpurdon.{directory.name}"
                    jobs.append((code, record, directory, service))

                deadline = time.monotonic() + 20
                for code, record, directory, _ in jobs:
                    receipt = directory / "exit-status"
                    while not (receipt.exists() and receipt.read_text().strip()):
                        if time.monotonic() >= deadline:
                            self.fail(f"Timed out waiting for {receipt}")
                        time.sleep(0.1)
                    self.assertEqual(receipt.read_text().strip(), str(code))
                    self.assertEqual(record.read_text().splitlines(), ["invoked"])

                start = time.monotonic()
                time.sleep(61)
                for code, record, directory, service in jobs:
                    with self.subTest(exit_status=code):
                        self.assertEqual(record.read_text().splitlines(), ["invoked"])
                        self.assertFalse((directory / "job.plist").exists())
                        probe = subprocess.run(
                            ["/bin/launchctl", "print", service], capture_output=True, text=True,
                        )
                        self.assertIn("Could not find service", probe.stderr)
                        self.assertNotEqual(probe.returncode, 0)
                        print(f"exit {code}: 1 invocation after {time.monotonic() - start:.1f}s, service removed")
            finally:
                for _, _, _, service in jobs:
                    subprocess.run(["/bin/launchctl", "bootout", service], capture_output=True)


if __name__ == "__main__":
    unittest.main()
