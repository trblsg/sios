# P1579 / Rev15.2.59
Paired workflow fix/s9-p1579-installer; kernel s9/p15-2-59-prime-cache, pinned tools/p1579-kernel.sha. Same P1578 boot args c68=1, metal=true fps=false tweaks=true time_limit=0 SYSTEM. New workflow.

After successful native build/flash:
powershell -ExecutionPolicy Bypass -File .\s9-rev1579-auto.ps1 -Port COM125

Cool supervised test, no navigation or new writes. Read p1579Handoff even if early serial missing, compare existing first USB worker/audit and unblocked counters. Inspect stages60–81 (parent overlap), queue warm aggregate s56/57/58, p1577-hash sample/pair79/thread_cpu_ns and actual late device init stack if present. P1578 queue deferral retained, same cap and safety. Hash candidate limited, no proven speed gain, priming/cache identity unchanged except source fingerprint, no BO pool or charger raise. Native and device validation pending.
