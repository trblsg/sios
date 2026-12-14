# P1581 / Rev15.2.61
Paired workflow fix/s9-p1581-installer; kernel s9/p15-2-61-meta-cache, pinned tools/p1581-kernel.sha. Same P1580 boot arguments, c68=1, metal=true fps=false tweaks=true time_limit=0 SYSTEM. New workflow.
After successful native build/flash:
powershell -ExecutionPolicy Bypass -File .\s9-rev1581-auto.ps1 -Port COM125
Cool supervised test, no navigation/new writes. Compare stage109 acquired, stage99 effective cache, 110/111 miss counts and112 actual compile time, 97/98 and stage68; inspect 75/76/79/80 and compare warm cache across separate runs if needed. Stage113/114 tiler allocation/bind, p1581UnmapFirst/Mid and lifetimeWatch, prior SnapshotQueue and CC handoff evidence. No heap size/ownership change, no charger reset/raise. Native/device pending.
