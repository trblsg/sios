# P1591 paired username trial
Workflow branch fix/s9-p1591-installer, kernel_ref=s9/p15-2-71-username-work, exact pin tools/p1591-kernel.sha. Same 280-byte c68 boot arguments; metal=true, fps=false, tweaks=true, time_limit=0, partition=SYSTEM. Backup before flash (formats USERDATA).

Extract s9-p1591-host-evidence, copy P1591-SYMBOLS.json.gz from encrypted installer archive alongside script. Close PuTTY, run:

    powershell -NoProfile -ExecutionPolicy Bypass -File .\s9-rev1591-auto.ps1 -Port COM125

Default target 470s, unchanged safety stops, no navigation or host writes. Script copies supplied index into report folder even when Node unavailable. Retain all files, including job audit, serial.log, charger-protect.json, boot-xpc.json, cpu-profile-raw.txt and optional parsed profile.

Check p1591-username admitted_cf_copy, positive_refresh, confirmed/hit, circuit_breaker/observer-only. Zero hit is not optimization; ensure old P1590 adapter is absent and boot syscall overhead returns to P1589 baseline. Compare matched CPU time and master_passwd counts, not ambient temperature. Check p1591-event reserved slots3/4 and actual work, HID/GNSS. No charge attach repair or guaranteed PosterBoard reduction.
