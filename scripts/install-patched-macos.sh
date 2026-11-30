#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
  printf '%s\n' 'Usage: install-patched-macos.sh <app-bundle> <applications-directory>' >&2
  exit 1
fi

source_app=$1
applications=$(cd "$2" && pwd -P)
name='T3 Code (kpurdon).app'
destination="$applications/$name"
expected_id='com.kpurdon.t3code-patched'

bundle_id() {
  /usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$1/Contents/Info.plist" 2>/dev/null
}

if [[ "$(bundle_id "$source_app")" != "$expected_id" ]]; then
  printf 'Expected a patched T3 Code app at %s.\n' "$source_app" >&2
  exit 1
fi

stage="$applications/.t3code-kpurdon-install"
if ! mkdir "$stage"; then
  printf 'Could not reserve %s for installation.\n' "$stage" >&2
  exit 1
fi
candidate="$stage/$name"
backup="$stage/backup"
previous="$backup/$name"
installed=false

cleanup() {
  if [[ -d "$previous" && "$installed" == false ]]; then
    if [[ ! -e "$destination" && ! -L "$destination" ]]; then
      mv -n "$previous" "$applications/" || true
    fi
    if [[ -d "$previous" ]]; then
      printf 'Installation was interrupted. Check the backup at %s.\n' "$stage" >&2
      return
    fi
  fi
  rm -rf -- "$stage"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

/usr/bin/ditto "$source_app" "$candidate"
/usr/bin/codesign --verify --deep --strict "$candidate"

if [[ -e "$destination" || -L "$destination" ]]; then
  if [[ -L "$destination" || "$(bundle_id "$destination")" != "$expected_id" ]]; then
    printf 'Refusing to replace a different app at %s.\n' "$destination" >&2
    exit 1
  fi
  processes=$(/bin/ps -axww -o comm=)
  if [[ "$processes" == *"$destination/Contents/"* ]]; then
    printf 'Quit %s before replacing it.\n' "$name" >&2
    exit 1
  fi
  mkdir "$backup"
  mv "$destination" "$backup/"
fi

mv -n "$candidate" "$applications/"
if [[ -e "$candidate" ]]; then
  printf 'Another app appeared at %s during installation.\n' "$destination" >&2
  exit 1
fi
installed=true
printf '%s\n' "$destination"
