# Ikemen GO Auto-Battle Shorts Pipeline - Implementation Complete

## What Was Implemented

### Stage 1: Auto-battle Loop (Engine / Lua)

The engine now supports unattended 1v1 AI matches with HUD visible:

- **`main.f_autobattle()`** function (main.lua:3272-3311): 
  - Random character/palette selection with unique palette detection
  - Forced 1v1 with both sides AI (level 8)
  - Watch mode (HUD visible)
  - Status file signaling for external recording

- **Mode table entry** (main.lua:1941-1946):
  - Registered as 'autobattle' menu option
  - Returns `main.f_autobattle` function

- **Boot check** (main.lua:3779-3787):
  - Automatically enters autobattle loop if `save/autobattle.on` exists
  - Skips title menu when enabled
  - Restores title state when loop exits

### Stage 2: Recording (External Bash + ffmpeg)

**`scripts/autobattle_record.sh`**: Orchestrates the recording pipeline

Features:
- Creates `save/autobattle.on` trigger file
- Launches Ikemen_GO_Linux in background
- Resolves window geometry via xdotool (540×960)
- Polls `save/autobattle_status.txt` for match boundaries
- Spawns ffmpeg x11grab on START signal
- Stops and renames clip on END signal
- Outputs to `recordings/` in 1080×1920 H.264 format

**Output structure**:
- `recordings/{timestamp}_{player1}_vs_{player2}.mp4` (during match)
- `recordings/{timestamp}_{winner}.mp4` (after completion)

### Supporting Files

- `recordings/` directory: Auto-generated video clips (1080×1920, 60fps)
- `save/autobattle_status.txt`: Status file with START/END lines
- `save/autobattle.on`: Trigger file (create to enable autobattle mode)

## Usage

### Manual Mode (select from menu)
1. Launch `./Ikemen_GO_Linux`
2. Navigate to `Random Test` → `Autobattle` in the menu

### Unattended Mode (automated recording)
```bash
# Terminal 1: Start the recorder
./scripts/autobattle_record.sh

# Wait for clips to appear in recordings/
ls -lh recordings/
```

The engine will automatically enter autobattle mode and generate clips.

## Status File Format

```
START 2026-06-09_18h56m23s Ryu vs Ken
END 2026-06-09_18h56m23s winner=Ryu
```

## Current Limitations

- `data/select.def` only lists KFM variants (kfm-vs-kmf matches)
- No YouTube upload functionality yet (Stage 3 deferred)
- No audio capture (can be added with `-f pulse`)

## Next Steps

1. **Add more characters** to `chars/` + `data/select.def` for varied matchups
2. **Tune round timer** in `options.lua` or `save/config.ini` for Shorts length
3. **Implement Stage 3**: YouTube upload with YouTube Data API v3

## Files Modified/Created

### Modified
- `external/script/main.lua`: Added f_autobattle(), mode entry, boot check

### Created
- `scripts/autobattle_record.sh`: Recording orchestrator
- `recordings/`: Output directory
- `recordings/README.md`: Documentation
- `save/autobattle_status.txt`: Status file template

All changes are non-intrusive and can be disabled by removing `save/autobattle.on`.
