#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

mode=build
if [[ "${1:-}" == --install || "${1:-}" == --handoff ]]; then
  mode=$1
  shift
fi
if [[ $# -gt 1 || "${1:-}" == -* ]]; then
  printf '%s\n' 'Usage: package-patched-macos.sh [--install|--handoff] [output-directory]' >&2
  exit 1
fi

if [[ "$(uname -s)" != Darwin ]]; then
  printf '%s\n' 'Build the patched app on macOS.' >&2
  exit 1
fi
case "$(uname -m)" in
  arm64) arch=arm64 ;;
  x86_64) arch=x64 ;;
  *) printf '%s\n' 'Unsupported macOS architecture.' >&2; exit 1 ;;
esac

tag=$(git describe --first-parent --tags --abbrev=0 --match 'v[0-9]*' --exclude '*-*')
if [[ ! "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  printf '%s\n' 'Build the patched app from an upstream stable tag.' >&2
  exit 1
fi
version=${tag#v}

output=${1:-release/patched-macos}
mkdir -p "$output"
output=$(cd "$output" && pwd)
package=$(mktemp -d "$output/.package.XXXXXXXX")
trap 'rm -rf -- "$package"' EXIT

pnpm exec node scripts/build-desktop-artifact.ts \
  --platform mac --target dir --arch "$arch" --build-version "$version" --output-dir "$package"

shopt -s nullglob
product=$(node -p 'require("./apps/desktop/package.json").productName')
apps=("$package"/mac*/"$product.app")
if [[ ${#apps[@]} != 1 ]]; then
  printf '%s\n' 'Expected one patched application in the packaging output.' >&2
  exit 1
fi
packaged_app=${apps[0]}
/usr/bin/codesign --verify --deep --strict "$packaged_app"
revision=$(git rev-parse --short=12 HEAD)
destination=$(mktemp -d "$output/$version-$arch-$revision.XXXXXXXX")
app="$destination/$product.app"
mv "$packaged_app" "$app"
if [[ "$mode" == --handoff ]]; then
  scripts/handoff-patched-macos.sh "$app"
elif [[ "$mode" == --install ]]; then
  scripts/install-patched-macos.sh "$app" /Applications
else
  printf '%s\n' "$app"
fi
