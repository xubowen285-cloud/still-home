"""Copy the local host into an isolated Godot project. Never edit the source game."""
from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys

HERE = Path(__file__).resolve().parent
GAME = HERE.parents[1] / "game"
PLAY = HERE / "_chapter"
VIEW = PLAY / "audio_preview"
GEN = HERE / "generated"
ENGINE = Path.home() / ".cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe"


def checksum(p: Path) -> str:
    with p.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


def source_digest() -> str:
    h = hashlib.sha256()
    for p in sorted(GAME.rglob("*")):
        if not p.is_file() or ".godot" in p.relative_to(GAME).parts:
            continue
        h.update(p.relative_to(GAME).as_posix().encode())
        h.update(checksum(p).encode())
    return h.hexdigest()


def write(p: Path, data: str):
    p.parent.mkdir(parents=True,exist_ok=True)
    p.write_text(data, encoding="utf8")


def patched(src: str, old: str, new: str) -> str:
    if src.count(old) != 1:
        raise ValueError(f"主工程接口已变化，检查副本接线 {old!r}")
    return src.replace(old, new)


def copy(src: Path, dst: Path):
    if not dst.resolve().is_relative_to(PLAY.resolve()) or dst.is_symlink():
        raise ValueError(f"预览路径异常 {dst}")
    if dst.is_file() and src.samefile(dst):
        raise ValueError("预览文件与原件相同")
    if dst.is_file() and src.stat().st_size == dst.stat().st_size and src.stat().st_mtime_ns == dst.stat().st_mtime_ns:
        return
    dst.parent.mkdir(parents=True,exist_ok=True)
    shutil.copy2(src,dst)


def stage(refresh: bool):
    if PLAY.resolve().parent != HERE or any(p.is_symlink() for p in PLAY.rglob("*")):
        raise ValueError("预览目录须为本目录下的实体副本")
    if refresh or not (GEN / "manifest.json").exists():
        subprocess.run([sys.executable,"-B",str(HERE/"prepare.py"),"--build-only"],check=True)
    data=json.loads((GEN/"manifest.json").read_text(encoding="utf8"))
    if not {"vo_grandma","vo_father","vo_v18","wind","fire","chop"}<=data["clips"].keys():
        raise ValueError("音频清单不完整")
    VIEW.mkdir(parents=True,exist_ok=True)
    write(PLAY/".gdignore","")
    for src in GAME.rglob("*"):
        rel=src.relative_to(GAME)
        if not src.is_file() or rel.parts[:2]==(".godot","editor"): continue
        if rel.as_posix() in {"project.godot","main.gd","walk_test.gd"}: continue
        if src.is_symlink(): raise ValueError(f"源文件不是独立文件 {src}")
        copy(src,PLAY/rel)
    for name in ["home_audio.gd","chapter_one.gd","preview_sound.gd"]:
        copy(HERE/name,VIEW/name)
    copy(GEN/"manifest.json",VIEW/"generated/manifest.json")
    for paths in data["clips"].values():
        for name in paths:
            if Path(name).name != name: raise ValueError(name)
            copy(GEN/name,VIEW/"generated"/name)
    project=(GAME/"project.godot").read_text(encoding="utf-8-sig")
    project=patched(project,'config/custom_user_dir_name="StillHome/Chapter01"','config/custom_user_dir_name="StillHome/AudioPreview"')
    project=patched(project,'config/name="她还在家 · 回家"','config/name="她还在家 · 声音试演"')
    write(PLAY/"project.godot",project)
    main=(GAME/"main.gd").read_text(encoding="utf-8-sig")
    main=patched(main,"preload('res://sound.gd')","preload('res://audio_preview/preview_sound.gd')")
    main=main.replace("user://options.cfg","res://audio_preview/options.cfg")
    # Keep the host subtitle timings and add our dry lines only in the isolated copy.
    for cue,line in [("爸……你不是说奶奶走了吗？","vo_v17"),("没有。","vo_v27")]:
        mark="\thud.say('「"+cue+"」'"
        if "hero_line('"+line+"')" not in main:
            main=patched(main,mark,"\tsound.hero_line('"+line+"')\n"+mark)
    write(PLAY/"main.gd",main)
    test=(GAME/"walk_test.gd").read_text(encoding="utf-8-sig")
    test=patched(test,"output=ProjectSettings.globalize_path('user://walk') if OS.has_feature('editor')==false else ProjectSettings.globalize_path('res://../qa')","output=ProjectSettings.globalize_path('res://audio_preview/walk')")
    test=test.replace("g.sound.sounds.size()","g.sound.bank.size()")
    # The first line is now ~2.15 s. Wait for the real game flag, including
    # the remaining chopping beat, turn, line and two subtitle holds.
    if "while not g.can_call" not in test:
        test=patched(test,"\tif not g.greeted or not g.can_call",
            "\tvar extra=0.0\n\twhile not g.can_call and extra<5.0:\n"
            "\t\tawait wait(.1)\n\t\textra+=.1\n"
            "\tprint('CALL_READY extra_s=',extra,' flags=',[g.greeted,g.can_call,g.seen])\n"
            "\tif not g.greeted or not g.can_call")
    test=patched(test,"\tprint('PASS route='","\tif not g.sound.verify_route():bad('audio checks');return\n\tprint('PASS route='")
    write(PLAY/"walk_test.gd",test)
    return sum(map(len,data["clips"].values()))


