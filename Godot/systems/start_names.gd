extends RefCounted

# v0.228 The names you type on the new-campaign screen. Any alphabet works;
# only characters that would break the game's text (brackets, braces, percent
# signs, line breaks) are dropped.

const Profiles = preload("res://scripts/company_profiles.gd")
const Brand = preload("res://systems/brand_names.gd")
const COMPANY_MAX := Brand.MAX_LEN
const PERSON_MAX := 20

static func clean(raw: String) -> String:
    var out := ""
    for i in range(raw.length()):
        var ch := raw[i]
        if raw.unicode_at(i) < 32 or ch in ["[", "]", "{", "}", "%", "\\"]:
            continue
        if ch == " " and (out == "" or out.ends_with(" ")):
            continue
        out += ch
    return out.strip_edges()

static func _same(a: String, b: String) -> bool:
    var ka := Brand.key(a)
    var kb := Brand.key(b)
    return a.to_lower() == b.to_lower() or (ka != "" and ka == kb)

## The other presets are your rivals, so their names are taken.
static func company_problem(name: String, preset_idx: int) -> String:
    if name.length() < 2:
        return "Your company name needs at least 2 characters."
    if name.length() > COMPANY_MAX:
        return "Keep the company name to %d characters." % COMPANY_MAX
    for i in range(Profiles.PROFILES.size()):
        if i != preset_idx and _same(name, String(Profiles.PROFILES[i]["name"])):
            return "%s is one of your rivals. Pick another company name." % String(Profiles.PROFILES[i]["name"])
    return ""

static func person_problem(name: String) -> String:
    if name.length() < 1:
        return "Type your name."
    if name.length() > PERSON_MAX:
        return "Keep your name to %d characters." % PERSON_MAX
    return ""
