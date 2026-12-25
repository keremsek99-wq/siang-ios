#!/usr/bin/env python3
"""Puts an App Store version together from the repo and, if asked, sends it to App Review.

    asc_release.py status  <version>                  read-only report
    asc_release.py prepare <version> [--replace]      version, build, texts, screenshots, review notes
    asc_release.py submit  <version> [--replace]      prepare, then submit for review

--replace: when another version is waiting for review (for example 1.1.0 that was never released),
cancel that submission and turn the same version into <version>. Without it the script stops there.

What it uses from the repo:
- store/listing.json: name, subtitle, keywords, promotional text, description and What's New per locale
- store/review-notes-<major.minor>.txt: notes for App Review
- assets/screenshots/<major.minor>/<locale>/*.png (the store-assets branch, checked out at assets/):
  uploaded to locales that have no screenshots yet; es-MX takes es-ES, en-GB and en-AU fall back to en-US

App Privacy is not in the public API: change it in App Store Connect before `submit` when the data
the app collects changes (1.2 adds anonymous usage counts).

Reads ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8_BASE64 and ASC_APP_ID. Prints identifiers and states only,
never a key or token. Standard library plus the openssl command line.
"""
import base64
import hashlib
import json
import os
import pathlib
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from asc_signing import API, token  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parent.parent
EDITABLE = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY"}
IN_REVIEW = {"WAITING_FOR_REVIEW", "IN_REVIEW", "READY_FOR_REVIEW", "WAITING_FOR_EXPORT_COMPLIANCE"}
INFO_EDITABLE = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "WAITING_FOR_REVIEW",
                 "READY_FOR_REVIEW"}
# Screenshot source folder per App Store locale; locales not listed fall back to the primary (en-US) set.
SCREENSHOT_SOURCE = {"en-US": "en-US", "de-DE": "de-DE", "fr-FR": "fr-FR", "es-ES": "es-ES", "es-MX": "es-ES",
                     "ru": "ru", "ja": "ja", "ko": "ko", "zh-Hans": "zh-Hans"}


class Client:
    """App Store Connect API calls with a token that is renewed before it runs out."""

    def __init__(self, key_path):
        self.key_path = key_path
        self.minted = 0
        self.jwt = ""

    def bearer(self):
        if time.time() - self.minted > 600:
            self.jwt = token(self.key_path)
            self.minted = time.time()
        return self.jwt

    def call(self, method, path, body=None, fail=True):
        url = path if path.startswith("http") else API + path
        data = json.dumps(body).encode() if body is not None else None
        request = urllib.request.Request(url, data=data, method=method)
        request.add_header("Authorization", f"Bearer {self.bearer()}")
        request.add_header("Content-Type", "application/json")
        try:
            with urllib.request.urlopen(request, timeout=90) as response:
                text = response.read().decode()
                return json.loads(text) if text else {}
        except urllib.error.HTTPError as error:
            detail = error.read().decode(errors="replace")
            try:
                errors = json.loads(detail).get("errors", [])
                detail = "; ".join(f"{e.get('title')}: {e.get('detail')}" for e in errors)
            except ValueError:
                pass
            message = f"{method} {urllib.parse.urlparse(url).path} failed ({error.code}): {detail}"
            if fail:
                raise SystemExit(message)
            return {"error": message}

    def all(self, path):
        items = []
        while path:
            page = self.call("GET", path)
            items.extend(page.get("data", []))
            path = page.get("links", {}).get("next")
        return items


def state_of(version):
    a = version["attributes"]
    return a.get("appVersionState") or a.get("appStoreState") or "?"


def versions(api, app):
    return api.all(f"/apps/{app}/appStoreVersions?filter[platform]=IOS&limit=20")


def builds(api, app, version):
    query = urllib.parse.urlencode({"filter[app]": app, "filter[preReleaseVersion.version]": version,
                                    "sort": "-uploadedDate", "limit": 10})
    return api.call("GET", f"/builds?{query}").get("data", [])


def submissions(api, app, states):
    query = urllib.parse.urlencode({"filter[app]": app, "filter[platform]": "IOS", "filter[state]": ",".join(states),
                                    "limit": 20})
    return api.call("GET", f"/reviewSubmissions?{query}").get("data", [])


def localizations(api, version_id):
    return {l["attributes"]["locale"]: l for l in api.all(f"/appStoreVersions/{version_id}/appStoreVersionLocalizations")}


def screenshot_sets(api, localization_id):
    return api.all(f"/appStoreVersionLocalizations/{localization_id}/appScreenshotSets?include=appScreenshots")


