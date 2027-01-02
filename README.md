# Hash Race

Hash Race is a 2D Bitcoin mining strategy simulation built with Godot. Players build and operate a mining company by deploying ASIC infrastructure, securing electrical capacity, managing cooling and efficiency, expanding facilities, managing BTC and cash, researching technology, negotiating partnerships, and competing with other mining companies.

## Gameplay

Source version v0.233. The halving campaign: choose a starting company, region, market scenario, power contract and objective (survive three halvings, reach 0.01% of global hashrate, or acquire the starting fleet leader). The block-height subsidy cut drives the mining economics, distressed rivals and recovery-phase prices.

Time runs on a real-time clock that you pause or speed up (live, an hour, a day or a week per second). Each block is about 10 seconds at live speed and the books settle at midnight. Power prices, solar, wind and heat follow the hour of the day, and world events (energy crises, heatwaves, fee spikes, chip breakthroughs) come and go. Rival companies are run by founders who remember what you did to them: outbid one at auction and they undercut your power deals, rescue one and they become an ally. At night the street lights, windows and powered equipment light up. Your suit has two colors: the main suit color and a second color for the white armor plates and headphone ear cups. Pick both on the setup screen and change them any time from the Wardrobe. On a new campaign BOLT, a humanoid assistant robot, walks up to your character and talks you through the game (SPACE for the next line, Esc to skip); afterwards it parks by the HQ, where E opens its talk menu.

v0.201 adds the franchise layer (F7, or FRANCHISE + LEAGUE in the drawer). League Leaders ranks all ten companies on 27 stats in eight categories (computing, efficiency, energy, hardware, finance, infrastructure, personnel, research) for this season, last season, career and all-time records. Each calendar year closes with nine stat-based awards, from Hashrate Champion to Company of the Year; trophies fill a case beside your HQ and raise reputation, prospect quality and your lender terms. You start with a founding crew of three and grow the roster with your fleet: every employee has OVR, POT, age, experience, ten attributes and a specialty, earns XP from operations, repairs, builds, incidents, research and training, and spends 100 XP per attribute point. A training facility (Lv1-5, $25K to $25M) multiplies XP, rivals build their own, and staff age, win staff awards, earn certifications, retire and enter the Hall of Fame. Staff effects are bounded: they lift uptime, cut faults, interest and build time, and earn patents, but never change machine specs or exceed power limits. See [docs/FRANCHISE.md](docs/FRANCHISE.md).

v0.202 opens the front office. Every employee signs a contract of 1 to 20 years: talent decides how long anyone would offer, and each person's story decides what they want (a security seeker wants a long deal, a prove-it type a short one, others chase money, trophies, a training lab, a team to lead, loyalty or a small company where their work matters). Each free agent and draftee has a unique scouting report. Free agency runs all year: rivals bid on the people who fill their needs, and each agent signs the offer that suits them best on their decision day. You negotiate contracts face to face on the same screen as company deals (their ask depends on the best competing offer, the term and what your company offers them), or sign at their ask, and you can extend anyone in the last two years of a deal; when a contract runs out, they go to market. The draft follows graduation: the class is announced on 1 March, the draft is held on 1 June with the worst record picking first, scouting visits reveal a prospect's real ceiling and work ethic, and undrafted graduates become free agents. BOLT gives a tour of the front office the first time you open it and calls you over when the draft class is announced.

v0.203 puts the training facility on your land. It is a building on a lot you own, one per company: build a Training Room on any owned lot and grow it in place up to the Advanced Technology Institute (Lv5) if the lot is big enough (Lv2 needs 1.4 acres, Lv5 3.6 acres and a wide frontage; only three lots hold it). Each level takes weeks to months to build, costs upkeep and power, and staff train at the level below while an upgrade is going up. The lot menu and the TRAINING tab show which lots fit which level.

v0.204 applies the same rule to every lot business. Diners, repair shops, offices, freight depots, greenhouses and AI halls grow up to Lv3 (Truck Stop and Travel Plaza, Office Block and Office Campus, Logistics Hub, AI Supercluster...). Solar farms grow from 1.5 to 11 MW, hosting yards from 1 to 11 MW and battery storage from 4 to 32 MWh. Each level needs a lot with room for it (acres and frontage for buildings; space for the panels, battery units or containers), takes longer to build and earns more, and the level below keeps running while the next goes up. The lot menu shows how far each business can grow there. See docs/LOT_BUSINESSES.md.

