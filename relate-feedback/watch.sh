#!/bin/bash
# watch.sh LIMIT_MB SECONDS cmd...   runs cmd, kills it (and its children) if their RSS passes LIMIT_MB
# or it runs past SECONDS of wall-clock time. Python runs unbuffered so a killed run still shows its output.
lim=$1; secs=$2; shift 2
export PYTHONUNBUFFERED=1
"$@" & pid=$!; peak=0; start=$(date +%s)
kill_all() { pkill -P $pid 2>/dev/null; kill $pid 2>/dev/null; }
while kill -0 $pid 2>/dev/null; do
  rss=$(( $(ps -o rss= -p $pid 2>/dev/null || echo 0) / 1024 ))
  for c in $(pgrep -P $pid); do rss=$(( rss + $(ps -o rss= -p $c 2>/dev/null || echo 0) / 1024 )); done
  [ $rss -gt $peak ] && peak=$rss
  if [ $rss -gt $lim ]; then kill_all; echo "KILLED at ${rss} MB"; break; fi
  if [ $(( $(date +%s) - start )) -ge $secs ]; then kill_all; echo "KILLED after ${secs}s"; break; fi
  sleep 0.2
done; wait $pid 2>/dev/null; echo "peak RSS ~${peak} MB, $(( $(date +%s) - start ))s"
