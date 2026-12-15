# P1586 / Rev15.2.66
Paired workflow fix/s9-p1586-installer; kernel s9/p15-2-66-wait-audit; pinned tools/p1586-kernel.sha. Same c68 boot arguments as P1585, metal=true fps=false tweaks=true time_limit=0 SYSTEM (no extra boot arguments; 280-byte budget).
After successful build/flash run:
powershell -ExecutionPolicy Bypass -File .\s9-rev1586-auto.ps1 -Port COM125

Cool supervised, close PuTTY; read-only no navigation, new writes, cooldown waits or relaxed thermal limits. Keep both serial reports if the host had to restart after a thermal stop; not independent boots. Keep P1586-JOB-AUDIT.txt from the encrypted installer with the logs. New p1586_gpu_wait is separate acquisition time, IRQ arm/recheck and block-attempt counts; GPU hold wait remains P1583. Compare only matching coverage. boot-xpc.json includes service totals and kvsd; build audit describes declarations, not live domains. Poster guard refusal rows are evidence of missing thread coverage, not a callback or submitter. WC scalar, BO reclaim and CC protection unchanged; no unproven cache bypass or forced charge rise. Native and phone validation pending.
