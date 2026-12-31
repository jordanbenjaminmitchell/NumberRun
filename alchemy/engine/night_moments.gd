extends RefCounted
## Re-form a few existing ordinary bodies around an authored specialist. No new enemies.
const DATA={
 1:{"title":"First cluster","lead":"minion","at":6.0,"shape":"tight","cue":"A small bunch: try one well-placed splash."},
 2:{"title":"Shield escort","lead":"shield","at":12.0,"shape":"tight","cue":"Armor leads a close escort. Strip it or splash around it."},
 3:{"title":"Opening furnace","lead":"construct","at":12.0,"shape":"stagger","cue":"The bulwark opens to attack. Control its escort first."},
 4:{"title":"Powder convoy","lead":"bomber","at":12.0,"shape":"split","cue":"A fuse between two groups. Wet buys time for the next splash."},
 5:{"title":"Candle procession","lead":"summoner","at":12.0,"shape":"stagger","cue":"Bodies trail the caller. Interrupt CALL, then clear the pack."},
 6:{"title":"Ghost escort","lead":"phantom","at":12.0,"shape":"tight","cue":"A wisp hides among bodies. Reveal it or wait for exposure."},
 7:{"title":"Sky and street","lead":"harrier","at":12.0,"shape":"split","cue":"A dive above a ground pair. Control the dive; splash the street."},
 8:{"title":"Corrosion convoy","lead":"spitter","at":22.0,"shape":"stagger","cue":"A spitter behind cover. Wet or interrupt its corrosion cast."},
 9:{"title":"Last escort","lead":"construct","at":12.0,"shape":"tight","cue":"Heavy armor shelters a final escort. Set up one strong splash."}}
static func info(s)->Dictionary:return DATA.get(s.day,DATA[9])
static func apply(s):
 var m=info(s);var anchor:Dictionary={}
 for entry in s.schedule:
  if entry.kind==m.lead and absf(entry.time-m.at)<1.8:
   if anchor.is_empty() or absf(entry.time-m.at)<absf(anchor.time-m.at):anchor=entry
 if anchor.is_empty():return
 var band=int(anchor.time/10)
 var bodies=s.schedule.filter(func(e):return e!=anchor and e.kind in ["minion","runner"] and int(e.time/10)==band and absf(e.time-anchor.time)<4)
 bodies.sort_custom(func(a,b):return absf(a.time-anchor.time)<absf(b.time-anchor.time))
 if bodies.size()>3:bodies.resize(3)
 for i in range(bodies.size()):
  var delay=[.18,.38,.58][i] if m.shape=="tight" else ([.25,.75,1.25][i] if m.shape=="stagger" else [.15,.25,1.1][i])
  bodies[i].time=minf((band+1)*10-.5,maxf(bodies[i].time,anchor.time+delay))
  # Never bring an escort closer to the tower than its old spawn position.
  var offset=[24,40,56][i] if m.shape=="tight" else ([30,65,95][i] if m.shape=="stagger" else [25,95,110][i])
  bodies[i].x=maxf(bodies[i].get("x",900),minf(932,anchor.get("x",900)+offset))
 s.schedule.sort_custom(func(a,b):return a.time<b.time)

static func cue(s)->String:
 var m=info(s)
 return m.title+" · "+m.cue if s.clock>=m.at-1.5 and s.clock<m.at+.8 else ""
