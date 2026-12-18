class_name HapticsService
extends RefCounted
## Háptica opcional. En web/editor es no-op silencioso.
static func tap() -> void:
	if bool(GameState.setting("haptics")) and OS.has_feature("mobile"):
		Input.vibrate_handheld(18)

static func success() -> void:
	if bool(GameState.setting("haptics")) and OS.has_feature("mobile"):
		Input.vibrate_handheld(45)
