class_name BillingProvider
extends RefCounted

signal event(kind: String, payload: Dictionary)
var platform := ""

func connect_store() -> void: pass
func query(_ids: Array) -> void: pass
func restore(_user_requested: bool) -> void: pass
func can_launch() -> bool: return false
func can_verify_restore() -> bool: return can_launch()
func launch(_product: String, _quote: String) -> void: pass
func finalize(_digest: String, _action: String) -> void: pass
func release() -> void: pass
