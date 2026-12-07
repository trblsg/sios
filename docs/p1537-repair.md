# Rev15.2.17 focused independent candidates

Installer fix/s9-p1537-installer; kernel_ref s9/p15-2-17-adaptive-idle; exact lock tools/p1537-kernel.sha. Run new CI, backup before flashing. Usual boot args unchanged for recommended awake run.

Wi-Fi/Bluetooth/Location Services OFF, static wallpaper, fixed low brightness, quiet awake Home, close PuTTY. Let cool naturally. One script, adaptive then GPU independently:

    powershell -ExecutionPolicy Bypass -File .\s9-rev1537-auto.ps1 -Port COM125 -CoolQualification -AdaptiveSeconds 120 -GpuAwakeSeconds 60 -CoolWaitSeconds 120

Do not interact during adaptive. When console prints GPU physical OFF observed, swipe once on Home (no sleep, no heavy app); inspect visually. No prompt if no physical OFF. Actual job completion and stock mode2/auto1 restored required; optical is operator-reported. If transport uncertain, stop; kernel pulse and GPU deadline protect host disconnect, do not rerun consumed ticket. Can choose GPU-only or adaptive-only by omitting other flag. No old scratch/read repetition, APFS/IRQ benchmarks, or panel OFF cycles.

Optional separate boot IRQ build profile: add exactly i37=1 to existing 274-byte boot args (280 max); do not also append b33=0. Same kernel commit; boot argument packaging may require separate installer run/flash. No default change. After boot:

    powershell -ExecutionPolicy Bypass -File .\s9-rev1537-auto.ps1 -Port COM125 -CoolQualification -BootIrqEvidence

Isolated stage only. Collect cumulative boot stats and restore IRQ0 after applied state; compare with stock matched boot separately. No writes if boot attempt unresolved. Do not claim matched boot improvement from one run.

Retain 00-awake/adaptive949.json, floor-1-seq*.json, gpu-awake.json, awake-summary.json, p1537-final.txt, serial/events; boot-irq.txt for separate profile. Exit0 requested evidence matched, 2 safe incomplete, 1 uncertain/failed. No measured power/thermal benefit yet. See docs/s9-p1537.md for honest 26-item ledger.
