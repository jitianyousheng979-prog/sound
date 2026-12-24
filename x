#!/bin/bash
# 使い方: x [待ち秒数] [目標音量] [フェード秒数] [固定秒数]
# 身内向けのサプライズ用（macOS専用・許可を得た相手に）。Ctrl+C で中断できます。
# ミュート/低音量でも、再生開始で目標音量まで上がり、指定秒だけ固定します。
wait_sec=${1:-30}
vol=${2:-40}
fade_sec=${3:-2}
lock_sec=${4:-6}

# 安全のための範囲チェック
[ "$fade_sec" -lt 1 ] && fade_sec=1
[ "$fade_sec" -gt 5 ] && fade_sec=5
[ "$lock_sec" -lt 0 ] && lock_sec=0
[ "$lock_sec" -gt 10 ] && lock_sec=10
[ "$vol" -gt 85 ] && vol=85      # 固定中に耳を痛めないための上限
[ "$vol" -lt 0 ] && vol=0

d=$(mktemp -d) || exit 1
f="$d/sound.mp3"
v=""; m=""; p=""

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

# 元の音量とミュート状態を控える
v=$(osascript -e "output volume of (get volume settings)")
m=$(osascript -e "output muted of (get volume settings)")

# いったん0に落としてからミュート解除（不意打ちの爆音を防ぐ）
osascript -e "set volume output volume 0" -e "set volume without output muted"

afplay "$f" &
p=$!

# 0 → 目標音量へ フェードイン
steps=$(( fade_sec * 5 )); i=1
while [ "$i" -le "$steps" ] && kill -0 "$p" 2>/dev/null; do
  cur=$(( vol * i / steps ))
  osascript -e "set volume output volume $cur"
  sleep 0.2; i=$(( i + 1 ))
done

# ここから lock_sec 秒だけ固定（下げても戻る）
end=$(( SECONDS + lock_sec ))
while [ "$SECONDS" -lt "$end" ] && kill -0 "$p" 2>/dev/null; do
  osascript -e "set volume without output muted" -e "set volume output volume $vol"
  sleep 0.2
done
# 固定おわり。以降は相手が自由に下げられる
wait "$p"
