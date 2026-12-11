# Hash Race

Hash Race is a 2D Bitcoin mining strategy simulation built with Godot. Players build and operate a mining company by deploying ASIC infrastructure, securing electrical capacity, managing cooling and efficiency, expanding facilities, managing BTC and cash, researching technology, negotiating partnerships, and competing with other mining companies.

## Gameplay

The playable world is an industrial Bitcoin-mining campus. Its visual hierarchy is generation to transformer/distribution to mining load, with a Command Center, sparse service roads, deliberate negative space, and readable infrastructure footprints. Facilities scale from MW modules toward compressed large-campus representations so growth remains understandable.

Core systems include ASIC deployment, air/hydro/immersion cooling, energy generation and storage, electrical distribution, company finance, BTC treasury management, research, partnerships, negotiation, character customization, navigation, and an explorable top-down world.

## Source architecture

`Godot/scenes/campaign_setup.tscn` starts the live `Godot/scenes/world.tscn` campaign. The world currently loads `Godot/scripts/world_v165.gd` and its gameplay inheritance chain; `Godot/scripts/world.gd` is a separate compatibility renderer, not the campaign. Git commits and GitHub Releases carry release history.

Reusable systems such as `grid_navigation.gd` and `infrastructure_inventory.gd` remain independent modules. Rendering and simulation should stay separated where practical so changing an asset does not require creating another world layer.

## Game artwork

Authored PNG, JPG and SVG files under `Godot/art/` are game-source assets. Validated artwork is preserved during source refactors. Current runtime artwork includes the player sheet, mining container, ASIC artwork, transformer, solar equipment, wind equipment, and a deployable diesel module from the existing energy atlas.

An asset counts as integrated only when a fresh run of the actual game visibly renders it. Source images, concept art, imports, or code references alone are not proof.

## Visual rules

Campus composition comes before decorative detail. Infrastructure must be grounded, correctly scaled, inside world boundaries, and separated from characters, labels and unrelated objects. Roads are sparse industrial service roads. The zoomed-out silhouette should read as a mining and energy campus without relying on labels.

## Development and validation

Hash Race targets Godot 4.7.2. Open the project under `Godot/`.

Gameplay or visual changes require a fresh Godot import, actual runtime execution, fresh screenshot proof from the exact source head, and passing CI. Tests should validate current behavior and assets rather than historical release identifiers.

## Releases

Downloads, release numbers and release notes are maintained on the GitHub Releases page:

https://github.com/1freetech/HashRace/releases

The v0.166 source target integrates six occupational portraits into existing
partner representatives in the live 2D campaign. The portraits turn toward an
approaching player without changing collision or contract behavior. A release is
only available once that tag has both verified desktop downloads. For an
opt-in check of the exported game, pass `-- --npc-release-proof` after the usual
Godot options. The probe exercises the default menu, movement and dialogue;
the Linux render lane also captures all six portraits.

v0.167 adds a playable Diesel / Hydrogen shop under NAV → Infrastructure.
These purchases use company cash and change site MW. The equipment appears
on the campus only while deployed, and storing a unit clears the footprint.
Run `-- --campus-asset-proof` to test the exact desktop executable.

v0.168 adds the Modular Mining Hall under NAV → Infrastructure → Facilities.
Its four directional views come from the original factory sheet. It adds
usable miner slots without bypassing the energy requirement. Campus
representatives now step toward the player on navigable ground; their
dialogue targets stay fixed. Run `-- --facility-release-proof` for verification.

## Current and historical validation

The current campaign world has direct wind/solar/transformer/container/ASIC
visuals, AnimatedSprite2D walking and a deployment-backed diesel visual.
Press E to buy/deploy/store diesel. Skin, suit and scouter color selections are
applied at campaign start. The small campus HUD displays actual company cash,
power and diesel inventory state.

`Godot/scenes/historical_world.tscn` is a separate regression fixture for the
preserved numbered world layers. Historical widget, energy-library and fab
captures are labeled historical and do not establish integration in the current
campaign. Detailed repair scope and acceptance gates are in
[the v0.165 source report](docs/v165-source-code-readme.md).

v0.169 brings the four original pumpjack views into the buyable **Oil Field + Generator**.
Use **NAV → Infrastructure → Energy Market → More Sources → Oil 25 MW**. The $3.2M
system adds 25 MW of nameplate capacity at an 80% capacity factor. Rotate it,
store it, or redeploy the same unit without paying again. The pumpjack occupies
one dedicated pad and does not replace the campus’s existing power equipment.

v0.170 replaces obstructed representative locations with nearby reachable
positions. Walk up and press **E** to open the same dialogue and contracts.
Finance, Treasury, and Energy representatives now take approach steps on land.

