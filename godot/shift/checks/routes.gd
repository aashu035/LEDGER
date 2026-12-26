extends SceneTree
## Exercise the same command surface as the UI, with a real in-memory Ledger.
const Case := preload("res://shift/case.gd")
const S := preload("res://shift/inspection.gd")
var ledger
var c: Case
var failures: Array[String] = []
var visited := {}
var examinations := {}
var trail := ""

func _initialize():
	call_deferred("run")

func check(condition: bool, message: String):
	if not condition: failures.append(trail + "  /  " + message)

func start(route := ""):
	ledger.start_demo()
	c = Case.new(ledger)
	trail = ""
	visit()
	if route: play(route)

func visit():
	visited[c.page] = true
	check(ResourceLoader.exists("res://shift/art/"+c.picture+".png"),"missing image")
	check(c.choices.size()<=4,"too many actions")
	check(not c.act("buy") if c.page!="patron" else true,"buy outside consent")
	check(not c.act("extract") if c.page!="terms" else true,"extraction outside terms")

func play(route: String):
	for a in route.split(" ",false):
		trail += " "+a
		if not c.act(a):
			check(false,"illegal on "+c.page)
			return
		visit()
		if c.page in ["shuffle","reveal","extract","deposit"]:
			check(c.choices.is_empty(),"input while moving")
			c.complete()
			visit()

func test_hands():
	# Track the original cup by permutation, independently of answer().
	for seed_value in 96:
		start("wager")
		c.rng.seed = seed_value
		play("play")
		var slots := [0,1,2]
		var before = c.deal.moves.duplicate()
		for pair in before:
			var first = slots[pair.x]
			slots[pair.x] = slots[pair.y]
			slots[pair.y] = first
		play("slow")
		check(before==c.deal.moves and not c.act("slow"),"replay changed hand or repeated")
		var idx := seed_value%3
		play(["left","middle","right"][idx])
		if slots[idx] == c.deal.start:
			check(c.bonus==12,"winning cup not counted")
			play("brief stall booth private")
			check(c.test.remaining==28 and c.relationship=="work","bonus depends on romance")
		else:
			check(c.bonus==0,"paid for wrong cup")
			if seed_value%2: play("walk balcony mirror stay brief")
			else: play("decline brief")
			play("stall booth private")
			check(c.test.remaining==16,"lost stake gave extra time")

func test_scales():
	# Exhaust the moves up to six deep, including refitting and changing
	# the order. Replay the observations against an independent criterion.
	for public in [false,true]:
		for code in 729:
			var n: int = code
			var test := S.new(not public,0)
			var path := "public" if public else "private"
			var saw_swap := false
			var saw_empty := false
			var saw_level := false
			for i in 6:
				var action: String = ["reverse","unload","collar"][n%3]
				n = floori(n/3.0)
				if action=="reverse" and test.loadout==S.Load.EMPTY: continue
				if action=="collar" and (public or test.loadout!=S.Load.EMPTY): continue
				path += "/"+action
				test.move(action)
				if test.loadout==S.Load.BAG_RIGHT and test.collar: saw_swap = true
				if test.loadout==S.Load.EMPTY:
					if test.collar: saw_empty = true
					else: saw_level = true
				check(test.proved()==(saw_swap and saw_empty and saw_level),"bad proof on sequence %d"%code)
				check(not public or test.collar,"public dismantling")
			examinations[path] = true
	start("brief stall booth audit reverse")
	check(not c.tick(300),"public timed out")
	play("hearing hold extension end")
	check("grief_errand" in ledger.npc_state(c.DAHL).available_quests,"early quest loss")
	start("brief stall booth private reverse unload collar")
	check(c.test.proved(),"failed proof")
	check(c.tick(16),"timer did not expire at boundary")
	visit()
	play("hearing")
	check(not c.act("strike") and c.choices.has("hold"),"seized proof bypassed hearing")
	start("brief stall booth private reverse unload collar hearing strike")
	check(not c.tick(60),"post submission timeout")

