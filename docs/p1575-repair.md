# P1575 / 15.2.55 paired smoke

Installer fix/s9-p1575-installer; kernel s9/p15-2-55-bo-hotpath pinned by tools/p1575-kernel.sha. Same P1574 boot args c68=1, metal=true fps=false tweaks=true time_limit=0 SYSTEM. Start new workflow. Retain P1573 alignment/P1574 vendor proof checks.

After successful native build/flash:
powershell -ExecutionPolicy Bypass -File .\s9-rev1575-auto.ps1 -Port COM125

Cool supervised device, read only, no navigation/guard bypass, retain serial.log and charger-protect.json, safe recovery after stop. Exact p1575_revision and profile ready. Compare p1575_hot_stats init_parse_ns and cached gates, close total/free/reclaim/dispose vs P1574, lifetime unmap/release, allocation bins, same uptime and temperature. Inspect p1575-vt-sampler create/bind/release, p1575-vt-work, p1575-native-icd stages23/24/25 and p1575-native-adopt, p1575-burst. No claim of native success or lower watts until device data. No CCIC recovery, new forced decode, sampler deferral or BO pool. P1574 rollback pair remains.
