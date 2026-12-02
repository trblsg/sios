# S9 Rev14.7 guarded shallow build pair

Use workflow branch fix/s9-p127147-installer and kernel_ref s9/p12-4-guarded-thermal-rev14-7. Keep the successful Rev14.6.9 boot args (including p1277=1 p1278=2 p1279=1, panel=1 and paired guarded thermal/GPU settings). No new boot argument. The exact kernel lock is tools/p127147-kernel.sha; existing XNU lock and packing settings remain unchanged. The prior Rev14.6.9 branch remains available as historical control.

New manifest identity p127147_revision=147; CI requires docs, source contract, power report self-test and native symbols. Runtime modes (not boot args): kern.hakios.p127147_mode=0 old Deep Profile31; =1 direct shallow comparator; =2 Guarded Shallow. Other values ENOTSUP. Each trial once per boot. Use existing p1271467_arm=1 and one OFF/ON within 30s; no vendor probe for shallow. See kernel docs/s9-p127147.md for full procedure and acceptance.

Before arm on a clean awake screen: sysctl kern.hakios.p127147_board_probe=1; sysctl kern.hakios.p127147_board_stats; sysctl kern.hakios.p127147_scanout_probe=1. Board snapshot is passive only, no S2DOS05 transaction/reset/rail write. Native CI and visual qualification pending; no independent hardware test pattern or full hardware lifecycle writes in this revision. For each shallow test capture stats and actual physical result. Reboot between test modes, same flashed build.
