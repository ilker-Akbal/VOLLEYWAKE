class_name RewardVerifier
extends RefCounted

# An adapter must authenticate a delivered, explicitly accepted bonus.
# Production has no provider. Only the automated suite supplies a test double.
func accepts(_transaction: String, _run_id: String) -> bool:
	return false