v0.205 gets you round the maps faster on your own wheels. Buy them at the vehicle dealer (SHIFT+V): a motorcycle (2.6x walking speed, $14,000) or a company car (3.3x, $42,000). V gets on and off, and you steer with WASD in HQ City and on every region map. On the motorcycle you sit on the seat with your hands on the grips and your sneakers on the pegs. Every vehicle in the game (traffic, buses, freight trucks, tankers and your own) shares one scale sized against the characters. Parked cars are gone from the lots; freight trucks still come and go. See docs/VEHICLES.md.

v0.206 adds detail to the vehicles and the lot buildings. Vehicles get shaded bodies, glass that reflects the sky, and proper wheels, lamps and mirrors. The warehouse, glass tower, data centre, greenhouse, diner and gas station get lit and shaded walls, downpipes, lamps, vents, framed windows and their own fittings. Sizes and footprints are unchanged. See docs/VEHICLES.md.

v0.207 drops the e-bike and rebuilds the motorcycle as a detailed naked sport bike. The rider on it is made from your own sprite, so your hair, suit, pads, gloves and sneakers stay exactly as they look on foot. See docs/VEHICLES.md.

v0.208 adds a riding pose to the character sheet. On the motorcycle your character now sits properly, with knees up, sneakers on the pegs and gloves on the grips, in your own outfit. The county hall, grid buildings, farm buildings, powerhouse, chip fab, docked semis and partner offices get the same detail pass as the lot buildings, and the leftover bus stop signs are gone. See docs/VEHICLES.md.

v0.209 adds a car range at the dealer: City Hatchback, Company Sedan, Pickup Truck, Executive SUV, Electric Sedan and Sports Coupe. Each has its own art and goes faster the more it costs. Contracts now carry a dollar value, for example 5 yrs, $82.5K ($15.7K a year + $4.0K bonus), everywhere deals appear, and any term from 1 to 20 years can be offered. See docs/VEHICLES.md and docs/FRANCHISE.md.

v0.210 makes the front office feel like a real league. Salaries follow real engineering pay: about $56K a year at 55 OVR and $165K at 80. Releasing someone mid-contract pays a buyout of half what is still owed, and that shows as dead money. Rivals spend only what their mining margins allow. You can change the contract term at the negotiation table. Rivals also try to poach your best people: you get 10 days to counter face to face or match their ask, or they leave and you collect a transfer fee. See docs/FRANCHISE.md.

v0.211 lets you poach staff from rivals. The new RIVALS tab in the franchise hub shows each rival's roster. You can bid for someone face to face or at their ask, and the card shows the transfer fee and how likely their company is to match. If the rival doesn't match within 7 days, the person joins you and you pay the rival the fee. See docs/FRANCHISE.md.

v0.212 adds morale and a payroll view. Each employee has a mood that drifts with their pay against the market, your prestige and your training facility. It also changes with events: teammates poached or cut, new deals, and bids you didn't counter. Mood changes their working rating, XP gain, how loyal they are when rivals call and how much they ask. Unhappy people will reopen their deal at any time. The new PAYROLL tab shows payroll against a soft cap that grows with your fleet, a 50% luxury tax on anything over it, committed salary for the next six seasons, and who earns what against their market value. See docs/FRANCHISE.md.

v0.213 adds more front-office tools and finishes the vehicle work.
- Front office: retention bonuses and team offsites lift morale. Rival staff have moods too, and unhappy ones are easier to lure. Deals can carry clauses (team option, uptime bonus, no-poach). Rival rosters are deeper. A new INBOX tab collects everything waiting on you, and the PAYROLL tab forecasts next season.
- Vehicles: you can see yourself at the wheel in your own colours. You can respray or sell what you own. Traffic shows the new car models, and vehicles cost upkeep and fuel to run.

See docs/FRANCHISE.md and docs/VEHICLES.md.

v0.214 adds a units setting. MENU > UNITS switches between metric (km, km/h, °C, hectares) and imperial (miles, mph, °F, acres). It changes the vehicle dealer (top speed, fuel cost per distance, distance ridden), the temperature on the HUD and facility panels, and land on the region map, lots and franchise screens. The choice is saved in your settings, not the save game, so it carries over to every career. See docs/VEHICLES.md.

v0.215 redraws every car in detail. Bodies are smooth curves with glossy paint (sky reflections, a bright shoulder line, a horizon reflection, dark rockers). The glass is see-through: you can see the cabin with seats, headrests, the steering wheel and dashboard. Wheels have rim lips, brake discs, calipers and spokes in each model's own style, and the lamps, mirrors, plates, wipers and trim are detailed. You now drive in person: your own character, in your own outfit, is seen through the side glass, windscreen or rear window. Traffic cars, vans, trucks and buses have drivers too, and buses carry passengers. See docs/VEHICLES.md.

