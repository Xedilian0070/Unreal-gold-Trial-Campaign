#!/usr/bin/env python3
"""Compile the custom UnrealScript package(s) using the player's own UCC."""
import argparse, subprocess, sys, uuid
from pathlib import Path
from common import resolve, build_ini, MAGIC, atomic_write

def compile_mod(game, compiler, profile, rebuild_trail=False, rebuild_malcom=False):
    game=game.resolve()
    system=resolve(game,"System/Engine.u").parent
    compiler=Path(compiler).expanduser().resolve()
    if not compiler.is_file():
        raise FileNotFoundError(compiler)
    packages=["Trail","TrailMalcom"]
    if rebuild_trail:
        rebuild_malcom=True
    requested=[]
    for package,force in zip(packages,[rebuild_trail,rebuild_malcom]):
        target=resolve(game,"System/"+package+".u",False)
        if force or not target.exists():
            requested.append(target)
            resolve(game,f"{package}/Classes/{'TrailScout' if package=='Trail' else 'MalcomScout'}.uc")
    if not requested:
        print("Trail and TrailMalcom packages already exist.")
        return
    ini=resolve(game,"System/"+profile).read_bytes().decode("latin-1")
    temp=system/f"TrailBuild-{uuid.uuid4().hex[:8]}.ini"
    atomic_write(temp,build_ini(ini,packages).encode("latin-1"))
    backups={}
    try:
        for p in requested:
            if p.exists():
                backup=p.with_name(p.name+".backup-"+uuid.uuid4().hex[:8])
                p.rename(backup);backups[p]=backup
        result=subprocess.run([str(compiler),"make",f"-ini={temp.name}","-log=TrailBuild.log"],cwd=system)
        if result.returncode!=0:
            raise RuntimeError(f"Compiler exited with {result.returncode}")
        for p in requested:
            if not p.exists() or p.stat().st_size<1024 or p.read_bytes()[:4]!=MAGIC:
                raise RuntimeError(f"Compiler did not create valid {p.name}; see System/TrailBuild.log")
        print("Built:",", ".join(p.name for p in requested))
    except Exception:
        for p in requested:
            p.unlink(missing_ok=True)
            if p in backups:
                backups[p].rename(p)
        raise
    finally:
        temp.unlink(missing_ok=True)

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--game",required=True,type=Path)
    ap.add_argument("--compiler",required=True,type=Path)
    ap.add_argument("--profile",default="TrailScout.ini")
    ap.add_argument("--rebuild-malcom",action="store_true")
    ap.add_argument("--rebuild-trail",action="store_true",help="May break compatibility with legacy Trail saves.")
    args=ap.parse_args()
    compile_mod(args.game,args.compiler,args.profile,args.rebuild_trail,args.rebuild_malcom)
if __name__=="__main__":
    try:main()
    except (OSError,ValueError,RuntimeError) as e:sys.exit(f"Build stopped: {e}")