def report(api, app, version):
    print("App Store versions:")
    for v in versions(api, app):
        print(f"  {v['attributes']['versionString']:8} {state_of(v):28} release {v['attributes'].get('releaseType')}")
    print("Open review submissions:")
    for s in submissions(api, app, ["READY_FOR_REVIEW", "WAITING_FOR_REVIEW", "IN_REVIEW", "UNRESOLVED_ISSUES",
                                    "CANCELING", "COMPLETING"]):
        print(f"  {s['id']} {s['attributes'].get('state')} submitted {s['attributes'].get('submittedDate')}")
    print(f"Builds {version}:")
    for b in builds(api, app, version):
        a = b["attributes"]
        print(f"  build {a.get('version')} {a.get('processingState')} uploaded {a.get('uploadedDate')} expired {a.get('expired')}")
    current = [v for v in versions(api, app) if state_of(v) in EDITABLE | IN_REVIEW]
    for v in current:
        print(f"Localizations of {v['attributes']['versionString']}:")
        for locale, loc in sorted(localizations(api, v["id"]).items()):
            counts = [f"{s['attributes']['screenshotDisplayType']}×{len(s['relationships']['appScreenshots']['data'])}"
                      for s in screenshot_sets(api, loc["id"])]
            print(f"  {locale:8} whatsNew {'yes' if loc['attributes'].get('whatsNew') else 'no '}  screenshots {', '.join(counts) or 'none'}")


def editable_version(api, app, version, replace):
    """The version to fill in: the one named <version>, an editable one renamed, or a new one."""
    found = versions(api, app)
    for v in found:
        if v["attributes"]["versionString"] == version:
            if state_of(v) in EDITABLE:
                return v
            if state_of(v) in IN_REVIEW and not replace:
                raise SystemExit(f"{version} is {state_of(v)}; nothing to prepare.")
            if state_of(v) not in IN_REVIEW:
                raise SystemExit(f"{version} is {state_of(v)} and cannot be edited.")
    editable = [v for v in found if state_of(v) in EDITABLE]
    waiting = [v for v in found if state_of(v) in IN_REVIEW]
    if not editable and waiting:
        old = waiting[0]
        if not replace:
            raise SystemExit(f"{old['attributes']['versionString']} is {state_of(old)}. Run with --replace to cancel "
                             f"that submission and ship {version} in its place.")
        for s in submissions(api, app, ["WAITING_FOR_REVIEW", "IN_REVIEW", "UNRESOLVED_ISSUES", "READY_FOR_REVIEW"]):
            if s["attributes"].get("state") == "READY_FOR_REVIEW":
                continue
            api.call("PATCH", f"/reviewSubmissions/{s['id']}",
                     {"data": {"type": "reviewSubmissions", "id": s["id"], "attributes": {"canceled": True}}})
            print(f"Cancelled review submission {s['id']} ({old['attributes']['versionString']}).")
        for _ in range(60):
            time.sleep(10)
            fresh = api.call("GET", f"/appStoreVersions/{old['id']}")["data"]
            if state_of(fresh) in EDITABLE:
                editable = [fresh]
                break
            print(f"  {old['attributes']['versionString']} is {state_of(fresh)}, waiting")
        else:
            raise SystemExit("The cancelled version did not become editable within 10 minutes; run again later.")
    if editable:
        v = editable[0]
        if v["attributes"]["versionString"] != version:
            print(f"Renaming {v['attributes']['versionString']} to {version}.")
            v = api.call("PATCH", f"/appStoreVersions/{v['id']}", {"data": {
                "type": "appStoreVersions", "id": v["id"], "attributes": {"versionString": version}}})["data"]
        return v
    print(f"Creating version {version}.")
    return api.call("POST", "/appStoreVersions", {"data": {
        "type": "appStoreVersions",
        "attributes": {"platform": "IOS", "versionString": version, "releaseType": "AFTER_APPROVAL"},
        "relationships": {"app": {"data": {"type": "apps", "id": app}}}}})["data"]


def attach_build(api, app, version, version_id):
    valid = [b for b in builds(api, app, version)
             if b["attributes"].get("processingState") == "VALID" and not b["attributes"].get("expired")]
    if not valid:
        raise SystemExit(f"No VALID build for {version} yet (TestFlight may still be processing). Run again later.")
    build = valid[0]
    api.call("PATCH", f"/appStoreVersions/{version_id}/relationships/build",
             {"data": {"type": "builds", "id": build["id"]}})
    print(f"Attached build {build['attributes'].get('version')} ({build['id']}).")


