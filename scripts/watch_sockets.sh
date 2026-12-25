#!/bin/bash
# M9.6: samples the internet sockets of the running app and widget processes once a second until killed.
# Usage: scripts/watch_sockets.sh <log>   One line per sample: "<app processes> <internet sockets>", sockets follow.
while true; do
  pids="$(pgrep -f 'Eingelaufen\.app/(Eingelaufen|PlugIns/EingelaufenWidgets\.appex)' | paste -sd, -)"
  if [ -n "$pids" ]; then
    sockets="$(lsof -nP -a -p "$pids" -i 2>/dev/null | tail -n +2)"
    echo "$(echo "$pids" | tr , '\n' | wc -l | tr -d ' ') $(printf '%s' "$sockets" | grep -c .)" >> "$1"
    [ -z "$sockets" ] || printf '%s\n' "$sockets" >> "$1"
  fi
  sleep 1
done
