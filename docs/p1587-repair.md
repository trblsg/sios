# P1587 / Rev15.2.67
Workflow fix/s9-p1587-installer; kernel s9/p15-2-67-poster-containment pinned by tools/p1587-kernel.sha. Same paired c68 profile, no added boot arguments. metal=true, fps=false, tweaks=true, time_limit=0, SYSTEM.

After backup and successful flash, extract the companion artifact s9-p1587-host-evidence (script, P1587-JOB-AUDIT.txt and SOURCE-MANIFEST.json), keep all files together and run:
powershell -ExecutionPolicy Bypass -File .\s9-rev1587-auto.ps1 -Port COM125

Close PuTTY, cool supervised. Read-only, no navigation, no device writes, no cooldown waiting or relaxed thermal limits. Host copies sibling audit and its SHA256 into log directory if present; audit lists source and generated declarations only, not live bootstrap domains. Check its build SHA against boot banner; preserve serial.log, charger-protect.json and boot-xpc.json. Host checks exact1587 plus all previous revisions, verifies cap policy/effective provider ceiling at actual uptime; p1587-rate is governor target/cached rate, not measured physical clock. Compare same uptime and starting temperature; cap741 vs858 may trade responsiveness for heat. The late phase3 stagger uses existing max630ms one-shot only; main PosterBoard is not delayed. No actual activation submitter, unsafe WC/cache/IOSurface bypass or forced charging change. Native build/device qualification required.
