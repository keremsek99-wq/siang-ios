#!/usr/bin/env python3
"""Siang localization tool.

  python3 scripts/l10n.py keys     # list every English key (UI + content) to l10n/keys.txt
  python3 scripts/l10n.py build    # l10n/strings.psv -> SiangKit/Sources/SiangKit/Resources/l10n/*.json
  python3 scripts/l10n.py check    # every key translated in every language, placeholders match

strings.psv: one row per key, columns separated by " | " in this order:
  en | de | fr | es | ru | ja | ko | zh-Hans
A key may carry a plural suffix: "%ld days#one". English plural rows only need the en column filled
in the key and the English form in a second column called "en=" (see build()).
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
LANGS = ["de", "fr", "es", "ru", "ja", "ko", "zh-Hans"]
SRC = ROOT / "l10n" / "strings.psv"
OUT = ROOT / "SiangKit" / "Sources" / "SiangKit" / "Resources" / "l10n"
LIT = r'"((?:[^"\\\n]|\\.)*)"'


CJK = r"[\u3040-\u30ff\u3400-\u9fff\uff00-\uffef]"


def cjk_punct(lang, text):
    """Full-width punctuation for Chinese and Japanese; digit groups ("20,000") and URLs stay ASCII."""
    if lang not in ("zh-Hans", "ja"):
        return text
    t = re.sub(r"(?<!\d),\s?|,(?!\d)\s?", "，" if lang == "zh-Hans" else "、", text)
    t = re.sub(r":(?!//)\s?", "：", t) if re.search(CJK, t) else t
    t = re.sub(rf"(?<={CJK})!|!(?={CJK})", "！", t)
    t = re.sub(rf"(?<={CJK})\?|\?(?={CJK})", "？", t)
    t = re.sub(r"\?$", "？", t) if re.search(CJK, t) else t
    t = re.sub(r"!$", "！", t) if re.search(CJK, t) else t
    if lang == "zh-Hans":
        t = re.sub(rf"\((?={CJK}|%)", "（", t)
        t = re.sub(rf"(?<={CJK})\)|(?<=%@)\)", "）", t)
        t = t.replace(";", "；")
    return t


def unescape(s):
    return s.replace('\\"', '"').replace("\\\\", "\\")


def literals(expr):
    return [unescape(m) for m in re.findall(LIT, expr) if "\\(" not in m]


def call_args(src, start):
    """Text of the balanced parenthesised argument list starting at src[start] == '('."""
    depth, i, in_str = 0, start, False
    while i < len(src):
        c = src[i]
        if in_str:
            if c == "\\":
                i += 2
                continue
            if c == '"':
                in_str = False
        elif c == '"':
            in_str = True
        elif c == "(":
            depth += 1
        elif c == ")":
            depth -= 1
            if depth == 0:
                return src[start + 1:i]
        i += 1
    return ""


def first_arg(args):
    """The first top-level argument of an argument list."""
    depth, in_str, i = 0, False, 0
    while i < len(args):
        c = args[i]
        if in_str:
            if c == "\\":
                i += 2
                continue
            if c == '"':
                in_str = False
        elif c == '"':
            in_str = True
        elif c in "([":
            depth += 1
        elif c in ")]":
            depth -= 1
        elif c == "," and depth == 0:
            return args[:i]
        i += 1
    return args


def ui_keys():
    keys, plurals = set(), set()
    for f in sorted((ROOT / "Siang").rglob("*.swift")):
        if "DebugShots" in f.name:
            continue
        src = f.read_text()
        for m in re.finditer(r"\b(trp?)\(", src):
            arg = first_arg(call_args(src, m.end() - 1))
            for k in literals(arg):
                (plurals if m.group(1) == "trp" else keys).add(k)
        for m in re.finditer(r"\blabel:\s*" + LIT, src):
            keys.add(unescape(m.group(1)))
    for f in sorted((ROOT / "SiangKit" / "Sources").rglob("*.swift")):
        src = f.read_text()
        for m in re.finditer(r"\btr\(", src):
            keys.update(literals(first_arg(call_args(src, m.end() - 1))))
    return keys, plurals


def content_keys():
    k = set()
    kit = ROOT / "SiangKit" / "Sources" / "SiangKit"
    words = (kit / "Words.swift").read_text()
    k.update(m[2] for m in re.findall(r'\bw\(' + LIT + r',\s*' + LIT + r',\s*' + LIT, words))
    script = (kit / "Script.swift").read_text()
    k.update(m[3] for m in re.findall(r'Consonant\(' + LIT + r',\s*' + LIT + r',\s*' + LIT + r',\s*' + LIT, script))
    course = (kit / "Course.swift").read_text()
    k.update(re.findall(r'Lesson\(\d+,\s*' + LIT, course))
    concepts = (kit / "Concepts.swift").read_text()
    k.update(m[1] for m in re.findall(r'\bstep\(' + LIT + r',\s*' + LIT, concepts))
    k.update(m[2] for m in re.findall(r'Phrase\(' + LIT + r',\s*' + LIT + r',\s*' + LIT, concepts))
    k.update(["Live", "Dead"])
    scenes = (kit / "Scenes.swift").read_text()
    k.update(re.findall(r'title:\s*' + LIT, scenes))
    k.update(re.findall(r'setting:\s*' + LIT, scenes))
    k.update(re.findall(r'hint:\s*' + LIT, scenes))
    k.update(m[2] for m in re.findall(r'SceneLine\(' + LIT + r',\s*' + LIT + r',\s*' + LIT, scenes))
    decks = (kit / "Decks.swift").read_text()
    k.update(m[1] for m in re.findall(r'\bd\(' + LIT + r',\s*' + LIT + r',\s*' + LIT, decks))
    k.update(m[2] for m in re.findall(r'\bd\(' + LIT + r',\s*' + LIT + r',\s*' + LIT, decks))
    k.update(m[2] for m in re.findall(r'\(' + LIT + r',\s*' + LIT + r',\s*' + LIT + r'\),', decks))
    progress = (kit / "Progress.swift").read_text()
    k.update(re.findall(r'case \.\w+: return ' + LIT, progress))
    numbers = (kit / "Numbers.swift").read_text()
    k.update(re.findall(r'case \.\w+: return ' + LIT, numbers))
    k.update(["Mid", "Low", "Falling", "High", "Rising",
              "live, no mark", "dead, long vowel", "dead, short vowel", "dead, no mark"])
    k = {unescape(x.strip('"')) for x in k}
    return {x for x in k if re.search(r"[A-Za-z]", x)}


def needs_translation(k):
    """Keys with words in them; "%ld / %ld", "1×" and Thai-only strings pass through as they are."""
    return re.search(r"[A-Za-z]", PH.sub("", k)) is not None


def all_keys():
    ui, plurals = ui_keys()
    keys = {k for k in ui | content_keys() if needs_translation(k)}
    return keys, plurals


def read_rows():
    rows = []
    for n, line in enumerate(SRC.read_text().splitlines(), 1):
        if not line.strip() or line.startswith("#"):
            continue
        cells = [c.strip() for c in line.split(" | ")]
        if len(cells) != 1 + len(LANGS) and len(cells) != 2 + len(LANGS):
            sys.exit(f"strings.psv:{n}: expected {1 + len(LANGS)} cells, got {len(cells)}: {line[:80]}")
        rows.append((n, cells))
    return rows


def build():
    rows = read_rows()
    tables = {l: {} for l in LANGS}
    english = {}
    seen = {}
    for n, cells in rows:
        key = cells[0]
        if key in seen:
            sys.exit(f"strings.psv:{n}: duplicate key (first on line {seen[key]}): {key}")
        seen[key] = n
        # Optional English override column for plural forms: "%ld days#one | =%ld day | ..."
        trans = cells[1:]
        if len(cells) == 2 + len(LANGS):
            english[key] = trans[0].lstrip("=")
            trans = trans[1:]
        for lang, t in zip(LANGS, trans):
            if t and t != "-":
                tables[lang][key] = cjk_punct(lang, t.replace("\\n", "\n"))
    OUT.mkdir(parents=True, exist_ok=True)
    for lang, table in tables.items():
        (OUT / f"{lang}.json").write_text(json.dumps(dict(sorted(table.items())), ensure_ascii=False, indent=1) + "\n")
    (OUT / "en.json").write_text(json.dumps(dict(sorted(english.items())), ensure_ascii=False, indent=1) + "\n")
    print(f"built {len(rows)} rows for {', '.join(LANGS)} (+ {len(english)} English plural forms)")


PH = re.compile(r"%(?:\d+\$)?(?:ld|d|@|%)")


def placeholders(s):
    return sorted(re.sub(r"\d+\$", "", p) for p in PH.findall(s))


def check():
    keys, plurals = all_keys()
    ok = True
    for lang in LANGS:
        table = json.loads((OUT / f"{lang}.json").read_text())
        missing = sorted(k for k in keys | plurals if k not in table)
        if missing:
            ok = False
            print(f"{lang}: {len(missing)} missing, e.g. {missing[:8]}")
        for key, value in table.items():
            if placeholders(key.split("#")[0]) != placeholders(value):
                ok = False
                print(f"{lang}: placeholders differ: {key!r} -> {value!r}")
        if lang == "ru":
            for p in plurals:
                for form in ("one", "few", "many"):
                    if f"{p}#{form}" not in table:
                        ok = False
                        print(f"ru: plural form missing: {p}#{form}")
    en = json.loads((OUT / "en.json").read_text())
    for p in plurals:
        if f"{p}#one" not in en:
            ok = False
            print(f"en: plural form missing: {p}#one")
    unused = set()
    for lang in LANGS[:1]:
        table = json.loads((OUT / f"{lang}.json").read_text())
        unused = {k for k in table if k.split("#")[0] not in keys | plurals}
    if unused:
        print(f"note: {len(unused)} rows not used by the code, e.g. {sorted(unused)[:6]}")
    print("l10n check:", "OK" if ok else "FAILED", f"({len(keys)} keys, {len(plurals)} plural keys)")
    return ok


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "check"
    if cmd == "keys":
        keys, plurals = all_keys()
        (ROOT / "l10n").mkdir(exist_ok=True)
        lines = sorted(keys) + [p + "#plural" for p in sorted(plurals)]
        (ROOT / "l10n" / "keys.txt").write_text("\n".join(lines) + "\n")
        print(f"{len(keys)} keys, {len(plurals)} plural keys")
    elif cmd == "build":
        build()
    elif cmd == "check":
        sys.exit(0 if check() else 1)
