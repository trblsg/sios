# P1569 / Rev15.2.49
Installer `fix/s9-p1569-installer`; kernel `s9/p15-2-49-poster-contain`, exact pin `tools/p1569-kernel.sha`. Keep `c68=1` and all other P1568 boot arguments (packed 280 bytes). Do not add c69. metal=true fps=false tweaks=true time_limit=0 SYSTEM. New branch preserves P1568 rollback. Start a NEW workflow.

Late extension stagger 90–630ms and bounded loader-only lock, released before runtime open, fail-open. Retain native coordination and all CPU, charger, UFS and thermal protection. New pre/post CONTROL1 raw evidence and independent source epochs; no forced current increase. CPU first refusal and requested direction, BO poll vs deadline and sampled ticks, post-burst mirror probe only if cool, GNSS transitions. No claim of power reduction or source qualification until hardware evidence.

Download `tools/s9-rev1569-auto.ps1`. Run `powershell -ExecutionPolicy Bypass -File .\s9-rev1569-auto.ps1 -Port COM125`. Exact p1569_revision=1569 and inherited c68 profile required. Return `serial.log` and `charger-protect.json` from rev1569-* directory. Read-only, no manual navigation; existing safety stop and no post-stop commands. Native/device validation separate.
