class_name BillingProvider
extends RefCounted

## Providers deliver store metadata and observations. The verifier owns all grants.
signal event(kind: String, payload: Dictionary)

func connect_store() -> void:
	event.emit("connection", {"state":"unavailable", "code":-1})

func query(_ids: Array) -> void: pass
func restore() -> void: pass
func can_launch() -> bool: return false
func launch(_product: String, _owner: String, _quote: String) -> void: pass
func read_session() -> String: return ""
func save_session(_value: String) -> bool: return false
func release() -> void: pass

