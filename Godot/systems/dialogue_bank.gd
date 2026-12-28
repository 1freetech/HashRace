extends RefCounted
## v0.232 What people say depends on what is happening. Each line has the
## flags it needs ("if", all of them) and who can say it ("who"); {fields}
## are filled from the context. A line only shows while it is true. Pure
## data: world_v165.gd dialogue_context() works out the flags and fields.
##
## who: rival, partner, crew (your employees), local (people on the maps).

const LINES := [
    # What you just bought.
    {"who": "rival", "if": ["bought"], "t": "Saw the trucks. {bought}, was it? Bold."},
    {"who": "rival", "if": ["bought"], "t": "We looked at {bought} too. Our board blinked. Yours didn't."},
    {"who": "partner", "if": ["bought"], "t": "Congratulations on {bought}. Let's put it to work together."},
    {"who": "partner", "if": ["bought"], "t": "{bought}! Now you need someone who can fill it."},
    {"who": "crew", "if": ["bought"], "t": "{bought} landed. My hands are already dirty."},
    {"who": "crew", "if": ["bought"], "t": "I've read the {bought_name} manual twice. Some of it's even right."},
    {"who": "local", "if": ["bought"], "t": "They say you just took delivery of {bought}. Big talk at the diner."},
    # Research.
    {"who": "rival", "if": ["lab"], "t": "What are you building in that R&D place? Asking for a friend."},
    {"who": "rival", "if": ["breakthrough"], "t": "{breakthrough}? Our engineers said that was years away."},
    {"who": "partner", "if": ["lab"], "t": "An R&D building changes how people read you. Us included."},
    {"who": "partner", "if": ["breakthrough"], "t": "Word is you cracked {breakthrough}. Our {sector} people would love a look."},
    {"who": "crew", "if": ["lab"], "t": "The lab's lights were on at midnight again. Good sign."},
    {"who": "crew", "if": ["lab_lead"], "t": "{lead} has the whole team chasing {next}. We'll get there."},
    {"who": "crew", "if": ["breakthrough"], "t": "{breakthrough} works. I've checked it nine times."},
    {"who": "crew", "if": ["no_lab"], "t": "Give the silicon people a proper R&D building and watch what happens."},
    {"who": "local", "if": ["lab"], "t": "My cousin interviewed at your R&D building. They asked about voltage for an hour."},
    # The market.
    {"who": "rival", "if": ["price_up"], "t": "Bitcoin up {move}% in a month and everyone's a genius. Even us."},
    {"who": "rival", "if": ["price_down"], "t": "Down {move}% this month. We've got cash. Have you?"},
    {"who": "partner", "if": ["price_up"], "t": "With bitcoin at {btc}, my phone hasn't stopped. Yours is the call I returned."},
    {"who": "partner", "if": ["price_down"], "t": "Rough month at {btc}. That's when good partnerships get signed."},
    {"who": "crew", "if": ["price_up"], "t": "Up {move}% this month! Can we talk about the coffee machine?"},
    {"who": "crew", "if": ["price_down"], "t": "Price is down {move}%. The machines don't know that. Keep them running."},
    {"who": "local", "if": ["price_up"], "t": "Bitcoin at {btc}. My barber has opinions again."},
    {"who": "local", "if": ["price_down"], "t": "Is it true you miners are in trouble? Price fell {move}%."},
    # The halving.
    {"who": "rival", "if": ["halving_near"], "t": "{halving_days} days to the halving. Half this room won't make it."},
    {"who": "partner", "if": ["halving_near"], "t": "{halving_days} days until the halving. Lock your costs before, not after."},
    {"who": "crew", "if": ["halving_near"], "t": "{halving_days} days to go. I'm tuning everything I can reach."},
    {"who": "local", "if": ["halving_near"], "t": "What happens when that halving thing hits? {halving_days} days, right?"},
    {"who": "rival", "if": ["halving_fresh"], "t": "Subsidy's cut in half and you're still standing. Noted."},
    {"who": "crew", "if": ["halving_fresh"], "t": "Same work, half the coins. Efficiency's everything now."},
    # Your standing.
    {"who": "rival", "if": ["first"], "t": "Number one. Enjoy the view. Everyone's aiming at it."},
    {"who": "rival", "if": ["first"], "t": "We used to compare ourselves to the market. Now it's you."},
    {"who": "rival", "if": ["last"], "t": "Still here, {you}? I admire that. Truly."},
    {"who": "partner", "if": ["first"], "t": "Everyone wants to say they work with {you}. Let's make it official."},
    {"who": "local", "if": ["first"], "t": "You're {you}, right? Biggest name around here now."},
    {"who": "rival", "if": ["debt"], "t": "That's a lot of debt, {you}. Lenders talk, you know."},
    {"who": "partner", "if": ["debt"], "t": "Let's keep this light on cash. I know what your balance sheet looks like."},
    {"who": "partner", "if": ["cash"], "t": "You're sitting on real cash. Let me show you somewhere better for it."},
    {"who": "crew", "if": ["cash"], "t": "The bank balance looks healthy. So does my wish list."},
    {"who": "local", "if": ["famous"], "t": "My kid has your logo on a lunchbox. Not joking."},
    {"who": "partner", "if": ["famous"], "t": "Your name opens doors now. Mine included."},
    # Company ratings.
    {"who": "crew", "if": ["strong_dept"], "t": "Our {strong} team is the one people copy. {strong_rating} and climbing."},
    {"who": "crew", "if": ["weak_dept"], "t": "Honest answer? {weak} is where we're thin. Buy or hire, but do something."},
    {"who": "rival", "if": ["strong_dept"], "t": "Whoever runs {strong} for you, tell them we're hiring."},
    # The team.
    {"who": "crew", "if": ["low_morale"], "t": "People are tired, boss. An offsite would go a long way."},
    {"who": "crew", "if": ["high_morale"], "t": "Best mood I've seen on this floor in years."},
    {"who": "crew", "if": ["patents"], "t": "{patents} on the wall. My mother has a photo of it."},
    {"who": "crew", "if": ["robots"], "t": "The robot waved at me. I waved back. Are we friends now?"},
    {"who": "local", "if": ["robots"], "t": "Was that a robot walking your fence line? It said good evening."},
    {"who": "local", "if": ["hyper"], "t": "That hypercar yours? You can hear it from the port."},
    {"who": "rival", "if": ["hyper"], "t": "Nice hypercar. Is that where the maintenance budget went?"},
    {"who": "rival", "if": ["chip"], "t": "You make your own chips now. I'd like to pretend that doesn't worry us."},
    {"who": "crew", "if": ["chip"], "t": "Our own silicon in our own racks. Still doesn't feel real."},
    # Always true.
    {"who": "crew", "if": [], "t": "Give me clean power and an hour and I'll give you uptime."},
    {"who": "crew", "if": [], "t": "I walk the rows every morning. You hear trouble before you see it."},
    {"who": "crew", "if": [], "t": "Ask me what I'd buy next. Go on."},
    {"who": "local", "if": [], "t": "Loud neighbors, you miners. Good tippers, though."},
    {"who": "local", "if": [], "t": "Is it true each of those boxes draws as much as my house?"},
    {"who": "local", "if": [], "t": "I remember when this was all gravel."},
]