func test_fight():
	start("brief stall booth private barrier fight")
	var f := c.fight
	f.step(f.side)
	c.combat(2.2,true)
	c.combat(0.48,true)
	c.combat(0.88,true)
	visit()
	check(c.page=="injured" and not f.extracted(),"wrong dodge rewarded")
	play("fight")
	c.combat(2.2,false)
	c.combat(0.5,false)
	c.combat(0.9,false)
	check(not c.act("fight") and c.act("hearing"),"endless retries or softlock")
	for side in [-1,1]:
		start("brief stall booth private barrier fight")
		f = c.fight
		f.side = side
		f.step(-side)
		c.combat(2.25,false)
		c.combat(0.50,false)
		c.combat(0.52,true)
		c.combat(0.08,false)
		c.combat(0.51,true)
		check(not f.extracted(),"split hold counted")
		c.combat(1.4,true)
		check(f.phase=="windup" and f.charge==0,"late charge")
		c.withdraw()
		check(c.page=="hearing" and not c.act("strike"),"escape granted evidence")
	start("brief stall booth private")
	c.tick(17)
	play("barrier fight")
	f = c.fight
	f.step(-f.side)
	c.combat(2.3,false)
	c.combat(0.5,false)
	c.combat(0.72,true)
	c.withdraw()
	check(f.extracted() and c.page=="fight","withdraw after taking")
	c.combat(2.0,false)
	visit()
	play("hearing strike")
	check("security_anomaly" in f.ledger.npc_state(f.TARGET).available_quests,"missing alarm")

func test_seizure():
	# Late clicks cannot move the scale after seizure or start the fight
	# uninvited. Retreat keeps only what was actually witnessed.
	for path in ["", "reverse","unload collar","reverse unload collar"]:
		start("brief stall booth private "+path)
		check(not c.tick(15.95),"premature seizure")
		check(c.tick(0.06),"missed deadline")
		check(not c.act("reverse") and not c.act("unload") and not c.act("collar"),"stale measurement")
		check(not c.act("fight"),"skip warning")
		play("barrier fight")
		c.withdraw()
		check(not c.choices.has("strike"),"no book")
		check(c.choices.has("hold")==path.contains("reverse"),"retreat lost earlier evidence")
	start("brief stall booth private unload collar unload reverse hearing")
	check(not c.choices.has("strike"),"unloaded collar counts as factory setting")
	start("brief stall booth private reverse unload collar collar hearing")
	check(c.choices.has("strike"),"refitting erased recorded proof")

func test_auction():
	for channel in ["clinic","rent"]:
		for decoy in ["train","orchard"]:
			for raid in ["clinic","rent"]:
				for outcome in ["publish","protect"]:
					start("balcony mirror kiss brief stall unpaid offer trace")
					c.leak = channel
					play(decoy+" notes bid")
					var expected: String = decoy if channel=="rent" else ("orchard" if decoy=="train" else "train")
					check(expected in c.lines,"wrong decoy copied")
					play(raid)
					if raid==channel: play(outcome)
					else: check(not c.act("publish") and c.investigation=="burned","wrong office still led to freeze")
					play("terms extract")
					check(ledger.npc_state(c.DAHL).dialogue_state=="cold_efficient","wrong state after sale")
					play("seal patron buy end")
					var state = ledger.npc_state(c.DAHL)
					check(state.dialogue_state=="restored_but_changed" and state.available_quests.is_empty(),"buy erased consequence")
					check(("Sundays saved" in c.section)==(raid==channel and outcome=="publish"),"unearned lease freeze")
					check(not ledger.extract(c.DAHL,c.TAG,"core").is_empty(),"second grief sale")
	start("balcony friends brief stall booth audit hearing summon hearing unpaid extension end")
	check(not c.named and "minute" in c.lines,"changed witness decision lost")
	start("balcony mirror stay brief stall booth audit hearing summon named strike offer terms extension end")
	check(c.named and "unopened" in c.lines,"summons ignored")
	start("brief stall unpaid offer terms")
	ledger.startup_error = "simulated refusal"
	play("extract")
	check(c.page=="error" and ledger.npc_state(c.DAHL).dialogue_state=="personal","failed transfer changed Dahl")

func run():
	ledger = root.get_node("LedgerService")
	if not ledger.is_demo() or not OS.get_cmdline_user_args().has("--ledger-test"):
		quit(2)
		return
	test_hands()
	test_scales()
	test_fight()
	test_seizure()
	test_auction()
	check(ledger.log_path.is_empty(),"touched a save")
	for i in mini(10,failures.size()): print("FAIL ",failures[i])
	print("After Hours: %d pages, %d scale sequences, %d failures" % [visited.size(),examinations.size(),failures.size()])
	quit(0 if failures.is_empty() else 1)
