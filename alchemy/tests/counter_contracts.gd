extends "res://alchemy/tests/potion_revamp_tests.gd"
const Checkpoint=preload("res://alchemy/engine/run_checkpoint.gd")

func contract_night(day:int):
 var s=Siege.new(4218)
 s.day=day
 s._build_schedule()
 var offers=s.Contracts.offers(s)
 var size=s.schedule.size()
 check(offers.size()==3 and offers[2].has("counter"),"two bounties and one counter contract")
 check(s.accept_contract(offers[2].id),"accept the counter contract")
 var marked=s.schedule.filter(func(entry):return entry.get("contract_target",false))
 check(s.schedule.size()==size and marked.size()==1,"one scheduled replacement")
 check(s.actions==2 and s.gold==75,"acceptance costs nothing")
 # Isolate the marked arrival for precise tests of the production mechanics.
 var entry=marked[0].duplicate(true)
 s.schedule=[entry]
 if day==5:
  s.schedule.append({"kind":"minion","time":entry.time,"x":entry.x-30})
 s.start()
 s.clock=entry.time-0.01
 s.tick(0.02)
 check(s.enemies[0].get("contract_counter","")==offers[2].counter,"spawn carries the correct objective")
 return s

func finish(s):
 s.clock=29.99
 s.tick(0.02)

func full_siege(day:int):
 var s=Siege.new(4218)
 s.day=day
 # Represent the ordinary plating purchased from night 3 onward.
 s.bonuses.tower_armor=.12*(day-2)
 s._build_schedule()
 var contract=s.Contracts.offers(s).back()
 check(s.accept_contract(contract.id),"full schedule accepts contract")
 var arrival=s.schedule.filter(func(entry):return entry.get("contract_target",false))[0]
 var counter="Water" if day==4 else ("Salt" if day==5 else "Acid")
 if counter not in s.active_essences:
  check(s.choose_offer("gather",counter),"prepare the needed ingredient")
 check(s.brew(counter),"brew earned counter stock")
 if s.actions>0:
  check(s.brew("Fire"),"fill remaining preparation action")
 s.start()
 var last_throw=-10.0
 var marked_seen={}
 for frame in range(1802):
  if s.phase!="siege":break
  var done:bool=s.stats.get("contract_counter_done",false)
  var marked:Dictionary={}
  var living=s.enemies.filter(func(e):return e.hp>0)
  for enemy in living:
   if enemy.get("contract_target",false):
    marked=enemy
    marked_seen=enemy
    break
  if done and s.clock>=19 and s.deployments_left>0:
   s.place_turret(1)
  if s.cast_cooldown<=0 and not living.is_empty():
   var used=false
   if not done and not marked.is_empty():
    var point=Vector2(clampf(marked.x,220,928),marked.y-12)
    if day==6 and marked.armor<marked.base_armor:
     used=s.cast("Lance",point) if s.Magic.block_reason(s,"Lance").is_empty() else s.cast("Spell",point)
    elif day==6 or marked.role_state=="tell":
     used=s.cast(counter,point)
   if not used:
    living.sort_custom(func(a,b):return a.x<b.x)
    for enemy in living:
     var safe_gap=195 if day==4 else 120
     var near_mark:bool=not done and not marked.is_empty() and absf(enemy.x-marked.x)<safe_gap
     if day==4 and s.clock>=arrival.time-.7 and s.clock<arrival.time:
      near_mark=near_mark or absf(enemy.x-arrival.x)<safe_gap
     if near_mark:
      continue
     var aim=Vector2(clampf(enemy.x-enemy.base_speed*.16,220,928),enemy.y-17)
     var bottle=""
     if s.clock>=7 and s.clock-last_throw>=(1.15 if s.clock>=20 else 2.4):
      var options=["Fire"] if s.clock<19 else ["Steam","Water","Fire",counter]
      for kind in options:
       var reserve=1 if kind==counter and not done else 0
       if s.stock.get(kind,0)>reserve:
        bottle=kind
        break
     if not bottle.is_empty():
      var bottle_aim=Vector2(clampf(enemy.x-enemy.base_speed*.58,220,928),enemy.y-12)
      if s.cast(bottle,bottle_aim):last_throw=s.clock
     elif enemy.hp>38 and s.Magic.block_reason(s,"Lance").is_empty():
      s.cast("Lance",Vector2(enemy.x,enemy.y-12))
     else:
      s.cast("Spell",aim)
     break
  s.tick(1.0/60)
  s.events.clear()
 check(s.stats.get("contract_counter_done",false),"timed counter in full schedule · "+contract.id)
 check(s.phase=="victory" and s.stats.get("contract_gold",0)==contract.gold,"survive with earned counter payout · "+contract.id)
 print("FULL COUNTER %s · %s · %.1f HP · %dg"%( [contract.id,s.phase,s.hp,s.stats.get("contract_gold",0)]))
 if not s.stats.get("contract_counter_done",false):
  print("Marked target at exit ",marked_seen.get("hp")," HP, ",marked_seen.get("x")," x, ",marked_seen.get("role_state")," ",s.stock," counters ",s.stats.get("counters",{}))

