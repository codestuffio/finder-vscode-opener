# Finder Opener for Visual Studio Code

A small AppleScript app for your Finder toolbar. Click it to open selected files or folders in VS Code. With nothing selected, it opens the folder displayed in the front Finder window.

It also accepts files and folders dropped onto the app. If no Finder window is open and nothing is selected, it uses the Desktop.

## Status

Finished and paused, as of 2026-12-25. The launcher does what this README describes, and no further work is planned. The last change was on 2026-10-01. There is no roadmap, issue backlog, CI, or prebuilt release: you build it on your own Mac.

The project has no dependencies beyond macOS and VS Code, so the only expected maintenance is a fix if a macOS or VS Code update breaks the build or the launcher. Resuming would involve:

1. Running the tests in [Check it](#check-it) and both build variants on the current macOS. Neither was run in the 2026-12-25 documentation pass.
2. Clicking the built launcher in Finder to confirm that the Automation prompt appears and the selection opens in VS Code. The tests do not cover this step.
3. Fixing whatever fails in `scripts/build.sh` or `Open in VS Code.applescript`, and adding a regression test to `tests/test_build.py`.

Issues and pull requests are open. The project is paused, so they may not get a reply.

## Build

You need macOS and the edition of VS Code you want to open. The build uses macOS's AppleScript compiler and signing tools. You do not need the `code` terminal command or a developer signing certificate.

For regular VS Code:

```sh
./scripts/build.sh
```

For VS Code Insiders:

```sh
./scripts/build.sh insiders
```

The app is created in `dist/` with this project's original folder-and-code icon. Rebuilding replaces the generated app for that edition, including any changes you made inside that generated copy. Keep your installed copy outside `dist/`.

The build looks in `/Applications` and `~/Applications`. For another install location:

```sh
VSCODE_APP_PATH='/path/to/Visual Studio Code - Insiders.app' ./scripts/build.sh insiders
```

Builds have a local ad hoc signature. They are not Developer ID signed or notarized. Build on your own Mac; distributing a downloaded app may require additional signing and notarization.

## Add it to Finder

1. Move the built app from `dist/` to a permanent location, such as `~/Applications`.
2. Locate it in Finder.
3. Hold Command and drag it into Finder's top toolbar. Release when the green plus sign appears.
4. Click the button and allow Finder access if macOS asks.

Adding an app to the toolbar is a [built-in Finder feature](https://support.apple.com/en-nz/guide/mac-help/mchlp3011/mac).

If access was denied, open System Settings > Privacy & Security > Automation and enable Finder for the launcher.

Keep the installed app in the same location. To remove the button, hold Command and drag it out of the toolbar.

## Make it your own

Open `Open in VS Code.applescript` in Script Editor. The `editorBundleID` property selects the editor:

```applescript
property editorBundleID : "com.microsoft.VSCode"
```

Use `com.microsoft.VSCodeInsiders` for Insiders. The build script makes that change in a temporary copy when you choose `insiders`.

The `run` handler reads Finder's selection or current folder. The `open` handler receives dropped items. Both call `openItems`, which quotes each filesystem path and passes it to macOS's `open` command.

You can also export the source directly from Script Editor using File > Export > File Format: Application. Leave “Stay open after run handler” unchecked. That route uses the default AppleScript icon; use Get Info to [copy and paste a different icon](https://support.apple.com/en-ke/guide/mac-help/mchlp2313/mac).

## Check it

Run the build regression tests on macOS with Python 3 installed:

```sh
python3 -m unittest discover -s tests -v
```

These tests compile both launcher variants using temporary editor metadata, verify the resulting bundle identifiers, scripts, icons, and signatures, and check that rebuilding removes stale files. They do not launch VS Code or grant Automation access.

Try a selected file, a selected folder, multiple selected items, and a folder with nothing selected. Test filenames with spaces or apostrophes too.

A selection takes priority over the current location. Clear the selection when you want to open the folder you are browsing. Recents and search results do not always represent one folder on disk; select the actual items to open in those views.

If Finder still shows an old icon after replacing the app, remove the toolbar button and add it again from the installed copy.

## License and trademarks

The [MIT license](LICENSE) covers this project's code and original icon. The icon source is `scripts/generate-icon.swift`; regenerating its PNG requires Swift and AppKit on macOS. Generated apps in `dist/` are ignored by Git.

Visual Studio Code is a Microsoft product. This project is not affiliated with Microsoft or Apple and does not include Microsoft's icons. See [Microsoft's brand guidelines](https://code.visualstudio.com/brand) before using their branding in your own distribution.
