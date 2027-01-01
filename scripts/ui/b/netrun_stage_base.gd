class_name NetrunStageBase
extends SubViewport
## Art lane A (netrun E12 / E13): what the street view asks of a netrun stage, whichever draws it (NetrunSectionStage, the
## shelved 3D section; NetrunKitStage, the 2D E7 kit): its setup, its camera (frame) and the camera's projection of a stage
## point (metres) to the stage's pixels, so the view lays, picks and marks the rooms the same way. View only.


## Makes the stage's world for config `p_cfg`.
func setup(_p_cfg: CityConfig) -> void:
	pass


## Points the camera: the overview (`p_close` false) or the close view on `focus_ids`, into `vis` (stage px; empty: all).
func frame(_p_close: bool, _focus_ids: Array = [], _vis: Rect2 = Rect2()) -> void:
	pass


## The stage pixel of stage point `w` (metres); INF when it is not drawn.
func project(_w: Vector3) -> Vector2:
	return Vector2.INF
