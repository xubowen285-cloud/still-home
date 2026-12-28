## Twelve weathered exteriors for the existing village._home() shells.
## Add a single node under Village, then call build(self) after Village._flush().
## The underlying house owns all structural collision, lighting, signs and interiors.
extends Node3D

const HOUSES: PackedScene = preload("facades/outer_houses.res")
const WIDTHS := [8., 8., 9., 9., 8., 8.6, 9., 8., 9., 8., 8., 8.]
const STORES := [3, 7]
var _exteriors: Node3D

func build(village: Node = null) -> void:
	if is_instance_valid(_exteriors):
		return
	var host := village if village != null else get_parent()
	var addresses: Array = []
	if host != null and "addresses" in host:
		addresses = host.get("addresses")
	_exteriors = HOUSES.instantiate() as Node3D
	_exteriors.name = "OuterVillageFacades"
	for house: MeshInstance3D in _exteriors.get_children():
		var index := int(String(house.name).get_slice("_", 1)) - 1
		# Anchor by the original lot, independent of registration order. If a lot
		# has changed width or door type leave the working original shell visible.
		if not addresses.is_empty():
			var match_found := false
			for lot: Array in addresses:
				if lot.size() < 5 or absf(float(lot[0]) - house.position.x) > .015 or absf(float(lot[1]) - house.position.z) > .015:
					continue
				match_found = absf(float(lot[2])-float(WIDTHS[index])) < .01 and absf(float(lot[3])-5.4) < .01 and bool(lot[4]) == STORES.has(index)
				break
			if not match_found:
				house.visible = false
				push_warning("Village exterior left unchanged at %s" % house.position)
		# Existing roof and walls supply the shadow pass. Receive light on the added skin.
		house.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		house.visibility_range_end = 82.0
		house.visibility_range_end_margin = 6.0
	add_child(_exteriors)
