extends Control
## A plain card while a game is being set up.
const NAMES := {numbers = "ABC 123 Journey", blocky = "Blocky Blaster", siren = "Siren City", pocket = "Pocket Science", alchemy = "Alchemist Apprentice"}
const COLORS := {numbers = "4e7f4b", blocky = "2f5d8a", siren = "c4472d", pocket = "3d8279", alchemy = "6a4a86"}
var game := "numbers"

func _ready() -> void: resized.connect(queue_redraw)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(COLORS[game]).lightened(0.55))
	var w := minf(620, size.x - 60)
	var r := Rect2(size / 2 - Vector2(w / 2, 90), Vector2(w, 180))
	Art.panel(self, r, Color(COLORS[game]))
	Art.text(self, NAMES[game], r.get_center(), int(w * 0.115) if NAMES[game].length() < 17 else int(w * 0.085), Art.CREAM)
