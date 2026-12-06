# Rev15.2.10 validation

Build installer branch fix/s9-p1530-installer with kernel ref s9/p15-2-10-bounded-hints and the unchanged Rev15.2.9 boot arguments. Exact source lock: tools/p1530-kernel.sha. Start a new workflow on this branch, not an old job rerun.

After successful CI, flash matching build; start awake Home screen, COM125, stable USB power. Close PuTTY or other COM readers. Use Windows PowerShell 5.1:

    powershell -ExecutionPolicy Bypass -File .\s9-rev1530-auto.ps1 -Port COM125 -Integrated -MaxCycles 12 -IncludeIrq

Optional scratch write test (backup first; 96 rounds x 16 KiB logical writes plus filesystem overhead):

    powershell -ExecutionPolicy Bypass -File .\s9-rev1530-auto.ps1 -Port COM125 -Integrated -MaxCycles 12 -IncludeIrq -IncludeScratch

Baseline then two independent stock/VarCoord/stock comparisons, qualified APFS, optional IRQ100 with 60 fixed reads per leg, and optional scratch workload. No scratch by default. APFS and scratch fixed workloads only when awake and thermally admitted, otherwise not exercised. A failed or unresolved workload stops the harness, not blind retries. Never infer normal APFS hits from kernel probe. Keep raw serial logs and all JSON files, including performance-summary.json and work-*.json. Report terminal hint accounting, thermal comparison, real userland matches, scratch and scan/wake/backing evidence separately. External power meter still needed for system watts. Standalone UsbMeter mode remains separate. No thermal threshold, clock floor, panel, PSCI, wallpaper throttle, Wi-Fi scan suppression, or IOSurface hash bypass added.
