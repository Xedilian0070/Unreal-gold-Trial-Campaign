# Verification and game test plan

## What has been verified

- On a clean local copy of the previous 227i portable base, all ammo, map and classic sound recipes passed their input/output hash checks.
- NyLeve.unr, Trench.unr, Terraniux.unr, Crashsite1.unr and the final UnrealShare.u were byte-for-byte equal to the earlier delivered updates.
- The classic sound recipe references only player-owned OldWeaponsSounds.uax and the existing UnrealShare.u plus small metadata bytes.
- The installation was idempotent: a second dry run reported zero files to write.
- All changes are version-locked. An unknown file hash stops installation before game files are written.
- The earlier Windows v1 Scout/extra-supply behaviour was reported working by the player.
- Source-level checks are included for the new tooling. Actual new Malcom UnrealScript compilation and Windows/Linux gameplay are not verified here.

## Playtest matrix

1. Start fresh on Medium: confirm no scout in the opening prison before collecting a weapon, then introduction and deployment.
2. Move through turns, doors, low barriers, ramps, water and lifts. Check that Malcom runs, follows safe jumps, avoids dangerous landings and doesn't obstruct the player. Test scripted transitions separately.
3. Fight on Medium and Hard: verify that Malcom prioritises enemies attacking the player or him, avoids shooting through the player, keeps up while firing, and changes weapon profile as the player acquires weapons.
4. Kill Malcom via an enemy; verify six-second retry at level entrance and navigation toward player. Check regroup fallback and repeat.
5. Test v1 solo supply mode, drops, 500 ammo capacity, Warlord sequence, Trench pickups and mercenary/crash-site encounters. Return to earlier save before entering a patched map.
6. Save and reload on each version in separate slots; travel between levels. Repeat campaign with Malcom and separately with v1.
7. Verify 1080p on a 16:9 display and inspect FPS/frame pacing on real hardware; minimum 60 FPS is hardware dependent, not guaranteed.
8. Test Linux native build versus Windows, including render/audio configuration and clean installation.

## Known limitations

Malcom v2 uses controlled single-target hits with stock weapon models and sounds rather than full native projectile / splash behaviour. Tight collision, one-way geometry, lifts and scripted events can still strand the companion; regrouping is an emergency fallback. Existing v1 saves keep their previous rules until a new level. New profile uses the current stock engine configuration, rather than forcing Windows Direct3D on Linux.
