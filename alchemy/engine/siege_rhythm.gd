extends RefCounted
## Authored timing only. Preserve enemy counts, teaching arrivals and rival timing.
const PATTERNS=[
 {"beats":["Scattered approach","Escorted groups","Building surges"],"hint":"Pick off stragglers; save an area answer for the surges.","starts":[[0.0,3.0,6.0],[10.0,14.0,17.0],[20.0,23.5,26.0]],"width":1.4},
 {"beats":["Small clusters","Staggered pressure","Three quick waves"],"hint":"Bunches invite splash; keep a second answer for the next wave.","starts":[[0.0,3.4,6.5],[10.0,13.4,17.0],[20.0,23.0,26.0]],"width":.85},
 {"beats":["Steady approach","A short breather","Late compression"],"hint":"Use the middle gap to reposition your aim; the last waves arrive close together.","starts":[[0.0,2.8,5.6],[10.0,12.0,17.0],[20.0,24.0,26.0]],"width":1.65}
]
static func profile(day:int,seed_value:int)->Dictionary:
 return PATTERNS[posmod(day-1+seed_value,3)]
static func apply(s):
 var p=profile(s.day,s.seed_value)
 for band in range(3):
  # Support/special slots remain authored by Roster.plan; ordinary bodies form waves around them.
  var bodies=s.schedule.filter(func(a):return int(a.time/10)==band and a.kind in ["minion","runner","bruiser"])
  for i in range(bodies.size()):
   var group=mini(2,int(float(i)*3/maxi(1,bodies.size())))
   var first=ceili(group*bodies.size()/3.0)
   var size=maxi(1,ceili((group+1)*bodies.size()/3.0)-first)
   bodies[i].time=p.starts[band][group]+p.width*float(i-first)/size
 s.schedule.sort_custom(func(a,b):return a.time<b.time)
static func summary(s)->String:
 var p=profile(s.day,s.seed_value)
 return "0-10s: %s\n10-20s: %s\n20-30s: %s"%p.beats
