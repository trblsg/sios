# P1583 / Rev15.2.63
Paired workflow fix/s9-p1583-installer; kernel s9/p15-2-63-descriptor-reclaim, pinned tools/p1583-kernel.sha. Same P1582 boot arguments, c68=1, metal=true fps=false tweaks=true time_limit=0 SYSTEM.
After successful native build/flash:
powershell -ExecutionPolicy Bypass -File .\s9-rev1583-auto.ps1 -Port COM125
Cool supervised Home Screen, no navigation/new writes. Inspect p1583IomdFirst/Mid and lifetimeWatch.descriptor (two independent groups: init entries/reference/prepare, prepare wire/total), p1583ReclaimFirst/Mid and lifetimeWatch.reclaim83 (attempts/busy_deferred/not_busy/busy_reaped), existing deferred count/bytes/pressure/unmap failures, p1583SubmitFirst/Mid and lifetimeWatch.submit83 (normal-return wake/setup/wait/finish), p1583ContextHistoryRows. Keep cache stage109–112 evidence. Retain guard stops; no heap resize, no CC reset/raise, no IPC suppression. No native/device improvement assumed.
