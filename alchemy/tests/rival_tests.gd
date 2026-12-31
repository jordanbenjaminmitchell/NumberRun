extends SceneTree
const Model=preload("res://alchemy/engine/siege.gd")
var checks=0
var failures=0
func check(ok:bool,label:String):
 checks+=1
 if not ok:failures+=1;printerr("FAIL: "+label)
func day_three():
 var s=Model.new();s.day=3;s._build_schedule()
 return s
func advance(s,seconds:float):
 for i in range(ceili(seconds*60)+1):s.tick(1.0/60)
func encounter():
 var s=day_three();s.start();s.schedule.clear();s.spawn("rival",810)
 return s
func _initialize():
 var s=Model.new()
 check(not s.schedule.any(func(e):return e.kind=="rival"),"no rival on day one")
 s.day=2;s._build_schedule();check(not s.schedule.any(func(e):return e.kind=="rival"),"no rival on day two")
 s=day_three();check(s.schedule.filter(func(e):return e.kind=="rival").size()==1,"one scheduled day-three rival")
 check(s.night_forecast().any(func(e):return e.kind=="rival" and e.first==8),"forecast reveals rival and arrival")
 s.start();advance(s,7.9);check(s.rival.is_empty(),"rival does not arrive early")
 advance(s,.2);check(s.rival_outcome=="active" and s.rival.hp==145,"rival arrives with fixed authored health")
 s=encounter();var ally=s.spawn("minion",600);ally.base_speed=0
 advance(s,2.1);check(s.rival.windup>0 and s.stats.get("rival_casts",0)==0,"cast tell precedes buff")
 s.damage(s.rival,9,"Spell");check(s.rival.windup<0 and s.stats.rival_interrupts==1,"direct hit interrupts the tell")
 advance(s,2.2);check(s.stats.get("rival_casts",0)==1 and ally.status.rival_fury>0,"uninterrupted cast empowers living allies")
 check(ally.status.haste>0 and ally.status.rival_power==.13,"buff combines brief haste with attack power")
 s.impact("Salt",Vector2(600,432));check(ally.status.rival_fury==0 and ally.status.haste==0,"Salt purges both rival buffs")
 s.rival.rival_cooldown=0;s.rival.stun=2;advance(s,1)
 check(s.rival.windup<0,"control prevents casting")
 s=encounter();s.rival.rival_cooldown=0;advance(s,.1)
 var timer:float=s.rival.windup
 s.damage(s.rival,1,"Fire",true)
 check(s.rival.windup==timer,"damage over time cannot repeatedly interrupt casts")
 s.rival.slow_power=.5;s.rival.slow_time=2;advance(s,.4)
 check(s.rival.windup>timer-.3,"slowing a rival delays its cast naturally")
 s=encounter();s.damage(s.rival,145,"Lance",true)
 check(s.rival_outcome=="routed" and s.anchor_choices().is_empty(),"routing alone does not award before survival")
 advance(s,30);check(s.phase=="victory" and s.clock==30 and s.anchor_choices().size()==5,"survival awards five anchor choices at 30s")
 check(not s.next_night(),"unclaimed reward blocks continuing")
 check(not s.claim_anchor("bogus"),"unknown reward rejected")
 var chosen:String="anchor_master_candle"
 var gold:int=s.gold
 check(s.claim_anchor(chosen),"offered reward accepted")
 check(s.gold==gold and s.applied_anchors.is_empty(),"anchor applies from next new run, not mid-run")
 check(not s.claim_anchor(chosen),"duplicate click cannot award twice")
 check(s.next_night(),"continuation resumes after choice")
 check(s.day==4 and not s.schedule.any(func(e):return e.kind=="rival"),"first milestone does not silently promise day-six rival support")
 var restored=Model.new();restored.restore_progress(s.owned_anchors,s.rival_claims)
 check(restored.gold==85 and restored.fate==1,"Candle starts next run with gold and Fate")
 restored.restore_progress(s.owned_anchors,s.rival_claims)
 check(restored.gold==85 and restored.fate==1,"reloading progress is idempotent")
 restored=Model.new();restored.restore_progress(["anchor_deep_well"],[])
 check(restored.max_mana()==75 and restored.mana==75,"Deep Well raises and fills starting mana")
 restored=Model.new();restored.restore_progress(["anchor_bigger_batches"],[])
 check(restored.brew_output()==4,"Batch Marks improves opening batch")
 restored.day=2;check(restored.brew_output()==5,"Batch Marks stacks with night-two supply")
 restored.restore_progress(["invalid",4],"invalid",{"bad":true})
 check(restored.owned_anchors==["anchor_bigger_batches"],"malformed progression entries are ignored")
 s=encounter();s.restore_progress([chosen],[Model.Rivals.CLAIM_ID]);s.damage(s.rival,145,"Lance",true);advance(s,30)
 check(s.anchor_choices().size()==4,"another run offers only unowned rewards")
 s=encounter();advance(s,30)
 check(s.phase=="victory" and s.rival_outcome=="escaped" and s.anchor_choices().is_empty(),"survival without routing allows escape and no reward")
 s=encounter();s.damage(s.rival,145,"Lance",true);s.hp=0;s.tick(.01)
 check(s.phase=="defeat" and s.anchor_choices().is_empty(),"routing plus tower defeat grants no reward")
 s=encounter();s.clock=29.99;s.rival.hp=1
 s.projectiles.append({"elapsed":.579,"duration":.58,"kind":"Fire","to":Vector2(810,328)})
 s.tick(.1)
 check(s.clock==30 and s.rival_outcome=="routed" and s.anchor_choices().size()==5,"last-frame impact resolves before dawn rewards")
 s=encounter();s.impact("Steam",Vector2(810,450));advance(s,2)
 check(s.rival.hp==145,"ground fog cannot damage raised rival by horizontal overlap alone")
 s.impact("Steam",Vector2(810,328));advance(s,1)
 check(s.rival.hp<110,"aimed fog damages the raised rival at its actual height")
 s=encounter();s.stock.Fire=1
 check(s.cast("Fire",Vector2(810,328)),"manual raised throw accepted")
 advance(s,.6);check(s.rival.hp<145,"throw trajectory lands at raised aim point")
 print("RIVAL MODEL: %d checks, %d failures"%[checks,failures])
 quit(1 if failures else 0)
