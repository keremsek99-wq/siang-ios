# siang-funnel

Anonymous aggregate counts for Siang (from 1.2). The design is the studio's funnel worker, the same as Purl's `purl-funnel` and Kartuli's `kartuli-funnel`: one worker and one D1 database per app. The server adds reports up and never stores a person, a device or an IP address. Rows carry an `app` column so the counts could later move into a shared database without a migration.

## What gets stored

One D1 row per bucket:

| Column | Meaning |
|---|---|
| `app` | `siang` |
| `name` | Event name from `events.json` |
| `version` | App marketing version, such as `1.2.0` |
| `region` | Two-letter region from the device settings, or `ZZ` |
| `lang` | UI language subtag (`en`, `de`, `fr`, `es`, `ru`, `ja`, `ko`, `zh`), or `und` |
| `env` | `appstore`, `testflight` or `debug` |
| `day` | UTC day, `yyyy-MM-dd` |
| `level` | Lesson number, or the placement score; `0` when unused |
| `detail` | A short value from the allow-list (paywall source, `step:plan`, scene or deck id …); empty when unused |
| `n` | How many reports fell in that bucket |

`events.json` is the allow-list. A report whose name, level or detail does not fit it is dropped, and fields other than the ones above are ignored, so a client bug cannot start storing an identifier. SiangKit's unit tests (`FunnelTests`) read the same file and fail if any count the app makes would be dropped.

The connecting IP is hashed and used only as an in-memory rate-limit key (120 requests a minute per address, per isolate). It is never written to D1. Workers Logs are off in `wrangler.toml`.

## The counts

| Event | When | Level / detail |
|---|---|---|
| `first_launch` | first open of a new install | |
| `app_open` | at most once per UTC day | days since install: `d0` … `d7`, `d8-13`, `d14`, `d15-29`, `d30`, `d31plus`; `upgrade` for learners from before 1.2 |
| `onboarding` | each first-run step, once per install | `setup`, `tones`, `plans` |
| `placement` | the five-tone test in the first run | score |
| `paywall_shown` | once per install and source | `onboarding`, `today`, `course`, `words`, `price`, `tones`, `scenes`, `profile` |
| `purchase` | buy flow | `step:plan`: steps `tap`, `trial`, `success`, `pending`, `cancel`, `fail`; plans `yearly`, `monthly`, `lifetime` |
| `restore` | Restore purchases | `tapped`, `restored`, `none` |
| `lesson_done` | a Script lesson, once per install | lesson number |
| `practice` | a step of Today's plan finished, once per step and day | `lesson`, `drill`, `review`, `scene` |
| `scene_done` | a scene, once per install | scene id |
| `deck_open` | a word deck, once per install | deck id |
| `price_round` | a Price Ear round started | `ones` … `thousands` |
| `mirror_try` | a Tone Mirror take | |
| `reminder` | the daily reminder turned on or off | `on`, `off`, `denied` |
| `rating_prompt` | the App Store rating prompt was asked for | |

## Endpoints

`POST /e` with `Content-Type: application/json`, at most 20 events and 8 KB:

```json
{ "app": "siang", "events": [
  { "name": "lesson_done", "level": 3, "version": "1.2.0", "region": "TH", "lang": "de",
    "env": "appstore", "day": "2026-12-25", "n": 1 }
] }
```

The phone adds up identical counts before sending, so `n` can be more than 1 (at most 1000). Returns `{"accepted": N}`; malformed JSON or an unknown app is `400`; a flood is `429`.

`GET /summary?app=siang` needs `Authorization: Bearer <token>`. The token is a short-lived GitHub Actions OIDC token with audience `siang-funnel` whose `repository` claim is `keremsek99-wq/studio-hq` (`src/oidc.ts` checks issuer, audience, expiry, repository and the RS256 signature against GitHub's published keys). An optional `SUMMARY_TOKEN` secret, if one is ever set on the worker, is accepted too; none is set. Optional: `env=appstore`, `version=1.2.0`, `from=` / `to=` (days), `name=lesson_done`, `by=` any of `version,region,lang,env,day,level,detail` (default `level,detail,env`). Returns `{"group": [...], "rows": [...]}` with `n` summed per group, up to 5000 rows.

`GET /health` returns `{"ok":true}`.

## Deploy

Set up from the Cloudflare dashboard (account "Kerem_sekerci@hotmail.com's Account"), with no API token, like `purl-funnel`:

1. D1 → create `siang-funnel`, put its id in `wrangler.toml`, and run `migrations/0001_counts.sql` in its console.
2. Workers → create `siang-funnel`, Settings → Observability → Workers Logs off, Bindings → D1 `DB` → `siang-funnel`.
3. Edit code → paste the one-file bundle → Deploy. Build it with `npx wrangler deploy --dry-run --outdir dist --minify` and paste `dist/index.js` (without the source-map line).
4. Check `/health` → `{"ok":true}`, a `POST /e` → `{"accepted":1}`, and `/summary` without a token → `401`.

A code change repeats step 3. A new table or column needs its migration run in the D1 console first.

The **funnel-worker** workflow can deploy from GitHub instead (Run workflow → `deploy` = true) once the repo has `CLOUDFLARE_API_TOKEN` (Workers + D1 edit) and `CLOUDFLARE_ACCOUNT_ID`. Its test job runs on every change either way.

The app sends to `https://siang-funnel.ilmek-oyun.workers.dev/e` (`SiangFunnelEndpoint` in `Siang/Info.plist`). Clearing the key turns sending off.

Free plan: Workers allow 100,000 requests a day and D1 100,000 rows written a day. The phone batches and merges counts, so this is far away at Siang's size.

Local work:

```bash
npm ci
npm test            # validation, summary query, rate limit, token compare, OIDC check
npm run check       # wrangler types + tsc
```

## Limits

Anyone who can see the ingest address can post counts; the app has to contain it, so totals can be inflated. The rate limit only slows that down. There is no client secret: a secret shipped in an app is not secret, and a per-install id is exactly what this design does not collect. Read the numbers as a funnel, and keep `env=testflight` and `env=debug` out of App Store totals.
