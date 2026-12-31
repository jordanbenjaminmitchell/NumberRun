extends "res://alchemy/tests/potion_revamp_tests.gd"
const Checkpoint=preload("res://alchemy/engine/run_checkpoint.gd")
const Prep=preload("res://alchemy/engine/preparation.gd")
func page(id:String)->Dictionary:
 return Siege.Night.PAGES.filter(func(p):return p.id==id)[0]
func learn(s,id:String):
 s.offers.read=[page(id)]
 check(s.choose_offer("read",id),"real offered page "+id)
func _initialize():
 check(Siege.Night.PAGES.size()==84 and Siege.Night.RECIPES.size()==32,"catalog preserved")
 var s=Siege.new();learn(s,"apprentice_margin")
 check(s.brew_output()==3 and s.split_brew_output()==4,"split perk distinct from full yield")
 var before=s.stock.duplicate()
 check(s.brew_split("Fire","Water") and s.stock.Fire==before.Fire+2 and s.stock.Water==before.Water+2 and s.actions==0,"split perk real stock and action cost")
 s=Siege.new();learn(s,"larger_batch")
 check(s.brew_output()==4 and s.split_brew_output()==4 and s.bonuses.get("spellDamage",0)==0,"full-batch page retains own purpose")
 s=Siege.new();learn(s,"ember_lens");s.start();s.schedule.clear();s.impact("Steam",Vector2(500,432))
 check(is_equal_approx(s.zones[0].life,Siege.POTIONS.Steam.field_time+1),"field perk extends real thrown field")
 var restored=Checkpoint.restore(Checkpoint.snapshot(s,{}))
 check(not restored.is_empty() and restored.sim.zones[0].life==s.zones[0].life and restored.sim.bonuses.potion_field_time==1,"new perk and field resume exactly")
 var base=arena();base.spawn("bruiser",500);s=arena();s.bonuses.potion_field_time=1;s.spawn("bruiser",500)
 base.impact("Fire",Vector2(500,431));s.impact("Fire",Vector2(500,431))
 check(s.enemies[0].effects.Fire==base.enemies[0].effects.Fire,"field perk does not extend direct burn")
 s=Siege.new();learn(s,"quickened_cork");s.start();s.schedule.clear();s.cast("Fire",Vector2(500,432))
 check(is_equal_approx(s.cast_cooldown,.52/1.2),"stronger potion recovery works in real cast")
 s=Siege.new();learn(s,"quick_sigil");s.start();s.schedule.clear();s.cast("Spell",Vector2(500,432))
 check(is_equal_approx(s.cast_cooldown,.36/1.24),"dedicated spell recovery distinct from hybrid")
 var damage=[]
 for id in ["iron_cant","bruiser_ward"]:
  s=Siege.new();learn(s,id);s.start();s.schedule.clear()
  var e=s.spawn("bruiser",500);e.hp=1000;e.armor=12;e.base_armor=12
  s.impact("Spell",Vector2(500,e.y-17));damage.append(1000-e.hp)
 check(damage[0]>damage[1],"heavy armor page beats mixed-damage page at heavy armor")
 s=Siege.new();learn(s,"splinter_cast");s.start();s.schedule.clear()
 for x in [500,540,590]:s.spawn("minion",x)
 s.impact("Spell",Vector2(500,s.enemies[0].y-17))
 check(s.enemies[2].hp<s.enemies[2].max_hp,"second chain reaches beyond ordinary splash")
 s=Siege.new();learn(s,"watchtower_lens");s.start();s.schedule.clear()
 var e=s.spawn("bruiser",585);s.impact("Fire",Vector2(500,e.y-12))
 check(e.hp<e.max_hp and s.bonuses.scouting==1,"scouting page also widens real thrown impact")
 # Existing suspended runs keep their earned effects rather than silently exchanging them.
 s=Siege.new();s.pages=["apprentice_margin"];s.bonuses={"brewOutput":1,"spellDamage":4}
 restored=Checkpoint.restore(Checkpoint.snapshot(s,{}))
 check(not restored.is_empty() and restored.sim.brew_output()==4 and restored.sim.split_brew_output()==4,"legacy earned bonus retained")
 for day in range(1,10):
  s=Siege.new(4218);s.day=day;s._build_schedule()
  var snapshot=var_to_bytes(Checkpoint.snapshot(s,{}))
  for pad in range(3):
   var text=s.TurretTools.planning_brief(s,pad)
   check("planned crossings" in text and "final rush" in text,"every night/socket has forecast")
   s.TurretTools.placement_hint(s,pad)
  check(var_to_bytes(Checkpoint.snapshot(s,{}))==snapshot,"forecast does not spend resources or RNG")
 s=arena();s.stock.Steam=1;s.place_turret(1);s.clock=29.9;s.turret.life=10;s.turret.cooldown=.5
 var life=s.turret.life;var info=s.TurretTools.load_preview(s,"Steam")
 check(info.usable==0 and is_equal_approx(info.window,.1),"loading forecast clipped by dawn and cooldown")
 check("Throw this bottle" in s.TurretTools.loading_hint(s,"Steam").detail and s.turret.life==life,"unusable loading explained without extending timer")
 s.clock=20;s.turret.cooldown=0
 check("field" in s.TurretTools.loading_hint(s,"Steam").detail,"field versus focused load explained")
 s.stock.Steam=0;check(s.TurretTools.loading_hint(s,"Steam").title.begins_with("EMPTY"),"empty stock does not promise loaded ammunition")
 print("READ/TURRET REFORM: %d checks, %d failures"%[checks,failures]);quit(1 if failures else 0)
