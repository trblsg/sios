# P1551 source input / Rev15.2.31
Installer fix/s9-p1551-installer, kernel s9/p15-2-31-source-input. Pin tools/p1551-kernel.sha. Replace c50=1 with c51=1, keep remaining verified boot arguments; no combined c46/c47/c48/c49/c50/w43/i37/max77705_wdt. c50 restores P1550.

First real input-only 900mA lease code, not a forced current. Exact confirmed BC82 + coherent valid sink CC + fresh source, USB generation, wired selection, battery/thermal/fault, WDT witnesses and three matching samples; one verified increase, at most600s per boot, nominal250ms monitor while active, conservative <=475mA verified rollback on loss/expiry. Charge remains inherited <=450mA. No automatic restart/raise after rollback, no PD/AFC or mode change. Current hub's observed CC00/08 (and earlier71/08) is contradictory and **will remain blocked if unchanged**, despite BC82. No proof of current entitlement or observed 900mA yet. Polling cannot guarantee atomic source disconnect response. If rollback fault, actual limit unknown, disconnect USB if safe; no further commands. P1550 optimizations retained, original full hash loop restored because unroll gain was unproven. No unsafe zero-copy or unproven backboardd service changes.

Optional single passive smoke when naturally cool:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1551-auto.ps1 -Port COM125
```
Close PuTTY, ordinary awake Home. No manual replug/stress/forced flush/panel test, no host writes. 30s default, serial.log and source-input.json. INPUT_900_REGISTER_VERIFIED means programmed limit, not meter reading. BLOCKED_CC_NOT_COHERENT means source not qualified; do not repeat same test just to force admission. INPUT_LEASE_CLOSED_ROLLBACK_VERIFIED confirms register <=475 not actual current. Thermal or hardware faults stop. Native build and on-device source/rollback not yet confirmed.
