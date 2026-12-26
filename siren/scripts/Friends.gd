extends Node3D
## Beasts from ABC 123 Journey and the crew from Blocky Blaster live in town. Drive up or honk, and they hop and say hi.
const Fam = preload("res://scripts/Fam.gd")
## Clear spots beside the road where nothing tall stands between them and the camera
const WHO := [
	["m_meadow", 6.0, -5.0], ["c_mako", -8.0, -4.0], ["m_town", 17.0, 4.0], ["c_omi", -8.0, 16.0], ["m_candy", 18.0, 18.0], ["c_opi", 7.0, 26.0],
	["m_snow", -4.0, -29.0], ["c_lizzy", -15.0, 27.0], ["m_farm", 26.0, -18.0], ["c_nova", -34.0, -5.0], ["m_ocean", -34.0, 17.0], ["m_space", 34.0, 26.0]]
const NEAR := 5.2
var list: Array = []      # {id, node, pic, hop, met}
var quiet := 0.0
var game

func setup(g) -> void:
	game = g
	for q in WHO:
		var spot: Vector3 = g.district.safe(Vector3(q[1], 0, q[2]), 1.3)
		var n := Node3D.new()
		n.position = Vector3(spot.x, g.zones.get_ground_height(spot.x, spot.z), spot.z)
		add_child(n)
		g.toys.add_shadow(n, 2.2, 2.2)
		var p := Sprite3D.new()
		var id: String = q[0]
		p.texture = Fam.pic("res://art/monster_%s.png" % id.substr(2)) if id.begins_with("m_") else Fam.rider(id.substr(2))
		p.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		p.pixel_size = 3.7 / p.texture.get_height()
		p.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		p.offset = Vector2(0, p.texture.get_height() * 0.485)
		n.add_child(p)
		list.append({id = id, node = n, pic = p, hop = 0.0, near = false})

func tick(dt: float, car) -> void:
	quiet = maxf(0, quiet - dt)
	for f in list:
		var d: float = Vector2(f.node.position.x - car.position.x, f.node.position.z - car.position.z).length()
		f.node.visible = d < 34
		if d < NEAR and not f.near: greet(f)
		f.near = d < NEAR + 1.5 and (f.near or d < NEAR)
		if f.hop > 0:
			f.hop = maxf(0, f.hop - dt)
			var up := absf(sin(f.hop * 7.0)) * 0.9 * minf(1, f.hop)
			f.pic.position.y = 0.0 if Art.calm() else up
			f.pic.scale = Vector3.ONE if Art.calm() else Vector3(1 + up * 0.08, 1 - up * 0.05, 1)

func greet(f: Dictionary) -> void:
	f.hop = 1.6
	Save.greet_friend(f.id)
	Sound.play("giggle", randf_range(0.9, 1.2))
	if quiet > 0 or VoiceManager.player.playing or not Sound.quiet(): return
	quiet = 9.0
	Sound.say(["fr_" + f.id])

func honked(at: Vector3) -> void:
	for f in list: if f.node.position.distance_to(at) < 13: f.hop = 1.6
