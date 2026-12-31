extends "res://alchemy/tests/rival_tests.gd"
func arena():
 var s=Model.new();s.start();s.schedule.clear();s.bonuses.maxMana=140;s.mana=200;return s
func learn(s,kind:String):
 if kind not in s.unlocked_spells:s.unlocked_spells.append(kind)
func _initialize():
 var s=arena();var e=s.spawn("warden",550);var shield=e.shield;learn(s,"VoidNeedle")
 check(s.cast("VoidNeedle",Vector2(550,e.y-12)),"learned phase needle can cast")
 check(e.hp==e.max_hp-42 and e.shield==shield and s.mana==186,"needle deals exact health damage through armor/ward for fourteen mana")
 s=arena();e=s.spawn("minion",550);var other=s.spawn("minion",555);learn(s,"VoidNeedle")
 s.cast("VoidNeedle",Vector2(550,e.y-12));check(e.hp==8 and other.hp==50,"needle remains a single precise hit")
 s=arena();e=s.spawn("bruiser",550);learn(s,"EldritchMirror")
 s.cast("EldritchMirror",Vector2(550,432));check(s.mana==188,"mirror setup costs twelve")
 s.cast_cooldown=0;s.cast("Lance",Vector2(550,e.y-12));check(e.hp==153 and s.mana==176,"original lance pays once and hits once")
 advance(s,.22);check(is_equal_approx(e.hp,116),"mirror repeats full damage after delay")
 check(s.buffs.EldritchMirror==0 and s.delayed.is_empty(),"mirror consumes once and cannot recurse")
 s=arena();learn(s,"EldritchMirror");learn(s,"Chain");var chained:Array=[]
 for i in range(5):chained.append(s.spawn("bruiser",550+i*40))
 s.cast("EldritchMirror",Vector2(550,432));s.cast_cooldown=0;s.cast("Chain",Vector2(550,chained[0].y-12));advance(s,.22)
 check(chained.map(func(enemy):return enemy.max_hp-enemy.hp)==[40.0,32.0,24.0,16.0,8.0],"mirror repeats every chain jump at full damage")
 check(s.stats.spell_casts.get("Chain",0)==1,"mirror copy neither costs nor counts as another player cast")
 check(s.events.filter(func(event):return event.type=="impact" and event.get("kind","")=="Chain").size()==2,"delayed spell has its own visible impact event")
 s=arena();learn(s,"EldritchMirror");s.cast("EldritchMirror",Vector2(550,432));advance(s,6.1)
 e=s.spawn("bruiser",550);s.cast("Lance",Vector2(550,e.y-12));check(s.delayed.is_empty(),"expired mirror cannot copy")
 s=arena();learn(s,"HexRay");e=s.spawn("minion",550);e.y=443;other=s.spawn("minion",550);other.y=310
 s.cast("HexRay",Vector2(550,431));check(e.mark==4 and e.hp==38,"Hex marks struck target after its own unamplified twelve damage")
 check(other.mark==0 and other.hp==50,"Hex does not mark through vertical separation")
 s=arena();learn(s,"Chain");e=s.spawn("ram",550);e.role_state="tell";e.windup=.7
 other=s.spawn("scribe",620);other.role_state="tell";other.windup=.7
 s.cast("Chain",Vector2(e.x,e.y-12));s.tick(.01)
 check(e.role_state=="walk" and other.role_state=="walk" and other.stun>0,"chain control applies to both primary and chained targets")
 for kind in ["ArcBattery","OverclockPrism","TargetingLattice"]:
  s=arena();learn(s,kind);var mana=s.mana
  check(not s.cast(kind,Vector2(550,432)) and s.mana==mana and s.spell_cooldowns.is_empty(),"invalid support cast costs nothing: "+kind)
  check(not s.Magic.block_reason(s,kind).is_empty(),"support explains prerequisite: "+kind)
  s.constructs=[{"kind":"PrismSplitter","life":3,"x":550,"max_life":5,"pulse":0}]
  var usable=kind=="TargetingLattice"
  check(s.cast(kind,Vector2(550,432))==usable,"construct-only prerequisite is meaningful: "+kind)
  s.cast_cooldown=0;s.spell_cooldowns.clear();s.place_turret(1);var life=s.turret.life
  check(s.cast(kind,Vector2(550,432)) and s.turret.life==life,"support works without extending turret life: "+kind)
 s=arena();s.bonuses.lanceDiscount=3
 check(s.Magic.spell_cost(s,"Lance")==9,"displayed effective mana cost includes discounts")
 s.mana=8;check("9 mana" in s.Magic.block_reason(s,"Lance"),"insufficient-mana hint uses actual cost")
 for power in [.2,.4,.58,.9]:
  s=arena();e=s.spawn("bruiser",550);s.Potions.slow(e,power,1)
  s.Potions.slow(e,power*.5,5)
  check(e.slow_power==power and e.slow_time==1,"weak slow cannot prolong strong slow")
  s.Potions.slow(e,power,2);check(e.slow_time==2,"equal slow can refresh its own duration")
  s.Potions.slow(e,minf(.99,power+.05),.5);check(e.slow_time==.5,"stronger slow cannot borrow previous long duration")
 s=arena();s.bonuses.turret_slow=1;s.bonuses.turret_chillPulse=1;s.place_turret(1);e=s.spawn("bruiser",550);e.slow_power=.8;e.slow_time=.7
 for i in range(3):s.turret.cooldown=0;s._update_turret(.01)
 check(e.slow_power==.8 and e.slow_time==.7,"turret and pulse cannot sustain a stronger potion slow")
 s=arena();s.bonuses.turret_chillPulse=1;s.place_turret(1);e=s.spawn("bruiser",550)
 for i in range(3):s.turret.cooldown=0;s._update_turret(.01)
 check(e.slow_power==.4 and e.slow_time==2,"third-shot chill pulse is forty percent for two seconds")
 for x in [605,675,705]:
  s=arena();s.bonuses.turret_longshot=1;s.bonuses.turret_range=32;s.place_turret(1);e=s.spawn("bruiser",x);s._update_turret(.01)
  check(e.max_hp-e.hp==(13 if x==705 else 3),"rangefinder pierces only beyond 130px")
 s=arena();s.buffs.TargetingLattice=3;s.constructs=[{"kind":"PrismSplitter","life":3,"max_life":5,"x":550,"pulse":0}];e=s.spawn("bruiser",550)
 s.Magic.followup(s,"Spell",Vector2(550,432));check(e.hp==180,"lattice amplifies prism damage")
 other=s.spawn("bruiser",740);s.Magic.followup(s,"Spell",Vector2(650,432))
 check(other.hp==180,"lattice extends prism trigger and splash range")
 s=arena();s.buffs.TargetingLattice=3;s.constructs=[{"kind":"MawOfNight","life":4.5,"max_life":4.5,"x":550,"pulse":0}];e=s.spawn("bruiser",550)
 s.Magic.enemy_tick(s,e,.1);check(is_equal_approx(e.hp,189.375),"lattice amplifies maw damage")
 # Every formula is usable with valid prerequisites and preserves the siege/turret rules.
 for kind in Model.Night.SPELLS:
  s=arena();learn(s,kind);s.place_turret(1);s.turret.load="Steam";s.turret.shots=8;e=s.spawn("bruiser",550)
  check(s.cast(kind,Vector2(550,432)),"all formula dispatch: "+kind)
  check(s.mana<200 and s.turret.life==10,"formula pays mana and never refreshes turret: "+kind)
  advance(s,.3)
 print("SPELL/TURRET MODEL: %d checks, %d failures"%[checks,failures]);quit(1 if failures else 0)
