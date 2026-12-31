extends "res://alchemy/tests/potion_revamp_tests.gd"
func _initialize():
 var s=arena();s.mana=10000;s.unlocked_spells=s.Night.SPELLS.keys()
 for kind in ["BulwarkSentinel","NeedlewingConstruct","BombardDrone"]:
  s.mana=10000;s.cast_cooldown=0;check(s.cast(kind,Vector2(650,400)),"distinct companion cast")
 var mana=s.mana;var rng=s.rng.state;s.spell_cooldowns.clear();s.cast_cooldown=0
 check(not s.cast("HomunculusForge",Vector2(650,400)),"forge respects shared companion cap")
 check(s.mana==mana and s.rng.state==rng and s.constructs.size()==3,"blocked summon spends no mana or randomness")
 s.constructs[0].life=0;s.tick(.01);s.cast_cooldown=0
 check(s.cast("HomunculusForge",Vector2(650,400)) and s.constructs.size()==3,"expiry frees a companion slot")
 for kind in ["Snare","MawOfNight","PrismSplitter"]:
  s.mana=10000;s.cast_cooldown=0;check(s.cast(kind,Vector2(600,400)),"placed fields have independent slots")
 s.spell_cooldowns.clear();s.cast_cooldown=0;mana=s.mana
 check(not s.cast("Snare",Vector2(600,400)) and s.mana==mana,"field cap prevents cost and duplication")
 s.mana=10000;s.cast_cooldown=0;check(s.cast("Heatwave",Vector2(600,400)),"weather cast")
 var duration=s.buffs.Heatwave;s.spell_cooldowns.clear();s.cast_cooldown=0;s.mana=10000
 check(s.cast("Heatwave",Vector2(600,400)) and s.buffs.Heatwave==duration,"weather refresh does not add duration or strength")
 s.mana=10000;s.cast_cooldown=0;check(s.cast("Snowfall",Vector2(600,400)) and s.buffs.has("Heatwave"),"distinct weather effects coexist")
 print("SUMMON LIMITS: %d checks, %d failures" % [checks,failures]);quit(1 if failures else 0)
