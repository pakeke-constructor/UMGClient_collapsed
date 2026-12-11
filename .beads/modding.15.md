# Build/packaging check
status: closed
priority: 2
deps: modding.1
created: 2026-12-11 16:36

Make sure the release build still works after the deletions and additions.
- build/build.py, common.py, darklua config: check for references to deleted files (ugc_handler, assets/mod_identifiers, old menu).
- The shipped build must include luasteam.dll + steam_api64.dll (already in build/dlls) and must NOT include the uploader tool, unless we decide to ship it.
- Build, run the built exe, Play with no user mods. Must be identical to before.