v0.216 redraws the motorcycle in the same detail. It has glossy paint on the tank, tail and side panel, chrome on the swing arm, fork and can, heat-tinted headers, and a finned engine with a trellis frame. The wheels have drilled discs, Y spokes and radial calipers. Up close you can see the chain and sprocket, a piggyback shock, a stitched seat, a projector headlamp and a TFT dash. See docs/VEHICLES.md.

v0.232 makes everything you buy count. Each purchase raises one or more of nine department ratings, and the first of each new kind teaches the employee who runs it; the shop shows the gain before you pay. Build an R&D building and pick a research lead to speed up patents, chip design and six breakthroughs that make every chip you design stronger and more efficient. People and HASHWIRE now talk about what is really happening in your campaign, the journal brings three new offers, and everyone in the game has a scouting report. Press C for the new company desk. Scouting a person now charges the price on the button. See docs/PURCHASE_IMPACT.md.

v0.233 gives every character a past. Founders, representatives, partners, suppliers, the locals and BOLT now have a hometown, a story, something they want and people they know; press C, open SCOUTING REPORTS, and click a name under KNOWS to follow the thread. Founders, suppliers, robots and you have portraits for the first time. Pick your own past from thirteen on the new-campaign screen (a story only, it changes no numbers). The new-campaign and negotiation screens stand in front of a pixel-art mining campus, and negotiations follow the campaign clock through dawn, day, dusk and night. HQ City has real wildflowers instead of loose squares, finer grass and drifting cloud shadows. Panels glow softly, names in the negotiation log are easy to read again, and the Grid & Government gate sign shows its whole name. See docs/CHARACTER_BACKGROUNDS.md.

Next release: you can go fishing. Buy a rod (the shop's new LEISURE page, or SHIFT+F), walk up to any water and press F: you sit down on your cooler, hold SPACE and let go to cast, press SPACE when the bobber goes under, then reel in and let go whenever the fish pulls. There are 23 kinds of fish in six waters (the beaches of HQ City, the harbour, Partner Ridge's lake, the rivers, Cascade's reservoir and a hole in the Frontier's ice), three rods, three baits, a legend in every water and a fish log to fill. Every fish goes back and it earns nothing: it is there to unwind. See docs/FISHING.md. The way the maps look has changed too: the open land on the region maps is real ground now, not flat squares of colour. Wind Plains has wind-combed dry grass, River Valley a thick meadow with wildflowers, the Oil Fields cracked dirt with damp hollows and dead brush, Snow Country drifts and animal tracks, and Sage Flats rippled sand, while the towns get HQ City's kind of lawn. Grass creeps over the edges of trails, fields and river banks. It is painted once when a map opens (Godot/scripts/region_ground.gd), so walking around costs next to nothing extra. HQ City after dark is new as well. Where loose white dots used to float on roofs and walls, you now see into the rooms behind each window: offices with people working late, racks with green status lights, server halls, the yellow light of a chip fab, a cottage with curtains. Doors, signs and neon bands are lit (rivals in their company colour), light falls on the ground in front, and your container, mining hall, battery and solar tracker shine too. When the run policy stops the fleet, the racks at your HQ go dark. The pictures are painted by tools/generate_facility_night_sheet.py. All the water in the game is new too. The sea round HQ City has real waves, beaches and surf, and a wooded far shore where it used to stop at a ruler line. The harbour, the bay, Partner Ridge's lake and the reservoir have swells, wind patches and sun glitter over deep and shallow water, rivers flow, and the two dams send white water downstream. Lakes have round banks instead of steps, the quay shows its wall with fenders and ladders, and ships, buoys and the lighthouse are mirrored in the water. The swan boats, the canoe and the tugs are gone, and the pipes between a dam and its powerhouse no longer cross each other. The waves are drawn six times a second on a small canvas (Godot/shaders/water.gdshaderinc, Godot/scripts/region_water.gd), so they cost next to nothing.

