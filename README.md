# Android Tools for OpenIDEA

Build, install, and run Android apps in OpenIDEA. You can also manage emulators, inspect the layout of debuggable apps, and run ADB commands.

[Download v1.1.0 package](https://github.com/SalarTaheri/openidea-android-tools/raw/plugins/packages/fage.android-tools-1.1.0.oiplugin) · [Release notes](https://github.com/SalarTaheri/openidea-android-tools/releases)

## Installation and first run

1. We recommend [OpenIDEA 0.1.51](https://github.com/l0ng-ai/openidea/releases/tag/v0.1.51). Open **Settings → Plugins → Install Plugin from Package File…** and select the downloaded `.oiplugin`. During installation or upgrade, confirm the permission prompts.
2. Open an Android project that contains a Gradle Wrapper and app modules. Prepare the JDK, Android SDK, Platform Tools (`adb`), and Android CLI (`android`) required by the project. You can open **Settings → Configure Android Environment** from the right-side tool window to check the detection result.
3. In the right-side **Android Tools → Device configuration**, select a device, app module, and build variant, then click **Apply**. A physical device needs USB debugging enabled and authorized; you can also select an already running emulator.
4. Select **Android :app** (or the run configuration for the corresponding module) in the toolbar and click **Run**. The plugin builds, installs, and launches the app. Logs appear in the **Run** console.

To switch devices quickly from the toolbar, right-click the toolbar, open **Customize Main Toolbar…**, and add **Select Android device**. Variants are saved per module; builds use the project's Gradle Wrapper and the configured Gradle JVM.

## 1.1.0 features

### Emulator management

View, start, stop, and create Android virtual devices. When creating one, choose a device type, Android API, system image, and orientation; a compatible image can also be downloaded first. A started emulator can be set as the deployment target directly. When deleting a stopped emulator, you can also delete its system image if it is not used by other emulators.

### Layout inspection

With an online device selected, open the target screen of a debuggable app on Android 6.0 (API 23) or later, then click **Layout inspection → Capture**. View the screenshot, layout tree, and View properties in the same view. Click the screenshot to locate a node; the layout tree can be filtered by class name and switched to a compact display.

Snapshots are saved in the project's `.gradle/openidea-android-layouts`. They can be reopened from history, deleted, or exported as `.oialayout`. A snapshot contains the device screenshot and View data, so check for sensitive information before sharing. If capture fails, check the plugin's optional local socket permission and disconnect any debugger attached to the target app.

### ADB commands

Run commands on the current device. Enter a subcommand such as `shell wm size` in **ADB commands** and press Enter or click **Run**. The result can be copied. Each project keeps the 50 most recent distinct commands, which can be rerun or deleted.

## Plugin updates

Updates are served from this repository's `plugins` branch. In **Settings → Plugins**, open the gear menu → **Plugin Repository**, paste this URL, and save:

```
https://raw.githubusercontent.com/SalarTaheri/openidea-android-tools/plugins/index.json
```

The index mirrors the official marketplace, so other plugins stay listed; the `fage.android-tools` entry is replaced with the signed package from this repository. OpenIDEA may keep a cached copy for a few minutes after the index changes; press refresh in the marketplace to read it again.

## Permissions

| Permission | Purpose |
| --- | --- |
| `project.read` | Detect Gradle projects and read JVM settings, caches, and saved layout snapshots. |
| `project.write` | Save device, module, variant, and history state; write or export snapshots; refresh IDE run configurations. |
| `process:adb` | List devices and run user-entered ADB commands; during layout inspection, capture screenshots and create a temporary local debug forward. |
| `process:sh` | Run the project's Gradle Wrapper and local Android tools for building, running, emulator management, and cleaning up plugin history files. |
| `clipboard` | Write ADB results or the Android CLI install command to the clipboard when the user clicks copy. |
| `ipc:$TMPDIR/openidea-android-layout-*` (optional) | Required only for layout inspection, to connect to the temporary local socket created by ADB. |

The plugin runs the project's own Gradle scripts; only open and run projects you trust.

## Troubleshooting

- **No device found or device unauthorized**: run `adb devices -l`, authorize USB debugging on the physical device, or wait for the emulator to finish booting, then click **Apply**.
- **ADB or Android CLI not found**: check the `PATH` of the IDE process and the Android SDK path, then recheck in **Configure Android Environment**.
- **No modules or variants found**: make sure you opened the project root containing `gradlew`, check the JDK, and run `./gradlew projects` first.
- **Build succeeds but the app is not installed**: check the **Run** console and the device connection. Older Gradle versions require the build to produce a deployable APK.

For other issues, open a [GitHub Issue](https://github.com/SalarTaheri/openidea-android-tools/issues) and include the plugin, IDE, and Gradle/AGP versions plus a redacted error log.

## Building from source

Use Rust stable, `wasm32-wasip2`, and the [OpenIDEA plugin CLI](https://github.com/l0ng-ai/openidea/releases/tag/v0.1.59).

```sh
rustup target add wasm32-wasip2
cargo test --locked
openidea-plugin build
openidea-plugin pack --out dist/fage.android-tools-1.1.0.oiplugin
openidea-plugin check dist/fage.android-tools-1.1.0.oiplugin
```

[GitHub Actions](https://github.com/SalarTaheri/openidea-android-tools/actions/workflows/build.yml) builds are available from the repository's Releases page.

### Publishing an update

`scripts/publish.sh` bumps nothing by itself: change `version` in `plugin.toml`, then run it. It builds, signs the package with the publisher key, refreshes `index.json` and pushes both to the `plugins` branch, which is the marketplace OpenIDEA reads.

The key lives outside the repository, at `~/.config/openidea-android-tools/publisher.key` (or `$OPENIDEA_PUBLISHER_KEY`). Keep it secret and back it up: without it, a new version is signed by a different key and OpenIDEA asks every user to confirm the change of signer.

## License

[Apache License 2.0](LICENSE)
