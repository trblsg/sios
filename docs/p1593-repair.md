# P1593 native backend / retained store
Workflow branch fix/s9-p1593-installer, kernel_ref=s9/p15-2-73-native-backend, pin tools/p1593-kernel.sha. Same 280-byte c68 boot arguments; metal=true, fps=false, tweaks=true, time_limit=0, partition=SYSTEM. Backup before flash: formats USERDATA.

Extract s9-p1593-host-evidence; put P1593-SYMBOLS.json.gz from encrypted installer archive alongside script. Close PuTTY and run:

    powershell -NoProfile -ExecutionPolicy Bypass -File .\s9-rev1593-auto.ps1 -Port COM125

Default target 470s; unchanged thermal/charger guards, host read-only/no navigation. Retain all reports including audit/index. Compare p1593-build-backend module literals/branches, p1593-backend sample completion and UID/null bins, p1593-skeleton skipped/legacy and fixed store before/after, p1593-store stage/item/fs/protection/errno and p1593-fs actual syscall error subtypes. Sum application_support+support_* classes. Keep P1592 registration and baseline CPU comparison. No proof of persistent store validity or cache backend error until native evidence; a freshly formatted volume is not a same-volume reboot comparison.
