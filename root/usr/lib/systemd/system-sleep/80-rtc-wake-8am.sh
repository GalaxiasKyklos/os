#!/bin/bash
# Arm the RTC wake alarm for 08:00 before every suspend, so nyx wakes at
# 8 AM each morning regardless of when (or why) it suspended.
# Runs as root via systemd-sleep; $1 = pre|post, $2 = suspend|hibernate|...
set -u

ACTION="${1:-}"
MODE="${2:-}"

# Only act on the pre-suspend path.
[ "$ACTION" = "pre" ] || exit 0
case "$MODE" in
    suspend|hibernate) ;;
    *) exit 0 ;;
esac

RTC=/sys/class/rtc/rtc0

# Target the next 08:00: today if we're still before 8, else tomorrow.
NOW=$(date +%s)
TARGET=$(date -d 'today 08:00' +%s)
if [ "$TARGET" -le "$NOW" ]; then
    TARGET=$(date -d 'tomorrow 08:00' +%s)
fi

# The kernel refuses to overwrite a set alarm, so clear any stale one first.
echo 0 > "$RTC/wakealarm" 2>/dev/null || true
if echo "$TARGET" > "$RTC/wakealarm" 2>/dev/null; then
    logger -t rtc-wake-8am "armed wake alarm for $(date -d "@$TARGET" '+%F %T %Z')"
else
    logger -t rtc-wake-8am -p user.err "failed to arm wake alarm for $(date -d "@$TARGET" '+%F %T %Z')"
fi

exit 0