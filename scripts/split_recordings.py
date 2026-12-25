#!/usr/bin/env python3
"""Cuts a voice actor's batch recording into one file per line, named the way the app looks them up.

  python3 scripts/split_recordings.py TAKE.wav --first F001 --last F050 [--dry-run]
  python3 scripts/split_recordings.py F123.wav --first F123          # a single re-recorded line

The actor reads the lines of store/recording/script.csv in order, from --first to --last, with a pause
of about two seconds between lines. Pauses longer than --gap seconds separate lines; shorter ones stay
inside a line. When the number of lines heard does not match the script, nothing is written and the
segments are listed, so a skipped or repeated line can be found by its duration.

Each line is trimmed with a short margin, faded, levelled to -19 LUFS and written as 64 kb/s mono AAC
to Siang/Voice/<file>.m4a. Needs ffmpeg.
"""
import argparse
import csv
import pathlib
import re
import shutil
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "store" / "recording" / "script.csv"
OUT = ROOT / "Siang" / "Voice"
LEAD, TAIL, SHORTEST = 0.12, 0.20, 0.15


def script_rows(first, last):
    rows = list(csv.DictReader(SCRIPT.open(encoding="utf-8")))
    numbers = [r["no"] for r in rows]
    if first not in numbers or last not in numbers:
        sys.exit(f"{first if first not in numbers else last} is not in {SCRIPT.relative_to(ROOT)}")
    a, b = numbers.index(first), numbers.index(last)
    if b < a or first[0] != last[0]:
        sys.exit("--first and --last must be in order and from the same speaker (F or M)")
    return rows[a:b + 1]


def duration(path):
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(path)],
                         capture_output=True, text=True, check=True).stdout
    return float(out.strip())


def segments(path, noise, gap):
    """Spans of speech between silences of at least `gap` seconds."""
    log = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", str(path), "-af",
                          f"silencedetect=noise={noise}dB:d={gap}", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    starts = [float(x) for x in re.findall(r"silence_start: (-?[\d.]+)", log)]
    ends = [float(x) for x in re.findall(r"silence_end: ([\d.]+)", log)]
    total = duration(path)
    if len(ends) < len(starts):
        ends.append(total)  # the take ends in silence
    spans, cursor = [], 0.0
    for s, e in zip(starts, ends):
        if s - cursor >= SHORTEST:
            spans.append((cursor, s))
        cursor = e
    if total - cursor >= SHORTEST:
        spans.append((cursor, total))
    return spans, total


def cut(src, start, end, dest):
    fade_out = max(0.0, end - start - 0.06)
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-ss", f"{start:.3f}", "-to", f"{end:.3f}",
                    "-i", str(src), "-af",
                    f"highpass=f=70,afade=t=in:d=0.02,afade=t=out:st={fade_out:.3f}:d=0.06,"
                    "loudnorm=I=-19:TP=-1.5:LRA=7",
                    "-ac", "1", "-ar", "44100", "-c:a", "aac", "-b:a", "64k", "-movflags", "+faststart", str(dest)],
                   check=True)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("take", type=pathlib.Path)
    ap.add_argument("--first", required=True, help="script number of the first line, e.g. F001")
    ap.add_argument("--last", help="script number of the last line (default: same as --first)")
    ap.add_argument("--noise", type=float, default=-38, help="silence threshold in dB (default -38)")
    ap.add_argument("--gap", type=float, default=0.9, help="shortest pause between lines, seconds (default 0.9)")
    ap.add_argument("--out", type=pathlib.Path, default=OUT)
    ap.add_argument("--dry-run", action="store_true", help="list the segments, write nothing")
    args = ap.parse_args()
    if not shutil.which("ffmpeg"):
        sys.exit("ffmpeg is not installed")

    rows = script_rows(args.first, args.last or args.first)
    spans, total = segments(args.take, args.noise, args.gap)
    if len(rows) == 1 and spans:
        spans = [(spans[0][0], spans[-1][1])]  # a single line may hold its own pauses

    print(f"{args.take.name}: {total:.1f} s, {len(spans)} lines heard, {len(rows)} expected")
    if len(spans) != len(rows) or args.dry_run:
        for i, (s, e) in enumerate(spans):
            label = f"{rows[i]['no']} {rows[i]['thai']}" if i < len(rows) else "(extra)"
            print(f"  {i + 1:3d}  {s:7.2f}-{e:7.2f}  {e - s:5.2f} s  {label}")
        if len(spans) != len(rows):
            sys.exit("Counts differ: find the skipped or repeated line above, or adjust --gap / --noise.")
        return

    args.out.mkdir(parents=True, exist_ok=True)
    for row, (s, e) in zip(rows, spans):
        cut(args.take, max(0.0, s - LEAD), min(total, e + TAIL), args.out / row["file"])
    size = sum((args.out / r["file"]).stat().st_size for r in rows)
    print(f"wrote {len(rows)} files, {size / 1024:.0f} KB -> {args.out.relative_to(ROOT) if args.out.is_relative_to(ROOT) else args.out}")


if __name__ == "__main__":
    main()
