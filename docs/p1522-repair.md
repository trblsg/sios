# Rev15.2.2 paired S9 candidate

Installer: fix/s9-p1522-installer. Kernel: s9/p15-2-2-integrated-qualification. Exact source lock in tools/p1522-kernel.sha; XNU unchanged. Reuse successful Rev1521 boot arguments; no p1522 boot controls.

Run tools/s9-rev1522-auto.ps1 -Port COM125 after boot, unlocked Home Screen, PuTTY closed. Default four cycles, 110s OFF, 12s post-wake observation; -MaxCycles 1..12. A new boot must qualify Auto and both 20ms pulses before hold ladder 200MHz 5/20/60s then 134MHz 5/20/60s. One visual review each, no skipping steps. Continue same boot if exit2; exit1 stop. No blind retry. -NoDispHold stops after pulse qualification; -NoDispPilot omits all DISP tests. Holds are isolated, Auto starts after stock restore. A failed or interrupted hold does not qualify.

Separate optional runtime experiments (default disabled, not boot optimization):
- -MaxCycles 1 -NoDispPilot -UfsIrqSpin 100 (50/250 also allowed). Backup before storage test. Native build required; IRQ observation not data integrity proof.
- -MaxCycles 1 -NoDispPilot -GlTimingStride 256 (16 also allowed). Timing counters sampled, actual hash unchanged.
- -MaxCycles 1 -NoDispPilot -GlExact (existing exact snapshot policy1, no mode2).
Do not combine experiments for A/B. Successful trial restores settings with readback; on uncertainty stops without retry. Reboot after incomplete experiment if needed. -PostWakeSeconds 0 for matched baseline when appropriate.

See kernel docs/s9-p1522.md for scope and deferred modules. Host tests and source checks do not establish hardware safety or performance. No new DMA64/direct PRDT, APFS changes, composite DISP ownership or physical PSCI.
