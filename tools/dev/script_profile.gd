extends SceneTree
## Listens to a running game as the editor's profiler does and prints what each script function took, stand by stand (`RaidCost` says BEGIN / END in its
## own window; here a stand is told by the game's output lines). Nothing in the game has to change for it.
##   godot --headless --path . -s tools/dev/script_profile.gd -- --port=6107 --out=<file> [--top=45] [--native]   (--native: what the scripts call of the engine is told apart too)
##   then the game:  godot --path . --remote-debug tcp://127.0.0.1:6107 --fixed-fps 60 res://<scene>.tscn -- <args>
## After each stand the picture that took longest, by what took it, all it calls included.
## Columns: ms a picture in the function itself, ms with all it calls, calls a picture. The numbers are higher than without the profiler (each call is
## timed): they say where the time goes, not how much of it there is.

const HEAD := "%9s %9s %8s  %s"

var _server := TCPServer.new()
var _link: PacketPeerStream
var _names := {}
var _sums := {}  # sig id -> [self, total, calls]
var _pictures := 0
var _most := 0.0
var _longest: Array = []
var _longest_no := 0
var _stand := ""
var _arg := {"port": "6107", "out": "", "top": "45"}
var _out := PackedStringArray()


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		_arg[q[0]] = q[1] if q.size() > 1 else ""
	_server.listen(int(_arg["port"]), "127.0.0.1")
	print("PROFILE listens")


func _process(_delta: float) -> bool:
	if _link == null:
		if _server.is_connection_available():
			_link = PacketPeerStream.new()
			_link.input_buffer_max_size = 1 << 26
			_link.stream_peer = _server.take_connection()
		return false
	var tcp := _link.stream_peer as StreamPeerTCP
	tcp.poll()
	while _link.get_available_packet_count() > 0:
		_hear(_link.get_var())
	if tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		_tell()
		return true
	return false


func _hear(m: Variant) -> void:
	if not m is Array or (m as Array).size() < 3:
		return
	var data: Array = m[2]
	match String(m[0]):
		"servers:function_signature":
			_names[int(data[1])] = String(data[0])
		"output":
			for line: String in (data[0] as PackedStringArray):
				for l in line.split("\n"):
					if l.begins_with("BEGIN "):
						_stand = l.trim_prefix("BEGIN ").strip_edges()
						_sums.clear()
						_pictures = 0
						_link.put_var(["profiler:servers", 1, [true, [4096, _arg.has("native")]]])
					elif l.begins_with("END "):
						_close()
		"servers:profile_frame":
			if _stand != "":
				_frame(data)
		"debug_enter":
			_link.put_var(["continue", 1, []])


## [picture, five times, servers * 2.., (servers), functions * 5, (id, calls, itself, all, inside)..]
func _frame(d: Array) -> void:
	_pictures += 1
	var i := 6
	var servers := int(d[i])
	i += 1
	for s in servers:
		i += 2 + int(d[i + 1])
	var n := int(d[i])
	i += 1
	var took := 0.0
	for k in range(i, i + n, 5):
		took += float(d[k + 2])
	if took > _most and _pictures > 1:  # the first one after `--native` came on has times that are none
		_most = took
		_longest = d.slice(i, i + n)
		_longest_no = _pictures
	for k in range(i, i + n, 5):
		var id := int(d[k])
		if not _sums.has(id):
			_sums[id] = [0.0, 0.0, 0]
		_sums[id][0] += float(d[k + 2])
		_sums[id][1] += float(d[k + 3])
		_sums[id][2] += int(d[k + 1])


func _close() -> void:
	var ids := _sums.keys()
	var of := maxf(1.0, _pictures)
	var all := 0.0
	for id: int in ids:
		all += _sums[id][0]
	ids.sort_custom(func(a: int, b: int) -> bool: return _sums[a][0] > _sums[b][0] or _sums[a][0] == _sums[b][0] and a < b)
	_out.append("\n== %s: %d pictures, %.2f ms of scripts in each" % [_stand, _pictures, all * 1000.0 / of])
	_out.append(HEAD % ["itself", "with all", "calls", "function"])
	for id: int in ids.slice(0, int(_arg["top"])):
		var q: Array = _sums[id]
		_out.append(HEAD % ["%.3f" % (q[0] * 1000.0 / of), "%.3f" % (q[1] * 1000.0 / of), "%.1f" % (q[2] / of), _names.get(id, str(id))])
	_out.append("-- the longest of them, no. %d: %.2f ms" % [_longest_no, _most * 1000.0])
	var rows: Array = []
	for k in range(0, _longest.size(), 5):
		rows.append(_longest.slice(k, k + 5))
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[3]) > float(b[3]))
	for q: Array in rows.slice(0, int(_arg["top"])):
		_out.append(HEAD % ["%.3f" % (float(q[2]) * 1000.0), "%.3f" % (float(q[3]) * 1000.0), "%d" % int(q[1]), _names.get(int(q[0]), str(q[0]))])
	_most = 0.0
	_stand = ""
	_link.put_var(["profiler:servers", 1, [false]])


func _tell() -> void:
	print("\n".join(_out))
	if _arg["out"] != "":
		var f := FileAccess.open(_arg["out"], FileAccess.WRITE)
		f.store_string("\n".join(_out) + "\n")
		f.close()
