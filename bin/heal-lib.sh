#!/usr/bin/env bash
# heal-lib.sh: shared TERM→KILL escalation for the 1Password bridge heal.
#
# Sourced (never executed) by bin/op-safe (heal_bridge) and by
# bin/1password-bridge-heal.sh (the watchdog). Requires only a `log` function
# in the caller. Definitions only: sourcing this file does nothing.
#
# Why it exists (INFRA-1581/INFRA-1637): after an auto-update the 1Password
# main process can be deaf AND immune to SIGTERM (it traps the signal), so
# "osascript quit + SIGTERM" leaves it alive and the bridge stays broken.
# The escalation must therefore be bounded and verified, and both heal routes
# must share one implementation, not two copies that drift.

# force_quit <pid>: SIGTERM, wait up to 5x1s with kill -0; if the process is
# still alive, log the escalation, SIGKILL it, and wait up to 5x1s again.
# Returns 0 when the pid is gone, 1 if it somehow survived SIGKILL.
force_quit() {
    local pid="$1" attempt
    [ -n "$pid" ] || return 0
    kill -0 "$pid" 2>/dev/null || return 0
    kill -TERM "$pid" 2>/dev/null || true
    log "sending SIGTERM to pid ${pid}"
    for attempt in 1 2 3 4 5; do
        kill -0 "$pid" 2>/dev/null || return 0
        sleep 1
    done
    if kill -0 "$pid" 2>/dev/null; then
        log "pid ${pid} ignored SIGTERM; escalating to SIGKILL"
        kill -9 "$pid" 2>/dev/null || true
        for attempt in 1 2 3 4 5; do
            kill -0 "$pid" 2>/dev/null || return 0
            sleep 1
        done
        log "pid ${pid} survived SIGKILL"
        return 1
    fi
    return 0
}
