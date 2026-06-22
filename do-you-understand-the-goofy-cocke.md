# Ikemen GO → Auto-Battle Shorts Pipeline

## Context

We want to turn this packaged Ikemen GO build into an **unattended content
machine** that: (1) auto-battles randomly selected characters back-to-back with
no human starting each match, (2) records each fight as a 9:16 video clip, and
(3) (later) auto-uploads to YouTube Shorts with title + metadata.

The build is a **runtime distribution** (compiled `Ikemen_GO_Linux` binary, no
Go source), so all engine-side logic lives in **Lua** (`external/script/*.lua`)
and **ZSS** (`data/*.zss`); everything else is **external orchestration**
(bash + ffmpeg). The 9:16 side is already done at the engine level: native
720×1280, window 540×960, plus `data/cam_helper_probe.zss` keeping fighters
center-framed for the crop.

**Decisions made with the user:**
- HUD **visible** (Watch-style lifebars/names/timer) → use `watch` game mode, not vanilla `demo` (which hides the HUD).
- Capture via **ffmpeg x11grab** (headless, scriptable).
- **One clip per match**, cut via engine-signalled start/stop (status file).
- **Local only for now** — record to a local folder; defer YouTube upload (stage 3) to a later phase, but leave a clean hook.

Scope of this plan: **Stage 1 (auto-battle loop) + Stage 2 (per-match recording)**.

## What the engine already gives us (reuse, don't reinvent)

- [`main.f_demoStart()`](../../Downloads/Ikemen_GO-dev-linux/external/script/main.lua) (main.lua:3181) and [`main.f_randomtest()`](../../Downloads/Ikemen_GO-dev-linux/external/script/main.lua) (main.lua:3221): random char pick + `setCom(side, 8)` AI + `game()` + loop. Templates for our loop.
- `setGameMode('watch')`, `setTeamMode(side, 0, 1)` (1v1), `selectChar`, `start.f_setStage()`, `loadStart()`, `game()`, `getWinnerTeam()` — the match primitives.
- [`main.f_getUniquePalette`](../../Downloads/Ikemen_GO-dev-linux/external/script/main.lua) (main.lua:3148) — avoids mirror-palette clashes.
- [`main.f_fileWrite`](../../Downloads/Ikemen_GO-dev-linux/external/script/main.lua) (main.lua:62) / `main.f_fileRead` (main.lua:44) — Lua sandbox file IO, used for the ffmpeg sync signal.
- `data/cam_helper_probe.zss` — already loaded via `config.ini` `States=` line; handles 9:16 framing.

## Implementation

### Stage 1 — Auto-battle loop (engine / Lua)

Add a new mode `main.f_autobattle()` in `external/script/main.lua`, modeled on
`f_randomtest` but: **forced 1v1**, **`setGameMode('watch')`** (HUD on),
random char per side via `main.t_randomChars` + `f_getUniquePalette`, AI both
sides (`setCom(pn, 8)`), `while true` loop. Around each `game()`:

- **Before** `game()`: build a clip id (`os.date("%Y-%m-%d_%Hh%Mm%Ss")`) and write
  `save/autobattle_status.txt` →  `START <clipid> <p1name> vs <p2name>`.
- **After** `game()` returns: read `getWinnerTeam()` / winner char, write
  `END <clipid> winner=<name>`.

Character display names come from `start.f_getCharData(ch)` (already used by
`f_getUniquePalette`).

**Auto-start with no menu:** at engine startup in `main.lua`, check for a
sentinel file `save/autobattle.on` (read via `main.f_fileRead(..., 'r', true)`);
if present, call `main.f_autobattle()` immediately instead of entering the title
menu. The orchestrator creates this file before launching the binary. (Keeps
the change minimal and avoids touching the demo-idle path.) Also register
`autobattle` in the mode tables so it can be invoked, mirroring the
`['randomtest']` / `['watch']` handler entries (main.lua:1936, 2251).

**Clip-length tuning for Shorts:** keep matches short (single round and/or short
round timer) via `options.lua` / config (`Round.time`, `Match.Wins`) so each clip
fits Shorts length. Note as a tunable, not hardcoded.

### Stage 2 — Recording (external bash + ffmpeg)

New `scripts/autobattle_record.sh`:
1. `touch save/autobattle.on`, then launch `./Ikemen_GO_Linux` in the background.
2. Resolve the engine window geometry (`xdotool search --name Ikemen` + `xdotool getwindowgeometry`, fallback to the known 540×960 window region).
3. Poll `save/autobattle_status.txt` (~0.2s):
   - On a new `START <clipid> <p1> vs <p2>` line → spawn `ffmpeg -f x11grab -framerate 60 -video_size 540x960 -i :0.0+<x>,<y> -vf scale=1080:1920 -c:v libx264 -pix_fmt yuv420p recordings/<clipid>_<p1>_vs_<p2>.mp4` (plus `-f pulse` audio if desired).
   - On the matching `END <clipid> winner=<name>` → stop ffmpeg gracefully (send `q` / SIGINT), then rename/tag the file with the winner.
4. Output lands in `recordings/` (new folder), 1080×1920 H.264 — upload-ready.

### Stage 3 — YouTube upload (DEFERRED, hook only)

Not built now. Leave `recordings/` as the handoff folder and a `metadata.json`
per clip (matchup + winner from the status file) so a future
`scripts/upload_youtube.py` (YouTube Data API v3, OAuth2 resumable upload) can
consume it without re-deriving anything.

## Files to change / add

- `external/script/main.lua` — add `main.f_autobattle()`, mode-table entry, and the `save/autobattle.on` boot check. (Primary engine change.)
- `external/script/options.lua` / `save/config.ini` — optional clip-length tuning (round count/timer).
- `scripts/autobattle_record.sh` — **new**, orchestrator + ffmpeg per-match capture.
- `recordings/` — **new** output folder.
- (No change needed to `cam_helper_probe.zss`; it already frames for 9:16.)

## Content prerequisite (note, not a blocker)

`data/select.def` currently lists only `kfm` variants, so random matchups are
kfm-vs-kfm. For varied videos, add more characters to `chars/` + `select.def`.
The pipeline works regardless of roster size.

## Verification

1. **Loop, manual:** add `autobattle` mode, launch engine, confirm it runs 1v1 AI matches back-to-back with HUD visible and random chars/palettes, no manual input.
2. **Status signal:** `tail -f save/autobattle_status.txt` while running — confirm `START`/`END` lines with correct char names and winner.
3. **Auto-start:** `touch save/autobattle.on`, launch binary, confirm it enters the loop with no menu.
4. **Recording:** run `scripts/autobattle_record.sh`; confirm one `recordings/<clipid>_<p1>_vs_<p2>.mp4` per match, 1080×1920, fighters centered (cam helper), HUD visible, clean cut at match boundaries.
5. **Clip length:** confirm a typical clip fits Shorts length; tune round timer/count if not.
