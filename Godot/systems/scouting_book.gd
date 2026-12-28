extends RefCounted
## v0.232 The scouting book: a report on every character in the game who is
## not an employee (employees have their own, franchise_contracts.gd report).
## Founders, company and partner representatives, suppliers, the people you
## pass on the maps, BOLT and the robots. Pure data and text: world_v165.gd
## adds what is true today (standing, grudges, deals).
##
## Each note is [background, strongest at, watch out for, what they say].

const FOUNDERS := {
    "Mara Quill": ["Ran night shifts at a substation for nine years before writing a business plan on the back of a load chart.", "Never misses a maintenance window.", "Slow to forgive a lost auction lot.", "Nobody ever went broke by cleaning the filters."],
    "Lux Moreau": ["Sold concert lighting, then mining hardware, then the idea of Lux Moreau.", "Raising money in a room full of cameras.", "Buys at the top when people are watching.", "If the headline is right, the numbers follow."],
    "Tessa Arkwright": ["Third-generation electrical contractor who has rebuilt more switchyards than some utilities.", "Knows what a site will really cost before anyone digs.", "Will trade profit for a relationship, and expects the same.", "Bring me a deal with two winners in it."],
    "Bram Kowal": ["Bought farmland nobody wanted, then the power line came through.", "Patience. Holds land for a decade if the price is wrong.", "Moves late in a boom.", "Dirt doesn't have a halving."],
    "Kit Ramsey": ["Project-finance prodigy who has been rich twice and broke once.", "Finds leverage where others see a wall.", "Borrows hardest right before a halving.", "Sleep is for people with fixed rates."],
    "Sol Navarro": ["Spent a career buying bankrupt power plants at the courthouse steps.", "Knows to the day when a rival runs out of cash.", "Circles companies in trouble. Don't be one.", "Somebody always overpays. I wait for the second owner."],
    "Wren Okafor": ["Quant who shorted the last three manias and was early every time.", "Buys when everyone else is selling.", "Hates agreeing with you, even when you're right.", "If it feels good, it's priced in."],
    "Remy Laurent": ["Former freight broker with a contact in every port.", "Turns three small deals into one large one.", "Remembers every handshake you walked away from.", "There's a price for everything. Let's find ours."],
    "Ada Brandt": ["Holds eleven patents in low-voltage logic and mentions none of them.", "Judges machines by J/TH and people by their test data.", "Slow to move until the model says yes.", "Show me the measurement."],
    "Gideon Pryce": ["Family money from coal, then gas, now hashrate.", "Never needs to sell.", "An insult lasts three generations.", "We have seen currencies come and go."],
}
const REPS := {
    "Octavia Gridius": ["Drafted interconnect rules before switching sides.", "Reading a tariff faster than the people who wrote it.", "Asks for one more concession after you agree.", "The grid has a memory. So do I."],
    "Juno Siliconia": ["Bench engineer who still carries a multimeter to meetings.", "Spots a bad hashboard by the sound of the fan.", "Undersells land, oversells silicon.", "Efficiency is just respect for electricity."],
    "Aurelia Voltana": ["Kept a hospital running through a five-day outage.", "Backup power, and calm people.", "Won't sign anything without a second feed.", "What's your plan for the day it all trips?"],
    "Rufus Concretus": ["Poured the foundations of half the sites on this map.", "Build schedules that hold.", "Thinks software is a rumor.", "Measure twice. Then make them measure."],
    "Seraphina Capitalis": ["Priced distressed debt before pricing miners.", "Structures that look generous and aren't.", "Silent when the offer is too good. Watch for it.", "Everyone's patient until the coupon is due."],
    "Nero Wattius": ["Energy trader with a storm tracker on every screen.", "Timing a power contract.", "Bluffs about other bidders.", "The best megawatt is the one you didn't use at 6 p.m."],
    "Agrippina Fleetwell": ["Moved ten thousand machines across a border in a week.", "Fleet logistics, down to the pallet.", "Impatient with small orders.", "A miner in a crate earns nothing."],
    "Cassius Capacitus": ["Planned stadium power before mining halls.", "Finding slack in a full building.", "Overcommits, then calls you for help.", "There's always room. It's a question of heat."],
    "Valeria Efficia": ["Shaved 4% off a fleet's bill and has never stopped talking about it.", "Tuning old machines to act young.", "Distrusts anything without a data sheet.", "Free hashrate is hiding in your firmware."],
    "Tiberius Ledgerus": ["Auditor turned dealmaker; keeps receipts from 1998.", "Land titles and long leases.", "Will reopen a deal over a rounding error.", "I read the appendix first."],
}
const PARTNER_REPS := {
    "Cornelia Cachius": ["Speaks for Cascadia Power and knows every feeder by number.", "Cheap power for customers who curtail when asked.", "Goes cold on anyone who misses a grid call.", "Drop load when I call and you'll love your rate."],
    "Antonia Bytella": ["Harborline Land's closer; walked every parcel in boots.", "Zoning. Permits move when Antonia calls.", "Marks up anything you look at twice.", "They aren't making more of it next to a substation."],
    "Lucius Kernelius": ["Builds for Ironclad Infra; started as a lineman.", "Interconnects on time.", "Quotes the ugly number first.", "Tell me the megawatts and I'll tell you the month."],
    "Marcus Solarius": ["Runs Forgelight Silicon's customer side.", "Early allocation of good chips.", "Best parts go to the biggest order.", "A better node beats a bigger building."],
    "Flavia Fibrella": ["Meridian Capital's lender to miners who survived 2022.", "Credit when banks say no.", "Reads your runway before your pitch.", "I lend to people who open bad news first."],
    "Gaius Hashimus": ["ByteBite Eats sends the lunch trucks, and Gaius sends the invoices.", "Steady small income.", "Will talk about burgers for an hour.", "A fed crew fixes things faster."],
    "Quintus Routerius": ["Overclock Sports; sold naming rights to a parking lot.", "Making a mining company famous.", "Every deal needs a mascot.", "Nobody cheers for hashrate. Yet."],
    "Claudia Nimbus": ["Blue River Energy's river-to-rack specialist.", "Clean power, long contracts.", "Slow in a dry year.", "Water doesn't send you a fuel bill."],
    "Decimus Firewallus": ["Guards Satoshi Vault's cold storage and most of its secrets.", "Keeping coins where you left them.", "Trusts nobody, including you.", "Not your keys? Then we should talk."],
}
const SUPPLIERS := {
    "Marcella Mainframia": ["Sells for Cobalt Compute; has never once called at a good time.", "Small, honest lots.", "Folds early. Push gently.", "I've got eight units with your name on them."],
    "Brutus Bandwidthus": ["Voltara Systems' heavyweight.", "Volume.", "Opens high and enjoys it.", "That's the friendly price."],
    "Silvia Serverus": ["Engineers the deal and the server.", "Efficiency figures you can trust.", "Patience is short, and visible.", "Run my numbers. I'll wait. Briefly."],
}
const CAST := {
    "Juno Kade": ["Chip-floor lead at Partner Ridge, first in and last out.", "Explains silicon to anyone.", "Forgets lunch, meetings and birthdays.", "Every generation we think it's the last easy win."],
    "Imani Vale": ["Hydro engineer who grew up beside the spillway.", "Reading a river.", "No small talk before 9 a.m.", "The water decides. I negotiate."],
    "Rook Calder": ["Field boss who has rebuilt sites after two hurricanes.", "Getting a dead site hashing by nightfall.", "Rough with paperwork.", "If it hums, leave it. If it buzzes, run."],
    "Field Operator": ["The utility's eyes on the yard.", "Knows when a transformer is about to go.", "Reports what they see, to everyone.", "That bushing's been weeping since Tuesday."],
    "Campus Lead": ["Runs the campus day shift.", "Keeping forty people pointed one way.", "Meetings about meetings.", "What's blocking you? Good. Let's move it."],
    "Campus Analyst": ["Turns meter readings into arguments.", "Finds the site that's quietly losing money.", "Won't round.", "It's 3.7%. It's never 'about four'."],
    "Campus Engineer": ["Fixes what the vendor says can't be fixed.", "Hashboards under a microscope.", "Hoards spare parts.", "I can save that board."],
    "Campus Planner": ["Draws next year's site on this year's napkins.", "Seeing three buildings ahead.", "Falls in love with a layout.", "Leave a gap. You'll want the gap."],
    "Campus Security": ["Walks nine miles a night.", "Noticing the van that wasn't here yesterday.", "Suspicious of balloons.", "Badge, please. Yes, again."],
    "Campus Surveyor": ["Knows where every buried cable really is.", "Ground truth.", "Hates digging on a Friday.", "The map's wrong. I'm not."],
    "Campus Technician": ["Two hundred fan swaps a month.", "Speed with a screwdriver.", "Music. Loud.", "Dust is the real competitor."],
    "Campus Hydro Lead": ["Keeps the coolant moving.", "Hearing a pump fail a week early.", "Checks valves twice, then checks yours.", "Warm out, cool in. That's the job."],
    "Maya Okafor": ["Procurement buyer between two auctions.", "Knows a fair used price.", "Never says who else is bidding.", "Ask how many hours are on it."],
    "Theo Lindqvist": ["Data-center architect on a site tour.", "Airflow.", "Judges your cable trays.", "Hot aisle, cold aisle. It's not optional."],
    "Priya Raman": ["Power-market analyst, off the clock.", "Spotting a spike a day out.", "Checks prices mid-sentence.", "It'll be cheap at 3 a.m. It always is."],
    "Diego Alvarez": ["Crane operator with a perfect record.", "Precision under wind.", "Won't lift on your schedule.", "Slow is smooth."],
    "Hana Sato": ["Firmware consultant; three companies think Hana works only for them.", "Undervolting.", "Speaks in version numbers.", "Try the old build. Trust me."],
    "Kwame Mensah": ["Land agent with a trunk full of maps.", "Knows which farmer will sell.", "Friendly until the deposit.", "Good fences, good leases."],
    "Elena Petrova": ["Insurance assessor who has seen every fire.", "Risk nobody mentioned.", "Hard to make smile.", "Where's your extinguisher? No, the full one."],
    "Jamal Brooks": ["Community organizer who gets sites approved, or doesn't.", "Turning neighbors into allies.", "Counts the jobs you promised.", "Tell us about the noise first."],
    "Sofia Reyes": ["Reporter on HASHWIRE's energy desk.", "Finding the second source.", "Everything is on the record.", "Is that a comment?"],
    "Arjun Mehta": ["Graduate engineer looking for a first real shop.", "Learns a system in a weekend.", "Asks why. Then why again.", "Who trains people here?"],
    "Nia Walker": ["Drone pilot who inspects lines for the county.", "Finding a hot joint from 200 feet.", "Always looking up.", "Your number four insulator is cracked."],
    "Lukas Weber": ["Freight dispatcher with four phones.", "Getting a load there today.", "Promises everyone 'first thing'.", "It's on the truck."],
    "Grace Liu": ["Fund analyst counting containers from the fence.", "Estimating your hashrate from the parking lot.", "Publishes whether you like it or not.", "I'd guess forty megawatts. Close?"],
    "Tomas Silva": ["Lineman, twenty-two years on the poles.", "Working in any weather.", "Tells every story twice.", "Respect the dead line. It might not be."],
    "Zainab Yusuf": ["Runs a small pool from a back office.", "Luck, and the statistics of luck.", "Recruits constantly.", "Variance is just rent you pay for freedom."],
    "Owen Clarke": ["Retired trader who mines on three machines for fun.", "Cycles. Has lived through all of them.", "Free advice, unlimited.", "I bought at the top once. Builds character."],
}
const BOLT := ["Your campus assistant since day one: part forklift, part encyclopedia.", "Explaining anything, any number of times.", "Relentlessly cheerful.", "Beep boop! Happy hashing, boss!"]