Next release: the world map (G) is one painted country now instead of flat cards. Every region has its own landmarks: the dam and its spillways, the volcano, Neon Bay's towers on the water, wind turbines that turn, the port's cranes, the rail works. Roads with traffic, a river, a bay and a coast run through all of them, and after dark the windows, neon and street lamps shine by the game clock. Each region's whole status line can be read (most were cut off), the region under the mouse is described below the map, and the clock no longer covers two regions. The corner minimap shows a small picture of each region instead of letters. The art is painted by tools/generate_world_map.py. HQ City is a town now and not a row of buildings on an empty lawn. Every building has its own grounds: mining companies have yards with containers, coolers and transformers behind a fence, offices have hedges, trees and flower beds, ByteBite Eats puts tables out under parasols, the bank has a formal garden, the land office grows vegetables behind white pickets, and your HQ has stone steps between two lawns with pools. The roadside equipment stands on grass pavers. Nobody parks any more: where the region maps had car parks there are 18 new open lots, most of them between two offices on a main street, and you can buy each one and build a business on it. Westgate, Canyon Polytech and Ironworks Junction have lots for the first time. An empty lot is open grass you can walk across. See docs/LOT_BUSINESSES.md. Garden lamps come on after dark, and the trophy case is a glass cabinet. The grounds are painted by tools/generate_city_grounds.py. And night falls everywhere now. Only HQ City used to get dark; out in the regions it was always noon, even in Neon Bay. A region now has the light of the hour you drive out at. At dusk the lamps come on, and after dark Neon Bay lives up to its name: towers with lit offices under neon crowns, flats with people at the windows, shops shining on the pavement, blade signs in pink and blue. Cars, buses and your own vehicle drive with their lights on, the lighthouse sweeps the harbour, the cranes work under flood lights, flares light up the oil fields, and your mining halls, containers and offices glow on your sites. By day the maps look exactly as before. What shines is in Godot/scripts/region_night.gd.

Next release: Neon Bay is for sale. Nine landmarks of the metropolis can be yours, from Foundry Square ($2.4M) to Bay One, the tallest tower on the map ($60M). Each pays rent, carries your company's name and gives a benefit nothing else gives: faster research, cheaper loans, cheaper power, more customers for your businesses in that district and more. There are nine vacant city lots too, the dearest land in the game. And where you build matters now. Every region has strong and weak points: downtown, offices, diners and AI earn the most, but building, wages and power cost more; Sage Flats has cheap land and sun but nobody to rent an office to; the Energy Tech Park has cheap power. The world map, the lot menus and the hover cards say what a region is good at and what to watch out for. Businesses you already run earn a little more or less, depending on where they stand. See docs/REGIONS_AND_LANDMARKS.md.

v0.231 fills widescreen monitors. The bars at the sides are gone on 16:9, 21:9 and 32:9 screens: the map uses the whole width, the menu, clock and minimap follow the screen edges, the news ticker stretches across, and the shop, desks and negotiations stay centred. 16:10 screens look the same as before. Resizing the window while you visit a region no longer leaves HQ's panels in the wrong place. See docs/DISPLAY_AND_CAMERA.md.

v0.230 draws the game at your screen's own resolution, up to 4K and 8K, instead of enlarging a small picture. Text, menus, buildings and characters are sharper, and sprite edges are smooth. The game opens maximized; F11 switches to fullscreen and remembers it. The camera has more zoom steps on the mouse wheel, from all of HQ City to close-up, with buttons under the minimap. Zoom out past the widest step, or press ALL, to see the regions around you or the whole game map, and click a region to travel there. The clock text, region hints and trophy sign are easier to read. See docs/DISPLAY_AND_CAMERA.md.

v0.229 gives you an operations manager. Pick someone from your roster, or buy or lease a robot. They run the day-to-day by rules you set (F10): send crews to faults within a monthly budget, choose the best hours to mine, sell machines that stay switched off, and sign power contracts. Then they walk up to you with a report, and never while anyone else is talking. Robots have their own page in the shop: six models from $74K to $1.45M, each with ratings and full specs, that you can compare, buy or lease. BOLT stays your assistant. See docs/OPERATIONS_MANAGER.md.

v0.228 starts with your own names: type your company's name and yours on the new-campaign screen, and use the presets only if you want them. BOLT, the robot by your HQ, now has a talk menu (E): advice on where you stand, a deal negotiated for you with +10 leverage, how many sales calls get through, or the tutorial again. Suppliers only call when you have room for their machines and the cash to pay, and no call cuts into a conversation. BOLT also explains that real blocks take about 10 minutes and the game runs them at about 10 seconds.

v0.227 takes your chip all the way to a machine and a brand. Build a machine around your chip by choosing hashboards, clocks, power supply, cooling and firmware. Name it, pay for its engineering, and two months later it's yours to build, install or sell. Then launch your own miner brand and sell to the whole network against Bitmain, MicroBT and Canaan. You set the price, warranty and production; buyers choose on value, trust, warranty and wait time. Watch your market share month by month, and manage backlogs, warranty repairs, bad batches and rival companies buying your machines.

