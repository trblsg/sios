# P1582 / Rev15.2.62
Paired workflow fix/s9-p1582-installer; kernel s9/p15-2-62-backing-lock, pinned tools/p1582-kernel.sha. Same P1581 boot args c68=1, metal=true fps=false tweaks=true time_limit=0 SYSTEM.
After native build/flash:
powershell -ExecutionPolicy Bypass -File .\s9-rev1582-auto.ps1 -Port COM125
Cool supervised Home Screen, no navigation or new writes. Inspect p1582IobmdFirst/Mid and lifetimeWatch.iobmd (first32 exact 32MiB shared WC allocations: count/success/fail, allocation/prefetch/descriptor/DMA/total ticks); p1582JobLockFirst/Mid and lifetimeWatch.jobLock (hold count/ticks/max/wait count/ticks sampled class), p1582ContextRows. Existing P1581 cache109–114 and CC handoff retained. If possible independent cool reboot of same image retaining shader cache, not just reconnect; compare stage75/76/79/80/99/110/111/112. Startup drain500–1500ms; first read still timeout5000 and no retry. No thermal/charging benefit assumed, preserve guard stops.
