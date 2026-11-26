class_name PurchaseVerificationClient
extends Node

const PACKAGE := "com.gerigonder.arcade"
const OFFLINE_SECONDS := 72 * 3600
var realm := "mock"
var bridge: Object
var public_device := ""
var deadline_ms := 0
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
	realm = str(config.get_value("verifier","realm",""))
	if realm != "license" or not OS.has_feature("billing_license") or not Engine.has_singleton("VolleyPlayBilling"): return
	bridge = Engine.get_singleton("VolleyPlayBilling")
	public_device = str(bridge.call("getStorePublicKey"))
	if public_device.is_empty(): return
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(Marshalls.base64_to_raw(public_device))
	device = hash.finish().hex_encode()
	configured = true
	var saved := str(bridge.call("readStoreWallet"))
	if saved.is_empty(): return
	var cached: Variant = JSON.parse_string(saved)
	if cached is Dictionary: accept(cached, false)

func clear_wallet() -> void:
	wallet.clear()
	account_id = ""
	if bridge != null: bridge.call("saveStoreWallet","",0)

func expired() -> bool:
	if wallet.is_empty(): return false
	var now := int(Time.get_unix_time_from_system())
	return (bridge != null and not bridge.call("storeWalletCurrent")) or now < int(wallet.issued)-90 or now >= int(wallet.expires) or Time.get_ticks_msec() >= deadline_ms

func accept(envelope: Dictionary, persist: bool = true) -> bool:
	if not configured: return false
	var payload: String = str(envelope.get("payload", ""))
	var signature := Marshalls.base64_to_raw(str(envelope.get("signature", "")))
	if payload.length() > 48000 or signature.is_empty(): return false
	if not Crypto.new().verify(HashingContext.HASH_SHA256, payload.sha256_buffer(), signature, key): return false
	var value: Variant = JSON.parse_string(payload)
	if not value is Dictionary or value.get("package") != PACKAGE or value.get("device") != device: return false
	var now := int(Time.get_unix_time_from_system())
	if value.get("realm") != realm: return false
	var issued := int(value.get("issued",0))
	var expires := int(value.get("expires",0))
	if issued > now+90 or expires <= now or expires <= issued or expires-issued > OFFLINE_SECONDS: return false
	var subject := str(value.get("owner",""))
	if subject.length() != 64 or not subject.is_valid_hex_number(): return false
	if not value.get("items") is Array or not value.get("entitlements") is Array: return false
	if not value.has("paid") or not value.has("revision") or int(value.revision) < 0: return false
	if not account_id.is_empty() and value.owner != account_id: return false
	if not wallet.is_empty() and wallet.owner == value.owner and int(value.revision) < int(wallet.revision): return false
	if not wallet.is_empty() and value.owner == wallet.owner and issued < int(wallet.issued): return false
	var remaining := mini(expires-now, expires-issued)
	if persist and bridge != null and not bridge.call("saveStoreWallet",JSON.stringify(envelope),remaining):
		clear_wallet()
		return false
	deadline_ms = Time.get_ticks_msec() + remaining*1000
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
	var raw := JSON.stringify(body)
	var token := "" if route in ["create","recover"] else bearer
	if not token.is_empty(): headers.append("Authorization: Bearer " + token)
	if bridge != null:
		var stamp := str(int(Time.get_unix_time_from_system()))
		var nonce := Crypto.new().generate_random_bytes(16).hex_encode()
		var message := "\n".join(["VOLLEYWAKE/1",realm,route,token.sha256_text(),raw.sha256_text(),stamp,nonce])
		var proof := str(bridge.call("signStoreRequest",message))
		if proof.is_empty():
			req.queue_free()
			return {"error":"device_proof_required"}
		headers.append_array(PackedStringArray(["X-Store-Time: "+stamp,"X-Store-Nonce: "+nonce,"X-Store-Proof: "+proof]))
	var error := req.request(origin + "/v1/" + route, headers, HTTPClient.METHOD_POST, raw)
	if error != OK:
		req.queue_free()
		return {"error":"network"}
	var answer: Array = await req.request_completed
	req.queue_free()
	if route not in ["create","recover"] and token != bearer: return {"error":"session_changed"}
	if answer[0] != HTTPRequest.RESULT_SUCCESS: return {"error":"network"}
	var data: Variant = JSON.parse_string((answer[3] as PackedByteArray).get_string_from_utf8())
	if not data is Dictionary: return {"error":"invalid_response"}
	if int(answer[1]) != 200: return {"error":str(data.get("error", "network"))}
	return data

