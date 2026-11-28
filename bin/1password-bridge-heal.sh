#!/usr/bin/env bash
# 1password-bridge-heal.sh: event-driven healer for 1Password FALLO 2.
# Triggered by launchd WatchPaths on Info.plist (fires on app update install).
# Waits for the update to settle, then checks whether the main process is
# still alive with --just-updated (deaf bridge) and, if so, quits+relaunches.
#
# The app paths are seams (OP_SAFE_APP_BIN/APP_NAME/LOG_FILE, same defaults
# as bin/op-safe) so the watchdog is testable against a stub app; the 30s
# settle and 20s post-relaunch waits are measured behavior, do not tune.

set -euo pipefail

LOG_FILE="${OP_SAFE_LOG_FILE:-$HOME/.claude/logs/op-safe.log}"
APP_BIN="${OP_SAFE_APP_BIN:-/Applications/1Password.app/Contents/MacOS/1Password}"
APP_NAME="${OP_SAFE_APP_NAME:-1Password}"

mkdir -p "$(dirname "$LOG_FILE")"

log() {
    printf '%s %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$*" >> "$LOG_FILE"
}

# Shared TERM→KILL escalation (force_quit), same file bin/op-safe sources.
source "$(cd "$(dirname "$0")" && pwd)/heal-lib.sh"

log "watchdog: Info.plist changed, waiting 30s for update to settle"
sleep 30

if pgrep -fl "$APP_BIN" 2>/dev/null | grep -q -- '--just-updated'; then
    log "watchdog: --just-updated flag detected, healing bridge"
    pid="$(pgrep -f "^$APP_BIN" 2>/dev/null | head -1 || true)"
    osascript -e "tell application \"$APP_NAME\" to quit" >/dev/null 2>&1 || true
    sleep 5
    # A deaf post-update app can trap SIGTERM (INFRA-1581): osascript+wait is
    # not enough, escalate through the shared force_quit before relaunching.
    force_quit "$pid" || true
    open -a "$APP_NAME"
    sleep 20
    log "watchdog: heal complete, relaunched $APP_NAME"
else
    log "watchdog: no --just-updated flag, nothing to do"
fi

exit 0
