extends SceneTree
## Shows the web version in build/ to browsers on this computer:
##   godot --headless --path . --script res://tools/serve_web.gd
## Add "-- --lan" to let phones on the same network in as well. Stop with Ctrl+C.

const PORT := 8060
const KINDS := {
	"html": "text/html; charset=utf-8", "js": "text/javascript", "json": "application/json",
	"wasm": "application/wasm", "png": "image/png", "pck": "application/octet-stream",
}

var _server := TCPServer.new()
## Connection to the request text received so far.
var _open := {}


func _init() -> void:
	var lan := "--lan" in OS.get_cmdline_user_args()
	if _server.listen(PORT, "*" if lan else "127.0.0.1") != OK:
		printerr("Port %d is taken." % PORT)
		quit(1)
		return
	print("http://localhost:%d" % PORT)
	if lan:
		for address in IP.get_local_addresses():
			if address.begins_with("192.168.") or address.begins_with("10.") or address.begins_with("172."):
				print("http://%s:%d" % [address, PORT])


func _process(_delta: float) -> bool:
	while _server.is_connection_available():
		_open[_server.take_connection()] = ""
	for peer: StreamPeerTCP in _open.keys():
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_open.erase(peer)
			continue
		var waiting := peer.get_available_bytes()
		if waiting > 0:
			_open[peer] += peer.get_utf8_string(waiting)
		if "\r\n\r\n" in _open[peer]:
			_answer(peer, _open[peer])
			_open.erase(peer)
		elif _open[peer].length() > 16384:
			peer.disconnect_from_host()
			_open.erase(peer)
	OS.delay_msec(5)
	return false


func _answer(peer: StreamPeerTCP, request: String) -> void:
	var words := request.get_slice("\r\n", 0).split(" ")
	var file := words[1].get_slice("?", 0).trim_prefix("/") if words.size() > 1 else ""
	if file == "":
		file = "index.html"
	# Only files that lie directly in build/.
	var path := "res://build/" + file
	var found := file.is_valid_filename() and FileAccess.file_exists(path)
	var body := FileAccess.get_file_as_bytes(path) if found else "Not found".to_utf8_buffer()
	var head := "HTTP/1.1 %s\r\nContent-Type: %s\r\nContent-Length: %d\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n" % [
		"200 OK" if found else "404 Not Found", KINDS.get(file.get_extension(), "text/plain"), body.size()]
	peer.put_data(head.to_utf8_buffer())
	if words[0] != "HEAD":
		peer.put_data(body)
	peer.disconnect_from_host()
