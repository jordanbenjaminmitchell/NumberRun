extends RefCounted
## Observes real play; never changes simulation state or consumes randomness.
var enabled=true
var state="active"
var done={"prepare":false,"turret":false,"reaction":false}
var previous_actions=2
var previous_day=1
var panel:Panel
var message:Label

func restore(value, legacy:bool=false):
 state="skipped" if legacy else "active"
 done={"prepare":false,"turret":false,"reaction":false}
 if not value is Dictionary:return
 if value.get("state","") in ["active","skipped","complete"]:state=value.state
 var marks=value.get("done",{})
 if marks is Dictionary:
  for key in done:done[key]=marks.get(key,false) is bool and marks.get(key,false)==true
 if done.values().all(func(v):return v):state="complete"
 elif state=="complete":state="active"

func record()->Dictionary:
 return {"state":state,"done":done.duplicate()}

func baseline(s):
 previous_actions=s.actions;previous_day=s.day

func replay(s):
 enabled=true;restore({});baseline(s)

func observe(s, events:Array=[])->bool:
 var before=record()
 if enabled and state=="active":
  if s.day==previous_day and s.actions<previous_actions:done.prepare=true
  for event in events:
   if event.type=="deploy":done.turret=true
   if event.type=="reaction" and event.get("kind","")=="Fire" and not event.has("label"):done.reaction=true
  if done.values().all(func(v):return v):state="complete"
 baseline(s)
 return before!=record()

func prompt(s)->String:
 var count=done.values().count(true)
 var lead="FIRST STEPS · %d/3   "%count
 if s.phase=="planning":
  if not done.prepare:
   if s.actions<=0:return lead+"Prepare next night: spend an action to brew or choose an upgrade."
   return lead+"Spend one night action: brew bottles, gather, read or upgrade."
  return lead+("Prepared! Start the siege when ready." if s.actions<=0 else "Prepared! Use your remaining action, then start the siege.")
 if not done.turret and s.deployments_left>0 and s.turret.life<=0:
  if not s.enemies.any(func(e):return e.hp>0):
   return lead+"Save your turret for a crowd. Press 5 to preview its reach before placing."
  return lead+"Press 5, then click a glowing socket. Default: once per siege, 10 seconds."
 if not done.reaction:
  if s.stock.get("Fire",0)<=0 or s.stock.get("Water",0)<=0:
   return lead+"Need Fire + Water? Both refill to at least 2 next night. Keep defending!"
  if s.enemies.any(func(e):return e.hp>0 and e.wet>0):
   return lead+"Wet target! Press 2, then throw Fire at its blue Wet bar for Steam."
  return lead+"Press 3: throw Water at enemies. Then 2: Fire on the same Wet group."
 if not done.turret:return lead+"Try the turret next siege: 5, then click a glowing socket."
 return lead+"Finish preparation next night. Hold click with 1 for your free spell."

func build(g):
 panel=Panel.new();panel.position=Vector2(34,711);panel.size=Vector2(904,67)
 panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
 panel.add_theme_stylebox_override("panel",g.box_style(g.PANEL,g.TEAL))
 g.ui.add_child(panel)
 message=g.label_at(panel,"",Rect2(14,8,730,52),16,g.PAPER)
 var skip=g.button_at(panel,"Skip guide",Rect2(759,15,130,36),g._skip_first_steps,g.MUTED)
 skip.add_theme_font_size_override("font_size",14)
 refresh(g)

func refresh(g):
 if not is_instance_valid(panel):return
 panel.visible=enabled and state=="active" and g.sim.phase in ["planning","siege"] and not g.demo and g.capture_dir.is_empty()
 if panel.visible:message.text=g.controls.guide(prompt(g.sim))
