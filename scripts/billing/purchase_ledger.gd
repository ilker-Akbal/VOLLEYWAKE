class_name PurchaseLedger
extends RefCounted

const PRODUCTS: JSON = preload("res://resources/store/products.json")
const EMPTY := {"entries": {}, "spent": 0, "hold": false}

static func whole(value: Variant, maximum: int) -> bool:
	return typeof(value) in [TYPE_FLOAT, TYPE_INT] and float(value) >= 0 and float(value) <= maximum and float(value) == floorf(float(value))

static func valid_digest(key: String) -> bool:
	return key.length() == 64 and key.is_valid_hex_number(false) and key == key.to_lower()

static func action_for(platform: String, product: String) -> String:
	if platform == "ios": return "finish"
	return "consume" if PRODUCTS.data[product].kind == "consumable" else "acknowledge"

static func valid(book: Dictionary) -> bool:
	if not book.get("entries") is Dictionary or not whole(book.get("spent"), 9007199254740991) or not book.get("hold") is bool: return false
	for key: String in book.entries:
		var entry: Variant = book.entries[key]
		if not valid_digest(key) or not entry is Dictionary: return false
		var id: Variant = entry.get("product")
		if not id is String or not PRODUCTS.data.has(id) or entry.get("platform") not in ["android","ios"]: return false
		if not whole(entry.get("quantity"), 2147483647) or int(entry.quantity) < 1: return false
		if PRODUCTS.data[id].kind == "permanent" and int(entry.quantity) != 1: return false
		if entry.get("grant") not in ["granted","revoked"] or entry.get("final") not in ["pending","done","unobserved"]: return false
		if entry.get("action") != action_for(entry.platform, id): return false
		if not whole(entry.get("crystals"), 9007199254740991) or int(entry.crystals) != int(PRODUCTS.data[id].crystals) * int(entry.quantity): return false
		if not whole(entry.get("absent_since",0),253402300799) or not entry.get("listed",true) is bool: return false
		if entry.get("items") != PRODUCTS.data[id].get("items", []): return false
	return true

static func record(book: Dictionary, platform: String, id: String, digest: String, quantity: int, revoked: bool) -> bool:
	if platform not in ["android","ios"] or not valid_digest(digest) or not PRODUCTS.data.has(id): return false
	var spec: Dictionary = PRODUCTS.data[id]
	if book.hold and spec.kind == "consumable": return false
	if quantity < 1 or quantity > 2147483647 or (spec.kind == "permanent" and quantity != 1): return false
	var old: Dictionary = book.entries.get(digest, {})
	if not old.is_empty():
		if old.platform != platform or old.product != id or int(old.quantity) != quantity: return false
		if not revoked and old.grant == "granted":
			old.erase("absent_since")
			old.erase("listed")
		if revoked and old.grant != "revoked":
			old.grant = "revoked"
			old.final = "pending"
		return revoked or old.grant == "granted"
	book.entries[digest] = {
		"platform": platform, "product": id, "quantity": quantity,
		"crystals": int(spec.crystals) * quantity, "items": spec.get("items", []).duplicate(),
		"grant": "revoked" if revoked else "granted",
		"action": action_for(platform,id), "final": "pending"
	}
	return true

static func owns(book: Dictionary, id: String) -> bool:
	for row: Dictionary in book.entries.values():
		if not row.get("cloud_managed",false) and row.grant == "granted" and row.get("listed",true) and (row.product == id or id in row.items) and PRODUCTS.data[row.product].kind == "permanent":
			return true
	return false

static func balance(book: Dictionary) -> int:
	var total := -int(book.spent)
	for row: Dictionary in book.entries.values():
		if not row.get("cloud_managed",false) and row.grant == "granted": total += int(row.crystals)
	return maxi(0,total)
