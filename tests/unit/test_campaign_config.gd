extends GutTest
## content/config/campaign_config.tres keeps the values live code reads (G5B2b: the old game's
## economy, shop, combat and ICE keys left the config) and validates.

const CONFIG_PATH := "res://content/config/campaign_config.tres"

var _cfg: CampaignConfigData


func before_all() -> void:
	_cfg = load(CONFIG_PATH)


func test_config_loads_and_validates() -> void:
	assert_not_null(_cfg)
	assert_eq(_cfg.validate().size(), 0, str(_cfg.validate()))


func test_default_schema_values_validate() -> void:
	assert_eq(CampaignConfigData.new().validate().size(), 0)


func test_heat_max_and_thresholds() -> void:
	assert_eq(_cfg.heat_max, 100)
	var heats: Array[int] = []
	for t in _cfg.heat_thresholds:
		heats.append(t.heat)
	assert_eq(heats, [10, 20, 25, 30, 40, 50, 60, 70, 75, 80, 90, 100])
	for t in _cfg.heat_thresholds:
		var expected_kind: RC.ThresholdKind
		if t.heat == 100:
			expected_kind = RC.ThresholdKind.PURGE
		elif t.heat % 25 == 0:
			expected_kind = RC.ThresholdKind.MAJOR
		else:
			expected_kind = RC.ThresholdKind.MINOR
		assert_eq(t.kind, expected_kind, "kind at heat %d" % t.heat)
	assert_eq(_cfg.heat_band_levels(), [25, 50, 75, 100] as Array[int])
