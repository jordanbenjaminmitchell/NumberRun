extends "res://alchemy/tests/rival_tests.gd"
func learn(s,id:String):
 var page=Model.Night.PAGES.filter(func(p):return p.id==id)[0]
 s.offers.read=[page]
 return s.choose_offer("read",id)
func basic_arena(ids:Array):
 var s=Model.new()
 for id in ids:
  if s.actions==0:s.phase="victory";s.next_night()
  learn(s,id)
 s.start();s.schedule.clear()
 var e=s.spawn("bruiser",600);e.base_speed=0;e.base_armor=0;e.armor=0
 s.bonuses.spellCrit=0
 return s
func _initialize():
 for pair in [["ember_glyph","frost_motif"],["frost_motif","ember_glyph"]]:
  var s=Model.new();learn(s,pair[0])
  check(s.active_synergies.is_empty(),"one page cannot create Steam Bolt")
  learn(s,pair[1]);check(s.active_synergies==["SteamBolt"] and s.known_synergies==["SteamBolt"],"burn and slow discover Steam Bolt in either order")
  check(s.actions==0 and s.max_mana()==60,"automatic synergy spends no extra action or mana reward")
  var events=s.events.filter(func(e):return e.type=="synergy_discovered").size()
  s.Synergies.check(s);check(s.events.filter(func(e):return e.type=="synergy_discovered").size()==events,"rechecking discovery does not spam events")
  s.phase="victory";s.next_night();check("SteamBolt" in s.active_synergies,"combination power continues between nights")
 for pair in [["glass_needle","frost_motif"],["frost_motif","glass_needle"],["echo_chalk","ember_glyph"],["ember_glyph","echo_chalk"]]:
  var s=Model.new();learn(s,pair[0]);learn(s,pair[1])
  check(s.active_synergies==["Shatterfreeze" if "glass_needle" in pair else "EchoFlame"],"page-pair discovery is order-independent")
 var s=Model.new();s.bonuses.spellBurn=1;s.bonuses.spellSlow=1;s.Synergies.check(s)
 check(s.active_synergies==["SteamBolt"],"Steam Bolt uses burn/slow traits, not page names")
 s=basic_arena(["ember_glyph","frost_motif"]);var e=s.enemies[0]
 s.impact("Spell",Vector2(600,e.y-17))
 check(s.zones.size()==1 and s.zones[0].synergy=="SteamBolt","landed basic creates cloud")
 for i in range(8):s.Synergies.steam(s,Vector2(600+i,e.y-12))
 check(s.zones.size()==1,"overlapping clouds refresh rather than stack")
 e.burn=0;e.slow_time=0;e.slow_power=0
 var hp:float=e.hp;s.tick(.5)
 check(is_equal_approx(hp-e.hp,2.0) and is_equal_approx(e.slow,.8),"steam cloud deals authored damage and slows")
 s.tick(1);check(s.zones.is_empty(),"cloud expires")
 s.impact("Spell",Vector2(300,320));check(s.zones.is_empty(),"miss creates no cloud")
 s=basic_arena(["ember_glyph","frost_motif"]);s.day=3
 var rival=s.spawn("rival",810)
 s.Synergies.steam(s,Vector2(810,432));hp=rival.hp;s.tick(.25)
 check(rival.hp==hp,"ground synergy cloud respects raised rival height")
 s=basic_arena(["glass_needle","frost_motif"]);e=s.enemies[0];hp=e.hp
 s.impact("Spell",Vector2(600,e.y-17));var first:float=hp-e.hp;hp=e.hp
 s.impact("Spell",Vector2(600,e.y-17));var second:float=hp-e.hp
 check(is_equal_approx(second-first,16),"Shatterfreeze requires slow already present before hit")
 check(s.stats.shatterfreeze_hits==1,"conditional bonus recorded")
 e.slow_time=5;e.slow_power=.65;e.hp=e.max_hp
 s.impact("Spell",Vector2(600,e.y-17))
 check(e.slow_time==5 and e.slow_power==.65,"Water Motif preserves stronger potion slows")
 e.slow_time=.1;e.hp=e.max_hp;s.impact("Spell",Vector2(600,e.y-17))
 check(is_equal_approx(e.slow_time,.1),"weaker spell cannot extend a stronger slow indefinitely")
 s=basic_arena(["echo_chalk","ember_glyph"]);e=s.enemies[0]
 var echo_found=false
 for i in range(30):
  e.hp=e.max_hp;s.impact("Spell",Vector2(600,e.y-17))
  if not s.delayed.is_empty():echo_found=true;break
 check(echo_found,"deterministic sample triggers Echo Flame")
 check(s.delayed[0].source=="EchoFlame" and is_equal_approx(s.delayed[0].profile.damage,10.5),"echo retains half hit plus five damage")
 e.burn=0;s.Magic.tick(s,.21)
 check(e.burn==1.4 and e.burn_dps==6 and s.delayed.is_empty(),"echo burns without recursively creating echoes")
 s=Model.new();s.known_synergies=["SteamBolt"];learn(s,"ember_glyph");learn(s,"frost_motif")
 check(s.events.any(func(event):return event.type=="synergy_discovered" and not event.first),"known combination reactivates with distinct feedback")
 var fresh=Model.new();fresh.known_synergies=s.known_synergies.duplicate()
 check(fresh.active_synergies.is_empty() and fresh.bonuses.is_empty(),"permanent knowledge grants no free run power")
 s=basic_arena([]);e=s.enemies[0];e.mark=2;e.hp=100;s.damage(e,10,"EchoFlame")
 check(is_equal_approx(e.hp,88),"flame echoes retain spell-mark interaction")
 e.status.SoulTithe=2;e.hp=1;s.mana=0;var gold:int=s.gold;s.damage(e,10,"SteamBolt",true)
 check(s.mana==4 and s.gold==gold+10,"synergy kills retain Soul Tithe spell reward")
 print("SYNERGIES: %d checks, %d failures"%[checks,failures]);quit(1 if failures else 0)
