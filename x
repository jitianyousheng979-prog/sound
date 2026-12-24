#!/bin/bash
# 使い方: x [待ち秒数] [音量] [音量固定の秒数(最大5)]
# 身内向けのいたずら用（macOS専用）。Ctrl+C で中断できます
wait_sec=${1:-30}
vol=${2:-40}
lock_sec=${3:-3}
[ "$lock_sec" -gt 5 ] && lock_sec=5

d=$(mktemp -d) || exit 1
f="$d/sound.mp3"
v=""
m=""
p=""

cleanup() {
  [ -n "$p" ] && kill "$p" 2>/dev/null
  [[ "$v" =~ ^[0-9]+$ ]] && osascript -e "set volume output volume $v" 2>/dev/null
  [ "$m" = "true" ] && osascript -e "set volume output muted true" 2>/dev/null
  rm -rf "$d"
}
trap cleanup EXIT
trap "exit 1" INT

curl -fsSL "https://raw.githubusercontent.com/jitianyousheng979-prog/sound/main/sound.mp3" -o "$f" || exit 1
printf "\033[H\033[2J"
caffeinate -i sleep "$wait_sec"

# 再生直前の音量とミュート状態を控える
v=$(osascript -e "output volume of (get volume settings)")
m=$(osascript -e "output muted of (get volume settings)")
osascript -e "set volume without output muted" -e "set volume output volume $vol"

# 再生しながら、最初の数秒だけ音量を固定する
afplay "$f" &
p=$!
end=$((SECONDS + lock_sec))
while kill -0 "$p" 2>/dev/null && [ "$SECONDS" -lt "$end" ]; do
  osascript -e "set volume without output muted" -e "set volume output volume $vol"
  sleep 0.2
done
wait "$p"
