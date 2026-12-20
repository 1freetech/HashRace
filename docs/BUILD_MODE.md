# Build mode (v0.220)

Move the buildings on your campus by dragging and dropping them, 2D and top-down.

## Opening it

- Press **U** in HQ City, or open **MENU > BUILD MODE**.
- In the shop catalog (B), an owned campus building has a **MOVE ON CAMPUS** button. It closes the catalog and opens build mode with that building in hand.
- Press **U**, **Esc** or **DONE** to leave.

While build mode is open, your rep stands still and clicks don't walk. **WASD** or the arrow keys pan the view around your lot.

## What moves

Each dedicated campus building can be moved: the oil pumpjack, the geothermal, LPG, methane and coal plants, the dry cooler, the AI rack, the hydro loop, the substation, the kVA transformer, the fuel tank and the backup generator.

## Controls

| Action | How |
| --- | --- |
| Pick up | Press on a building (it glows when you hover it), or click its card in the tray |
| Drag and drop | Hold the button, move, release |
| Click to move | Click once to pick it up, move the pointer, click again to put it down |
| Rotate | R (on the one in hand, or right-click a standing one) |
| Store | X or Delete sends it back to storage |
| Cancel | Right-click or Esc puts it back where it was |
| Place from storage | Click an IN STORAGE card in the tray |

## Where things fit

The ghost snaps to the 48 px campus grid. It turns green when the spot is clear and red when it isn't, and the label says why:

- outside your campus lot (the dashed green box),
- it overlaps another building or the campus core,
- it covers a road or water,
- the ground is already taken,
- it's too close to a company building or a person,
- your rep is standing there,
- for the hydro loop, substation, transformer, fuel tank and backup generator, crews can't walk up to it.

Moving a building frees the old cells for walking and blocks the new ones.

## Saving

Each spot and facing is kept in the save (`player.building_pads`). When a building is redeployed, or the game loads, it goes back to its saved spot if that spot is still clear. If not, the automatic placer picks a spot.

## Code

- `Godot/scripts/world_v165.gd`, under "v0.220 Build mode": the rules (`build_can_place`, `build_move`, `build_pick`, `build_drop`, `build_store`, `build_place_from_storage`, `_build_input`).
- `Godot/scripts/build_mode.gd`: the HUD, the building tray and the ghost drawn in the world.
- `Godot/tests/test_v220_build_mode.gd`: the test.
- `Godot/scripts/capture_v220.gd`: the screenshots.