v0.172 adds the original four-view **LPG / Propane Generator** to the live
campaign. Buy it from **NAV → Infrastructure → Energy Market → LPG 6 MW** for
$640,000. It supplies 6 MW nameplate and 5.7 MW average, uses its own campus
pad, and can be turned, stored, or redeployed.

v0.171 adds the original four-view **Geothermal Power Block** to the playable
2D campaign. Open **NAV → Infrastructure → Energy Market → More Sources →
Geothermal 25 MW**. It costs $5.5M and provides 25 MW nameplate (23.25 MW average).
Turn it, store it, or redeploy it alongside the existing oil unit and mining hall.

v0.181 adds the uploaded four-view Electrical Substation. Open NAV → Infrastructure → Facilities → Electrical Substation. It costs $240,000, adds up to 0.8 percentage points of modeled uptime while deployed, and does not generate power. Rotate, store or redeploy it on its own pad.

v0.185 adds the original buyable Fuel Reserve Tank with four facings and finite, prepaid reserve fuel. Open Infrastructure → Diesel / Hydrogen → Diesel Generator → Fuel Reserve. No new nameplate MW.

v0.184 gives Power Systems Lead Imani Vale a distinct four-facing sprite and greeting step in the default 2D campaign, without changing her contract menu.

v0.183 gives rival representative Juno Kade original four-facing idle and walking art, with a short greeting step and the original E-key contract menu.

v0.182 adds the uploaded four-view Power Container to the live 2D campaign. Open NAV → Infrastructure → Power Container. It costs $210,000, adds 2 MW nameplate and 0.70 MW modeled average output at its existing 35% capacity factor, and occupies its own pad. Rotate, store or redeploy it without replacing the diesel or hydrogen units.

v0.180 gives the catering and event partnership representatives distinct four-direction sprites and greeting steps in the default 2D campaign. Approach either representative and press E for the original partnership dialogue. Partnership costs and effects are unchanged.

v0.179 adds the original four-view Hydro Cooling Loop to the playable campus. Open NAV → Infrastructure → Facilities → Hydro Cooling Loop. It costs $280,000 and removes up to 1.2 MW of heat in the simulation while deployed, without generating power. Rotate, store or redeploy it on its own pad.

v0.178 gives the Cascadia Utility District representative four-direction motion and idle poses from the existing 16-frame field-operator sprite sheet. Approach on foot to see the greeting step and press E for the original utility dialogue.

v0.177 adds a buyable AI Operations Rack with four original brand-neutral views. Open NAV → Infrastructure → Facilities → AI Operations Rack. It costs $165,000 and adds 35 kW of electrical load and 30 kW of heat, with a small uptime bonus. It can be turned, stored or redeployed on its own pad.

v0.176 puts the original C-01 cooling container in the playable campus. Open NAV → Infrastructure → Facilities → C-01 Dry Cooler. It costs $72,000 and adds 450 kW of cooling, not electrical generation. The cooler has four views and can be stored or redeployed on its own service pad.

v0.175 adds the four-view Coal Power Block as a buyable, deployable system on its own 2D campus pad. Open NAV → Infrastructure → Energy Market → More Sources → Coal 40 MW. The block costs $4,000,000, adds 40 MW nameplate (34.4 MW average), and can be turned, stored or redeployed.

v0.174 adds the original four-view Methane Gas-to-Power Unit to the 2D campus. Open NAV → Infrastructure → Diesel / Hydrogen → Methane 8 MW. It costs $780,000, adds 8 MW nameplate (7.36 MW average), and can be turned, stored or redeployed on its own pad.

v0.173 updates the playable 2D campus with the supplied art-direction patch:
new facility artwork, authored vegetation and shoreline scenery, and layered
terrain and atmosphere rendering. Existing character interactions and buyable
energy systems remain part of the campaign. The release page embeds a current
gameplay frame from the exact tested build.

v0.186 adds the uploaded four-direction kVA Transformer. Open Infrastructure → Facilities → Electrical Substation → kVA Transformer. It reduces a bounded portion of modeled contracted energy costs without adding generation.

v0.187 gives Site Infrastructure Lead Rook Calder original four-facing idle and walking art, a clear-ground greeting step and the same E-key rival contract menu.

v0.188 lets you pick from ten named characters at the start (skin tone, hair style, hair color and suit), shows skin tones with full palettes, turns blocky street reps into a varied cast in the player's build, makes bought Wardrobe outfits visible, and adds sidewalks, crosswalks, street lights, three rival HQ designs and a proper Battery Storage site.

v0.189 cleans up the main character: the leftover green debug pointer no longer sticks out of his face, chest or hair, his shadow sits under his feet instead of floating off to the side, side-view walking stays steady instead of jittering, turning no longer makes him jump sideways, and he is scaled to match the rest of the cast.

