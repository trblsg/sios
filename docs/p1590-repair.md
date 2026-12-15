# P1590 paired locationd work reduction

Run S9 installer workflow on fix/s9-p1590-installer with kernel_ref=s9/p15-2-70-locationd-work. Exact pin tools/p1590-kernel.sha. Same 280-byte c68 boot arguments as P1589; no new flag. metal=true, fps=false, tweaks=true, time_limit=0, partition=SYSTEM. Backup before flashing: installer formats USERDATA.

Extract s9-p1590-host-evidence together. Place P1590-SYMBOLS.json.gz from the encrypted installer archive alongside the script and parser. Run with PuTTY closed:

    powershell -NoProfile -ExecutionPolicy Bypass -File .\s9-rev1590-auto.ps1 -Port COM125

Default target uptime 470s plus margin; original stop guards remain. No navigation or host writes. Retain serial.log, charger-protect.json, boot-xpc.json, cpu-profile-raw.txt, cpu-profile.json and syscall-stacks.folded if Node is available, audit and symbol index.

A successful cache trial requires p1590-user-cache admitted_exact_uuid_pc plus actual eligible and hit counters, no mismatch, and lower locationd syscall/CPU work on matched intervals. A zero hit or missing row is not a successful optimization. Compare 20s full boot intervals and per-syscall counts against P1589. Preserve GNSS and HID stability. No claim of complete CPU attribution, thermal benefit, CC repair or PosterBoard metadata optimization without device evidence.
