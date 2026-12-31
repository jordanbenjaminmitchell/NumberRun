extends "res://alchemy/tests/potion_revamp_tests.gd"
const Checkpoint=preload("res://alchemy/engine/run_checkpoint.gd")
func _initialize():
 var s=arena();var bridge=s.spawn("minion",600);s.Lanes.assign(bridge,{"lane":"bridge"})
 var street=s.spawn("minion",600);street.y=443;bridge.base_speed=0;street.base_speed=0
 check(bridge.y==395 and street.y==443,"two target heights")
 var bridge_hp=bridge.hp;var street_hp=street.hp
 s.impact("Spell",Vector2(600,bridge.y-12))
 check(bridge.hp<bridge_hp and is_equal_approx(street_hp-street.hp,(bridge_hp-bridge.hp)*.5),"basic spell uses actual height: full primary and half splash across the paths")
 s.impact("Fire",Vector2(600,420));check(street.hp<street_hp,"wide potion can cover both crossing paths")
 bridge.x=390;s.Lanes.update(bridge);check(is_equal_approx(bridge.y,419),"bridge follows ramp")
 bridge.x=350;s.Lanes.update(bridge);check(bridge.y==443,"bridge converges into street")
 bridge.x=600;s.Lanes.update(bridge)
 for day in range(1,10):
  s.day=day
  for pad in range(3):
   var span=s.TurretTools.bounds(s,pad)
   bridge.x=span.y-.1;street.x=span.y+.1
   check(s._turret_target(pad)==bridge,"turret covers bridge inside same world span")
   check(span==[Vector2(155,415),Vector2(410,685),Vector2(720,935)][pad],"consistent socket bounds")
 s.phase="planning";s.day=4;s.route="Air";s._build_schedule();s.start();s.schedule.clear();s.enemies.clear();s.next_spawn=0
 s.schedule=[{"kind":"runner","x":700.0,"time":0.0,"lane":"bridge"}]
 s.tick(.01);check(s.enemies[0].get("lane","")=="bridge" and s.enemies[0].y==395,"scheduled bridge flanker enters real simulation")
 var restored=Checkpoint.restore(Checkpoint.snapshot(s,{}))
 check(not restored.is_empty() and restored.sim.enemies[0].get("lane","")=="bridge","bridge state survives checkpoint")
 print("LANE RULES: %d checks, %d failures" % [checks,failures]);quit(1 if failures else 0)
