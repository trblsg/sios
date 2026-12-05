# Rev15.2.9 paired coordinated idle
Kernel: s9/p15-2-9-coordinated-idle; exact tools/p1529-kernel.sha. XNU pin and prior boot arguments retained.
Installer: fix/s9-p1529-installer.

After successful native CI build, backup and flash, run:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1529-auto.ps1 -Port COM125 -Integrated -MaxCycles 12 -IncludeIrq
```
Close PuTTY, start awake Home, constant brightness. Baseline then planned flush A/B/A twice, qualified root APFS A/B/A, IRQ100 A/B/A (9 planned phases with IRQ, plus initial stock cycles; MaxCycles limits initial stock). Skips possible on prerequisites. Prior stock DISP, GL exact, native quiet and warm repeats omitted by default. Existing independent standalone modes retained; lower DISP still separate explicit visual trial.
VarCoord requests stock 5s flush policy, never alters sync/F_FULLFSYNC or bypasses native guards. Accepted hint is not hardware restore-before-I/O proof. Compare floor598, backoff, hot, exact planned stops/restores; no performance guarantee.
APFS mode3 qualifies only fixed root RO Frameworks/PrivateFrameworks, two interleaved streams, A/B/A checks, fresh generation identity. Candidate mismatches stop and rollback. Mode2 probe-only retained; no qualification of writable or arbitrary unsealed volume.
IRQ100 timed reads: 60 per leg; histogram validation and preservation; separate manually invoked /bin/p1529_ufs_verify 0 or 100 (already selected mode, no automatic write workload), 32 x 16KiB scratch file with full flush and reopened readback. Backup first. Not power-loss proof. Return IRQ to 0 through guarded controls. External meter -UsbMeter only in standalone manual phases.
Retain integrated.json, performance-summary.json, apfs-qualified.json, per-phase timed windows, wake names, serial logs and power files. Source tests and host mocks are not native/device qualification. No hash skip, daemon suppression, new locale authority, native bypass or floor hold enabled.
