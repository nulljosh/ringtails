# Steam build and store page

This folder holds the Steam store text and the build scripts for Steam. Nothing here has been uploaded or tested with Steam.

- `store.md`: the store page text (name, descriptions, tags). Price, release date, capsule art and system requirements are still to be set.
- `app_build.vdf`: the Steam app build script. Replace the `REPLACE_WITH_...` values with the app ID and depot IDs from Steamworks.
- `depot_windows.vdf`, `depot_mac.vdf`, `depot_linux.vdf`: one depot script per platform. Each points at the exported game.

## Before the first upload

1. Sign up as a Steamworks partner and pay the fee (roadmap steps 1 and 2). Only the owner can do this.
2. Export each platform with Godot 4.7 and its export templates. The Mac preset writes a zip, so the last line unzips the `.app` into `godot/export/mac`. From the repo root:

   ```sh
   mkdir -p godot/export/windows godot/export/mac godot/export/linux
   godot --headless --path godot --export-release Windows export/windows/Ringtails.exe
   godot --headless --path godot --export-release Linux export/linux/Ringtails.x86_64
   godot --headless --path godot --export-release macOS export/Ringtails.zip
   ditto -x -k godot/export/Ringtails.zip godot/export/mac
   ```

3. Notarize the Mac build with Apple. This needs the owner's Apple developer credentials, which are not in this repo.
4. Put the app ID and depot IDs into the `.vdf` files.
5. Upload with steamcmd from the repo root: `steamcmd +login <steam_login> +run_app_build steam/app_build.vdf +quit`.

The export commands and the steamcmd command have not been run. Check them the first time.
