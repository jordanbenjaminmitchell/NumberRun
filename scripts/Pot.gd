extends Btn
## One plant on a shelf in My Garden.
const Act := preload("res://scripts/Act.gd")
var code := ""
var state := "none"
var dry := false
var host

func _ready() -> void: set_meta("pot", true)

func _draw() -> void:
	var h := size.y - 8
	var foot := Vector2(size.x / 2, size.y - 5 + h * 0.032)     # the pictures have a little air under them
	var now: bool = host.chosen == code
	if now: Art.halo(self, foot - Vector2(0, h * 0.45), h * 0.5)
	var t: float = host.t + hash(code) % 7
	var calm := Art.calm()
	var pop := 0.0
	if host.grew == code and host.pour > 0 and not calm: pop = sin(host.pour * 9) * 0.05
	var pot := h * 0.36
	var top := foot - Vector2(0, pot * 0.88)
	var sway := 0.0 if calm else sin(t * 1.6) * 0.03 + pop
	var lean := 0.42 if dry else 0.0
	var tint := Color("d9c9a0") if dry else Color.WHITE
	match state:
		"none": Act.stand(self, "g_soil", top + Vector2(0, 5), h * 0.09)
		"new": Act.stand(self, "g_sprout", top, h * 0.30, sway)
		"shaky": Act.stand(self, "g_sprout", top, h * 0.26, 0.5 + sway, 1.0, Color("d9c9a0"))
		"close": Act.stand(self, "g_bud", top, h * 0.50, sway)
		_: Act.stand(self, host.FLOWERS[hash(code) % 4], top + Vector2(0, h * 0.02), h * 0.62, sway + lean, 1.0, tint)
	Act.stand(self, "g_pot2" if state == "strong" else "g_pot1", foot, pot)
	if state == "strong" and not dry: Act.pin(self, "e_butterfly", foot + Vector2(size.x * 0.3, -h * (0.78 + (0.0 if calm else sin(t * 2.2) * 0.04))), h * 0.2, sway * 3)
	if dry: Act.pin(self, "g_drop", foot + Vector2(size.x * 0.31, -h * (0.62 + (0.0 if calm else absf(sin(t * 2.4)) * 0.06))), h * 0.26)
	if host.grew == code and host.pour > 0:
		var c := foot + Vector2(size.x * 0.34, -h * 0.9)
		Act.pin(self, "g_can", c, h * 0.5, -0.5)
		for k in 5:
			var f := fposmod(t * 1.7 + k * 0.2, 1.0)
			Act.pin(self, "g_drop", foot + Vector2(size.x * (0.02 - 0.03 * k + 0.05), -h * (0.92 - f * 0.55)), h * 0.08)
