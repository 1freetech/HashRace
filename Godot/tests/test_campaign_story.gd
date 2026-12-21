extends SceneTree
const Director = preload("res://systems/campaign_story.gd")
func _initialize() -> void:
    var story = Director.new()
    story.initialize(0.0, 12)
    var rival := {"name": "Iron Comet", "receivership": true, "merged": false}
    var ctx := {"rivals": [rival], "fixed_price": 0.05, "chip": 4}
    if not story.update(29.0, ctx).is_empty():
        quit(1)
        return
    var event: Dictionary = story.update(30.0, ctx)
    if event.get("kind") != "receivership" or story.deadlines(30.0)[0]["in"] != 7.0:
        quit(1)
        return
    var restored = Director.new()
    restored.initialize(30.0, 12, story.state)
    if restored.state != story.state:
        quit(1)
        return
    restored.update(37.0, ctx)
    if not restored.state["pending"].is_empty() or not restored.state["seen"].has("receivership:0"):
        quit(1)
        return
    restored.state["tutorial"] = "install"
    restored.tutorial_progress(13, 100.0, false, 0.0)
    if restored.state["tutorial"] != "settle":
        quit(1)
        return
    restored.tutorial_progress(13, 100.0, true, -1.0)
    if restored.state["tutorial"] != "settle":
        quit(1)
        return
    restored.tutorial_progress(13, 100.0, true, 1.0)
    if restored.state["tutorial"] != "complete":
        quit(1)
        return
    print("CAMPAIGN STORY PASS")
    quit(0)