def engine_args(exe: Path, run: str) -> list[str]:
    return [str(exe),"--path",str(PLAY),"--log-file",str(VIEW/(run+".engine.log"))]


def route(exe: Path, short: bool, audition: bool):
    name=("takes" if audition else "host")+"_"+("shortcut" if short else "memorial")
    args=engine_args(exe,name)+["--headless","--audio-driver","Dummy","--max-fps","60","--","--walk-test"]
    if short: args.append("--short")
    if audition: args.append("--audition-takes")
    p=subprocess.run(args, capture_output=True,text=True,encoding="utf8",errors="replace",timeout=165)
    log=p.stdout+p.stderr
    write(VIEW/(name+".log"),log)
    observed=next((json.loads(s.removeprefix("AUDIO_RESULT ")) for s in log.splitlines() if s.startswith("AUDIO_RESULT ")),{})
    result=next((s for s in log.splitlines() if s.startswith("PASS route=")),"")
    errors=[s for s in log.splitlines() if "ERROR:" in s or "FAIL " in s or "leaked at exit" in s]
    ok=bool(not p.returncode and result and observed.get("ok") and not errors)
    print(name,ok,result,errors[:3],flush=True)
    return {"run":name,"ok":ok,"returncode":p.returncode,"route":result,"audio":observed,"errors":errors[:8]}


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--godot",type=Path,default=ENGINE)
    parser.add_argument("--refresh",action="store_true",help="从当前音频清单重新量化运行文件")
    parser.add_argument("--test",action="store_true",help="独立运行两条路线和两套声线")
    parser.add_argument("--launch",action="store_true",help="打开隔离的首章试玩")
    parser.add_argument("--audition",action="store_true",help="试听首章五句候选")
    opts=parser.parse_args()
    before=source_digest() if opts.test else ""
    if opts.test or not opts.launch or opts.refresh or not (PLAY/"project.godot").exists():
        count=stage(opts.refresh)
        print(f"隔离首章 {PLAY}，音源 {count} 条。",flush=True)
    if opts.test:
        with ThreadPoolExecutor(max_workers=4) as pool:
            jobs=[pool.submit(route,opts.godot,s,a) for s in [False,True] for a in [False,True]]
            runs=[job.result() for job in jobs]
        report={"utc":datetime.now(timezone.utc).isoformat(),"engine":subprocess.check_output([opts.godot,"--version"],text=True).strip(),
                "driver":"Dummy","files":count,"game_sources_before":before,"game_sources_after":source_digest(),
                "script_sha256":{k:checksum(VIEW/k) for k in ["preview_sound.gd","chapter_one.gd","home_audio.gd"]},
                "runs":runs}
        write(HERE/"routes.json",json.dumps(report,ensure_ascii=False,indent=2)+"\n")
        if not all(v["ok"] for v in runs): raise SystemExit(1)
    if opts.launch:
        exe=opts.godot.with_name(opts.godot.name.replace("_console.exe",".exe"))
        args=engine_args(exe if exe.is_file() else opts.godot,"interactive")
        if opts.audition: args+=["--","--audition-takes"]
        subprocess.Popen(args,cwd=PLAY)


if __name__=="__main__":
    main()
