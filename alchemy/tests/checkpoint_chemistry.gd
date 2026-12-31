extends "res://alchemy/tests/potion_revamp_tests.gd"
const Checkpoint=preload("res://alchemy/engine/run_checkpoint.gd")
func _initialize():
 for kind in Siege.POTIONS:
  var s=arena();s.hp=100;var e=s.spawn("bruiser",600);e.hp=1000;e.max_hp=1000;s.spawn("warden",630);s.spawn("regenerator",650)
  s.impact(kind,Vector2(625,430));s.tick(.1)
  var restored=Checkpoint.restore(Checkpoint.snapshot(s,{}))
  check(not restored.is_empty(),"potion state valid: "+kind)
  if not restored.is_empty():
   for frame in range(6):s.tick(1.0/60);restored.sim.tick(1.0/60)
   check(Checkpoint.snapshot(s,{})==Checkpoint.snapshot(restored.sim,{}),"resumed potion deterministic: "+kind)
 for kind in Siege.Night.SPELLS:
  var s=arena();s.hp=100;s.mana=10000;s.unlocked_spells.append(kind);s.spawn("minion",600);s.place_turret(1)
  check(s.cast(kind,Vector2(600,420)),"cast spell for checkpoint "+kind)
  var restored=Checkpoint.restore(Checkpoint.snapshot(s,{}))
  check(not restored.is_empty(),"spell state valid: "+kind)
  if not restored.is_empty():
   for frame in range(6):s.tick(1.0/60);restored.sim.tick(1.0/60)
   check(Checkpoint.snapshot(s,{})==Checkpoint.snapshot(restored.sim,{}),"resumed spell deterministic: "+kind)
 print("CHECKPOINT CHEMISTRY: %d checks, %d failures" % [checks,failures]);quit(1 if failures else 0)