def fill_texts(api, app, version_id, listing, problems):
    locs = localizations(api, version_id)
    base = locs.get("en-US", {}).get("attributes", {})
    for locale, f in listing.items():
        fields = {"description": f["description"], "keywords": f["keywords"], "promotionalText": f["promo"],
                  "whatsNew": f["whats_new"]}
        if locale in locs:
            result = api.call("PATCH", f"/appStoreVersionLocalizations/{locs[locale]['id']}", {"data": {
                "type": "appStoreVersionLocalizations", "id": locs[locale]["id"], "attributes": fields}}, fail=False)
            verb = "updated"
        else:
            fields.update({k: base[k] for k in ("supportUrl", "marketingUrl") if base.get(k)})
            result = api.call("POST", "/appStoreVersionLocalizations", {"data": {
                "type": "appStoreVersionLocalizations", "attributes": {"locale": locale, **fields},
                "relationships": {"appStoreVersion": {"data": {"type": "appStoreVersions", "id": version_id}}}}},
                fail=False)
            verb = "added"
        if "error" in result:
            problems.append(f"version text {locale}: {result['error']}")
        else:
            print(f"  {locale:8} version text {verb}")

    infos = api.all(f"/apps/{app}/appInfos")
    info = next((i for i in infos if (i["attributes"].get("state") or i["attributes"].get("appStoreState")) in INFO_EDITABLE), None)
    if not info:
        problems.append("no editable app info (name, subtitle) found")
        return
    info_locs = {l["attributes"]["locale"]: l for l in api.all(f"/appInfos/{info['id']}/appInfoLocalizations")}
    privacy = info_locs.get("en-US", {}).get("attributes", {}).get("privacyPolicyUrl")
    for locale, f in listing.items():
        fields = {"name": f["name"], "subtitle": f["subtitle"]}
        if privacy:
            fields["privacyPolicyUrl"] = privacy
        if locale in info_locs:
            result = api.call("PATCH", f"/appInfoLocalizations/{info_locs[locale]['id']}", {"data": {
                "type": "appInfoLocalizations", "id": info_locs[locale]["id"], "attributes": fields}}, fail=False)
        else:
            result = api.call("POST", "/appInfoLocalizations", {"data": {
                "type": "appInfoLocalizations", "attributes": {"locale": locale, **fields},
                "relationships": {"appInfo": {"data": {"type": "appInfos", "id": info["id"]}}}}}, fail=False)
        if "error" in result:
            problems.append(f"name/subtitle {locale}: {result['error']}")
        else:
            print(f"  {locale:8} name and subtitle set")


def upload_screenshots(api, version_id, folder, problems):
    if not folder.is_dir():
        problems.append(f"screenshots folder {folder} not found")
        return
    locs = localizations(api, version_id)
    display = "APP_IPHONE_61"
    if "en-US" in locs:
        sets = [s for s in screenshot_sets(api, locs["en-US"]["id"]) if s["relationships"]["appScreenshots"]["data"]]
        if sets:
            display = sets[0]["attributes"]["screenshotDisplayType"]
    for locale, source in SCREENSHOT_SOURCE.items():
        if locale not in locs:
            continue
        files = sorted((folder / source).glob("*.png"), key=lambda p: int(p.stem.rsplit("-", 1)[-1]))
        if not files:
            continue
        sets = screenshot_sets(api, locs[locale]["id"])
        if any(s["relationships"]["appScreenshots"]["data"] for s in sets):
            print(f"  {locale:8} has screenshots, kept")
            continue
        target = next((s for s in sets if s["attributes"]["screenshotDisplayType"] == display), None)
        if not target:
            target = api.call("POST", "/appScreenshotSets", {"data": {
                "type": "appScreenshotSets", "attributes": {"screenshotDisplayType": display},
                "relationships": {"appStoreVersionLocalization": {"data": {
                    "type": "appStoreVersionLocalizations", "id": locs[locale]["id"]}}}}})["data"]
        for path in files[:10]:
            error = upload_one(api, target["id"], path)
            if error:
                problems.append(f"screenshot {locale} {path.name}: {error}")
                break
        else:
            print(f"  {locale:8} {min(len(files), 10)} screenshots uploaded ({display})")


