# Halving campaign integration (development branch)
- Preserve the block-height calendar and early event stops instead of replacing it with a 16-turn timer.
- Build-up: last 365 days; recovery: first 180 days. ASIC and claim prices 120% / 70% of baseline. Scenario market drift is additional to existing market volatility.
- F5 saves a single local campaign slot; title screen loads it. Confirmed turns autosave. Save covers strategic fields and inventory; transient conversations, active region scene, movement routes and miscellaneous legacy state are not guaranteed to round-trip.
- F6 shows objective, approximate per-machine margin, efficiency, payback and post-cut power breakeven. Fees remain distinct from subsidy.
- Goals: 0.01% global share, 3 subsidy cuts, or acquisition of the initial fleet leader. Survive mode extends the selected horizon to at least twelve years.
- Rival operating margin and debt stress are simulated approximations; receivership enables the existing company fire-sale mechanic. Existing merger restrictions remain.
- The existing machine catalog uses class-based specs, not a restored v0.198 manufacturer-specific catalog.
- No new world inheritance layer. Full legacy consolidation, individual asset liquidation, polished camera/audio/payout animation, and full-state regression testing remain follow-up work.
- Run test: godot --headless --path Godot --script res://tests/test_halving_economy.gd

The existing smoke workflow runs the standalone economy and isolated save-file round-trip regression. The regression never writes the player's campaign slot.

Live integration probe drives a confirmed turn across the real first halving, saves, reloads through the campaign menu and checks the restored player/rivals/calendar. It uses an isolated headless-only save slot. Edge proof explicitly releases the scene and asserts the camera moves on both axes; no error filters are relaxed.

The live probe exposed the maintenance-clock race: autosave occurred before the equipment child processed the settled date. Save now synchronously flushes due equipment faults and the reliability clock before snapshotting, with a regression assertion for the persisted dates.
