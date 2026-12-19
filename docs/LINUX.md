# Linux development and release plan

## Requirements

- A legally obtained Unreal Gold installation with working **native 227i** client and script compiler, provided by the player or developer; not bundled here.
- Its required architecture-compatible libraries and rendering/audio drivers. Confirm the vanilla game launches before installing the mod.
- Python 3.10 or newer for these wrappers.

The installation is local and does not automatically fetch or install a game engine. Preserve the existing native renderer, audio, networking, core paths and configuration. Replace placeholders below with actual executable paths; native executable filenames can differ by distribution.

## Development launch

```bash
GAME="/path/to/Unreal Gold 227i"
ENGINE="$GAME/System/YOUR_NATIVE_ENGINE"
UCC="$GAME/System/YOUR_NATIVE_UCC"

python3 tools/install.py --game "$GAME" --profile Unreal.ini --dry-run
python3 tools/install.py --game "$GAME" --profile Unreal.ini
python3 tools/run.py --game "$GAME" --engine "$ENGINE" --mode scout
python3 tools/run.py --game "$GAME" --engine "$ENGINE" --compiler "$UCC" --mode malcom
```

If your Linux installation has a different working INI name under System, pass that filename to `--profile`. If any binary patch is rejected, rely on `--patches none` for the script mod; the installer will not guess at offsets. If using the Windows binaries under Wine instead of a native engine, use the Windows launchers in the Wine environment and treat it as a separate compatibility test.

First-launch Malcom build runs the local compiler's make command. To explicitly rebuild during development:

```bash
python3 tools/build.py --game "$GAME" --compiler "$UCC" --rebuild-malcom
```

The existing v1 package is the reference. Rebuilding it also rebuilds Malcom and can change package identity; back up test saves first. Preserve compiler logs.

## Release checklist

- [ ] Confirm native 227i client and compatible compiler on at least one supported Linux distribution.
- [ ] Compile TrailMalcom.u and verify class loading in a fresh campaign.
- [ ] Test starting prison, NyLeve, Dig, lift-heavy levels and Return to Na Pali.
- [ ] Compare Linux map/weapon package hashes to the release patch recipes; document mismatches rather than bypass checks.
- [ ] Test config preservation, new game, save/load, level transfer and rollback.
- [ ] Record native engine version, distribution, architecture, renderer and audio configuration.
- [ ] Publish the mod-only source and tested compiled custom packages. Do not upload third-party engines or game assets.
- [ ] Mark supported distributions, limitations and validated builds in release notes.

This is Linux-oriented source/tooling, not a completed or validated Linux game binary release.
