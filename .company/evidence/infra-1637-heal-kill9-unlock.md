# Evidencia INFRA-1640 — infra-1637-heal-kill9-unlock

- Comando: `bash tests/run-tests.sh`
- Dónde corrió: Mac real `mac-casa` (macOS 27.2.1, arm64, GNU bash 5.3.9), checkout de la rama en `~/tmp/opsafe-tests-INFRA-1640`. La suite es macOS-only (`stat -f`, `pgrep -f`); el job `tests` de `.github/workflows/tests.yml` (macos-latest) es la verificación definitiva en CI (C3).
- Resultado: **PASS — 45 checks, 0 fallos**.

## Salida completa

```
op-safe tests — script under test: /Users/usuario/tmp/opsafe-tests-INFRA-1640/tests/../bin/op-safe
healthy op: no heal, value passes through, exit 0
  ok    exit code
  ok    no heal attempted
  ok    stdout passed straight through
  ok    logged as ok
bridge error: heals once (via SIGTERM) and the retry succeeds
  ok    exit code
  ok    one heal (osascript + open)
  ok    retry succeeded
  ok    heal found the app pid
  ok    osascript quit detected as ineffective (SIGTERM sent by force_quit)
  ok    app really restarted (new pid)
  ok    value still passed through
hanging op: bounded by OP_SAFE_OP_TIMEOUT, healed, exit 124
  ok    exit code
  ok    classified as timeout
  ok    a hang is healed too
ordinary op error: no heal, no retry, exit code passed through
  ok    exit code
  ok    no heal attempted
  ok    classified as none
dismissed prompt: no heal (a human has to approve it)
  ok    exit code
  ok    no heal attempted
  ok    classified as prompt_pending
a heal that does not restart the app is reported, not pretended
  ok    exit code
  ok    ineffective heal logged
  ok    app pid did not change
C1 deaf app (traps SIGTERM): heal escalates to kill -9 and relaunches with a new pid
  ok    C1 exit code (retry after the heal succeeds)
  ok    C1 escalation to SIGKILL logged
  ok    C1 heal complete logged as pid X -> Y
  ok    C1 logged X is the deaf pid
  ok    C1 logged Y differs from X
  ok    C1 old deaf pid fails kill -0
  ok    C1 logged new pid Y is the live app
  ok    C1 one heal (osascript + open)
C1b watchdog (real bin/1password-bridge-heal.sh via env seams): same TERM->KILL escalation
  ok    C1b watchdog exit code
  ok    C1b deaf flag detected
  ok    C1b escalation to SIGKILL logged
  ok    C1b old deaf pid fails kill -0
  ok    C1b watchdog relaunched (log)
  ok    C1b one heal (osascript + open)
C2 unlock_required: verified heal + op still 'authorization timeout' -> exit 77, no further heal
  ok    C2 exit code 77 (unlock_required)
  ok    C2 77 differs from bridge_error passthrough (op's own code)
  ok    C2 logged pattern=unlock_required
  ok    C2 exactly one heal (osascript + open)
  ok    C2 no second heal after the exit
cooldown: a burst of failures heals once, not once per call
  ok    3 failing calls -> 1 heal
  ok    2 heals skipped by cooldown
  ok    same op failure with an unverified heal keeps op's code 1, not 77

ALL PASS
```

## Por criterio

- **C1** (escalación + kill -9 en `heal_bridge`): bloque `C1 deaf app` — fixture sordo (`ln -s /bin/bash "$T/deafapp"`, `trap "" TERM`), escalación a SIGKILL en el log, `heal complete ... pid X -> Y` con X = pid sordo e Y != X y vivo, viejo falla `kill -0`, `open` invocado (HEALS=2), retry OK (exit 0). 8/8 ok.
- **C1b** (watchdog real con costuras): bloque `C1b` — `bin/1password-bridge-heal.sh` invocado con `OP_SAFE_APP_BIN`/`OP_SAFE_APP_NAME`/`OP_SAFE_LOG_FILE` sobre el mismo fixture: detecta el flag, escala a SIGKILL, el viejo muere, relanza, HEALS=2, exit 0. 6/6 ok.
- **C2** (`unlock_required`): bloque `C2` — `op` falla siempre con `authorization timeout`, fakeapp relanzado limpio (sin `--just-updated`): `exit 77`, `77 !=` código de `bridge_error` (el burst demuestra que sin heal verificado el código sigue siendo el de `op`: 1), log `pattern=unlock_required`, HEALS==2 (exactamente un heal), sin heal tras la salida. 5/5 ok.
- **C3** (CI): `.github/workflows/tests.yml` job `tests` en `macos-latest` ejecutando `tests/run-tests.sh` sobre el head de la PR; verde = prueba definitiva. `pr-review.yml` y el reutilizable de la org intactos.
