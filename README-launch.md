# Still Home R51 / Windows x64
Double-click **Start-R51.cmd** from the complete checked-out release. Keep game-r51/, tools/, and RELEASE-MANIFEST.json together.
First launch downloads the official Godot 4.5.1 Windows x64 editor/runtime (~73 MiB), verifies its archive and both executables, and imports local game assets. This may take several minutes. No administrator access or subscription is needed. Requires writable checkout, available disk for original assets/import cache, and Internet for the initial engine download. Game runs with real Forward+ graphics; this source checkout is not an independent exported binary.

If the official 4.5.1 x64 ZIP is already extracted, optionally run `Start-R51.cmd -EnginePath "D:\your\godot"`. Both verified original executables are copied into this checkout only; installation/network is not needed. The game launcher never searches other computers or changes existing Godot installations.

Game saves live in portable-r51/userdata/r51_first_night.cfg; logs and process-local appdata/cache/temp live under portable-r51/. Native import cache is game-r51/.godot/. Preserve portable-r51/userdata when moving the directory. Never upload this directory to Git. A release update must carry the matching RELEASE-MANIFEST.json. Its hash invalidates the import marker automatically; -Import rechecks the exact source closure and refreshes imports without changing player saves. If you intentionally change source files for development, update the corresponding manifest hashes before the exact release check.

`Start-R51.cmd -HeadlessSmoke` uses a fresh separate smoke profile within portable-r51/ and exits after 360 frames. It does not access the normal profile, launch GUI, or prove complete playthrough/rendering quality.

If PowerShell rejects a downloaded script under the machine's RemoteSigned policy, inspect the script and use the file Properties/Unblock option if you trust it; do not change machine policy. The launcher reports file/checksum/import failures and preserves logs. If an interrupted extraction has left an incomplete engine pair, replace only the verified project-local runtime from the official release before starting again.

Godot Engine is MIT licensed: https://godotengine.org/license/ . Official version asset and checksum: https://github.com/godotengine/godot-builds/releases/expanded_assets/4.5.1-stable . See game-specific rights and credits in the repository.

