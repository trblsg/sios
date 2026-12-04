# Rev15.2.5 paired build

- Installer: fix/s9-p1525-installer
- Kernel: s9/p15-2-5-bounded-cooldown
- Preserve all prior Rev15.2.4 boot args and XNU pin; do not add p1525 boot arguments.
- New kernel/installer required; previous baseline reports cannot be used for ResumeStock.

Run after flash, on Home Screen, PuTTY closed:

```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1525-auto.ps1 -Port COM125 -Integrated -MaxCycles 12
```

Default OFF 120 s; MaxCycles limits initial stock phase, not number of all integrated phases. Integrated schedules separate stock, BASE+LITTLE598, BASE+ABOX, UFS750 (requires recent stock active floor witness), GL256, GL exact, APFS fixed read-only probe, worker-only20/60, then stock400 controls. A/B/A stock comparisons between candidates. IRQ remains opt-in with backup via -IncludeIrq. Stage5 and prior ABOX qualification are mandatory for corresponding cooldown. No artificial qualification. Exit 2 is incomplete requested evidence; unexpected fault/uncertain ACK stops without automatic retry.

Reports: integrated.json, gl-epochs.json (late raw epoch rows with source phase), each cycle serial.log, wake-cpu.txt, wake-task.txt, platform-before/after, module.json, APFS fingerprints. Send full directory. Do not retry a timeout on the same uncertain cycle.

Existing low DISP ladder remains separate with explicit visual review; successful worker-only controls do not satisfy stock400 prerequisites.
