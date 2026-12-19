# Unreal Gold – Trail Campaign & Malcom

A fan-made single-player mod for an existing Unreal Gold installation running OldUnreal's 227i engine. This is the source-first consolidation of the previous 1080p campaign updates, not a standalone copy of the game. It does not include the engine, maps, sounds, textures, music, saves, or third-party installers. You must supply an existing working installation.

## Features and status

| Feature | Status |
|---|---|
| 1920×1080 profile | Uses your existing platform renderer, creates separate mod profiles; no guaranteed FPS or stretch of original artwork. |
| Maximum ammo 500 | Version-locked package patch, verified against the previous release. |
| NyLeve's Falls Warlord sequence | Local map patch; recreates the earlier restored encounter. |
| Classic Eightball, Automag, Dispersion Pistol and Stinger sounds | Copies sound bytes from your own stock `Sounds/OldWeaponsSounds.uax`; verified against the earlier sound update. |
| More Trench ammo and shield belt | Local map patch. |
| Terraniux mercenary / Return to Na Pali crash-site changes | Local map patches. |
| Trail Scout v1 / solo extra supplies | Earlier compiled mod package provided; source recovered from that package. |
| Malcom v2 | Original AI source, first-launch compilation required. Gameplay and compilation not yet validated. |
| Linux | Native existing 227i engine workflow and cross-platform tooling; engine/runtime testing remains a community goal. |

## Install (Windows or Linux)

Requires Python 3.10+ for the new cross-platform installer; the Windows launchers themselves use the existing game and its included compiler. Close the game first, back up your saves and use separate test slots.

1. Extract or clone this repository separately from the game.
2. Make sure your licensed Unreal Gold copy is already updated to 227i and launches normally.
3. From this repository, check compatibility:

```shell
python tools/install.py --game "/path/to/Unreal Gold 227i" --dry-run
```

4. Install:

```shell
python tools/install.py --game "/path/to/Unreal Gold 227i"
```

This validates all input and output hashes before applying map, sound and ammo changes. It backs up changed files to a `Trail-backup-*` directory inside the game folder. It preserves existing `User.ini`, existing mod profiles and saves. If the engine build has different package hashes, use `--patches none` for the companion-only option. It must still be compatible with the 227i scripting ABI. Other choices are `--patches ammo`, `--patches maps`, and `--patches sounds` (includes ammo first). `--keep-resolution` keeps the working profile's display resolution; `--profile NAME.ini` selects another existing profile inside System.

### Windows launch

Double-click **Play Trail Campaign.bat** for the tested v1 scout or solo mode. Double-click **Play Malcom Campaign.bat** for v2; it attempts to compile the new package locally using the game installation's UCC.exe before starting. The original launcher remains unchanged.

If compilation fails, keep the compiler log in System. Then use v1 while developers fix the reported errors.

### Linux launch

Use a working native 227i installation and its compatible executable/compiler. The repository provides a local run/build wrapper and does **not** include the engine. See [Linux guide](docs/LINUX.md). If native game packages differ, install the companion-only mode rather than force patches.

## Development

- `src/Trail/Classes/`: recovered v1 script source and reconstructed serialized defaults (the previous compiled package is the reference).
- `src/TrailMalcom/Classes/`: original Malcom AI, campaign rules and console; depends on Trail v1.
- `dist/Trail.u`: compiled custom Trail mod from the earlier successful test, not a game asset package.
- `patches/`: exact-hash local copy/edit recipes; no full original maps or audio files.
- `tools/`: standard-library installer, build, launch and restore utilities.
- `tests/`: cross-platform source and patch helper tests, run with `python -m unittest discover -s tests -v`.

The installation copies source into the local game root's package/Class directories. Rebuilding Trail can change package identity and existing save compatibility. Keep the supplied compiled v1 package for regression testing.

Report map, difficulty, OS, exact engine build, steps, logs, save/new-level status and observed behaviour (do not attach copyrighted game data). See [contribution guidance](CONTRIBUTING.md) and [test plan](docs/TESTING.md).

## Rights and project scope

This is an unofficial mod, not a replacement or recreation of Unreal Gold or Unreal Tournament. The original games and their content belong to their respective owners. No UT bot code is included. The Malcom AI is newly written behaviour inspired by arena-shooter bots. The repository owner has not yet selected a license for original project code; do not infer a redistribution license for third-party content. See [NOTICE](NOTICE.md).

## Roll back the installer

Use the backup directory printed at installation. For unchanged files, run `python tools/restore.py --game "/path/to/Unreal Gold 227i" --backup "/path/to/Unreal Gold 227i/Trail-backup-..."`. A dry run is available, and changed files are rejected rather than overwritten. If the game has changed an installed profile, restore individual files manually from the backup after preserving your newer settings.
