# P1578 / Rev15.2.58

Paired workflow fix/s9-p1578-installer; kernel s9/p15-2-58-queue-warmup pinned tools/p1578-kernel.sha. Same P1577 boot arguments with c68=1, metal=true fps=false tweaks=true time_limit=0 SYSTEM.

Start a new workflow. After successful native build/flash, supervised cool device:
powershell -ExecutionPolicy Bypass -File .\s9-rev1578-auto.ps1 -Port COM125

Read only, no navigation; preserve stop/recovery. Compare queue runtime wall/CPU, stages56/57 and first real buffer stage58, nested stages42–54 (overlapping), p1578CcFirst/Mid, P1577 reactivation and cap. Same 858 MHz experiment, no charger writes or changed thermal guard. Queue keep_room deferral limited to 16 traced queues per exact CollectionsPoster; original real queue and sampler/texture creation retained. First real command-buffer latency could increase. No prime skip, no BO pool or hash skip. Native and device verification pending.
