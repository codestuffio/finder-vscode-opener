#!/bin/bash
set -euo pipefail

repo_dir="$(cd "$(dirname "$0")/.." && pwd)"
variant="${1:-stable}"
if [[ $# -gt 1 ]]; then
  echo 'Usage: ./scripts/build.sh [stable|insiders]' >&2
  exit 2
fi

case "$variant" in
  stable)
    editor_name='Visual Studio Code.app'
    editor_id='com.microsoft.VSCode'
    launcher_name='Open in VS Code.app'
    ;;
  insiders)
    editor_name='Visual Studio Code - Insiders.app'
    editor_id='com.microsoft.VSCodeInsiders'
    launcher_name='Open in VS Code Insiders.app'
    ;;
  *)
    echo 'Usage: ./scripts/build.sh [stable|insiders]' >&2
    exit 2
    ;;
esac

editor_path="${VSCODE_APP_PATH:-/Applications/$editor_name}"
if [[ -z "${VSCODE_APP_PATH:-}" && ! -d "$editor_path" ]]; then
  editor_path="$HOME/Applications/$editor_name"
fi
installed_id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$editor_path/Contents/Info.plist" 2>/dev/null || true)"
if [[ "$installed_id" != "$editor_id" ]]; then
  echo "Cannot find $variant VS Code at: $editor_path" >&2
  echo 'Install that edition, or set VSCODE_APP_PATH to its .app location.' >&2
  exit 1
fi

work_dir="$(mktemp -d "${TMPDIR:-/tmp}/finder-vscode-opener.XXXXXX")"
trap 'rm -rf "$work_dir"' EXIT
source_path="$work_dir/launcher.applescript"
sed "s/com.microsoft.VSCode\"/$editor_id\"/" \
  "$repo_dir/Open in VS Code.applescript" > "$source_path"

app_path="$work_dir/$launcher_name"
/usr/bin/osacompile -o "$app_path" "$source_path"
/bin/cp "$repo_dir/assets/FinderOpener.icns" "$app_path/Contents/Resources/FinderOpener.icns"
plist_path="$app_path/Contents/Info.plist"
/usr/libexec/PlistBuddy -c 'Set :CFBundleIconFile FinderOpener.icns' "$plist_path"
if /usr/libexec/PlistBuddy -c 'Print :CFBundleIconName' "$plist_path" >/dev/null 2>&1; then
  /usr/libexec/PlistBuddy -c 'Delete :CFBundleIconName' "$plist_path"
fi
/usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string io.codestuff.finder-vscode-opener.$variant" "$plist_path"
/usr/libexec/PlistBuddy -c 'Set :NSAppleEventsUsageDescription Reads your Finder selection or current folder to open it in VS Code.' "$plist_path"
/usr/bin/codesign --force --sign - "$app_path"
/usr/bin/codesign --verify --strict "$app_path"

if [[ -L "$repo_dir/dist" ]]; then
  echo 'Refusing to replace build output through a dist symlink.' >&2
  exit 1
fi
mkdir -p "$repo_dir/dist"
output_path="$repo_dir/dist/$launcher_name"
/bin/rm -rf "$output_path"
/usr/bin/ditto "$app_path" "$output_path"
/usr/bin/codesign --verify --strict "$output_path"
echo "Built: $output_path"
