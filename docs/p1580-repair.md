# P1580 / Rev15.2.60
Paired workflow fix/s9-p1580-installer; kernel s9/p15-2-60-meta-recording, pinned tools/p1580-kernel.sha. Same P1579 boot args c68=1 metal=true fps=false tweaks=true time_limit=0 SYSTEM. New workflow.
After successful native build/flash:
powershell -ExecutionPolicy Bypass -File .\s9-rev1580-auto.ps1 -Port COM125
Cool supervised test, no navigation or new writes. Inspect p1580NativeRows stages82–108; meta96 fail means miss,99 fail means null handle,100 fail means observer unavailable; stages overlap stage68/39. Inspect p1580CloseFirst/Mid and size bins, p1580PosterDispatchRows, prior early handoff and CC evidence. Hash64 retired, retain full digest and fallback. No primer skip, no new persistent meta cache, no backing pool or charger reset. Native/device validation pending.
