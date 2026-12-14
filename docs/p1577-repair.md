# P1577 / Rev15.2.57
Paired installer fix/s9-p1577-installer, kernel s9/p15-2-57-reactivation pinned tools/p1577-kernel.sha. Same c68=1 boot args, metal=true fps=false tweaks=true time_limit=0 SYSTEM. Start new workflow.
After successful native build/flash, supervised cool device:
powershell -ExecutionPolicy Bypass -File .\s9-rev1577-auto.ps1 -Port COM125
No navigation or new writes; stop/recover safely, retain serial.log and charger-protect.json. Verify BIG858MHz in325–400s, LITTLE1053 stock restore, compare physical OPP and temperature/burst timing with P1576. Existing cap restored after400s (lower thermal caps still win). Inspect p1577-reactivation, native-phase32–41, sampler-key, queue runtime_cpu_ns and hash rows. Preserve P1576 map/cache/unmap. New global bounded cap may slow foreground work; no proven callback, no fabricated sampler/queue, no BO backing pool, no hash skip, no CCIC recovery.
