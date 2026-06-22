# Ikemen GO — Auto-Battle Shorts Pipeline

A packaged [Ikemen GO](https://ikemen-engine.github.io/) build turned into an
**unattended content machine**: it runs random AI-vs-AI matches back-to-back and
records each fight as a vertical 9:16 clip for YouTube Shorts.

This repo is a **runtime distribution** — it ships the compiled `Ikemen_GO_Linux`
binary (no Go source to recompile). All custom logic lives in Lua
(`external/script/main.lua`) and the recorder script
(`scripts/autobattle_record.sh`).

---

## 1. Prerequisites

- **Linux with X11** (the recorder uses `x11grab` + `xdotool`; Wayland needs an
  XWayland session).
- **ffmpeg** and **xdotool** on your `PATH` (only required for recording, not for
  just playing):

  ```bash
  sudo apt install ffmpeg xdotool      # Debian/Ubuntu
  ```

After cloning, make sure the binary and scripts are executable:

```bash
chmod +x Ikemen_GO_Linux Ikemen_GO.command scripts/*.sh
```

---

## 2. Test run — just play the engine

Confirm the build runs at all:

```bash
./Ikemen_GO_Linux
# or, cross-platform launcher:
./Ikemen_GO.command
```

A window should open at the native **720×1280** resolution (windowed 540×960).
Use the title menu normally. Quit with `Esc` / `F4`.

---

## 3. Test run — auto-battle mode (manual, HUD visible)

This runs the looping AI matches without recording, so you can watch it work:

1. Launch `./Ikemen_GO_Linux`.
2. From the title menu go to **Random Test → Autobattle**.
3. The engine forces 1v1, picks random characters + palettes, sets both sides to
   AI, and loops matches forever with the HUD visible. No input needed.

Press `Esc` to return to the menu.

---

## 4. Test run — unattended recording (the full pipeline)

This is the end-to-end test: it launches the engine in auto-battle mode and saves
one clip per match.

```bash
./scripts/autobattle_record.sh
```

What it does:

1. Creates `save/autobattle.on` so the engine boots **straight into auto-battle**
   (no menu).
2. Launches `Ikemen_GO_Linux` in the background.
3. Finds the game window via `xdotool` and captures the 540×960 region with
   `ffmpeg`, scaling to **1080×1920 H.264**.
4. Watches `save/autobattle_status.txt` and cuts a new clip at each match
   boundary.

**Output:** clips land in `recordings/`:

- `recordings/{timestamp}_{p1}_vs_{p2}.mp4` — while a match is recording
- `recordings/{timestamp}_{winner}.mp4` — renamed once the match ends

Check results:

```bash
ls -lh recordings/
```

**Stop the run:** press `Ctrl+C` in the terminal. The script's cleanup handler
kills ffmpeg + the engine and removes the `save/autobattle.on` sentinel.

> The status file uses simple `START`/`END` lines, e.g.
> `START 2026-06-09_18h56m23s Ryu vs Ken` / `END 2026-06-09_18h56m23s winner=Ryu`.

---

## 5. Tuning

- **Clip length:** keep matches short (single round / short round timer) via
  `save/config.ini` (`Round.time`, `Match.Wins`) so clips fit Shorts length.
- **Variety:** `data/select.def` drives the random roster. Out of the box it lists
  only KFM variants (kfm-vs-kfm). Add characters to `chars/` + `select.def` for
  varied matchups — the pipeline works regardless of roster size.

---

## 6. Troubleshooting

| Symptom | Fix |
| --- | --- |
| `Could not find Ikemen window` | The window didn't open in time, or you're on Wayland. Run under an X11/XWayland session; confirm `xdotool search --name Ikemen` returns an id. |
| No clip / empty mp4 | Check `ffmpeg` is installed and the capture region matches the window (default 540×960). |
| Engine boots into a loop unexpectedly | A leftover `save/autobattle.on` exists — delete it. |
| Permission denied | `chmod +x Ikemen_GO_Linux scripts/*.sh`. |

---

## License & attribution

The Ikemen GO engine is MIT-licensed; bundled screenpack/character/stage assets
carry their own (mostly Creative Commons) terms. See
[LICENSES.txt](LICENSES.txt). Engine project:
<https://github.com/ikemen-engine/Ikemen-GO>. The auto-battle loop and recorder
in this repo are the only custom additions.