v0.226 lets you run your own mining pool and design your own mining chip. Both use quick setups, ★ recommended choices and a live preview of what you'll get, and explain the real process in plain words:
- **Mining pool (F8).** Other miners point their hashrate at your servers and you keep a fee. Choose a payout scheme (PPLNS, PPS+ or FPPS: who carries the block luck), a fee and servers. Then watch members arrive, and see blocks found against blocks expected each month. Expect DDoS attacks, hosting firms joining, fee wars and orphaned blocks.
- **Choose your mining pool (SHOP, or the F8 desk).** Eight rival pools have their own payout schemes, fees and incentives: fee-free months, loyalty rebates, transaction-fee bonuses and merge mining. Where your fleet mines changes what it earns. Market share moves month by month as miners, hosting firms and rival fleets switch pools, and pools cut fees, run promotions, go down in attacks and draw centralization worries.
- **Chip lab (F9).** Design a mining ASIC in five choices: process node, design focus, cooling, team and verification. Follow it through RTL design, tape-out and the fab to bring-up, where a bug means shipping it slower or paying for a respin. Then build miners at well under market price, install them or sell them to other miners.

See docs/MINING_POOL_AND_CHIPS.md.

v0.225 adds a career layer, takeover fights and fleet companies. Press Z for the CAREER desk:
- **Scorecard and milestones.** Every campaign ends with a grade (S to D) from company value, peak hashrate, best year, awards, buyouts, takeovers fought off, halvings and fleet companies. 14 milestones are earned once on this computer and unlock things for every later campaign: four logos and four palettes, founding charters (Freight Heritage, Repair Shop Roots, Corporate Raider, Fortress Board, Public Pedigree) and market scenarios (Long Winter, Supercycle, Hash War) on the setup screen.
- **New vehicles, unlocked by money.** The Luxury Grand Tourer ($240K), the Hypercar ($520K), and work vehicles you can buy as many of as you like: a Cargo Van, a Box Truck and a Heavy-Duty Crew Truck. Every vehicle unlocks the first time your cash reaches its price, and a NEW VEHICLES AVAILABLE! banner pops up with a button to the dealer.
- **Fleet companies.** Three trucks and 12 service runs let you found a logistics company that hauls outside freight. A cargo van plus a training facility with trainers lets you found a mobile hashboard repair company. Both earn every month, level up every six months, add to your company value and make your own service crews cheaper.
- **Takeover fights.** A hostile bidder now makes a tender offer, and if it gets past 50% the campaign ends: taken over. Fight back with greenmail, a white knight or a counter-bid for the raider. Activist funds buy in and make demands: meet them, buy them out, or they side with the next raider.

See docs/LEGACY_AND_FLEET.md.

v0.224 adds logos and brand reputation. Open MENU > BRAND & NAME, or the BRAND & LOGO tab of the HASHWIRE desk (I):
- **48 logos in 16 colors.** Pick from Hex Block, Bolt, Pickaxe, Gear, Crown, Circuit, Turbine, Rocket and many more. Four monogram logos use your company's initials, so they change when you rename. Click a logo or a color to preview it next to your name. A new logo costs $25K plus $8K a claimed site; a color change is free.
- **Where it shows.** Your logo hangs beside your name on your HQ sign, and every company's logo appears on the leaderboard and beside its HASHWIRE headlines. Every rival has its own logo in its own color.
- **Brand reputation (0-100).** It builds every month with your standing (DOMINANT +4 down to DISTRESSED -4), plus 1 a month once you've kept the same name and logo for a year. It adds up to 5% to your market cap and cuts what new hires ask for by up to 8%. A rename keeps 75% of it, and a new logo keeps 85%.

See docs/BRAND_IDENTITY.md.

v0.223 lets you rename your company at any time and sorts the news:
- **Rename.** Use MENU > RENAME CO., or the YOUR NAME tab of the HASHWIRE desk (I). It costs $40K plus $12K a claimed site, and the new name shows up everywhere straight away. As you type, a live read shows how it will land. Investors like a name that sounds like a miner. Hype words ("AI", "Quantum", "Moon") pop the share price, then it sags. A long name, ALL CAPS or renaming again within a year all count against you. Staff morale moves with the name. HASHWIRE runs the story with an analyst's take, and a rival founder comments on it.
- **Trademark claims.** A name too close to a rival's gets you sued. Settle, or rename within 30 days. Otherwise a court fines you twice the settlement and puts your old name back.
- **Rivals rebrand too.** A buyer may take a merged name after a takeover. Distressed rivals rebrand to leave their troubles behind, and dominant ones go "Global". A rival's share count stays the same through a rename.
- **Categories.** Every HASHWIRE headline is filed under DEALS, STOCK, REBRANDS, STAFF or MARKETS. The ticker tags each one, and the desk filters by category. NAME CHANGES lists every company with its former names. The franchise inbox sorts into STAFF, CONTRACTS and CORPORATE; CORPORATE holds trademark claims, hostile bids, your rename's market reaction and rival rebrands.

See docs/COMPANY_NAMES_AND_NEWS.md.

