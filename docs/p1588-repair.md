# P1588 paired CPU profiler
Run S9 installer workflow on fix/s9-p1588-installer with kernel_ref=s9/p15-2-68-cpu-profiler. Exact kernel locked by tools/p1588-kernel.sha. Same c68 boot args as P1587; no new boot argument. metal=true, fps=false, tweaks=true, time_limit=0, partition=SYSTEM. Backup before flashing: installer formats USERDATA.

Download the host-evidence artifact and extract together. The encrypted installer archive contains P1588-SYMBOLS.json.gz (image/symbol metadata only); place beside p1588-profile.mjs for optional offline symbolization, not in the phone installer zip. On a Windows PC:

    powershell -NoProfile -ExecutionPolicy Bypass -File .\s9-rev1588-auto.ps1 -Port COM125

Default aims to collect through device uptime 470s (+margin), all previous thermal stops preserved; explicit Seconds overrides duration. No device writes/navigation. The host parser runs only after closing serial. Retain serial.log, charger-protect.json, boot-xpc.json, cpu-profile-raw.txt, cpu-profile.json and syscall-stacks.folded (if Node available), plus job audit and source manifest. Missing parser/index leaves raw rows for later. Folded stacks represent sampled syscall entries, not CPU-time flamegraph. Compare same work and CPU time; ambient temperature changed in P1587, so no thermal performance conclusion.
