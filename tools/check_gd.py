#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Упрощённая статическая проверка GDScript без движка Godot.

Ловит: несбалансированные скобки и кавычки, смесь пробелов и табов в отступах, отступ не кратен
табу, строки func/if/for/while/match/else без двоеточия, дубли func в одном файле, вызовы
_game.<имя>, которых нет ни в одном исходнике проекта. Это не замена запуску в Godot.

Запуск:  python3 tools/check_gd.py --root <папка game> [файлы.gd ...]
"""
import argparse
import re
import sys
from pathlib import Path

PAIRS = {")": "(", "]": "[", "}": "{"}
BLOCK_RE = re.compile(r"^(func|if|elif|else|for|while|match|class|static func)\b")
ENGINE = {"add_child", "get_tree", "is_inside_tree", "get", "set", "get_viewport", "get_viewport_rect", "create_tween",
          "queue_free", "has_method", "call_deferred", "emit_signal", "connect", "name", "position", "size", "visible",
          "modulate", "z_index", "get_children", "get_node", "add_theme_color_override", "set_meta", "get_meta",
          "get_window", "get_global_mouse_position", "move_child", "remove_child", "get_node_or_null", "get_parent",
          "add_to_group", "is_in_group", "get_nodes_in_group", "has_node", "reparent", "set_deferred", "tree_exited"}


def strip_code(line: str, in_ml: list) -> str:
    """Убирает строки в кавычках и комментарий, чтобы считать только скобки кода."""
    out = []
    i, n = 0, len(line)
    q = None
    while i < n:
        c = line[i]
        if q:
            if c == "\\":
                i += 2
                continue
            if c == q:
                q = None
            i += 1
            continue
        if c in ("'", '"'):
            q = c
            i += 1
            continue
        if c == "#":
            break
        out.append(c)
        i += 1
    if q:
        in_ml.append(1)
    return "".join(out)


def check_file(path: Path, known: set) -> list:
    problems = []
    text = path.read_text(encoding="utf-8")
    lines = text.split("\n")
    stack = []
    funcs = {}
    dict_keys = {}  # строка открытия словаря -> {ключ: строка}
    has_tabs = any(l.startswith("\t") for l in lines)
    for no, raw in enumerate(lines, 1):
        if raw.strip() == "" or raw.lstrip().startswith("#"):
            continue
        lead = raw[: len(raw) - len(raw.lstrip())]
        if " " in lead and "\t" in lead:
            problems.append("%s:%d: смесь пробелов и табов в отступе" % (path.name, no))
        elif lead and " " in lead and not stack and has_tabs:
            problems.append("%s:%d: отступ пробелами в файле с табами" % (path.name, no))
        ml: list = []
        code = strip_code(raw, ml)
        depth_before = len(stack)
        if stack and stack[-1][0] == "{":
            km = re.match(r'\s*("(?:[^"\\]|\\.)*"|\w+)\s*:', raw)
            if km and (len(stack) == 1 or stack[-2][0] in "({["):
                seen = dict_keys.setdefault(stack[-1][1], {})
                if km.group(1) in seen:
                    problems.append("%s:%d: ключ %s уже есть в этом словаре (строка %d) — Godot не откроет файл" % (path.name, no, km.group(1), seen[km.group(1)]))
                else:
                    seen[km.group(1)] = no
        if ml:
            problems.append("%s:%d: незакрытая кавычка" % (path.name, no))
        for ch in code:
            if ch in "([{":
                stack.append((ch, no))
            elif ch in PAIRS:
                if not stack or stack[-1][0] != PAIRS[ch]:
                    problems.append("%s:%d: лишняя закрывающая «%s»" % (path.name, no, ch))
                else:
                    stack.pop()
        if not stack and depth_before == 0:
            body = code.strip()
            if BLOCK_RE.match(body) and not body.endswith(":") and "lambda" not in body:
                if not re.search(r":\s*\S", body):
                    problems.append("%s:%d: блок без двоеточия: %s" % (path.name, no, body[:60]))
            m = re.match(r"\s*(?:static )?func (\w+)", raw)
            if m:
                if m.group(1) in funcs:
                    problems.append("%s:%d: повтор функции %s (первая на строке %d)" % (path.name, no, m.group(1), funcs[m.group(1)]))
                funcs[m.group(1)] = no
    for ch, no in stack:
        problems.append("%s:%d: не закрыта «%s»" % (path.name, no, ch))
    for m in re.finditer(r"_game\.(\w+)", text):
        name = m.group(1)
        if name not in known and name not in ENGINE:
            line = text.count("\n", 0, m.start()) + 1
            problems.append("%s:%d: _game.%s — такого имени нет в проекте" % (path.name, line, name))
    return problems


def collect_known(root: Path) -> set:
    known = set()
    for p in root.rglob("*.gd"):
        t = p.read_text(encoding="utf-8", errors="ignore")
        known |= set(re.findall(r"^\s*(?:static )?func (\w+)", t, re.M))
        known |= set(re.findall(r"^\s*(?:@\w+(?:\([^)]*\))? )*var (\w+)", t, re.M))
        known |= set(re.findall(r"^\s*const (\w+)", t, re.M))
        known |= set(re.findall(r"^\s*signal (\w+)", t, re.M))
    return known


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--root", required=True)
    ap.add_argument("files", nargs="*")
    ap.add_argument("--extra", action="append", default=[], help="доп. папка с исходниками для списка имён")
    a = ap.parse_args()
    root = Path(a.root).resolve()
    known = collect_known(root)
    for e in a.extra:
        known |= collect_known(Path(e).resolve())
    files = [root / f for f in a.files] if a.files else sorted(root.rglob("*.gd"))
    bad = 0
    for f in files:
        probs = check_file(f, known)
        for p in probs:
            print(p)
        bad += len(probs)
    print("Проверено файлов: %d, замечаний: %d" % (len(files), bad))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