v0.222 adds a stock market and subsidiaries. Press O, or STOCK DESK in the shop's COMPANIES page or on the leaderboard:
- **Go public.** Once your market cap passes $20M and your standing is STABLE or better, IPO 10 to 40% of the company. Banks price it 10% under fair value and take 7%. A listed company can ISSUE 5 or 10% more stock (once every 90 days) or BUY BACK 2 or 5%, and pays $180K a year in listing costs.
- **Rival raids.** STRONG and DOMINANT rivals buy up your public float. At 20% they launch a hostile bid with a 30-day deadline. Hold 50% or more and it fails; otherwise they take board seats and skim 8% of every profitable month. Buy their stake back at a 25% premium (greenmail) or bring in a WHITE KNIGHT: a friendly fund buys new shares at a discount, diluting the raider below 20%.
- **Stakes in rivals.** The MARKET tab buys 1 or 5% of any rival, with the price moving as your stake grows. A stake cuts the buyout price, at 50% you hold the votes and a merger always passes, and if someone else takes the company over you're paid your share.
- **Subsidiaries.** Companies you buy now become subsidiaries that keep their brand, staff and sites. They earn brand hosting income but pay their own HQ costs. RENAME them, FOLD IN to bring the staff onto your roster and save 0.5% of your power bill per company (up to 2%), or SELL OFF to spin one back out as an independent rival.

See docs/STOCK_MARKET.md.

v0.221 adds land listings, company valuations and acquisitions:
- **Land & lots.** A LAND & LOTS page in the shop (B) lists every mining site on the region maps and every open business lot, with a picture, the power price, grid, room to grow, seller and the best business for each lot. BUY, LEASE or (for leased sites) BUY THE LAND from the card.
- **Financial leaderboard.** Press L, or LEADERBOARD in the shop, to rank every company by market cap. VALUATION shows market cap, share price, 30-day and 1-year change, a trend line, EV, book value, P/E and standing. FINANCIALS shows cash, debt, BTC, hashrate, fleet J/TH, power, land, sites, profit a month and miners. DEALS lists your acquisitions and rival takeovers. A bar shows each company's share of the industry. Click a column to sort.
- **Buy out or merge with rivals.** The shop's COMPANIES page (and the BUY OUT buttons on the leaderboard) sells every rival. BUY OUT pays market cap plus a 30% control premium and always goes through. A MERGER OFFER is cheaper, but the board votes and you can only ask once a month. Either way you take over their cash, debt, BTC, miners, power, land and region sites. Distressed companies sell at a discount, and each company you already own adds 20% to the next price. The founder cashes out and may come back with a new company.

See docs/FINANCE_LEADERBOARD.md.

v0.220 adds a build mode, 2D and top-down. Press U, or open MENU > BUILD MODE, to move the buildings on your campus: generators, coolers, the AI rack, the hydro loop, the substation, the transformer, the fuel tank and the backup generator. Drag one and drop it, or click it to pick it up and click again to put it down. The ghost turns green where it fits and red where it doesn't, with the reason (road, water, another building, outside your lot, no crew access). R rotates, X sends it to storage, right-click or Esc cancels, and WASD pans the view. A tray along the bottom lists everything on the campus and in storage, and you can place stored buildings straight from it. Spots are kept in the save. In the shop catalog, MOVE ON CAMPUS opens build mode with that item in hand. See docs/BUILD_MODE.md.

v0.219 turns the catalog into a market:
- **Compare.** Pin up to three items (P) and see them side by side, with the better value in each row in green.
- **Per-site quotes.** QUOTE AT prices miner profit and payback at any of your power pools, and miners you buy there run there.
- **Delivery and stock.** Big plant is built to order (5 to 30 days). Stock sells out, and rivals buy it too. EXPEDITE halves the wait for 35% more.
- **Used & refurb.** Cheaper second-hand miner lots each month, priced by condition. Worn machines cost a little uptime, and a repair lab halves that. SELL BACK clears out your least efficient machines.
- **Finance.** Items over $200k can be bought for 20% down and 36 monthly payments at your lender's rate.
- **Next steps.** A header line names your tightest limit (slots, power, cooling) and badges the items that fix it. Each item lists what it needs and what it leads to. The cooling retrofits are sold in the catalog.
- **Price trends.** Weekly sparklines on every miner.
- **Site plan.** A live view of your campus with the new plant drawn where it will stand.

See docs/SHOP_CATALOG.md.

v0.218 adds a picture shop catalog. Press B, or open MENU > SHOP CATALOG, in HQ City or on any region map. Every item you can buy (all 19 ASIC models, the infrastructure, and the 7 vehicles) is sorted into ten categories. Each card shows a picture, its key stat and its price, and you can sort by price or name. Picking a card opens a large animated picture with full specs, a short buyer's guide, what you already own and the buy buttons. Items that have campus art use it; every miner and every item without art has its own detailed drawing. See docs/SHOP_CATALOG.md.

