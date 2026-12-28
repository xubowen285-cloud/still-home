"""Read the two editorial tables. No writes unless --export is requested."""

import argparse
import json
from pathlib import Path
import re

HERE = Path(__file__).resolve().parent
EVENT_KEYS = ("id", "source", "priority", "mode", "signal", "gate", "action", "assets", "exit")
LINE_KEYS = ("id", "source", "actor", "text", "direction")


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def rows(filename, keys, pattern):
    output = {}
    for n, row in enumerate((HERE / filename).read_text(encoding="utf-8").splitlines(), 1):
        if not row.startswith("|"):
            continue
        fields = [s.strip() for s in row.strip("|").split("|")]
        if fields[0] in ("事件", "编号", "---"):
            continue
        where = f"{filename}:{n}"
        require(len(fields) == len(keys) and all(fields), where)
        item = dict(zip(keys, fields))
        code = item["id"]
        require(re.fullmatch(pattern, code) and code not in output, where + " 编号无效或重复")
        output[code] = item
    return output


def check(export=False, strict=False):
    lines = rows("lines.md", LINE_KEYS, r"V\d\d")
    events = rows("events.md", EVENT_KEYS, r"[AXD]\d\d|C[1-6]\d\d")
    require({f"D{i:02}" for i in range(1, 31)} == {k for k in events if k.startswith("D")},
            "导演提案编号不完整")
    require(lines["V01"]["text"] == "回来啦，饿不饿？" and
            lines["V02"]["text"] == "她看见你打电话了吗？", "首版两句有变化，须核实统筹稿")
    require(lines["V16"]["text"] == "她比我早来这个家几年。", "末句变化须复核两条路线")
    for item in lines.values():
        require((item["text"] == "—") == (item["source"] == "缺词"), item["id"])
    require(len({e["signal"] for e in events.values()}) == len(events), "信号重复")
    used = set()
    for code, e in events.items():
        require(e["source"] in ("设计", "首版", "总稿", "提案", "原型"), code)
        require(e["mode"] in ("媒体", "触点", "持续", "一次", "间隔"), code)
        e["priority"] = int(e["priority"])
        require(1 <= e["priority"] <= 5, code)
        refs = [] if e["assets"] == "—" else e["assets"].split()
        require(all(re.fullmatch("[a-z][a-z_0-9]*", a) or a in lines for a in refs), code)
        e["assets"] = [a for a in refs if a not in lines]
        e["lines"] = [a for a in refs if a in lines]
        used.update(refs)
        if e["source"] == "首版":
            require(all(lines[v]["source"] == "首版" for v in e["lines"]), code)
    require(set(lines) <= used, f"未引用对白 {set(lines) - used}")
    for other, refs in (("V13", {"C602", "D28"}), ("V16", {"C608", "D30"})):
        require({e["id"] for e in events.values() if other in e["lines"]} == refs, other)
    names = used - set(lines)
    bank_path = HERE.parent / "bank.json"
    bank = json.loads(bank_path.read_text(encoding="utf-8-sig")) if bank_path.is_file() else {}
    for code, line in lines.items():
        key = {"V01": "vo_grandma", "V02": "vo_father"}.get(code, "vo_" + code.lower())
        line["take_groups"] = sorted(a for a in bank if a == key or a.startswith(key+"_"))
    takes = {g for v in lines.values() for g in v["take_groups"]}
    missing = sorted(a for a in names if not bank.get(a))
    for key in sorted((names - set(missing)) | takes):
        for file in bank[key]:
            path = (HERE.parent / file).resolve()
            require(path.is_relative_to(HERE.parent) and path.is_file() and path.stat().st_size > 44,
                    f"{key} 路径无效 {file}")
    program = HERE.parents[1] / "game" / "horror_director" / "events.json"
    if program.is_file():
        compiled = json.loads(program.read_text(encoding="utf-8-sig"))
        current = {item["id"]: item for item in compiled}
        for i in range(101, 109):
            key = "C" + str(i)
            require(current[key]["trigger"] == events[key]["signal"], key + " 程序与声音触发不一致")
        print("首章 8 个信号与 game/horror_director/events.json 一致")
    print(f"事件及对照 {len(events)}，表演位 {len(lines)}（缺词 {sum(l['text']=='—' for l in lines.values())}），"
          f"非对白素材组 {len(names)}，当前有文件 {len(names)-len(missing)}")
    print("未在 bank 登记的设计需求", ", ".join(missing) or "无")
    print("试配组数", len(takes), "暂无试配的表演位", ", ".join(k for k,v in lines.items() if not v["take_groups"]))
    print("核对范围仅含结构、引用、已登记文件路径和指定台词。未验证词音一致性、运行行为与听感。")
    if export:
        (HERE / "cues.json").write_text(json.dumps(
            {"events": events, "lines": lines}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    if strict:
        require(not missing, "有未登记的非对白组")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--export", action="store_true", help="重建内部 cues.json")
    parser.add_argument("--strict", action="store_true", help="非对白素材组缺失时返回失败")
    options = parser.parse_args()
    check(options.export, options.strict)
