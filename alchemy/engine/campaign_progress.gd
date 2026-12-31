extends RefCounted
const Night = preload("res://alchemy/engine/night_data.gd")
const PLAYABLE = ["Fire", "Moon", "Water", "Air", "Earth", "Sun", "Digestion", "Quicksilver", "Acid", "Sand", "Magnet", "Lead", "Sulfur", "Salt", "Iron", "Aether", "Lime", "Ash", "Platinum", "Spirit", "Wax", "Oil", "Vinegar", "Vitriol", "Gum", "Dye", "Death", "Liquid", "Saltpeter", "Wine", "Soul", "Time"]

static func canonical()->Array:
 return Night.DATA.essences.keys()

static func valid_bindings(value)->Array:
 var result = []
 if value is Array:
  for essence in canonical():
   if essence in value:result.append(essence)
 return result

static func unsealed(bound:Array)->Array:
 return canonical().filter(func(essence):return essence not in bound)

static func next_playable(bound:Array, fallback:String="Fire")->String:
 for essence in PLAYABLE:
  if essence not in bound:return essence
 return fallback if fallback in PLAYABLE else "Fire"

static func objective(bound:Array)->String:
 var sealed = valid_bindings(bound)
 if sealed.size() == canonical().size():
  return "The Stone is whole. You have earned the title Alchemist."
 var next = next_playable(sealed, "")
 return "Survive Day 9 and bind " + next + "."

static func complete(bound:Array)->bool:
 return valid_bindings(bound).size() == canonical().size()

static func milestone(bound:Array)->String:
 var count=valid_bindings(bound).size()
 if count==32:return "The Stone is whole. Nick leaves the last page blank."
 if count>=24:return "The missing names are few. Your own notes fill the margins."
 if count>=16:return "Half the Stone answers. Nick has stopped correcting your formulas."
 if count>=8:return "Eight names hold. The tower remembers your hands."
 if count>0:return "A first name held. Nick pencilled one word beside it: Again."
 return "Nick left a tower, a grimoire, and room to learn."
