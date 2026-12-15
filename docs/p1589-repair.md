# P1589 paired CPU attribution
Run S9 installer workflow on fix/s9-p1589-installer with kernel_ref=s9/p15-2-69-profiler-attribution. Exact pin tools/p1589-kernel.sha. Same 280-byte c68 boot arguments as P1588; no new flag. metal=true, fps=false, tweaks=true, time_limit=0, partition=SYSTEM. Back up before flashing: installer formats USERDATA.

Extract s9-p1589-host-evidence together. Place P1589-SYMBOLS.json.gz from the encrypted installer archive alongside the host script and parser. No Apple binary in host artifact. Run with PuTTY closed:

    powershell -NoProfile -ExecutionPolicy Bypass -File .\s9-rev1589-auto.ps1 -Port COM125

Default target uptime 470s plus margin, unchanged thermal/current safety stops, no navigation or writes. Retain raw serial, charger-protect.json, boot-xpc.json, cpu-profile-raw.txt, cpu-profile.json and syscall-stacks.folded when Node is available, job audit and symbol index. If Node is missing raw evidence remains parseable in workspace. Compare same work and CPU time, not temperature across different ambient conditions. A boot crash or missing mapping may still make parts of the profile incomplete.
