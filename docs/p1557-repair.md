P1557 / Rev15.2.37 paired build

Kernel: s9/p15-2-37-ccic-evidence, pinned by tools/p1557-kernel.sha.
Installer: fix/s9-p1557-installer. Replace only c56=1 with c57=1 in the previous 280-byte combined boot arguments. Previous image is the fallback.

Fresh AP command completion with sole IRQ owner; retained initial worker snapshot and read result; no CC configuration writes or current permission on contradictory CC. Correct bounded backboardd unique-thread baseline; retained first two VM leaf attributes per phase and profile/birth timing, not a zero-copy grant. Relax only preflush ticket rejection on completed recent I/O; preserve 300ms post-I/O quiet and all ACTIVE guards. No change to GNSS/MAG demand, GPU/GL policy, panel, WDT or charge limits. Full CCIC initialization/recovery, actual callsite and ownership, increased charge and demonstrated thermal savings remain open.

After flash: powershell -ExecutionPolicy Bypass -File .\s9-rev1557-auto.ps1 -Port COM125
45s passive read-only host smoke; no manual replug, panel inspection, workload or forced sleep/wake. Existing temperature stops apply. Return serial.log and ccic-evidence.json. Native build/phone not verified locally.
