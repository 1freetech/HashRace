# What each region is good at, and Neon Bay's landmarks

No region is best at everything. Where a business stands decides what it costs to build, what it
pays for wages and power, and who walks in.

## Regions

The world map (G), every lot's menu and every lot's hover card show a region's strong points
(GOOD) and weak points (WATCH OUT). The words are made from the numbers the game uses
(`region_traits.gd`), so they can't disagree.

| Region | Good | Watch out |
| --- | --- | --- |
| Old Station | site power up to 20% cheaper, site uptime up to +0.8% | site uptime as low as -0.4% |
| Ember Caldera | site power up to 42% cheaper, site uptime up to +1.0% | site uptime as low as -0.6%, site building up to 14% dearer |
| Cascade Dam | site power up to 40% cheaper, site uptime up to +1.4% | site building up to 10% dearer |
| Neon Heights | diners +80%, offices +80%, AI +60%, R&D lab +20%, repair +20% | dear land (x15), solar -38%, freight -30%, building costs +30%, wages +25%, build time +15%, power price +15%, greenhouses -10% |
| Compute Park | offices +30%, AI +30%, R&D lab +10%, site uptime up to +0.4%, hosting +10%, site power up to 4% cheaper | diners -10%, solar -10%, site building up to 8% dearer, building costs +6%, wages +5% |
| Partner Ridge | offices +40%, R&D lab +5%, greenhouses +10%, AI +10% | freight -20%, repair -10%, solar -10%, building costs +10%, wages +5% |
| Energy Tech Park | greenhouses +40%, site power up to 38% cheaper, storage +20%, power price -18%, AI +15%, site uptime up to +0.8%, repair +10% | diners -20%, offices -20%, site building up to 12% dearer, build time +10% |
| Sunbasin Solar | site power up to 34% cheaper, site uptime up to +0.6% | site uptime as low as -1.2% |
| Canyon Polytech | R&D lab +12%, staff training +10%, solar +24%, diners +20%, site power up to 16% cheaper, site uptime up to +0.6%, repair +10% | freight -20%, wages +5%, site building up to 4% dearer |
| Westgate | offices +40%, diners +20%, site power up to 12% cheaper, site uptime up to +0.4%, AI +10% | freight -10%, wages +10%, building costs +6%, site building up to 6% dearer |
| Neon Bay Core | offices +100%, diners +90%, AI +45%, storage +40%, staff training +5% | dear land (x17), solar -38%, building costs +35%, freight -30%, wages +30%, build time +20%, power price +15%, greenhouses -10% |
| The Frontier | site power up to 45% cheaper, site uptime up to +1.4% | site building up to 18% dearer, site uptime as low as -2.2% |
| HQ City | banks, rivals and your HQ in one place | no lots for a business |
| Supply Port | freight +50%, repair +30%, diners +20%, building costs -8% | wages +12%, AI -10% |
| Mesquite Gas Hub | site power up to 48% cheaper, site uptime up to +0.6% | site uptime as low as -2.0%, site building up to 4% dearer |
| Blackrock Landfill | site power up to 44% cheaper | site uptime as low as -1.6% |
| Ironworks Junction | freight +40%, diners +20%, repair +20%, site power up to 18% cheaper, building costs -10%, build time -10% | offices -30%, AI -10%, power price +5% |
| Neon Foundry | diners +70%, repair +70%, offices +40%, staff training +15%, freight +30%, AI +20% | dear land (x12), solar -24%, building costs +20%, wages +20%, power price +10% |
| Sage Flats | cheap land (x1.7), diners +50%, solar +38%, site power up to 24% cheaper, building costs -12%, freight +10%, wages -10% | offices -40%, AI -25%, site uptime as low as -1.0%, greenhouses -10%, build time +10% |
| Grid & Government | storage +30%, solar +14%, diners +10%, offices +10%, power price -10% | build time +20% |
| Hosting Exchange | offices +30%, repair +20%, freight +20%, hosting +20%, AI +10%, build time -10% | power price +6% |

"Site" means a claim or parcel for a mining site; those terms are not new. Everything else is about
businesses on lots:

- **Customers** (diners, offices, AI ...): the business's revenue.
- **Building costs, build time, wages, power price**: what the business pays. The training
  facility has one price and build time everywhere; its wages and power follow the region.
- **R&D lab**: research points while your R&D building stands there.
- **Staff training**: staff XP while your training facility stands there.
- **Solar** sells at the market price, so a region's own power price does not change it. Towers
  shade the panels in Neon Bay.

Neon Bay is the metropolis. An acre costs 11 to 20 times the market price there (nowhere else more
than 8), and building, wages and power cost more as well. Offices, diners and AI earn more there than
anywhere else, and the labs and schools are next door. Solar, freight and hosting belong elsewhere.

## Landmarks

Nine of Neon Bay's best-known places can be bought: walk up and press E, or use LAND in the shop.

| Landmark | District | Price | Net a month | Benefit while it is yours |
| --- | --- | --- | --- | --- |
| Heights Spire | Neon Heights | $34.0M | $850k | research runs 10% faster |
| Sky Dish | Neon Heights | $7.5M | $189k | tenants pay 8% more for your pods, on every site |
| Heights Plaza | Neon Heights | $4.2M | $101k | your businesses in Neon Heights take in 15% more |
| Bay One | Neon Bay Core | $60.0M | $1.47M | new loans cost 0.5 points less interest |
| Ledger Tower | Neon Bay Core | $16.0M | $400k | your whole company pays 1.5% less for market power |
| Bull Plaza | Neon Bay Core | $6.5M | $155k | your businesses in Neon Bay Core take in 15% more |
| Foundry Tower | Neon Foundry | $18.0M | $449k | businesses cost 8% less to build, in every region |
| Cooling Works | Neon Foundry | $9.5M | $235k | your whole fleet runs 0.2% more of the time |
| Foundry Square | Neon Foundry | $2.4M | $59k | your businesses in Neon Foundry take in 15% more |

- Prices and rents are for the land price a campaign starts with. Both follow the land market at
  half its pace.
- A landmark pays back in about 40 months. The best business on a lot takes 6 to 15, so what
  you buy a landmark for is its benefit.
- Your company's name goes on the tower or the square.
- Selling brings 90% of the day's price, and the benefit ends. It asks for a second press.
- Landmarks count toward your company's value and are saved with the run.

## Code

| File | What |
| --- | --- |
| `Godot/scripts/region_traits.gd` | each region's multipliers, and the words made from them |
| `Godot/scripts/lot_catalog.gd` | `fit` (customers by region) and `SUN` |
| `Godot/scripts/landmark_catalog.gd` | the landmarks: place, price, rent, benefit |
| `Godot/scripts/world_landmarks.gd` | buying, selling, rent, benefits, hover cards |
| `Godot/scripts/region_map.gd` | the landmarks' menus, signs and names |
| `Godot/tests/test_landmarks.gd` | places, prices, benefits, the save, and that every region has two sides |
