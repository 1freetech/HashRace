# Hash Race Negotiation Scene System

Hash Race v0.072 adds a reusable Godot 4 negotiation layer for face-to-face business encounters in the mining economy.

## Runtime flow

1. A rival company or representative exposes **NEGOTIATE ACCESS DEAL**.
2. `world_v072.gd` builds context from the live company personalities, including reputation, leverage, rival power, greed, cash, and tech level.
3. `NegotiationManager` instantiates `NegotiationScene.tscn` above the world as a high-layer `CanvasLayer`.
4. The scene plays a fast battle-style intro, then presents three actions: **MAKE OFFER**, **COUNTER**, and **WALK AWAY**.
5. The scene emits a structured result. The world applies the economic result only after a deal is closed.

The first live deal type is a small flexible-power access contract. A successful agreement transfers cash from the player to the rival and adds the negotiated MW capacity to the player.\n\nHash Race v0.086 also lets external computer companies initiate supplier offers during normal play. These offers are not tied to turn settlement: a randomized real-time timer can open a negotiation while the player is operating in the world. Computer-company deals can deliver current-generation machines and a bounded fleet-efficiency bonus when successfully negotiated.

## Architecture

- `Godot/scenes/NegotiationScene.tscn` — original Hash Race negotiation UI and battle-style layout.
- `Godot/scripts/negotiation_scene.gd` — intro animation, offers, counteroffers, walk-away path, result state, and debug hooks.
- `Godot/systems/negotiation_manager.gd` — lifecycle manager that launches one negotiation at a time and forwards results.
- `Godot/scripts/world_v072.gd` — converts live rival/company state into rival negotiation context and applies successful capacity deals.\n- `Godot/scripts/world_v086.gd` — schedules proactive computer-company supplier offers and applies computer-hardware rewards.
- `Godot/scripts/validate_negotiation_scene.gd` — headless runtime validation.
- `Godot/scripts/capture_negotiation_scene.gd` — CI-rendered PNG proof.

The scene accepts a context dictionary, so later deal types can reuse the same presentation for mergers, supplier contracts, power PPAs, land purchases, financing, semiconductor supply, faction reputation, and item-based bargaining without duplicating the UI.

## Sales calls and BOLT (v0.228)

Suppliers used to call every 1.5 to 3.5 minutes, whatever your situation. By default calls are now **screened**:

- The supplier's machines must fit your free rack space and power, and you need 110% of the price in cash.
- At least 20 days pass between calls, and 45 days before the same supplier calls again.
- The game checks for a call every 4.5 to 10.5 minutes of play.
- No call starts while BOLT or any other character is talking, in any mode. It tries again 20 seconds later.

Walk up to BOLT by your HQ and press E:

| Key | Option | What it does |
|---|---|---|
| 1 | What should I do? | Reads your monthly result, cash, racks, pool and chip options |
| 2 | Negotiate for me | Opens talks on the best deal that fits, with +10 leverage, or says why nothing fits |
| 3 | Calls | Switches between screened, all and held |
| 4 | Tutorial | Replays the tutorial |
| 5 | Bye | Closes the menu (Esc also works) |

If no supplier fits, BOLT tries the rival you get on with best (relationship 55 or more).
