#!/usr/bin/env python3
"""Run an absolute command once in the current user's GUI launchd domain."""

import os
from pathlib import Path
import plistlib
import subprocess
import sys
import tempfile


# launchd can terminate the wrapper during bootout. Save the installer's exit
# status first. Consuming the plist also prevents a second invocation of the
# payload if the label is explicitly restarted before it is unregistered.
WORKER = """\
directory=$1
service=$2
shift 2
if /bin/rm "$directory/job.plist"; then
  "$@"
  printf '%s\\n' "$?" > "$directory/exit-status"
fi
exec /bin/launchctl bootout "$service"
"""


def main(argv):
    if not argv or not Path(argv[0]).is_absolute():
        sys.exit("Usage: run-once-macos.py <absolute-executable> [argument ...]")
    directory = Path(tempfile.mkdtemp(prefix="t3-install-")).resolve()
    domain = f"gui/{os.getuid()}"
    label = f"com.kpurdon.{directory.name}"
    plist = directory / "job.plist"
    log = str(directory / "install.log")
    arguments = ["/bin/sh", "-c", WORKER, "handoff", str(directory), f"{domain}/{label}", *argv]
    job = {
        "Label": label,
        "ProgramArguments": arguments,
        "RunAtLoad": True,
        "KeepAlive": False,
        "StandardOutPath": log,
        "StandardErrorPath": log,
    }
    with plist.open("xb") as stream:
        plistlib.dump(job, stream)
    print(directory, flush=True)
    subprocess.run(["/bin/launchctl", "bootstrap", domain, str(plist)], check=True)


if __name__ == "__main__":
    main(sys.argv[1:])
