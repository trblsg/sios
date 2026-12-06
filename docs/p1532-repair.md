# Rev15.2.12 validation

Installer fix/s9-p1532-installer, kernel_ref s9/p15-2-12-scan-history, tools/p1532-kernel.sha exact lock. Same boot args and XNU pin. Run a new CI build, flash only after native gates succeed.

Prepare awake Home, fixed brightness, USB stable, close PuTTY. Avoid another reboot merely to cool. Back up before flashing or scratch writes.

    powershell -ExecutionPolicy Bypass -File .\s9-rev1532-auto.ps1 -Port COM125 -Integrated -MaxCycles 12 -CoolFirst -CoolWaitSeconds 120 -IncludeIrq -IncludeScratch

Omit IncludeScratch for read-only fixed samples. CoolFirst is explicit: one existing reviewed stock OFF/ON cycle at 120s, then awake work. No new panel commands. Do not combine with manual/visual/fresh-only/resume modes. If thermal headroom not met, record safe skip and continue independent stock observations. No VarCoord candidate by default; IncludeVarCoord opts into prior two A/B/A trials.

    powershell -ExecutionPolicy Bypass -File .\s9-rev1532-auto.ps1 -Port COM125 -AwakeOnly -CoolFirst -CoolWaitSeconds 120

    powershell -ExecutionPolicy Bypass -File .\s9-rev1532-auto.ps1 -Port COM125 -AwakeOnly -CoolFirst -CoolWaitSeconds 120 -IncludeIrq -SkipAwakeApfs -IncludeScratch

Use only missing module, do not retry a claimed/uncertain failure. Capture 00-cool-stock (if requested), 00-awake/awake-summary.json, p1532-before/after.txt, all work JSON, per-cycle p1532-wifi-rows.txt, result.json, raw serial and performance-summary. Match scan row/timing by serial+epoch; do not infer reuse or RF duty. Boot task names are live identity only. Loader ownership and native wait counters are distinct from CPU0 utilization. Use separate -UsbMeter for external input watts, no claims without measurements. Confirm no black bands visually.
