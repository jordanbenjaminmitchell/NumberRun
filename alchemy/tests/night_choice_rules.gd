extends "res://alchemy/tests/potion_revamp_tests.gd"
const Checkpoint=preload("res://alchemy/engine/run_checkpoint.gd")
func _initialize():
 # All first attempts: actual catalog recipes and every unstable canonical pair.
 var kinds=Siege.Campaign.canonical()
 for a in range(kinds.size()):
  for b in range(a+1,kinds.size()):
   var s=Siege.new();s.active_essences=[kinds[a],kinds[b]]
   var expected="No stable recipe"
   for recipe in s.Night.RECIPES:
    if kinds[a] in recipe.ingredients and kinds[b] in recipe.ingredients:expected=recipe.id;break
   var before=s.stock.duplicate();var rng=s.offer_rng.state
   var result=s.test_combo(kinds[a],kinds[b])
   check(result==expected and s.actions==1 and s.tests_this_night==1,"one first attempt "+str([a,b]))
   if result=="No stable recipe":
    check(s.stock[kinds[a]]==before.get(kinds[a],0)+1 and s.stock[kinds[b]]==before.get(kinds[b],0)+1,"unstable return "+str([a,b]))
   else:
    check(s.stock[result]==before.get(result,0)+3 and s.can_brew(result),"stable batch "+result)
   var packed=s.stock.duplicate();var choices=s.choices.duplicate()
   check(s.test_combo(kinds[b],kinds[a])=="Already recorded" and s.stock==packed and s.actions==1 and s.tests_this_night==1 and s.choices==choices,"reverse cannot farm "+str([a,b]))
   check(s.offer_rng.state==rng,"attempt does not reroll offers "+str([a,b]))
 for day in [1,2,9]:
  for bonus in [0,1,3]:
   var s=Siege.new();s.day=day;s.bonuses.brewOutput=bonus;s.bonuses.brew_output=1
   var total=s.brew_output();var before=s.stock.duplicate()
   check(s.brew_split("Water","Fire"),"split earned action")
   check(s.stock.Water==before.Water+ceili(total/2.0) and s.stock.Fire==before.Fire+floori(total/2.0) and s.actions==1,"odd/even and both yield bonuses")
   before=s.stock.duplicate();s.test_combo("Fire","Water")
   check(s.stock.Steam==before.Steam+total and s.actions==0,"late/bonus experiment batch")
 var s=Siege.new();var before=s.stock.duplicate()
 for pair in [["Fire","Fire"],["Fire","Air"],["Fire","bogus"]]:
  check(s.test_combo(pair[0],pair[1])=="Unavailable" and s.stock==before and s.actions==2 and s.tests_this_night==0,"invalid attempt is inert")
 s.actions=0
 check(s.test_combo("Fire","Water")=="Unavailable" and s.stock==before and s.tests_this_night==0,"paid experiment cannot overspend")
 s.bonuses.freeComboTest=1
 check(s.test_combo("Fire","Water")=="Steam" and s.actions==0 and s.stock.Steam==before.Steam+3 and s.test_cost()==1,"free experiment at zero actions")
 before=s.stock.duplicate();s.test_combo("Water","Fire")
 check(s.stock==before and s.tests_this_night==1,"repeat consumes no free-test allowance")
 s=Siege.new()
 for pair in [["Fire","Fire"],["Steam","Fire"],["Air","Fire"],["bogus","Water"]]:
  before=s.stock.duplicate()
  check(not s.brew_split(pair[0],pair[1]) and s.stock==before and s.actions==2,"split rejects unavailable/locked/duplicate")
 s.test_combo("Fire","Water")
 check(s.brew_split("Steam","Water") and s.actions==0,"known recipe eligible for split")
 before=s.stock.duplicate()
 check(not s.brew_split("Fire","Water") and s.stock==before,"split cannot overspend")
 var restored=Checkpoint.restore(Checkpoint.snapshot(s,{}))
 check(not restored.is_empty() and restored.sim.stock==s.stock and restored.sim.actions==0 and restored.sim.tried_combos==s.tried_combos,"new action results checkpoint exactly")
 s=Siege.new();s.start();before=s.stock.duplicate()
 check(not s.brew_split("Fire","Water") and s.test_combo("Fire","Water")=="Unavailable" and s.stock==before,"planning actions blocked in siege")
 print("NIGHT CHOICE RULES: %d checks, %d failures"%[checks,failures]);quit(1 if failures else 0)
