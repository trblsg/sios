# Rev15.2.3 integrated qualification

Kernel branch: s9/p15-2-3-integrated-performance, exact commit in tools/p1523-kernel.sha. Installer branch: fix/s9-p1523-installer. XNU pin unchanged, boot arguments unchanged from working Rev15.2.2. Do not reuse a failed/interrupted boot or force qualification bits.

After building and flashing, leave phone awake and unlocked on Home Screen, close PuTTY, and run in interactive Windows PowerShell 5.1:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\s9-rev1523-auto.ps1 -Port COM125 -Integrated -MaxCycles 12
```

Ladder: stage5 baseline, both DISP pulses, 200 MHz 5/20/60 s holds and 134 MHz 5/20/60 s holds. Each reviewed wake is separate. Then same-boot A/B/A (shared stock windows): retry 750ms, GL timing 256, GL exact snapshot, sealed APFS cursor. Each candidate is isolated; controls read back to stock. No combined candidate or unqualified clock writes. Leave screen on at least 16s after wake; review visual result as requested. Natural activity may not exercise every candidate; exit 2 means incomplete evidence, not qualification.

Optional add `-IncludeIrq` to Integrated only if backed up and willing to test the existing IRQ path. It runs IRQ spin100 separately, compares native read-only fingerprints of three fixed SYSTEM ranges before, during and after, and requires rollback. These sampled reads are not proof of write safety or whole-device integrity. Stop on uncertainty, do not resend writes.

Default without -Integrated runs the isolated DISP ladder only. For individual opt-ins use -NoDispPilot -MaxCycles 1 with one of -UfsQuietMs 750, -UfsQuietMs 1000, -GlTimingStride 256, -GlExact, -ApfsCursor, or -UfsIrqSpin 100. Raw output stored under rev1523-*; Integrated also writes integrated.json. Return the whole report tree. No physical device qualification or native compile is claimed by host mocks.

Deferred: composite DISP, direct DMA/PRDT, APFS write concurrency, unsafe IOSurface changes, Metal/Panfrost shader cache changes, peripheral event idle, physical PSCI and unqualified bus/domain changes.
