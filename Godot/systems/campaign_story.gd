extends RefCounted
## Pure campaign state: no scene dependencies, no random draws per rendered frame.
const INTERVAL := 30.0
const MAX_HISTORY := 40
var state: Dictionary = {}

func initialize(day: float, machines: int, saved: Dictionary = {}) -> void:
    state = {"next": day + INTERVAL, "pending": {}, "history": [], "seen": {},
        "tutorial": "offered", "baseline": machines}
    for key in state.keys():
        if saved.has(key):
            state[key] = saved[key]
    state = state.duplicate(true)

func record(day: float, line: String) -> void:
    var history: Array = state["history"]
    history.push_front({"day": day, "text": line})
    if history.size() > MAX_HISTORY:
        history.resize(MAX_HISTORY)

func finish(day: float, result: String) -> void:
    var event: Dictionary = state["pending"]
    if event.is_empty():
        return
    record(day, String(event["title"]) + ": " + result)
    state["seen"][String(event["id"])] = day
    state["pending"] = {}

func deadlines(day: float) -> Array:
    if state.is_empty():
        return []
    var out: Array = []
    var pending: Dictionary = state["pending"]
    var due := float(state["next"]) if pending.is_empty() else float(pending["expires"])
    if due > day:
        out.append({"in": due - day, "label": "HASHWIRE story review" if pending.is_empty() else "HASHWIRE offer expires"})
    return out

func _offer(day: float, id: String, kind: String, title: String, detail: String, extra: Dictionary = {}) -> Dictionary:
    var event := {"id": id, "kind": kind, "title": title, "detail": detail,
        "expires": day + 7.0}
    event.merge(extra)
    state["pending"] = event
    record(day, title)
    return event

func update(day: float, context: Dictionary) -> Dictionary:
    var pending: Dictionary = state["pending"]
    if not pending.is_empty():
        var idx := int(pending.get("rival", -1))
        var rivals: Array = context.get("rivals", [])
        if idx >= 0 and idx < rivals.size() and bool(rivals[idx].get("merged", false)):
            finish(day, "Company acquired")
        elif day >= float(pending["expires"]):
            finish(day, "Offer expired")
        else:
            return {}
    if day + 0.001 < float(state["next"]):
        return {}
    state["next"] = day + INTERVAL
    var seen: Dictionary = state["seen"]
    var rivals: Array = context.get("rivals", [])
    for i in range(rivals.size()):
        var rival: Dictionary = rivals[i]
        var id := "receivership:%d" % i
        if bool(rival.get("receivership", false)) and not bool(rival.get("merged", false)) and not seen.has(id):
            return _offer(day, id, "receivership", "%s enters receivership" % String(rival.get("name", "Rival")),
                "Lenders are considering an acquisition of the distressed miner. Review its actual fleet and financial position.", {"rival": i})
    var company := String(context.get("company", "Your company"))
    var region := String(context.get("region", "center"))
    var cash := float(context.get("cash", 0.0))
    var debt := float(context.get("debt", 0.0))
    var margin := float(context.get("daily_margin", 0.0))
    if margin < 0.0 and cash < -margin * 90.0 and day - float(seen.get("runway", -1000.0)) >= 180.0:
        return _offer(day, "runway", "runway", "%s faces a liquidity squeeze" % company,
            "At the current cash margin the company has less than 90 days of runway. Review treasury and operating economics before expanding.")
    if float(context.get("fixed_price", 0.0)) <= 0.0 and day - float(seen.get("power", -1000.0)) >= 365.0:
        return _offer(day, "power", "power", "Utility offers a two-year power contract",
            "A fixed tariff can protect your %s operations from market volatility. Early cancellation carries the usual contract fee." % region)
    if debt > cash and day - float(seen.get("debt", -1000.0)) >= 180.0:
        return _offer(day, "debt", "runway", "Lenders scrutinize %s" % company,
            "Outstanding debt exceeds cash reserves. Review financing and halving exposure.")
    if int(context.get("chip", 0)) < 3 and int(context.get("machines", 0)) > 0 and day - float(seen.get("research", -1000.0)) >= 365.0:
        return _offer(day, "research", "research", "Semiconductor research briefing",
            "Partner Ridge is evaluating efficiency improvements. Compare research costs against your current J/TH and cash position.")
    # v0.232 Offers about your people. Each choice has a cost and an effect
    # (world_v165.gd _story_choice).
    if int(context.get("people", 0)) > 0:
        var star := String(context.get("star", "your best engineer"))
        if cash > 60000.0 and day - float(seen.get("profile", -1000.0)) >= 300.0:
            return _offer(day, "profile", "choice", "HASHWIRE wants to profile %s" % star,
                "A reporter would like a day with %s of %s. Good press lifts morale and your name. A quiet no costs nothing." % [star, company],
                {"choices": [["GIVE THE INTERVIEW (morale + brand)", "profile"]]})
        if cash > 150000.0 and day - float(seen.get("masterclass", -1000.0)) >= 330.0:
            return _offer(day, "masterclass", "choice", "A supplier offers a masterclass",
                "Factory engineers will train your crew for a week: $40,000 for one specialist, or $90,000 for everybody.",
                {"choices": [["ONE SPECIALIST ($40,000: +2 skill)", "class_one"], ["THE WHOLE CREW ($90,000: XP for all)", "class_all"]]})
        if bool(context.get("lab", false)) and cash > 200000.0 and day - float(seen.get("university", -1000.0)) >= 330.0:
            return _offer(day, "university", "choice", "A university proposes joint research",
                "Six months of their best graduates in your R&D building for $120,000: a jump on the next breakthrough.",
                {"choices": [["FUND THE PROJECT ($120,000: +25 research)", "university"]]})
    return {}

func tutorial_progress(machines: int, hashrate: float, settled: bool, profit: float) -> void:
    var stage := String(state["tutorial"])
    if stage == "install" and machines > int(state["baseline"]) and hashrate > 0.0:
        state["tutorial"] = "settle"
    if String(state["tutorial"]) == "settle" and settled and profit > 0.0 and hashrate > 0.0:
        state["tutorial"] = "complete"