static func note(book: Dictionary, name: String) -> Array:
    return book.get(name, ["New to these parts; nobody has a file yet.", "Keeping a low profile.", "Unknown quantity.", "We haven't met."])

## Ratings for a character with no stat sheet of their own: steady for the
## same name, with the skills their job needs near the top.
static func traits(name: String, strong: Array = []) -> Array:
    var out: Array = []
    for t in ["Know-how", "Dealmaking", "Nerve", "Patience", "Network"]:
        var h := absi(("%s/%s" % [name, t]).hash())
        out.append([t, (78 + h % 18) if strong.has(t) else (42 + h % 40)])
    return out

## A founder's ratings come from the temper the game really plays them with.
static func founder_traits(a: Dictionary) -> Array:
    return [["Auction appetite", roundi(float(a["bid"]) * 100.0)], ["Risk taking", roundi(clampf(float(a["leverage"]) / 0.25, 0.0, 1.0) * 95.0)],
        ["Loyalty to allies", roundi(clampf(float(a["deal_rate"]) / 0.35, 0.0, 1.0) * 95.0)], ["Holds a grudge", roundi(clampf(float(a["grudge"]) / 1.4, 0.0, 1.0) * 95.0)],
        ["Forgives", roundi(clampf(float(a["forgive"]) / 6.0, 0.0, 1.0) * 95.0)]]

## How to handle a founder, from the same numbers.
static func founder_advice(a: Dictionary) -> String:
    if float(a["grudge"]) >= 1.2:
        return "Think twice before outbidding this one: a slight lands hard and your next power price pays for it."
    if float(a["deal_rate"]) >= 0.3:
        return "Worth having as an ally: sends more deals than anyone."
    if float(a["forgive"]) >= 5.0:
        return "Cools off fast. A lost auction is forgotten within months."
    if float(a["bid"]) >= 0.75:
        return "Turns up at almost every used-machine auction. Expect to pay a premium to win."
    return "Predictable. Deals straight and expects the same."

static func note_lines(n: Array) -> Array:
    return [String(n[0]), "Best at: %s" % String(n[1]), "Watch out: %s" % String(n[2])]
