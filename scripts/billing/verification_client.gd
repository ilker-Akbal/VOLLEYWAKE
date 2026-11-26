class_name PurchaseVerificationClient
extends Node

const PACKAGE := "com.gerigonder.arcade"
const CACHE := "user://commercial_wallet.json"
var origin := ""
var device := ""
var bearer := ""
var account_id := ""
var key := CryptoKey.new()
var configured := false
var wallet: Dictionary = {}

func configure() -> void:
	var config := ConfigFile.new()
	if config.load("res://resources/store/service.cfg") != OK: return
	origin = str(config.get_value("verifier", "origin", "")).trim_suffix("/")
	var public_key := str(config.get_value("verifier", "public_key", ""))
	if origin.is_empty() or not origin.begins_with("https://") or public_key.is_empty(): return
	if key.load_from_string(public_key, true) != OK: return
	var source := OS.get_unique_id()
	if source.is_empty(): return
	device = ("com.gerigonder.arcade/wallet/v1|" + source).sha256_text()
	configured = true
	for path: String in [CACHE, CACHE + ".new"]:
		if FileAccess.file_exists(path):
			var file := FileAccess.open(path, FileAccess.READ)
			if file != null and file.get_length() < 65536:
				var data: Variant = JSON.parse_string(file.get_as_text())
				if data is Dictionary: accept(data, false)

func accept(envelope: Dictionary, persist: bool = true) -> bool:
	if not configured: return false
	var payload: String = str(envelope.get("payload", ""))
	var signature := Marshalls.base64_to_raw(str(envelope.get("signature", "")))
	if payload.length() > 48000 or signature.is_empty(): return false
	if not Crypto.new().verify(HashingContext.HASH_SHA256, payload.sha256_buffer(), signature, key): return false
	var value: Variant = JSON.parse_string(payload)
	if not value is Dictionary or value.get("package") != PACKAGE or value.get("device") != device: return false
	var subject := str(value.get("owner",""))
	if subject.length() != 64 or not subject.is_valid_hex_number(): return false
	if not value.get("items") is Array or not value.get("entitlements") is Array: return false
	if not value.has("paid") or not value.has("revision") or int(value.revision) < 0: return false
	if not account_id.is_empty() and value.owner != account_id: return false
	if not wallet.is_empty() and wallet.owner == value.owner and int(value.revision) < int(wallet.revision): return false
	if persist:
		var tmp := FileAccess.open(CACHE + ".new", FileAccess.WRITE)
		if tmp != null:
			tmp.store_string(JSON.stringify(envelope))
			tmp.flush()
			tmp.close()
			DirAccess.rename_absolute(CACHE + ".new", CACHE)
	wallet = value
	return true

func post(route: String, body: Dictionary) -> Dictionary:
	if not configured: return {"error":"unavailable"}
	var req := HTTPRequest.new()
	req.timeout = 12
	req.max_redirects = 0
	req.body_size_limit = 65536
	add_child(req)
	var headers := PackedStringArray(["Content-Type: application/json"])
	if not bearer.is_empty(): headers.append("Authorization: Bearer " + bearer)
	var error := req.request(origin + "/v1/" + route, headers, HTTPClient.METHOD_POST, JSON.stringify(body))
	if error != OK:
		req.queue_free()
		return {"error":"network"}
	var answer: Array = await req.request_completed
	req.queue_free()
	if answer[0] != HTTPRequest.RESULT_SUCCESS: return {"error":"network"}
	var data: Variant = JSON.parse_string((answer[3] as PackedByteArray).get_string_from_utf8())
	if not data is Dictionary: return {"error":"invalid_response"}
	if int(answer[1]) != 200: return {"error":str(data.get("error", "network"))}
	return data

