#!/bin/bash
set -euo pipefail

repo_dir="$(cd "$(dirname "$0")/.." && pwd)"
variant="${1:-stable}"

case "$variant" in
  stable)
    editor_name='Visual Studio Code.app'
    editor_id='com.microsoft.VSCode'
    icon_name='Code.icns'
    launcher_name='Open in VS Code.app'
    ;;
  insiders)
    editor_name='Visual Studio Code - Insiders.app'
    editor_id='com.microsoft.VSCodeInsiders'
    icon_name='Code - Insiders.icns'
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
icon_path="$editor_path/Contents/Resources/$icon_name"
if [[ ! -f "$icon_path" ]]; then
  echo "Cannot find $variant VS Code icon at: $icon_path" >&2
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
/bin/cp "$icon_path" "$app_path/Contents/Resources/EditorIcon.icns"
plist_path="$app_path/Contents/Info.plist"
/usr/libexec/PlistBuddy -c 'Set :CFBundleIconFile EditorIcon.icns' "$plist_path"
/usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string io.codestuff.finder-vscode-opener.$variant" "$plist_path"
/usr/libexec/PlistBuddy -c 'Set :NSAppleEventsUsageDescription Reads your Finder selection or current folder to open it in VS Code.' "$plist_path"
/usr/bin/codesign --force --sign - "$app_path"
/usr/bin/codesign --verify --strict "$app_path"

mkdir -p "$repo_dir/dist"
/usr/bin/ditto "$app_path" "$repo_dir/dist/$launcher_name"
echo "Built: $repo_dir/dist/$launcher_name"
