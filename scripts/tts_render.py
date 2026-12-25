#!/usr/bin/env python3
"""Voices store/recording/script.csv with Azure neural Thai voices into Siang/Voice/<file>.m4a.

  AZURE_SPEECH_KEY=... AZURE_SPEECH_REGION=eastus python3 scripts/tts_render.py [--limit N] [--force]
  python3 scripts/tts_render.py --dry-run      # what would be rendered, no key needed

Without a key it signs in with Microsoft Entra ID through the Azure CLI (`az`, logged in by the Voice
workflow with GitHub OIDC): AZURE_SPEECH_RESOURCE_ID and AZURE_SPEECH_ENDPOINT name the Speech resource,
which needs a custom domain and a data role such as Cognitive Services Data Reader for that identity.

Only files that are missing are rendered, so a content change costs only its new lines; files whose
line left the script are deleted. Female rows use th-TH-PremwadeeNeural, male rows th-TH-NiwatNeural.
Each clip is trimmed of leading and trailing silence and written as 48 kb/s mono AAC.

Azure's free tier (F0) gives 0.5 million characters a month and about 20 requests a minute; the whole
script is some 6,000 characters, so requests are spaced 3.2 s apart and retried on 429 / 5xx.
Needs ffmpeg.
"""
import argparse
import csv
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.request
from xml.sax.saxutils import escape

ROOT = pathlib.Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "store" / "recording" / "script.csv"
OUT = ROOT / "Siang" / "Voice"
VOICES = {"female": "th-TH-PremwadeeNeural", "male": "th-TH-NiwatNeural"}
RATE = "-8%"  # a touch slower than Azure's default, for learners; the app's slow mode slows further
SPACING = 3.2


def ssml(text, speaker):
    return (f'<speak version="1.0" xmlns="http://www.w3.org/2001/10/synthesis" xml:lang="th-TH">'
            f'<voice name="{VOICES[speaker]}"><prosody rate="{RATE}">{escape(text)}</prosody></voice></speak>')


class Auth:
    """A resource key if there is one, else a Microsoft Entra token from the Azure CLI."""

    def __init__(self):
        self.key = os.environ.get("AZURE_SPEECH_KEY")
        self.region = os.environ.get("AZURE_SPEECH_REGION")
        self.resource = os.environ.get("AZURE_SPEECH_RESOURCE_ID")
        self.endpoint = (os.environ.get("AZURE_SPEECH_ENDPOINT") or "").rstrip("/")
        self.token, self.fetched, self.choice = None, 0.0, None

    def ready(self):
        if self.key and self.region:
            return True
        return bool(self.region and self.resource and shutil.which("az"))

    def _token(self):
        if not self.token or time.monotonic() - self.fetched > 1800:
            self.token = subprocess.run(
                ["az", "account", "get-access-token", "--resource", "https://cognitiveservices.azure.com",
                 "--query", "accessToken", "-o", "tsv"], capture_output=True, text=True, check=True).stdout.strip()
            self.fetched = time.monotonic()
        return self.token

    def options(self):
        """(name, url, headers) to try, in order; once one works only that one is used."""
        regional = f"https://{self.region}.tts.speech.microsoft.com/cognitiveservices/v1"
        if self.key:
            opts = [("key", regional, {"Ocp-Apim-Subscription-Key": self.key})]
        else:
            t = self._token()
            opts = [("entra-regional", regional, {"Authorization": f"Bearer aad#{self.resource}#{t}"})]
            if self.endpoint:
                opts.append(("entra-domain", f"{self.endpoint}/tts/cognitiveservices/v1", {"Authorization": f"Bearer {t}"}))
        return [o for o in opts if self.choice in (None, o[0])]


