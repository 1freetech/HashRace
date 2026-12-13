extends RefCounted
## Local single-slot campaign snapshot. Variant decoding never enables objects.
const PATH := "user://hashrace_campaign_v1.save"
const TEMP := PATH + ".tmp"
const BACKUP := PATH + ".bak"
const SCHEMA := 1

static func write(snapshot: Dictionary, path: String = PATH) -> bool:
    var temp := path + ".tmp"
    var backup := path + ".bak"
    var file := FileAccess.open(temp, FileAccess.WRITE)
    if file == null:
        return false
    file.store_var({"schema": SCHEMA, "state": snapshot}, false)
    file.flush()
    var ok := file.get_error() == OK
    file.close()
    if not ok:
        return false
    if FileAccess.file_exists(path) and not read_file(path).is_empty():
        if DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(backup)) != OK:
            return false
    return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(path)) == OK

static func read_file(path: String) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {}
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null or file.get_length() > 32 * 1024 * 1024:
        return {}
    var raw: Variant = file.get_var(false)
    if not raw is Dictionary or int(raw.get("schema", -1)) != SCHEMA:
        return {}
    var state: Variant = raw.get("state")
    if not state is Dictionary or not state.get("player") is Dictionary or not state.get("rivals") is Array:
        return {}
    if not state.has("company_idx") or not state.has("elapsed_campaign_days"):
        return {}
    return state

static func read(path: String = PATH) -> Dictionary:
    var state := read_file(path)
    return read_file(path + ".bak") if state.is_empty() else state

static func slot(tree: SceneTree) -> String:
    if DisplayServer.get_name() == "headless" and bool(tree.get_meta("hashrace_campaign_regression", false)):
        return "user://hashrace_campaign_live_regression.save"
    return PATH
