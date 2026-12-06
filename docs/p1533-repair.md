# Rev15.2.13 test

Installer fix/s9-p1533-installer, kernel_ref s9/p15-2-13-awake-floor; exact lock tools/p1533-kernel.sha. Same usual boot args. Native CI first, then flash. Preserve backups and keep a stable awake Home screen, fixed brightness, close PuTTY. Scratch is explicit data write; backup first.

    powershell -ExecutionPolicy Bypass -File .\s9-rev1533-auto.ps1 -Port COM125 -Integrated -MaxCycles 12 -CoolFirst -CoolWaitSeconds 120 -IncludeAwakeFloor -IncludeIrq -IncludeScratch

Omit IncludeScratch for no scratch writes. Floor pulse opt-in; each 949/832 may be requested once per boot, 832 only after qualified 949. Maximum 2.5s active each, 8s queue, 3s restore witness. Does not guarantee every I/O starts after physical stock restore; any concurrent I/O aborts qualification, ordinary I/O is not held. Report clean skip/abort vs unresolved, no retry or later arm after fault. No long-duration floor or power qualification yet. APFS/IRQ after stock restore only. If only floor wanted on an unused boot:

    powershell -ExecutionPolicy Bypass -File .\s9-rev1533-auto.ps1 -Port COM125 -AwakeOnly -IncludeAwakeFloor -FloorOnly -CoolFirst

Manual Wi-Fi comparison (Wi-Fi ON, connect to a known network then leave it unchanged through cycle):

    powershell -ExecutionPolicy Bypass -File .\s9-rev1533-auto.ps1 -Port COM125 -NoDispPilot -MaxCycles 1 -ExpectedWifiLink 1

Disconnect from network, keep Wi-Fi ON, repeat with ExpectedWifiLink 0. If link/epoch changes, not comparable. Match temperature, brightness and charger conditions. Use separate UsbMeter for input watts if available. Optional explicit boot arg b33=0 (only if total boot args fit; do not remove prerequisites) for separate matched build/boot overhead control, not required for initial run. No new panel path or hard threshold changes.

Retain floor-1/2.json, 00-awake/awake-summary.json, p1533-boot-bins.txt, p1532-before/after.txt, all work JSON, serial, p1532-wifi-rows.txt, result.json and performance-summary.json. Report visual black bands separately.
