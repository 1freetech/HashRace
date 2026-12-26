# Display and camera

## Resolution

The game draws at the window's own resolution (`canvas_items` stretch, `fractional` scale), so text, menus and drawn buildings use every pixel of a 1080p, 4K or 8K screen.

## Widescreen

Screens are laid out on a 1440 x 900 canvas. On a wider window (16:9, 21:9, 32:9) `autoloads/wide_layout.gd` lets the canvas grow sideways, so there are no side bars: the map fills the screen, HUD pieces follow the left and right edges, top bars stretch, and big screens stay centred. Windows at 16:10 are unchanged; narrower ones (5:4, 4:3) keep bars above and below.

Panels directly on a CanvasLayer are placed automatically and need no code: keep using 1440 x 900 positions. `set_meta("wide_layout", ...)` on a panel or its layer overrides the rule with `left`, `center`, `right`, `stretch` or `free`. For a panel on a full-screen Control, call `WideLayout.track(panel, "center")`.

The widest camera steps stop where the map still fills the screen from side to side. `tests/test_wide_layout.gd` checks five screen shapes.

The game opens maximized. F11 or Alt+Enter switches fullscreen, and the choice is remembered in `user://display.cfg`. Runs started with command-line arguments (tests and proofs) keep the window size they ask for.

`shaders/hd_sprite.gdshader` draws the sprites. Enlarged, it keeps pixels even and rounds stair steps along edges; shrunk, it averages the pixels so small figures and labels don't shimmer. `autoloads/display_quality.gd` gives it to every world node, picture and custom-drawn control that has no material of its own. The PNG files are unchanged.

## Camera

| Input | Does |
| --- | --- |
| Mouse wheel, - / =, or the - and + buttons under the minimap | Zoom out / in |
| 0 | Back to the usual 0.75 view |
| ALL under the minimap, or zoom out past the widest view | All-maps view |

## All-maps view

`autoloads/world_atlas.gd` shows all nine regions on one board: one region, the regions around you, or the whole game map. Drag or WASD to pan, click a region to travel, Esc to close. The game is paused while it is open.

Each region is built off-screen, frozen, drawn into a picture and freed, one at a time, so tiles appear over the first few seconds. Pictures are kept for two minutes; the region you are in is always redrawn. HQ City is pictured when you open the view there and whenever you leave it.

`tests/test_camera_views.gd` checks the zoom steps, that all nine regions fit and can be clicked, that looking at the maps never changes the company, and travel from the view.
