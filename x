#!/bin/bash
# 使い方: x [待ち秒数] [音量]
wait_sec=${1:-30}
vol=${2:-100}
f=/tmp/sound.mp3
v=$(osascript -e "output volume of (get volume settings)")

cleanup() {
  osascript -e "set volume output volume $v" 2>/dev/null
  rm -f "$f"
}
trap cleanup EXIT
trap "exit 1" INT

curl -fsSL "https://raw.githubusercontent.com/jitianyousheng979-prog/sound/main/sound.mp3" -o "$f" || exit 1
printf "\033[H\033[2J\033[3J"
caffeinate -i sleep "$wait_sec"
osascript -e "set volume without output muted" -e "set volume output volume $vol"
afplay "$f"
