# P1572 / 15.2.52 paired smoke

Installer fix/s9-p1572-installer; kernel s9/p15-2-52-bo-batch, locked by tools/p1572-kernel.sha. Same boot arguments as P1571 (c68=1 only), metal=true, fps=false, tweaks=true, time_limit=0, SYSTEM. New workflow, not rerun of an old pinned build.

After native kernel/Mesa success, use tools/s9-rev1572-auto.ps1:
powershell -ExecutionPolicy Bypass -File .\s9-rev1572-auto.ps1 -Port COM125

Cool device, supervised. No navigation, no device writes, no bypass of stop guard; return to safe recovery after observation. Preserve serial.log and charger-protect.json. P1572 batches validated private WC BO mappings, retains per-page checks/flush and unchanged publication/rollback, extends lower-only dual cap to 450 s, corrects premature demand-retry closure while keeping original admission conditions. Backend records most costly OTHER selector, and stage timing. No new charging permission or zero-copy. Compare P1571 temperatures and actual rate with initial conditions, pages/batches and CREATE_BO wall time; no claim of physical performance based on fixtures. Prior branches remain rollback pair.
