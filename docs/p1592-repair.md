# P1592 paired native work reduction
Workflow branch fix/s9-p1592-installer, kernel_ref=s9/p15-2-72-native-work, pin tools/p1592-kernel.sha. Same 280-byte c68 boot arguments; metal=true, fps=false, tweaks=true, time_limit=0, partition=SYSTEM. Backup before flash: formats USERDATA.

Extract s9-p1592-host-evidence, place P1592-SYMBOLS.json.gz from encrypted installer archive beside script. Close PuTTY, run:

    powershell -NoProfile -ExecutionPolicy Bypass -File .\s9-rev1592-auto.ps1 -Port COM125

Default target 470s, unchanged safety stops, read-only host, no navigation. Retain all log files including index and audit. Inspect p1592-registration inserted/skipped/overflow and p1564-registration selectors/elapsed_us; compare full matched locationd CPU intervals and syscalls with P1589/P1591. p1592-libinfo valid/l1/status is a one-time native flag snapshot, not hit rate; p1592-build-function and libinfo audit exact metadata, not proven cache bug. Sum application_support + support_* path counts. Check reserved Poster event and GNSS/HID; no claim of actual thermal/charging improvement without matched measurements.
