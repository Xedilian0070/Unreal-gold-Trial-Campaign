#!/usr/bin/env python3
"""Restore files from an installer-created backup, only if unchanged since install."""
import argparse, json, sys
from pathlib import Path
from common import resolve, sha, atomic_write

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--game",required=True,type=Path)
    ap.add_argument("--backup",required=True,type=Path)
    ap.add_argument("--dry-run",action="store_true")
    a=ap.parse_args()
    game=a.game.resolve();backup=a.backup.resolve()
    if backup.parent!=game or not backup.name.startswith("Trail-backup-"):
        raise ValueError("Choose a Trail-backup-* folder inside your game directory.")
    records=json.loads((backup/"manifest.json").read_text())
    # Preflight all paths; don't overwrite changes made since installation.
    plan=[]
    for r in records:
        target=resolve(game,r["path"])
        if sha(target.read_bytes()) != r["after_sha256"]:
            raise ValueError(f"Changed after installation: {r['path']}; restore manually or back up separately.")
        data=resolve(backup,r["path"]).read_bytes() if r["existed"] else None
        plan.append((target,data))
    if not a.dry_run:
        for p,data in reversed(plan):
            if data is None:p.unlink()
            else:atomic_write(p,data)
    print(f"{'Would restore' if a.dry_run else 'Restored'} {len(plan)} installed files. Original backups retained.")
if __name__=="__main__":
    try:main()
    except (OSError,ValueError) as e:sys.exit(f"Restore stopped: {e}")
