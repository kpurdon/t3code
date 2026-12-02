#!/usr/bin/env bash
set -euo pipefail

scripts=$(cd "$(dirname "$0")" && pwd -P)
if [[ $# == 1 ]]; then
  candidate=$(cd "$1" && pwd -P)
  id=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$candidate/Contents/Info.plist")
  [[ "$id" == com.kpurdon.t3code-patched ]] || { echo 'Expected the patched T3 app.' >&2; exit 1; }
  /usr/bin/codesign --verify --deep --strict "$candidate"
  exec python3 "$scripts/run-once-macos.py" /bin/bash "$scripts/handoff-patched-macos.sh" --install "$candidate"
fi
if [[ $# != 2 || $1 != --install ]]; then
  echo 'Usage: handoff-patched-macos.sh <built-app-bundle>' >&2
  exit 1
fi

destination='/Applications/T3 Code (kpurdon).app'
/usr/bin/osascript -e 'if application id "com.kpurdon.t3code-patched" is running then tell application id "com.kpurdon.t3code-patched" to quit'
# Restore the desktop on failure as well, after the installer has rolled back.
reopen_on_failure() {
  if [[ $? != 0 && -d "$destination" ]]; then
    /usr/bin/open "$destination" || true
  fi
}
trap reopen_on_failure EXIT
for ((i=0; i<90; i++)); do
  processes=$(/bin/ps -axww -o comm=)
  [[ "$processes" == *"$destination/Contents/"* ]] || break
  /bin/sleep 1
done
"$scripts/install-patched-macos.sh" "$2" /Applications
/usr/bin/cmp "$2/Contents/Resources/app.asar" "$destination/Contents/Resources/app.asar"
trap - EXIT
/usr/bin/open "$destination"