v0.217 adds difficulty, a hashprice market and service runs.

- **Difficulty.** Pick Easy, Medium, Hard or Expert, or set nine sliders yourself: starting cash, market swings, power and hardware prices, loan interest, rival strength, crises, breakdowns and rush time. Choose at campaign setup or later from MENU > DIFFICULTY.
- **Market desk (K).** It charts hashprice ($/PH/day) and what moves it. You can sell your hashrate forward (swaps) or buy a floor under it (puts), and buy cheap miners from rivals in fire sales.
- **Service runs (J).** Sites call in faults that take part of the site offline and get worse the longer they wait. Drive to the Supply Port for parts and haul them to the site, or send a crew. Bigger vehicles carry more, and hard knocks break crates. Beat the rush clock for a bonus. Pickup deals let you haul discounted ASICs yourself.

See docs/MARKETS_SERVICE_DIFFICULTY.md.

F5 saves locally, the clock autosaves, and LOAD SAVED CAMPAIGN restores the campaign. F6 reports phase, operating margin, payback, break-even power cost and the rival founders. See [RUN_GAME.md](RUN_GAME.md) to play, and [docs/REAL_TIME_AND_LIVING_ECONOMY.md](docs/REAL_TIME_AND_LIVING_ECONOMY.md) and [docs/RIVAL_FOUNDERS.md](docs/RIVAL_FOUNDERS.md) for the systems.

v0.200 release candidate combines the HASHWIRE story journal (now on Y; F7 is the franchise hub) and tutorial with a mixed-model ASIC fleet, site-specific power placement and used-lot sales, founder relationships, real-time clock and contextual economic events. The negotiation deal sheet presents terms and supports bounded quantities on actual rival ASIC lots. The single campaign slot remains compatible with v0.199.


The playable world is an industrial Bitcoin-mining campus. Its visual hierarchy is generation to transformer/distribution to mining load, with a Command Center, sparse service roads, deliberate negative space, and readable infrastructure footprints. Facilities scale from MW modules toward compressed large-campus representations so growth remains understandable.

Core systems include ASIC deployment, air/hydro/immersion cooling, energy generation and storage, electrical distribution, company finance, BTC treasury management, research, partnerships, negotiation, character customization, navigation, and an explorable top-down world.

## Source architecture

`Godot/scenes/campaign_setup.tscn` starts the live `Godot/scenes/world.tscn` campaign. The world currently loads `Godot/scripts/world_v165.gd` and its gameplay inheritance chain; `Godot/scripts/world.gd` is a separate compatibility renderer, not the campaign. Git commits and GitHub Releases carry release history.

Reusable systems such as `grid_navigation.gd` and `infrastructure_inventory.gd` remain independent modules. Rendering and simulation should stay separated where practical so changing an asset does not require creating another world layer.

## Game artwork

Authored PNG, JPG and SVG files under `Godot/art/` are game-source assets. Validated artwork is preserved during source refactors. Current runtime artwork includes the player sheet, mining container, ASIC artwork, transformer, solar equipment, wind equipment, and a deployable diesel module from the existing energy atlas.

An asset counts as integrated only when a fresh run of the actual game visibly renders it. Source images, concept art, imports, or code references alone are not proof.

## Visual rules

Every dialogue, description and HUD box is neon on black: neon orange titles, names and warnings, neon green text, black panels with neon borders. `Godot/autoloads/neon_ui.gd` applies this to every control as it appears, so new UI picks it up without extra styling. Framed panels carry a soft glow in their border colour.

`Godot/scripts/skyline_backdrop.gd` paints the campus behind the new-campaign and negotiation screens (dawn, day, dusk or night). `Godot/scripts/portrait_frame.gd` draws a character portrait in front of a skyline in their own colour.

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