func _initialize():
 var s=contract_night(4)
 var target=s.enemies[0]
 target.x=s.TOWER_X+22
 target.role_cooldown=0
 s.Roles.tick(s,target,0.01)
 check(target.role_state=="tell","marked bomber enters its real fuse")
 s.impact("Water",Vector2(target.x,target.y-12))
 check(s.Contracts.completed(s,s.Contracts.active(s)),"Wet during fuse meets objective")
 var checkpoint=Checkpoint.snapshot(s,{})
 var resumed=Checkpoint.restore(checkpoint)
 check(not resumed.is_empty() and resumed.sim.stats.contract_counter_done,"objective survives a live checkpoint")
 var gold=resumed.sim.gold
 finish(resumed.sim)
 check(resumed.sim.phase=="victory" and resumed.sim.gold==gold+22,"dawn pays the counter exactly once")
 resumed.sim.tick(0.1)
 check(resumed.sim.gold==gold+22,"dawn cannot pay twice")
 s=contract_night(4)
 target=s.enemies[0]
 target.x=s.TOWER_X+32
 s.impact("Water",Vector2(target.x,target.y-12))
 check(not s.stats.get("contract_counter_done",false),"Wet before fuse waits for actual fuse")
 target.x=s.TOWER_X+28
 target.role_cooldown=0
 s.Roles.tick(s,target,0.01)
 check(s.stats.get("contract_counter_done",false),"bomber that starts a Wet fuse earns credit")
 s=contract_night(4)
 s.damage(s.enemies[0],999,"Spell",true)
 gold=s.gold
 finish(s)
 check(s.stats.get("contract_targets",0)==1 and s.gold==gold,"kill alone earns no counter payout")
 s=contract_night(5)
 target=s.enemies[0]
 target.role_cooldown=0
 s.Roles.tick(s,target,0.01)
 check(target.role_state=="tell","marked Scribe begins real ward cast with escort")
 s.impact("Salt",Vector2(target.x,target.y-12))
 s.Roles.tick(s,target,0.01)
 check(target.role_state!="tell" and s.stats.get("contract_counter_done",false),"sealing ward earns interrupt credit")
 s=contract_night(6)
 target=s.enemies[0]
 var point=Vector2(target.x,target.y-12)
 s.impact("Acid",point)
 check(target.armor<target.base_armor and not s.stats.get("contract_counter_done",false),"armor strip needs a follow-up")
 s.impact("Spell",point)
 check(s.stats.get("contract_counter_done",false),"real basic hit benefits from armor strip")
 s.hp=0.0
 gold=s.gold
 finish(s)
 check(s.phase=="defeat" and s.gold==gold,"completed objective still needs survival")
 for day in [4,5,6]:
  full_siege(day)
 print("COUNTER CONTRACTS: %d checks, %d failures"%[checks,failures])
 quit(1 if failures else 0)
