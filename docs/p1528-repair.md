# Rev15.2.8 paired qualification build

Installer fix/s9-p1528-installer; kernel_ref s9/p15-2-8-qualified-performance. Keep the Rev15.2.7 boot args and XNU pin. The kernel commit is pinned in tools/p1528-kernel.sha. Operator confirmed no visible black bands throughout the 26-cycle Rev15.2.7 run; preserve the original host-only records and unchanged panel wake path. This does not qualify low DISP.

After backup and a successful paired native build, flash the paired image, boot fresh, verify p1528_revision=1528, prepare unlocked awake Home Screen, close PuTTY.

```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1528-auto.ps1 -Port COM125 -Integrated -MaxCycles 12 -IncludeIrq
```

19 planned independent phases excluding initial stock, 23 with IRQ50/100, plus 2 optional worker controls. MaxCycles limits initial stock only; actual phases may be prerequisite-skipped. IRQ250 remains a separate explicit option. Default 120s OFF, 16s wake. No prior ResumeStock report reused. For each IRQ candidate, compare 18 fixed read requests (3 locations x 6 rounds) before/apply/after rollback; content fingerprints must match. Save timed files, histogram deltas, and raw serial. Percentile upper bounds include concurrent controller I/O and do not prove write integrity or matched OFF workload. APFS reports means and medians for each leg, still fixed-probe only. Separate manual -UsbMeter measurements; no watts inferred from CPU counts. Actual lower clock ladder remains separate with -DispLadder -VisualReview, never unattended optical approval.

Ordinary CPU retry 5s is distinguished from cooldown fresh retry 8s; native cooldown stable generation 3s unchanged. Country readback refresh piggybacks on existing successful scans, exact match only; actual mismatched firmware country is unresolved. No daemon suppression, var_sync changes, GL hash skip, PSCI or zero-copy policy changes. No native or hardware qualification claimed by host mocks. Exit 2 indicates incomplete requested evidence; uncertain ACK/rollback stops.
