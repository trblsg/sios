# Rev15.2.7 paired build

Installer fix/s9-p1527-installer; kernel_ref s9/p15-2-7-fresh-lease. Same XNU pin and boot args as Rev15.2.6. Flash the new paired build, verify p1527_revision=1527, prepare unlocked awake Home Screen, close PuTTY. Default 120s OFF and 16s wake; 19 planned independent phases excluding initial stock (25 with IRQ, plus 2 optional worker repeats). Some phases are prerequisite-skipped. MaxCycles limits initial stock only.

```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1527-auto.ps1 -Port COM125 -Integrated -MaxCycles 12
```

After data backup, add -IncludeIrq to qualify 50/100/250 separately. Add -IncludeWorkerControls only if repeating already demonstrated 20/60 controls is required. Actual low clock ladder remains separate with -DispLadder -VisualReview; never unattended optical approval. Stock400 controls are first after initial Stage5, still NORMAL only. No previous ResumeStock report reused. Exit 2 means missing requested evidence, not necessarily failure; uncertain ACK/restore stops. Send full report including performance-summary.json, gl-epochs.json, owner-pages.txt, APFS benchmark files and raw serial. Native retry stays within original 60s; no change to flush durability.
