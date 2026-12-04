# Rev15.2.1 paired suite

Installer fix/s9-p1521-installer, kernel s9/p15-2-1-deferred-platform, exact tools/p1521-kernel.sha. Keep previous successful Rev15.2 boot args; no new opt-in. Native build and flash once. New kernel must report p1521_revision=1521 (p152_revision=152 baseline).

Run with phone unlocked on Home Screen, PuTTY closed:

    powershell -ExecutionPolicy Bypass -File .\s9-rev1521-auto.ps1 -Port COM125

Default up to 4 reviewed 110s cycles, same boot, stop early on qualification + two reviewed DISP pulses + two clean transport cycles. Stage5 required before pilot; two fresh NORMAL samples, max35s within OFF duration, only one explicit command per cycle before Auto owner. If thermal never ready, skip the write and continue normal Auto; no re-send on uncertain command. 200 and 134 must be separately reviewed. No sustained low DISP. Y/N/U after each wake; stop on fault, pending review, transport uncertainty, or unexpected wake. Logs rev1521-* include disp-admission.txt, disp-pulse.txt, module.json, suite.json and raw serial. Exit2 means evidence incomplete, not a panel failure. Natural CPU/UFS aborts not required. -MaxCycles 1 for a continuation; -NoDispPilot skip, -UsbMeter skip pilot and final OFF snapshot, -Profile Rev152Control skips retry and peripheral opt-ins but kernel thermal governor remains enabled. This is not an ON A/B baseline. All new diagnostics described in kernel docs/s9-p1521.md.
