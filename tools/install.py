#!/usr/bin/env python3
"""Install mod code and apply version-locked local game patch recipes."""
import argparse, datetime, json, shutil, sys, uuid
from pathlib import Path
from common import ROOT, resolve, sha, recipe, apply_recipe, atomic_write, new_profile, MOD_PROFILES

def plan_install(game, profile, patch_groups, widescreen=True):
    changes = {}
    def current(p):
        return changes[p] if p in changes else p.read_bytes()
    def queue(p, data):
        if p.exists() and p.read_bytes() == data:
            changes.pop(p, None)
        else:
            changes[p] = data
    # Require the user's own working game files; do not download anything.
    resolve(game, "System/Engine.u")
    resolve(game, "System/UnrealShare.u")
    resolve(game, "Maps/Vortex2.unr")
    # Compute every result in memory and verify before touching files.
    for group in patch_groups:
        for row in recipe(group):
            p = resolve(game, row["path"])
            data = current(p)
            digest = sha(data)
            if digest == row["after"] or digest in row.get("later", []):
                print("Already patched:", row["path"], group)
                continue
            if digest != row["before"]:
                raise ValueError(f"Unsupported version: {row['path']} ({group}). No files changed. Use --patches none for the companion only.")
            queue(p, apply_recipe(game, row, data))
            print("Verified patch:", row["path"], group)
    for src in sorted((ROOT / "src").rglob("*.uc")):
        queue(resolve(game, src.relative_to(ROOT / "src"), False), src.read_bytes())
    queue(resolve(game, "System/Trail.u", False), (ROOT / "dist/Trail.u").read_bytes())
    for src in sorted((ROOT / "launchers/windows").iterdir()):
        queue(resolve(game, src.name, False), src.read_bytes())
    base = resolve(game, "System/" + profile).read_bytes().decode("latin-1")
    for mode,name in MOD_PROFILES.items():
        p = resolve(game, "System/" + name, False)
        # Keep existing player-modified profiles.
        if not p.exists():
            queue(p, new_profile(base,mode,widescreen).encode("latin-1"))
    return changes

def commit(game, changes):
    if not changes:
        print("Nothing to update.")
        return
    backup = game / ("Trail-backup-" + datetime.datetime.now().strftime("%Y%m%d-%H%M%S") + "-" + uuid.uuid4().hex[:6])
    backup.mkdir()
    records = []
    for p,data in changes.items():
        rel = p.relative_to(game)
        exists = p.is_file()
        if exists:
            dst = backup / rel
            dst.parent.mkdir(parents=True,exist_ok=True)
            shutil.copy2(p,dst)
        records.append({"path":str(rel), "existed":exists, "after_sha256":sha(data)})
    (backup / "manifest.json").write_text(json.dumps(records,indent=2)+"\n")
    done=[]
    try:
        for p,data in changes.items():
            atomic_write(p,data)
            done.append(p)
    except Exception:
        for p in reversed(done):
            original = backup / p.relative_to(game)
            if original.exists():
                shutil.copy2(original,p)
            else:
                p.unlink(missing_ok=True)
        raise
    print(f"Installed {len(changes)} files. Backup: {backup}")

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--game",required=True,type=Path)
    ap.add_argument("--profile",default="Unreal.ini",help="Existing working INI filename under System")
    ap.add_argument("--patches",choices=["all","none","ammo","maps","sounds"],default="all")
    ap.add_argument("--keep-resolution",action="store_true")
    ap.add_argument("--dry-run",action="store_true")
    a=ap.parse_args()
    groups={"all":["ammo500","maps","classic-sounds"],"none":[],"ammo":["ammo500"],"maps":["maps"],"sounds":["ammo500","classic-sounds"]}[a.patches]
    game=a.game.resolve()
    if Path(a.profile).name!=a.profile:
        ap.error("--profile must be a filename, not a path.")
    changes=plan_install(game,a.profile,groups,not a.keep_resolution)
    if a.dry_run:
        print(f"Dry run: {len(changes)} files would be written.")
        return
    commit(game,changes)
if __name__=="__main__":
    try:
        main()
    except (OSError,ValueError) as e:
        sys.exit(f"Install stopped: {e}")
