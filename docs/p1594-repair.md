# P1594 PRB filesystem evidence
Workflow branch fix/s9-p1594-installer, kernel_ref=s9/p15-2-74-prb-filesystem, pin tools/p1594-kernel.sha. Same 280-byte c68 boot args, metal=true fps=false tweaks=true time_limit=0 partition=SYSTEM. Backup before flash: installer formats USERDATA.

Extract s9-p1594-host-evidence and P1594-SYMBOLS.json.gz from encrypted installer archive together. Close PuTTY. Run:

    powershell -NoProfile -ExecutionPolicy Bypass -File .\s9-rev1594-auto.ps1 -Port COM125

Target uptime470s; same thermal/charger guards; no navigation or device writes by host. Preserve complete raw logs including boot. If thermal stop already occurs do not restart solely to bypass it. Read p1594-early (root context), p1594-bin and p1594-bin-summary, compare P1593 1104 unsupported fcntl and 218 EINVAL getattrlist, separate ENOATTR, decode fsctl group/number and missing vnode attr bit31. Check omitted/dropped before attributing totals. No simulated filesystem success or encryption claims; P1593 UID observer retired, no username cache. Native build/hardware validation pending.
