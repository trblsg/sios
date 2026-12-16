# P1595 HFS class D / GPU wake evidence
Workflow branch fix/s9-p1595-installer, kernel_ref=s9/p15-2-75-hfs-class-d, pin tools/p1595-kernel.sha. Same 280-byte c68 boot arguments; metal=true fps=false tweaks=true time_limit=0 partition=SYSTEM. Backup before flash: installer formats USERDATA.

Extract s9-p1595-host-evidence and exact P1595-SYMBOLS.json.gz from encrypted installer archive; close PuTTY. Run:

    powershell -NoProfile -ExecutionPolicy Bypass -File .\s9-rev1595-auto.ps1 -Port COM125

Same target470s and host read-only/thermal/charger guards. Prelaunch init creates only exclusive empty scratch test files after root directory class D qualification, deletes only its own files, never touches PRB contents. Check p1594-early and p1595-scratch: gateclass4, class4, returned_valid1, strict/returned/bulk errno0, strong set/create nonzero, cleanup0. If admission fails or stronger request succeeds, do not claim working class compatibility. No synthetic encryption or stronger class label. p1595-wake-pc uses existing IRQ ring and may be absent at thermal veto. Compare P1594 1120 fcntl63 ENOTSUP and216 protection-only EINVAL, PRB25277, Poster CPU3.214s and syscall76870; do not conclude temperature improvement from different ambient conditions. Native compile/hardware pending.
