#!/usr/bin/env python3
"""Lists every Thai line Siang speaks, one row per audio file to bundle.

  python3 scripts/recording_script.py   # writes store/recording/script.csv and prints a summary

File names come from AudioKey (SiangKit/Sources/SiangKit/AudioKey.swift): "th_" + FNV-1a 64-bit
of the UTF-8 text, then "_f" or "_m" for the speaker. scripts/tts_render.py voices the rows with
Azure neural voices; scripts/split_recordings.py cuts a human recording instead. The app plays a
bundled file when there is one and falls back to the device voice otherwise. Prices (Price Ear)
stay with the device voice: they are generated.

A line with a gendered particle or pronoun gets that speaker only; every other line gets both, so
drills that rotate speakers hear two voices.
"""
import csv
import pathlib
import re
import unicodedata

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / "SiangKit" / "Sources" / "SiangKit"
OUT = ROOT / "store" / "recording" / "script.csv"
THAI = re.compile(r"[\u0E00-\u0E7F]")
LIT = re.compile(r'"((?:[^"\\\n]|\\.)*)"')
PARTICLE = {"m": ("ครับ", "khráp"), "f": ("ค่ะ", "khâ")}
MALE = re.compile(r"ครับ|^ผม(\s|$)")
FEMALE = re.compile(r"(ค่ะ|คะ|ดิฉัน)(\s|$)")


def voice_for(thai, default="f+m"):
    """A line that carries a gendered particle or pronoun is read by that speaker only."""
    if MALE.search(thai):
        return "m"
    if FEMALE.search(thai):
        return "f"
    return default


def key(text):
    h = 0xCBF29CE484222325
    for b in unicodedata.normalize("NFC", text).encode("utf-8"):
        h ^= b
        h = (h * 0x100000001B3) & 0xFFFFFFFFFFFFFFFF
    return f"th_{h:016x}"


def rows():
    seen = {}

    def add(thai, rom, meaning, speakers, source):
        thai = thai.strip()
        if not thai:
            return
        if thai in seen:
            row = seen[thai]
            row["used in"].add(source)
            if not row["rom"] and rom:
                row["rom"], row["meaning"] = rom, meaning
            return
        seen[thai] = {"thai": thai, "rom": rom, "meaning": meaning, "speakers": speakers, "used in": {source}}

    # Letters are spoken with their key word: "ก ไก่".
    script = (SRC / "Script.swift").read_text()
    for m in re.finditer(r'Consonant\("(.)", "([^"]+)", "([^"]+)", "([^"]+)"', script):
        letter, word, rom, meaning = m.groups()
        add(f"{letter} {word}", rom, f"letter {letter}: {meaning}", "f+m", "letters")

    # Files with full (thai, rom, meaning) entries first, so a word keeps its romanization.
    order = ["Words", "Decks", "Scenes", "Concepts"]
    paths = sorted(SRC.glob("*.swift"), key=lambda p: (order.index(p.stem) if p.stem in order else len(order), p.name))
    for path in paths:
        if path.name in ("Numbers.swift", "AudioKey.swift"):
            continue
        text = path.read_text()
        for line in text.splitlines():
            if "Consonant(" in line:
                continue  # a key word is spoken with its letter (above), never alone
            lits = [m.group(1) for m in LIT.finditer(line)]
            for i, lit in enumerate(lits):
                if not THAI.search(lit) or len(lit.replace("{p}", "")) < 2 or "◌" in lit:
                    continue
                if re.search(r"[A-Za-z]{3}", lit.replace("{p}", "")):
                    continue  # an English hint that quotes Thai, not a line to speak
                rest = [x for x in lits[i + 1:i + 3] if not THAI.search(x)]
                rom = rest[0] if rest else ""
                meaning = rest[1] if len(rest) > 1 else ""
                if "{p}" in lit:
                    for s, (pt, pr) in PARTICLE.items():
                        add(lit.replace("{p}", pt), rom.replace("{p}", pr), meaning, s, path.stem)
                else:
                    # A shop assistant who ends with ค่ะ is read by the female speaker only.
                    add(lit, rom, meaning, voice_for(lit), path.stem)
    # Labels and fragments that never got a romanization are not spoken (speaker names, ห/อ parts).
    return [r for r in seen.values() if r["rom"]]


def numbered():
    """Rows in reading order: the female script F001.. first, then the male script M001.. .
    The number is what the voice actor reads against; split_recordings.py maps it back to a file."""
    out = []
    for s, prefix in (("f", "F"), ("m", "M")):
        n = 0
        for r in rows():
            if s in r["speakers"].split("+"):
                n += 1
                out.append({"no": f"{prefix}{n:03d}", "file": f"{key(r['thai'])}_{s}.m4a",
                            "speaker": "female" if s == "f" else "male", "thai": r["thai"],
                            "romanization": r["rom"], "meaning": r["meaning"],
                            "used in": ", ".join(sorted(r["used in"]))})
    return out


COLUMNS = ["no", "file", "speaker", "thai", "romanization", "meaning", "used in"]


def main():
    out = numbered()
    OUT.parent.mkdir(parents=True, exist_ok=True)
    with OUT.open("w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=COLUMNS)
        w.writeheader()
        w.writerows(out)
    female = sum(1 for r in out if r["speaker"] == "female")
    print(f"{len(out)} files (female {female}, male {len(out) - female}) -> {OUT.relative_to(ROOT)}")
    print("check key:", key("สวัสดี"))


if __name__ == "__main__":
    main()
