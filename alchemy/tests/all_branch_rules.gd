extends "res://alchemy/tests/potion_revamp_tests.gd"
const Checkpoint=preload("res://alchemy/engine/run_checkpoint.gd")
func _initialize():
 var routes=Siege.Campaign.PLAYABLE
 check(routes.size()==32 and Siege.Campaign.canonical().all(func(r):return r in routes),"all canonical routes integrated")
 for route in routes:
  for day in range(1,10):
   var s=Siege.new(301);check(s.choose_route(route),route+" selection")
   s.day=day;s._build_schedule()
   check(s.schedule.size()==s.crowd(day,0)+s.crowd(day,1)+s.crowd(day,2)+(1 if day in [3,6,9] else 0),route+" body budget")
   check((s.day<3 or s.schedule.any(func(entry):return entry.get("lane","")=="bridge")),route+" bridge pressure")
   check(s.schedule.all(func(entry):return entry.kind in s.ENEMIES and entry.time>=0 and entry.time<30),route+" valid schedule")
   for kind in s.Roster.CAPS:check(s.schedule.filter(func(entry):return entry.kind==kind).size()<=s.Roster.CAPS[kind],route+" cap "+kind)
   var restored=Checkpoint.restore(Checkpoint.snapshot(s,{}))
   check(not restored.is_empty() and restored.sim.route==route,route+" checkpoint")
   var info=s.Rivals.encounter(day,route)
   if day not in [3,6,9]:check(info.is_empty(),"no surprise rival");continue
   s.start();s.schedule.clear();var rival=s.spawn("rival",810)
   check(rival.max_hp==info.hp and info.tell>=1.25,route+" encounter stats")
   check(s.Rivals.description(day,route).contains(route),route+" forecast")
   if route in s.Rivals.Branches.DATA:
    var allies=[]
    for i in range(5):
     var e=s.spawn("minion",500+i*45);e.hp=10;e.max_hp=100;allies.append(e)
    allies[0].status.blockHealing=5.0
    s.Rivals.Branches.cast(s,rival)
    check(allies[0].status.size()==1 and allies[0].shield==0 and allies[0].x==500,route+" seal rejects buffs")
    check(allies[4].status.is_empty() and allies[4].shield==0 and allies[4].x==680,route+" three ally cap")
    check(s.stats.get("branch_casts",0)==1,route+" actual cast")
    # Purge cancels every temporary protective/status buff.
    for e in allies:
     s.Potions.status(s,e,{"purge":true},"Salt")
     check(e.shield==0 and e.status.get("branchArmor",0)==0 and e.status.get("rival_mending",0)==0 and e.status.get("moon_veil",0)==0,route+" purge")
   s.rival_outcome="routed";s.phase="victory";s.Rivals.finish(s)
   if day<9:
    check(not s.anchor_choices().is_empty(),route+" earned anchor")
    var id=s.anchor_choices()[0].id
    check(s.claim_anchor(id) and not s.claim_anchor(id),route+" claim once")
   else:
    check(s.pending_binding==route and s.bind_pending() and s.bound_essences==[route],route+" survival binding")
    check(not s.choose_route(route),route+" sealed excluded from story")
  var s=Siege.new();s.restore_binding([route]);check(s.choose_route(route,true),route+" explicit replay")
  check(s.replay_mode and s.stock.get(route,0)==(5 if route in ["Fire","Water"] else 2),route+" one replay supply")
 # Actual armor, expiry, healing, phase, and interruption behavior, not just metadata.
 var s=arena();s.route="Earth";s.day=3;var rival=s.spawn("rival",810);var e=s.spawn("minion",600);e.base_speed=0
 s.Rivals.Branches.cast(s,rival);s.tick(.01);check(e.armor>=5,"branch armor enters damage calculation")
 var armor_hp=e.hp;s.damage(e,20,"Spell");check(armor_hp-e.hp<20,"branch armor prevents damage")
 advance(s,3.2);check(e.armor==e.base_armor,"temporary armor expires")
 s=arena();s.route="Digestion";s.day=3;rival=s.spawn("rival",810);e=s.spawn("minion",600);e.base_speed=0;e.hp=10
 s.Rivals.Branches.cast(s,rival);var before=e.hp;s._enemy_recovery(e,1.0);check(is_equal_approx(e.hp-before,4),"authored healing rate")
 s.route="Spirit";e.status.rival_mending=0;e.status.rival_heal_power=0;s.Rivals.Branches.cast(s,rival);before=e.hp;s._enemy_recovery(e,1.0);check(is_equal_approx(e.hp-before,2),"weaker secondary healing rate")
 s=arena();s.route="Lime";s.day=3;rival=s.spawn("rival",810);e=s.spawn("minion",600);rival.windup=.01;s.Rivals.hit(s,rival,1,true);s.Rivals.tick(s,rival,.02);check(e.shield==0,"direct hit interrupts new branch casts")
 print("ALL BRANCH RULES: %d checks, %d failures" % [checks,failures]);quit(1 if failures else 0)
