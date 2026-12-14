# P1576 / 15.2.56 paired smoke

Installer fix/s9-p1576-installer; kernel s9/p15-2-56-poster-admission pinned by tools/p1576-kernel.sha. Same P1575 boot args c68=1, metal=true fps=false tweaks=true time_limit=0 SYSTEM. New workflow. Retain alignment/vendor proof and all previous guards.

After successful native build/flash, supervised cool device:
powershell -ExecutionPolicy Bypass -File .\s9-rev1576-auto.ps1 -Port COM125

Read only, no navigation, retain serial.log and charger-protect.json, safe recovery after stop. Inspect mapFirst/Mid/lifetimeWatch p1576_map_stats vs P1575 map_us; P1576 admission credit and registration vs first-seen PID and launchd rows; p1576-vt-queue create/buffer/commit/release and p1576-native-query counts/wall/thread CPU. No claims of eliminated cold open, thermal or charge gain. No new charger actions, sampler/queue deferral, BO pool or hash skip. Plugin registration delay is bounded experimental redistribution of prior late stagger, not a process launch gate. P1575 rollback pair remains.