v0.196 makes the negotiation table make sense. Every deal now has a DEAL SHEET: what you get, what you give, what the other side wants and why (from their real position), and the fair value per unit. You set the quantity at the table (miners, hosted slots or MW of power), and every price rescales; what you agree is exactly what gets delivered. Rival reps now offer BUY FROM THEM (hosting slots, contract power, used ASICs, capacity swaps, each described with unit prices) and SELL TO THEM (your miners or power), and selling flips the table: they bid, you ask. Talking points match the deal, and reps say what they want in their own words. Characters are cleaned up too: hard hats are gone (everyone who wore one now has real hair), every character has a crisp, even outline instead of a soft brown halo, skin, hair and suit shading is banded like proper pixel art instead of speckled, and leftover orange and white pixels from the original suit now take each person's own colours.

v0.196 gives rivals their own storylines and makes campaigns saveable. Rivals form feuds and alliances from what they actually do (fighting over the same grid power or partners, fire sales, power deals); feuding companies stop trading, undercut each other and poach partners, while allies bail each other out, and it all runs on HASHWIRE. Rivals now come to you each quarter with buyout bids, joint ventures, attempts to poach your partners and alliance invitations; joining an alliance gets you friendly pricing from members and tougher terms from their enemies. Reps ask favours with deadlines (grow your capacity, stay away from a rival, put down a deposit); keeping your word or breaking it changes how they treat you for the rest of the game, and ignoring offers is an answer too. NAV has a STORYLINES journal of offers, favours, alliances, feuds and the story so far, LEAGUE opens a full standings table with quarterly trends and clickable company profiles, and SAVE / LOAD keeps three slots plus a quarterly autosave, with CONTINUE CAMPAIGN on the start screen.

v0.196 also gives the world memory and gear. Reps remember how you treated them: fair deals, squeezed prices, lowballs, walkouts on either side, pitches you walked past, headlines about their company and your acquisitions. They bring it up in conversation, and it changes their patience and opening price. The wardrobe now sells gear upgrades that change deals: scouters add leverage (the Quantum Scouter reads their real floor price), deal tablets add reputation, and premium outfits add presence. The news reel can switch between HASHWIRE (this game's market) and LIVE real-world headlines from bitcoinversus.tech: click the tag or press N. The Satoshi Vault partner is now Coldstack Custody, a bitcoin custody firm whose contract pays a 20M sat signing bonus into your own treasury; its rep is Decimus Quantificus.
v0.195 makes walking feel solid: the camera and every walking character now sit on the same screen-pixel grid, so characters no longer shimmer a pixel against the ground while moving, and the passing steps lift the body one pixel for a natural walking bob.

v0.194 makes the legs actually swap when walking sideways: the side-view art always led with the same leg, so each left/right stride now alternates between the near leg and the shaded far leg, for the main character and every walking cast member.

v0.193 gives the main character and every walking cast member a smooth walk: each direction now plays a proper stride, pass, stride, pass cycle (two steps per cycle, feet alternating facing up and down), the head no longer flickers or slides from frame to frame, and figures are centred on the neck instead of the swinging arms (side-view head wobble about 10 px down to about 2 px).

v0.192 makes deals feel like conversations. Reps on the street call out partnership pitches as you pass, and open with that pitch when you talk to them; surprise supplier offers open with them approaching you. Negotiations are now NEGOTIATE (talk them down), COUNTER OFFER (type your own dollar amount) and WALK AWAY, with a running conversation log, a patience rating out of 10, final offers, and counterparties who walk out if you stall or lowball. Every company now trades on its own: rivals buy miners from suppliers, sell spare power to each other, scoop up machines from struggling rivals and sign service contracts, and the HASHWIRE news reel at the top of the screen reports each deal with real amounts, including yours. Counterparties negotiate from their actual position: struggling companies open lower, give more ground and may offer to sell the whole company cheap (a discounted BUY COMPANY merger); dominant ones open higher, concede less and push harder if you look like you need the deal. Every rep now has a Roman tech name, such as Cornelia Cachius and Brutus Bandwidthus. Companies have punchier names too: Vantablock, Neon Halo, Arclight, Iron Comet, Zerohour, Bluefire, Signal Peak, Parallax, Hexforge and Epoch Prime mine; Cobalt Compute, Voltara Systems and Northstar Silicon sell hardware; partners include Cascadia Power, Forgelight Silicon and Satoshi Vault.

v0.191 puts every character in the main character's build and turns negotiations into a battle screen: the counterparty stands front-on across from your negotiator seen from behind, with name cards, RESOLVE and LEVERAGE bars, a battle intro, typed-out dialogue, offer and counter hits with price pop-ups, a free SIZE UP read of the other side, a deal-chance bar, keyboard selection and a celebration when the deal closes. Both negotiators hold a planted standing pose in battle, talking to anyone in the world shows their portrait in the dialog box, street reps are no longer blurry or jittery, and every amount on screen shows thousands separators.
