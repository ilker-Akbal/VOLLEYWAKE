class_name RewardedProvider
extends RewardVerifier

signal consent(allowed: bool, options: bool, error: int)
signal initialized
signal loaded(token: int)
signal load_failed(token: int, code: int)
signal showed(tx: String)
signal dismissed(tx: String)
signal show_failed(tx: String)
signal earned(tx: String)

# The null provider is the default on desktop, ad-free and unconfigured releases.
func available() -> bool: return false
func allowed() -> bool: return false
func refresh_consent() -> void: pass
func privacy_options() -> void: pass
func initialize_sdk() -> void: pass
func load_ad(_token: int) -> void: pass
func discard(_token: int) -> void: pass
func present(_token: int, _tx: String, _run_id: String) -> void: pass
func acknowledged(_tx: String) -> void: pass
func shutdown() -> void: pass
