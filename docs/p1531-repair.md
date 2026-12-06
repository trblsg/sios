# Rev15.2.11 validation

User visually confirmed seven Rev15.2.10 OFF/ON cycles without black bands. Keep panel path, boot arguments and XNU pin unchanged.

Build installer branch fix/s9-p1531-installer, kernel_ref s9/p15-2-11-cool-workloads, exact kernel lock tools/p1531-kernel.sha. New CI workflow, not a rerun of an older SHA. Wait for native build/fixtures to succeed before flashing.

Prepare a cool, awake Home screen, fixed brightness, temporarily prevent automatic lock during awake tests, close PuTTY. Back up before flashing and before optional scratch writes.

    powershell -ExecutionPolicy Bypass -File .\s9-rev1531-auto.ps1 -Port COM125 -Integrated -MaxCycles 12 -IncludeIrq

Opt-in scratch read/write A/B/A (96 x 16 KiB logical writes plus filesystem overhead):

    powershell -ExecutionPolicy Bypass -File .\s9-rev1531-auto.ps1 -Port COM125 -Integrated -MaxCycles 12 -IncludeIrq -IncludeScratch

Awake only APFS:

    powershell -ExecutionPolicy Bypass -File .\s9-rev1531-auto.ps1 -Port COM125 -AwakeOnly

Awake only IRQ read/scratch, no APFS repeat:

    powershell -ExecutionPolicy Bypass -File .\s9-rev1531-auto.ps1 -Port COM125 -AwakeOnly -IncludeIrq -SkipAwakeApfs -IncludeScratch

Cool admission is strict. If a safe skip is reported, cool device and run only missing awake module without reflashing. Never retry an uncertain/claimed failure automatically. If transport or rollback is uncertain, retain raw logs and recover safely. Integrated runs 00-awake then normal baseline, A/B/A VarCoord twice; no repeated IRQ read windows after warm OFF cycles. ResumeStock does not claim fresh awake evidence. MaxCycles remains a baseline cap, not total count.

Retain 00-awake/awake-summary.json, work-*.json, raw serial logs, all result.json, integrated.json and performance-summary.json. Checkpoint saved after every phase, including safe skips and early stops. Confirm panel visually separately; no automatic optical pass. Scan dry-run counters and FPS witnesses are not power or causal evidence. USB input measurement remains separate (-UsbMeter with external meter).
