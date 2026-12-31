extends RefCounted
static var DATA: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://alchemy/data/catalog.json"))
static var PAGES: Array = DATA.pages
static var TURRET_MODS: Array = DATA.turret_mods
static var SHOP: Array = DATA.shop
static var RECIPES: Array = DATA.recipes
static var SPELLS: Dictionary = DATA.spells
static var POTIONS: Dictionary = make_potions()
static func make_potions() -> Dictionary:
 var result: Dictionary = DATA.potions.duplicate(true)
 for key in result:
  result[key].color = Color(result[key].color)
 return result
