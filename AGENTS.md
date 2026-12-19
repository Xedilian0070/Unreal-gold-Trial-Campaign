# AI coding agent instructions

- This is a mod of an existing player-owned Unreal Gold 227i installation. Do not recreate or distribute the original game or art. Do not commit third-party game assets or binaries.
- Read the README and testing/porting guides before making changes.
- Main game AI: src/TrailMalcom/Classes/MalcomScout.uc. Preserve the exact companion name **Malcom**, first encounter dialogue, six-second respawn retry, stock pickups, scripted retreat protections and separate solo mode.
- The v1 compiled package in dist is the earlier custom mod reference. Recovered source defaults have not been recompiled; do not silently replace the reference.
- All game package edits must check exact before and after SHA-256 hashes. Never apply guessed offsets; provide an explicit version-safe recipe instead.
- Use Python standard library only and support Windows/Linux paths. Never modify user controls, saves or their base renderer INI. Back up replacements and verify all patches before installation.
- Run `python -m unittest discover -s tests -v`. CI checks Python and metadata, not the game runtime.
- State actual compilation/runtime test scope in commit messages and PR descriptions. Prioritize Linux native compile/player testing and reporting exact UCC logs.
