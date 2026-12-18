extends RefCounted

# v0.205 The city bus network of a region map, built from the map's roads
# (region_catalog.gd layout "roads": straight h/v strips). Nodes are where
# roads cross, where they end and where buses stop; edges run along each
# road between neighbouring nodes. Stops stand on the kerb beside the road,
# one every STOP_SPACING or so, never in a building or on another stop.

const STOP_SPACING := 760.0
const STOP_MIN_GAP := 420.0
const EDGE := 24.0
const SLIDES := [0.0, 110.0, -110.0, 220.0, -220.0, 330.0, -330.0]

## {"nodes": [Vector2], "adj": [[[j, dist], ...]], "stops": [{"pos", "node",
## "name"}]}. walkable(pos) -> bool says where a stop may stand; named
## [{"rect", "name"}] gives the places stops are named after.
static func build(roads: Array, map_size: Vector2, walkable: Callable, named: Array, fallback: String = "STOP") -> Dictionary:
    var nodes: Array = []
    var on_road: Array = []
    for _r in roads:
        on_road.append([])
    var lines: Array = []
    for raw in roads:
        var rd: Dictionary = raw
        var r: Rect2 = rd["rect"]
        if String(rd.get("dir", "h")) == "v":
            lines.append({"v": true, "c": r.get_center().x, "a": maxf(r.position.y, EDGE), "b": minf(r.end.y, map_size.y - EDGE), "half": r.size.x * 0.5})
        else:
            lines.append({"v": false, "c": r.get_center().y, "a": maxf(r.position.x, EDGE), "b": minf(r.end.x, map_size.x - EDGE), "half": r.size.y * 0.5})
    # Ends of every road, and every crossing.
    for i in range(lines.size()):
        var l: Dictionary = lines[i]
        for t in [float(l["a"]), float(l["b"])]:
            _attach(nodes, on_road, i, _point(l, t), t)
    for i in range(lines.size()):
        for j in range(lines.size()):
            var a: Dictionary = lines[i]
            var b: Dictionary = lines[j]
            if bool(a["v"]) or not bool(b["v"]):
                continue
            var x := float(b["c"])
            var y := float(a["c"])
            # A road that stops at the near edge of another (a T) still
            # joins it: allow the other road's half-width.
            var ta := float(b["half"]) + 1.0
            var tb := float(a["half"]) + 1.0
            if x >= float(a["a"]) - ta and x <= float(a["b"]) + ta and y >= float(b["a"]) - tb and y <= float(b["b"]) + tb:
                var n := _attach(nodes, on_road, i, Vector2(x, y), x)
                _attach_existing(on_road, j, n, y)
    # Stops along each road, on whichever kerb is free.
    var stops: Array = []
    for i in range(lines.size()):
        var l: Dictionary = lines[i]
        var length := float(l["b"]) - float(l["a"])
        var count := maxi(1, int(floor(length / STOP_SPACING)))
        for k in range(count):
            var t0 := float(l["a"]) + length * (float(k) + 0.5) / float(count)
            var placed := false
            # Slide along the road a little when the ideal spot is taken.
            for shift in SLIDES:
                if placed:
                    break
                var t := clampf(t0 + float(shift), float(l["a"]) + 60.0, float(l["b"]) - 60.0)
                var road_pt := _point(l, t)
                var off := float(l["half"]) + 26.0
                var kerbs: Array = [road_pt + Vector2(off, 0.0), road_pt - Vector2(off, 0.0)] if bool(l["v"]) else [road_pt + Vector2(0.0, off), road_pt - Vector2(0.0, off)]
                for kerb in kerbs:
                    var spot: Vector2 = kerb
                    if not walkable.call(spot) or _too_close(stops, spot) or _in_road(roads, spot):
                        continue
                    var n2 := _attach(nodes, on_road, i, road_pt, t)
                    stops.append({"pos": spot.round(), "node": n2, "name": _name_for(spot, named, stops, fallback)})
                    placed = true
                    break
    # Edges between neighbours along each road.
    var adj: Array = []
    for _n in nodes:
        adj.append([])
    for i in range(on_road.size()):
        var list: Array = on_road[i]
        list.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
        for k in range(list.size() - 1):
            var u := int(list[k][1])
            var v := int(list[k + 1][1])
            if u == v:
                continue
            var d := (nodes[u] as Vector2).distance_to(nodes[v])
            (adj[u] as Array).append([v, d])
            (adj[v] as Array).append([u, d])
    return {"nodes": nodes, "adj": adj, "stops": stops}

