extends RefCounted
## Aim hints explain existing interactions; never expose damage bonuses by enemy name.
static func hint(s,kind:String,point:Vector2)->String:
 if kind not in s.POTIONS:return ""
 var p:Dictionary=s.POTIONS[kind]
 var radius:float=p.radius+s.bonuses.get("potion_radius",0)
 var targets=s.enemies.filter(func(e):return e.hp>0 and Vector2(e.x,e.y-12).distance_to(point)<=radius)
 if p.get("ignite",false):
  if targets.any(func(e):return e.status.get("oil",0)>0) or s.zones.any(func(z):return z.get("oil",0)>0 and Vector2(z.x,z.get("y",432)).distance_to(point)<=radius+z.radius):return "IGNITE · spend remaining oil fuel"
  if targets.any(func(e):return e.wet>0):return "STEAM · consumes Wet for a brief cloud"
 if p.get("push",0)>0:return "GUST · enemies move away from your aim point"
 if p.get("pull",0)>0:return "GATHER · pull into your next splash"
 if p.get("wet",0)>0 and targets.any(func(e):return e.role=="bomb"):return "DAMPEN · slower fuse, smaller blast"
 if p.get("reveal",0)>0 and targets.any(func(e):return s.Roster.phased(e) or e.veiled or s.Roster.hidden(e)):return "EXPOSE · follow with a direct hit"
 if p.get("brittle",0)>0:return "BRITTLE · the next direct hit spends the crack"
 if p.get("sleep",0)>0:return "SLEEP · damage wakes targets; aim away from burns"
 if p.get("antiheal",0)>0:return "SEAL · deny recovery, then focus damage"
 return ""
