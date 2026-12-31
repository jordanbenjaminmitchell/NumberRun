extends RefCounted
## Discovered knowledge persists; active combinations must be assembled each run.
const DATA={
 "SteamBolt":{"title":"Steam Bolt","clue":"Combine basic-spell burn and slow.","text":"Basic hits leave a 42px steam cloud for 1.25s: 4 damage/s and 20% slow. Overlapping Steam Bolt clouds refresh rather than stack."},
 "Shatterfreeze":{"title":"Shatterfreeze","clue":"Read Sand Needle and Water Motif in the same run.","text":"Basic hits gain +16 impact damage against a target already slowed before that hit."},
 "EchoFlame":{"title":"Echo Flame","clue":"Read Echo Chalk and Fire Glyph in the same run.","text":"Triggered basic echoes gain +5 damage and burn for 1.4s at 6 damage/s. Keeps Echo Chalk's chance; echoes cannot trigger more echoes."}
}
static func check(s):
 var eligible=[]
 if s.bonuses.get("spellBurn",0)>0 and s.bonuses.get("spellSlow",0)>0:eligible.append("SteamBolt")
 if "glass_needle" in s.pages and "frost_motif" in s.pages:eligible.append("Shatterfreeze")
 if "echo_chalk" in s.pages and "ember_glyph" in s.pages:eligible.append("EchoFlame")
 for id in eligible:
  if id in s.active_synergies:continue
  s.active_synergies.append(id)
  var first=id not in s.known_synergies
  if first:s.known_synergies.append(id)
  s.events.append({"type":"synergy_discovered","id":id,"first":first})
static func offer_hint(s,id:String)->String:
 var pairs={"SteamBolt":["ember_glyph","frost_motif"],"Shatterfreeze":["glass_needle","frost_motif"],"EchoFlame":["echo_chalk","ember_glyph"]}
 var hints:Array=[]
 for synergy in pairs:
  var pair=pairs[synergy]
  if id in pair and synergy not in s.active_synergies and pair.any(func(page):return page!=id and page in s.pages):
   hints.append("Completes "+DATA[synergy].title+" with your current pages.")
 return " ".join(hints)
static func steam(s,point:Vector2):
 # One cloud can affect a given point; re-hits relocate/refresh nearby clouds.
 s.zones=s.zones.filter(func(z):return z.get("synergy","")!="SteamBolt" or Vector2(z.x,z.get("y",432)).distance_to(point)>84)
 s.zones.append({"kind":"Steam","synergy":"SteamBolt","x":point.x,"y":point.y,"radius":42.0,"life":1.25,"max_life":1.25,"source":"SteamBolt","dps":4.0,"slow":.2})
 s.stats["steam_bolt_hits"]=s.stats.get("steam_bolt_hits",0)+1