## Lines for `who` that are true in this context, most specific first.
## ctx: {"flags": {name: true}, fields...}.
static func lines(who: String, ctx: Dictionary, always: bool = true) -> Array:
    var flags: Dictionary = ctx.get("flags", {})
    var out: Array = []
    for raw in LINES:
        var l: Dictionary = raw
        if String(l["who"]) != who:
            continue
        var needs: Array = l["if"]
        if needs.is_empty() and not always:
            continue
        var ok := true
        for f in needs:
            if not bool(flags.get(f, false)):
                ok = false
                break
        if ok:
            out.append(l)
    out.sort_custom(func(a, b) -> bool: return (a["if"] as Array).size() > (b["if"] as Array).size())
    return out.map(func(l: Dictionary) -> String: return sentence(String(l["t"]).format(ctx)))

static func sentence(t: String) -> String:
    return t.left(1).to_upper() + t.substr(1)

## One line for a person: the same one all day, a new one tomorrow.
static func pick(who: String, name: String, day: int, ctx: Dictionary) -> String:
    var bank := lines(who, ctx, false)
    if bank.is_empty() or absi(("%s:%d:own" % [name, day]).hash()) % 3 == 0:
        bank = lines(who, ctx, true)
    return String(bank[absi(("%s:%d" % [name, day]).hash()) % bank.size()]) if not bank.is_empty() else ""
