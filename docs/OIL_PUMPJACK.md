# Oil Field + Generator, v0.169

Original four-facing player-approved source PNG SHA-256:
`c2f54892d3b557eef921901bf30e6658726e217ac1822e215afa018702723ca1`.
`tools/extract_pumpjack_atlas.py` masks the four original asset views, including
open negative space, removes labels and backgrounds, and saves a compact
transparent atlas at `Godot/art/energy/oil_pumpjack_atlas.png`.

The interactive entry point is NAV → Infrastructure → Energy Market → More
Sources → Oil 25 MW. One campus pad is supported. The existing item costs
$3.2M, adds 25 MW nameplate and retains its existing 80% capacity factor.
Rotation leaves its grounded footprint unchanged. Storing releases only its
registered cells and removes its contribution; redeploying does not charge
again. It occupies a standalone pad rather than hiding other generators.

The desktop campus proof launches the real default menu, uses the market and
checks rejected buys, metrics, the four angles, storage, collision and redeploy.
The Linux export supplies the four views and storage scene. The inline
release image is taken from the Linux export with the newly deployed item.