static func _point(l: Dictionary, t: float) -> Vector2:
    return Vector2(float(l["c"]), t) if bool(l["v"]) else Vector2(t, float(l["c"]))

## The node at p (reusing one within 2 px), recorded on road i at t.
static func _attach(nodes: Array, on_road: Array, i: int, p: Vector2, t: float) -> int:
    var n := -1
    for k in range(nodes.size()):
        if (nodes[k] as Vector2).distance_to(p) <= 2.0:
            n = k
            break
    if n < 0:
        nodes.append(p)
        n = nodes.size() - 1
    _attach_existing(on_road, i, n, t)
    return n

static func _attach_existing(on_road: Array, i: int, n: int, t: float) -> void:
    for e in on_road[i]:
        if int(e[1]) == n:
            return
    (on_road[i] as Array).append([t, n])

static func _in_road(roads: Array, p: Vector2) -> bool:
    for raw in roads:
        if (raw["rect"] as Rect2).grow(18.0).has_point(p):
            return true
    return false

static func _too_close(stops: Array, p: Vector2) -> bool:
    for s in stops:
        if Vector2(s["pos"]).distance_to(p) < STOP_MIN_GAP:
            return true
    return false

## Named after the nearest place within reach that no other stop took,
## else after the area and numbered.
static func _name_for(p: Vector2, named: Array, stops: Array, fallback: String) -> String:
    var taken := {}
    for s in stops:
        taken[String(s["name"])] = true
    var best := ""
    var best_d := 900.0
    for raw in named:
        var b: Dictionary = raw
        var nm := String(b.get("name", ""))
        var d := (b["rect"] as Rect2).get_center().distance_to(p)
        if d < best_d and nm != "" and not taken.has(nm):
            best_d = d
            best = nm
    if best != "":
        return best
    var n := 1
    while taken.has("%s %d" % [fallback, n]):
        n += 1
    return "%s %d" % [fallback, n]

## Shortest road path between two nodes (Dijkstra), as points; [] if none.
static func route(net: Dictionary, from_node: int, to_node: int) -> Array:
    var nodes: Array = net["nodes"]
    var adj: Array = net["adj"]
    var n := nodes.size()
    if from_node < 0 or to_node < 0 or from_node >= n or to_node >= n:
        return []
    var dist: Array = []
    var prev: Array = []
    var done: Array = []
    for _i in range(n):
        dist.append(INF)
        prev.append(-1)
        done.append(false)
    dist[from_node] = 0.0
    for _k in range(n):
        var u := -1
        for i in range(n):
            if not bool(done[i]) and (u < 0 or float(dist[i]) < float(dist[u])):
                u = i
        if u < 0 or float(dist[u]) == INF:
            break
        done[u] = true
        if u == to_node:
            break
        for e in adj[u]:
            var v := int(e[0])
            var nd := float(dist[u]) + float(e[1])
            if nd < float(dist[v]):
                dist[v] = nd
                prev[v] = u
    if float(dist[to_node]) == INF:
        return []
    var path: Array = []
    var at := to_node
    while at >= 0:
        path.push_front(nodes[at])
        at = int(prev[at])
    return path

static func path_length(path: Array) -> float:
    var total := 0.0
    for i in range(path.size() - 1):
        total += (path[i] as Vector2).distance_to(path[i + 1])
    return total

## The node nearest a point (for coaches to the gates at the road ends).
static func nearest_node(net: Dictionary, p: Vector2) -> int:
    var best := -1
    var best_d := INF
    var nodes: Array = net["nodes"]
    for i in range(nodes.size()):
        var d := (nodes[i] as Vector2).distance_to(p)
        if d < best_d:
            best_d = d
            best = i
    return best
