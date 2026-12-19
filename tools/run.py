#!/usr/bin/env python3
"""Launch the installed mod with the player's platform-specific 227i executable."""
import argparse, subprocess, sys
from pathlib import Path
from common import resolve, MOD_PROFILES
from build import compile_mod

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--game",required=True,type=Path)
    ap.add_argument("--engine",required=True,type=Path,help="Path to the existing native executable or local wrapper")
    ap.add_argument("--compiler",type=Path,help="Existing local UCC executable; required for first Malcom launch")
    ap.add_argument("--mode",choices=MOD_PROFILES,default="malcom")
    a=ap.parse_args()
    game=a.game.resolve()
    system=resolve(game,"System/Engine.u").parent
    engine=a.engine.expanduser().resolve()
    if not engine.is_file():raise FileNotFoundError(engine)
    resolve(game,"System/Trail.u")
    if a.mode=="malcom" and not resolve(game,"System/TrailMalcom.u",False).exists():
        if a.compiler is None:raise ValueError("First Malcom launch requires --compiler (your existing 227i UCC).")
        compile_mod(game,a.compiler,"TrailScout.ini")
    profile=resolve(game,"System/"+MOD_PROFILES[a.mode])
    user=resolve(game,"System/User.ini")
    return subprocess.call([str(engine),f"INI={profile.name}",f"USERINI={user.name}"],cwd=system)
if __name__=="__main__":
    try:sys.exit(main())
    except (OSError,ValueError,RuntimeError) as e:sys.exit(f"Launch stopped: {e}")
