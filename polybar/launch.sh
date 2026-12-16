#!/bin/bash
killall -q polybar
while pgrep -u $UID -x polybar >/dev/null; do sleep 1; done
setsid -f polybar example >> /tmp/polybar.log 2>&1