def upload_one(api, set_id, path):
    data = path.read_bytes()
    reserved = api.call("POST", "/appScreenshots", {"data": {
        "type": "appScreenshots", "attributes": {"fileName": path.name, "fileSize": len(data)},
        "relationships": {"appScreenshotSet": {"data": {"type": "appScreenshotSets", "id": set_id}}}}}, fail=False)
    if "error" in reserved:
        return reserved["error"]
    shot = reserved["data"]
    for op in shot["attributes"].get("uploadOperations") or []:
        part = data[op["offset"]:op["offset"] + op["length"]]
        request = urllib.request.Request(op["url"], data=part, method=op.get("method", "PUT"))
        for header in op.get("requestHeaders") or []:
            request.add_header(header["name"], header["value"])
        try:
            with urllib.request.urlopen(request, timeout=120) as response:
                response.read()
        except urllib.error.HTTPError as error:
            return f"upload part failed ({error.code})"
    done = api.call("PATCH", f"/appScreenshots/{shot['id']}", {"data": {
        "type": "appScreenshots", "id": shot["id"],
        "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(data).hexdigest()}}}, fail=False)
    return done.get("error")


def review_notes(api, version_id, notes, problems):
    detail = api.call("GET", f"/appStoreVersions/{version_id}/appStoreReviewDetail", fail=False)
    if detail.get("data"):
        result = api.call("PATCH", f"/appStoreReviewDetails/{detail['data']['id']}", {"data": {
            "type": "appStoreReviewDetails", "id": detail["data"]["id"], "attributes": {"notes": notes}}}, fail=False)
    else:
        result = api.call("POST", "/appStoreReviewDetails", {"data": {
            "type": "appStoreReviewDetails", "attributes": {"notes": notes},
            "relationships": {"appStoreVersion": {"data": {"type": "appStoreVersions", "id": version_id}}}}}, fail=False)
    if "error" in result:
        problems.append(f"review notes: {result['error']}")
    else:
        print("Review notes set.")


def submit(api, app, version_id):
    open_ones = submissions(api, app, ["READY_FOR_REVIEW"])
    submission = open_ones[0] if open_ones else api.call("POST", "/reviewSubmissions", {"data": {
        "type": "reviewSubmissions", "attributes": {"platform": "IOS"},
        "relationships": {"app": {"data": {"type": "apps", "id": app}}}}})["data"]
    items = api.all(f"/reviewSubmissions/{submission['id']}/items?include=appStoreVersion")
    if not any((i.get("relationships", {}).get("appStoreVersion", {}).get("data") or {}).get("id") == version_id
               for i in items):
        api.call("POST", "/reviewSubmissionItems", {"data": {"type": "reviewSubmissionItems", "relationships": {
            "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": submission["id"]}},
            "appStoreVersion": {"data": {"type": "appStoreVersions", "id": version_id}}}}})
    done = api.call("PATCH", f"/reviewSubmissions/{submission['id']}", {"data": {
        "type": "reviewSubmissions", "id": submission["id"], "attributes": {"submitted": True}}})["data"]
    print(f"Submitted for review: {submission['id']} → {done['attributes'].get('state')}")


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    replace = "--replace" in sys.argv
    if len(args) != 2 or args[0] not in ("status", "prepare", "submit"):
        raise SystemExit(__doc__)
    action, version = args
    if not __import__("re").fullmatch(r"\d+\.\d+(\.\d+)?", version):
        raise SystemExit(f"Not a version number: {version!r}")
    for name in ("ASC_KEY_ID", "ASC_ISSUER_ID", "ASC_KEY_P8_BASE64", "ASC_APP_ID"):
        if not os.environ.get(name):
            raise SystemExit(f"Missing {name}.")
    app = os.environ["ASC_APP_ID"]
    short = ".".join(version.split(".")[:2])

    with tempfile.TemporaryDirectory() as folder:
        key_path = os.path.join(folder, "key.p8")
        with open(key_path, "wb") as handle:
            handle.write(base64.b64decode(os.environ["ASC_KEY_P8_BASE64"]))
        os.chmod(key_path, 0o600)
        api = Client(key_path)

        if action == "status":
            report(api, app, version)
            return

        listing = json.loads((ROOT / "store/listing.json").read_text())
        notes_path = ROOT / f"store/review-notes-{short}.txt"
        if not notes_path.exists():
            raise SystemExit(f"Missing {notes_path.relative_to(ROOT)}.")
        problems = []

        target = editable_version(api, app, version, replace)
        print(f"Version {version}: {target['id']} ({state_of(target)})")
        attach_build(api, app, version, target["id"])
        print("Texts:")
        fill_texts(api, app, target["id"], listing, problems)
        print("Screenshots:")
        upload_screenshots(api, target["id"], ROOT / "assets/screenshots" / short, problems)
        review_notes(api, target["id"], notes_path.read_text().strip(), problems)

        if problems:
            print("\nProblems:\n  " + "\n  ".join(problems))
            raise SystemExit("Not submitted: fix the problems above and run again." if action == "submit" else 1)
        if action == "submit":
            submit(api, app, target["id"])
        print()
        report(api, app, version)


if __name__ == "__main__":
    main()
