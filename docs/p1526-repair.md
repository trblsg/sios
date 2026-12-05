# Rev15.2.6 paired build

Installer fix/s9-p1526-installer, kernel_ref s9/p15-2-6-retained-controls. Same boot arguments and XNU pin as Rev15.2.5. New build/flash required. Do not resume the incomplete old boot or reuse Rev1525 reports.

Prepare unlocked awake Home Screen, close PuTTY. Run:

```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1526-auto.ps1 -Port COM125 -Integrated -MaxCycles 12
```

Add -IncludeIrq only after backup for independent IRQ100 test. No Y/N except explicit optical ladder. Default 120s OFF; MaxCycles bounds initial baseline only. Warm repeat trials conditional on preceding stock thermal blocking. Worker20/60 use retained endpoint, Stock400 controls still require NORMAL, actual lower clocks require separate visual review and stock prerequisites. Return 2 means requested evidence incomplete. On uncertain ACK or failed restore stop without retry. Send all reports including gl-epochs.json, APFS benchmark JSON, raw serial and cooldown fields. No claims of physical power reduction based on software counters.