def synthesize(text, speaker, auth):
    body = ssml(text, speaker).encode("utf-8")
    for attempt in range(6):
        refused = []
        for name, url, headers in auth.options():
            req = urllib.request.Request(url, data=body, headers={
                **headers, "Content-Type": "application/ssml+xml",
                "X-Microsoft-OutputFormat": "riff-24khz-16bit-mono-pcm", "User-Agent": "siang-tts"})
            try:
                with urllib.request.urlopen(req, timeout=60) as r:
                    if auth.choice is None:
                        auth.choice = name
                        print(f"  signed in with {name}", flush=True)
                    return r.read()
            except urllib.error.HTTPError as e:
                if e.code in (401, 403):
                    refused.append(f"{name}: {e.code}")
                    continue
                if e.code != 429 and e.code < 500:
                    sys.exit(f"Azure answered {e.code} for {text!r}: {e.read()[:300]!r}")
                wait = float(e.headers.get("Retry-After") or 10 * (attempt + 1))
                break
            except (urllib.error.URLError, TimeoutError):
                wait = 10 * (attempt + 1)
                break
        else:
            # Every way in was refused. A new role assignment can take a few minutes to apply.
            if attempt >= 4:
                sys.exit("Azure refused every sign-in (" + ", ".join(refused) + "): check the key, "
                         "or the identity's role and the resource's custom domain.")
            wait = 60
        time.sleep(wait)
    sys.exit(f"Azure did not answer for {text!r} after 6 tries.")


def encode(wav_bytes, dest):
    """Trims silence at both ends, keeps 40 ms of air, writes AAC."""
    with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
        tmp.write(wav_bytes)
        tmp.flush()
        trim = "silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.04"
        subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", tmp.name, "-af",
                        f"{trim},areverse,{trim},areverse,afade=t=in:d=0.01",
                        "-ac", "1", "-ar", "24000", "-c:a", "aac", "-b:a", "48k", "-movflags", "+faststart",
                        str(dest)], check=True)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--force", action="store_true", help="render every file again (after a voice or rate change)")
    ap.add_argument("--limit", type=int, help="render at most this many files")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--out", type=pathlib.Path, default=OUT)
    args = ap.parse_args()

    rows = list(csv.DictReader(SCRIPT.open(encoding="utf-8")))
    wanted = {r["file"] for r in rows}
    have = {p.name for p in args.out.glob("*.m4a")} if args.out.exists() else set()
    todo = [r for r in rows if args.force or r["file"] not in have]
    stale = sorted(have - wanted)
    if args.limit is not None:
        todo = todo[:args.limit]
    chars = sum(len(r["thai"]) for r in todo)
    print(f"{len(rows)} files in the script, {len(have)} rendered, {len(todo)} to render ({chars} characters), "
          f"{len(stale)} to delete")
    if args.dry_run:
        for r in todo[:20]:
            print(f"  {r['no']}  {r['speaker']:6}  {r['thai']}")
        return

    for name in stale:
        (args.out / name).unlink()
    if not todo:
        return
    auth = Auth()
    if not auth.ready():
        sys.exit("Set AZURE_SPEECH_REGION and either AZURE_SPEECH_KEY, or AZURE_SPEECH_RESOURCE_ID with an "
                 "Azure CLI login.")
    if not shutil.which("ffmpeg"):
        sys.exit("ffmpeg is not installed")
    args.out.mkdir(parents=True, exist_ok=True)
    started = time.monotonic()
    for i, r in enumerate(todo, 1):
        t0 = time.monotonic()
        encode(synthesize(r["thai"], r["speaker"], auth), args.out / r["file"])
        if i % 50 == 0 or i == len(todo):
            print(f"  {i}/{len(todo)}  {r['no']}  {time.monotonic() - started:.0f} s", flush=True)
        time.sleep(max(0.0, SPACING - (time.monotonic() - t0)))
    files = list(args.out.glob("*.m4a"))
    size = sum(p.stat().st_size for p in files)
    print(f"done: {len(files)} of {len(wanted)} files, {size / 1_048_576:.1f} MB in {args.out}")


if __name__ == "__main__":
    main()