v0.198 puts the whole game in one build. The region maps, ownership, cargo and open-lot work (made alongside v0.193-v0.197 but missing from those releases) joins the v0.193-v0.197 walking and close-button work: the five-region world map with its build sites and calendar (next paragraph); land, pods and machines that can each belong to someone different (buy land outright or ground-lease it, rent pods to tenants or host a client's machines, lease miners from a lender; every hover card says who owns, runs and pays for what); sea freight you can watch (used-miner lots and ORDER BY SEA miners travel in 40 ft containers, 400 miners a box, and the Supply Port cranes unload your boxes onto the quay); and open lots on every region map that you can buy and build a business on (a diner, ASIC repair shop, offices, freight depot, heat-recovery greenhouse, solar farm, battery storage, AI inference hall or hosting yard). Walking sideways is now rigged from the standing pose: each leg stays whole from hip to boot, the legs pass each other (contact, passing, contact, passing) and the arm swings against them.

v0.198 opens the world map. HQ City is now the middle of five regions: walk into the glowing gate at the middle of any map edge, or press G for the world map (with a minimap in the corner), to reach Partner Ridge (north: partners, lenders, chip and cooling programs), the Frontier (west: four build sites in wind plains, river valley hydro, oil-field gas and snow country), the Supply Port (east: ASIC market with bulk buys, used-miner auction, transformer yard, scrap, container dock) and Grid & Government (south: demand response, fixed-price power contracts, large-load permits, county community fund). Each Frontier site grows one module per purchase from a 1 MW container up to a 10 GW cap; bigger containers, pods and halls unlock as a site grows, substations have real lead times, and modular builds trade cost per MW for speed against big halls. The campaign clock is now a calendar that opens on 1 Jan 2027 at block ~981,984: halvings and the subsidy follow block height until the last satoshi around 2140, fees rise as the subsidy fades, turns can be a day, week, month, quarter, year or custom length, every turn stops early at the next event (halving, build, delivery, permit, contract), NEXT EVENT mode (N) jumps straight to it, and campaigns can be any number of years.

v0.195 makes walking feel solid: the camera and every walking character now sit on the same screen-pixel grid, so characters no longer shimmer a pixel against the ground while moving, and the passing steps lift the body one pixel for a natural walking bob.

v0.197 rebuilds walking from scratch. The old movement code is gone and one new walker now moves the player: a quick, smooth start and stop, the same speed on diagonals, sliding along walls, slipping around corners and doorway edges instead of stopping dead, and click-to-walk routes that finish or give up instead of pushing forever. You can no longer get stuck next to a character: if you ever end up standing on blocked ground you can walk out in any direction. Typing an amount in a counter offer no longer walks the player, gamepads can walk too, and the negotiation screen now has an X button like every other screen (Esc still closes it).

v0.196 makes every screen easy to leave: character and building dialogs, company, market, treasury, life + site, league, wardrobe and the menu all have an X button in the top-right corner, and Esc closes whichever screen is on top, so talking to someone never leaves you stuck. Neutral is also removed from the gender choices; you now pick Woman or Man at campaign setup and in the wardrobe.

v0.194 makes the legs actually swap when walking sideways: the side-view art always led with the same leg, so each left/right stride now alternates between the near leg and the shaded far leg, for the main character and every walking cast member.

v0.193 gives the main character and every walking cast member a smooth walk: each direction now plays a proper stride, pass, stride, pass cycle (two steps per cycle, feet alternating facing up and down), the head no longer flickers or slides from frame to frame, and figures are centred on the neck instead of the swinging arms (side-view head wobble about 10 px down to about 2 px).

v0.192 makes deals feel like conversations. Reps on the street call out partnership pitches as you pass, and open with that pitch when you talk to them; surprise supplier offers open with them approaching you. Negotiations are now NEGOTIATE (talk them down), COUNTER OFFER (type your own dollar amount) and WALK AWAY, with a running conversation log, a patience rating out of 10, final offers, and counterparties who walk out if you stall or lowball. Every company now trades on its own: rivals buy miners from suppliers, sell spare power to each other, scoop up machines from struggling rivals and sign service contracts, and the HASHWIRE news reel at the top of the screen reports each deal with real amounts, including yours. Counterparties negotiate from their actual position: struggling companies open lower, give more ground and may offer to sell the whole company cheap (a discounted BUY COMPANY merger); dominant ones open higher, concede less and push harder if you look like you need the deal. Every rep now has a Roman tech name, such as Cornelia Cachius and Brutus Bandwidthus. Companies have punchier names too: Vantablock, Neon Halo, Arclight, Iron Comet, Zerohour, Bluefire, Signal Peak, Parallax, Hexforge and Epoch Prime mine; Cobalt Compute, Voltara Systems and Northstar Silicon sell hardware; partners include Cascadia Power, Forgelight Silicon and Satoshi Vault.

v0.191 puts every character in the main character's build and turns negotiations into a battle screen: the counterparty stands front-on across from your negotiator seen from behind, with name cards, RESOLVE and LEVERAGE bars, a battle intro, typed-out dialogue, offer and counter hits with price pop-ups, a free SIZE UP read of the other side, a deal-chance bar, keyboard selection and a celebration when the deal closes. Both negotiators hold a planted standing pose in battle, talking to anyone in the world shows their portrait in the dialog box, street reps are no longer blurry or jittery, and every amount on screen shows thousands separators.
