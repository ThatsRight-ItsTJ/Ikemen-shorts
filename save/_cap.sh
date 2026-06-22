#!/usr/bin/env bash
# helper: launch autobattle, move window to top-left, capture the game window via PIL
cd /home/tj/Downloads/Ikemen_GO-dev-linux
OUT="${1:-save/_cap.png}"
: > save/autobattle_status.txt; touch save/autobattle.on
nohup timeout 45 ./Ikemen_GO_Linux > save/autobattle_test.log 2>&1 &
for i in $(seq 1 30); do grep -q '^START' save/autobattle_status.txt 2>/dev/null && break; sleep 1; done
WIN=$(wmctrl -l | grep -E "Ikemen GO$" | awk '{print $1}')
wmctrl -i -r "$WIN" -e 0,0,0,540,960 2>/dev/null
sleep "${2:-10}"; wmctrl -i -a "$WIN" 2>/dev/null; sleep 0.6
python3 -c "
from PIL import ImageGrab
ImageGrab.grab(bbox=(0,0,544,1000)).save('$OUT')
print('saved $OUT')
"
pkill -x Ikemen_GO_Linux 2>/dev/null; rm -f save/autobattle.on
