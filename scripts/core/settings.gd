extends Node
## Global settings (autoload "Settings"). Quality presets mainly scale the
## lensing ray-march step count.

signal quality_changed(quality: int)

enum Quality { LOW, MEDIUM, HIGH }

const QUALITY_NAMES: Array[String] = ["Low", "Medium", "High"]
const LENSING_STEPS: Array[int] = [48, 96, 160]

var quality: int = Quality.HIGH:
	set(value):
		quality = clampi(value, Quality.LOW, Quality.HIGH)
		quality_changed.emit(quality)


func lensing_steps() -> int:
	return LENSING_STEPS[quality]


func cycle_quality() -> void:
	quality = (quality + 1) % QUALITY_NAMES.size()
