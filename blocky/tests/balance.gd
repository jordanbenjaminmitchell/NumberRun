extends SceneTree

func _initialize():
	var args := OS.get_cmdline_user_args()
	var mode := int(args[0])
	var count := int(args[1])
	var out := FileAccess.open(args[2], FileAccess.WRITE)
	for r in range(count):
		var pilot := r%6
		var run := {"mode":mode,"level":1,"seed":"ORBIT-%d" % ((r*179+33)%10000),"pilot":pilot,"build":[CardCatalog.find_card_id(CardCatalog.PILOTS[pilot]["card"])]}
		for lvl in range(1,6 if mode==3 else 11):
			run.level = lvl
			var g: Dictionary = StageGen.create_stage(run).start
			var row := [mode,r,lvl,g.board,g.target,g.scale,g.left]
			var turns := []
			for step in range(24 if mode==0 else (32 if mode==2 else g.left)):
				if mode==2 and GameEngine.tick_clock(g,3.0):
					break
				var move: Variant = null
				if args.size() > 3 and step % 4 == 1:
					move = GameEngine.best_move(g,(step+r)%3)
				if move == null:
					move = GameEngine.best_move(g)
				if move == null:
					var lf: Variant = GameEngine.has_any_layer_fit(g)
					if lf == null:
						break
					GameEngine.switch_layer(g, lf.layer)
					move = lf.fit.m
					if lf.fit.get("turns",0)>0:
						g.tray[move[0]] = lf.fit.p
				if not GameEngine.apply_move(g,move[0],move[1],move[2]):
					break
				var receipt: Dictionary = g.history.back()
				var subtotal := 0.0
				var factor := 1.0
				for amount in receipt.items.values():
					subtotal += float(amount)
				for amount in receipt.boosts.values():
					factor *= float(amount)
				if not is_equal_approx(subtotal,float(receipt.base)) or not is_equal_approx(factor,float(receipt.mult)) or maxi(1,roundi(subtotal*receipt.mult))*g.scale != g.points:
					push_error("Score breakdown mismatch %s" % str(receipt))
					quit(1)
					return
				turns.append([g.score,g.lines,g.multi,g.points,g.hits,g.combo])
			row.append(turns)
			row.append(g.line_goal)
			row.append(g.attempt)
			out.store_line(JSON.stringify(row))
			out.flush()
			var offers := CardCatalog.generate_offers(run,g)
			if offers.size():
				run.build.append(offers[0])
	out.close()
	quit()
