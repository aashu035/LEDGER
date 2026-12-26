extends RefCounted
## One self-contained night. This script owns the temporary wager and witness
## statements. Dahl's memory, speech and errand always come from the Ledger.
const Wager := preload("res://shift/wager.gd")
const Fight := preload("res://shift/ambush.gd")
const Inspection := preload("res://shift/inspection.gd")
const DAHL := "npc.dahl_merchant"
const TAG := "grief.wife_death"
var service
var rng := RandomNumberGenerator.new()
var page := "club"
# Decide the compromised channel before Imara writes either report. The
# player's choice assigns the bait, never the identity of the source.
var leak: String
var tips := {}
var investigation := ""
var report := ""
var deal: Wager
var chosen := -1
var bonus := 0
var relationship := "work"
var test: Inspection
var fight: Fight
var named := false
var ruling := "unpaid"
var error := ""
var picture: String
var section: String
var title: String
var lines: String
var choices: Dictionary

func _init(ledger_service):
	service = ledger_service
	leak = "rent" if rng.randi_range(0,1) == 0 else "clinic"
	render()

func card(scene, label, heading, words, actions):
	picture = scene
	section = label
	title = heading
	lines = words
	choices = actions

func render():
	match page:
		"club":
			card("night","The Velvet Bell    /    11.47 pm","After Hours",
				"“Last time you left my bed, Imara, you wrote me a note on the back of a tax summons.”\n\n“Did you pay it?”\n\nNessa smiles. “I framed it.”",
				{"wager":"“You said you had a tip.”","balcony":"“I missed you, Ness.”","brief":"Keep it business. Ask about Dahl."})
		"wager":
			card("night","Nessa    /    The house game","Last Touch",
				"“The inspector’s selling the same fine to every stall on the Row. Find his memory under my cups and I’ll show you his patrol route.”\n\n“Lose, and you tell me why you left.”",
				{"play":"Take the bet.","walk":"“I’ll tell you for free.”","brief":"Pass. Get the address."})
		"shuffle":
			card("bench","Last Touch    /    Watch","Follow the glass",
				"Keep your eye on the cup that covers the memory.\n\n" + ("Same hand. Half speed." if deal.replayed else "Five exchanges. One guess."),{})
		"guess":
			card("bench","Last Touch    /    Choose","Where is it?",
				"Lift a cup. Get it right and you’ll have twelve more seconds alone with the inspector’s scales.",
				{"left":"Left cup","middle":"Middle cup","right":"Right cup"})
			if not deal.replayed: choices["slow"] = "Watch that hand again, slowly."
		"reveal":
			card("bench","Last Touch    /    The house","Eyes up.","",{})
		"result":
			if bonus > 0:
				card("bench","Patrol route    /    +12 seconds","House loses",
					"Inside the glass, a watchman stops to light a cigarette under the east arch. You know when to slip past.\n\n“Care to lose something on purpose?”",
					{"balcony":"Follow Nessa onto the balcony.","brief":"“Another time. Dahl’s waiting.”"})
			else:
				card("bench","Last Touch    /    Settle up","House wins",
					"“You owe me an honest answer.”\n\nNessa puts the glass in her pocket. “I kept the note, you know.”",
					{"walk":"Tell her why you left.","decline":"“I can’t. I’m sorry.”"})
		"walk":
			card("night","Nessa    /    Last call","The note",
				"“I heard you call me your girlfriend. I liked it so much it scared the hell out of me.”\n\n“That’s a terrible reason.”\n\n“Best one I’ve got.”",
				{"balcony":"Take her hand.","brief":"Leave it there."})
		"decline":
			card("night","The Velvet Bell    /    Closing","A bad debt",
				"She crosses your name off the slate. “I’ve got enough people in my life who pay me in promises. Go see Dahl.”",
				{"brief":"Collect the tip."})
		"balcony":
			card("kiss","Balcony    /    12.16 am","Rain check",
				"Nessa takes your wrist. Her pulse is quicker than yours.\n\n“Imara. I’d very much like to kiss you. Do you want that too?”",
				{"mirror":"“Yes.” Kiss her.","friends":"“Hold me a minute instead.”","brief":"“Let’s get back to the case.”"})
		"mirror":
			card("mirror","The Velvet Bell    /    Upstairs","One more",
				"In the old mirror you catch a glimpse of the two of you. She laughs against your mouth.\n\n“Stay tonight? I want to be there when you wake up.”",
				{"stay":"“Yes. Wake me before six.”","kiss":"“Just the kiss tonight.”"})
		"stay":
			card("dawn","Nessa’s rooms    /    5.42 am","No note",
				"At dawn Nessa traces the dent your badge left in the pillow.\n\n“Did you bring that bloody thing to bed?”\n\n“You said you liked a woman in uniform.”\n\n“I like taking it off.”",
				{"brief":"Kiss her goodbye. Take the badge."})
		"kiss":
			card("kiss","Balcony    /    12.19 am","Just the kiss",
				"“Then that’s where we stop.” She tucks your collar in against the rain. “Breakfast on Friday? Somewhere that doesn’t take confessions.”",
				{"brief":"“I know a place.”"})
		"friends":
			card("night","The Velvet Bell    /    Closing","A minute",
				"She folds you into her coat and waits until you let go first.\n\n“I can do a minute.”",
				{"brief":"Ask what happened on the Row."})
		"brief":
			card("night","The tip    /    Ledger Row","Forty grams",
				"“Dahl sold six hundred grams of pears. The city says he’s forty short. That fine goes straight into the inspector’s pocket.”\n\n“I repair those scales. If I lose the city contract, I’m finished. Keep my name out of it.”",
				{"stall":"Go to Dahl’s stall."})
		"stall":
			card("dahl","Ledger Row    /    6.04 am","The seventh pear",
				"A girl counts eleven coins. Six pears cost twelve. Dahl slips a bruised seventh into her pocket for the walk home.\n\n“Go on. You can owe me one.”",
				{"booth":"Examine the inspector’s seal.","unpaid":"Leave the fine. Hear Dahl out."})
		"booth":
			card("dahl","Municipal weights    /    Seal intact","A short measure",
				"Both the bag and the standard are marked 600 g. A clerk can witness a swap, but he won’t let you take the balance apart.\n\nAlone, you have until the watch returns.",
				{"audit":"Call the clerk. No time limit.","private":"Slip behind the shutter.   %d sec" % (16+bonus),"unpaid":"Walk away from the scales."})
		"weigh": _instrument()
		"caught":
			card("hearing","Patrol    /    Evidence seized","Hands off",
				"Two hard knocks. The clerk bags the weights before you can sign for them.\n\n“Funny. All the thieves we catch lately seem to work here.”",
				{"barrier":"Go after the seized weights.","hearing":"Take your readings to the hearing."})
		"barrier":
			card("alley","Service passage    /    Vault guard","The bailiff",
				"Behind that chain is the book of illegal fines.\n\nStep away from the swinging side. When the chain jams, hold Space to pull its orders out of its chest.",
				{"fight":"Draw the sentry out.","hearing":"Slip behind the partition. Leave."})
		"fight":
			card("alley","Unmaking    /    Chain sweep","Watch the chain","",{})
		"injured":
			card("alley","Service passage    /    Wounded","Split lip",
				"Blood runs down your chin. The notice on the shutter reads, “Injured by municipal equipment? Apply in person on the other side.”",
				{"hearing":"Retreat with the readings."})
			if fight.wounds == 1: choices["fight"] = "Draw it out one last time."
		"book":
			card("alley","Security anomaly    /    Recorded","No orders",
				"The chain hits the stones. Behind the partition, the inspector’s book lists Dahl’s fine three days before he sold the pears.\n\nThe alarm has your badge number.",
				{"hearing":"Take the book. Leave the Vault shut."})
		"hearing": _hearing()
		"summon":
			card("hearing","Witness summons    /    Unsigned","On the record",
				"The clerk offers to cancel the fine for the name of the mechanic who broke ranks. The contract review starts tomorrow.\n\n“Do you want her on the record?”",
				{"hearing":"No. Put down the pen.","named":"Sign. Identify Nessa."})
		"named":
			card("hearing","Witness summons    /    Filed","In her own name",
				"The clerk scratches Nessa’s name onto the public sheet.\n\n“Now the man who signs my contract knows exactly who cost him his cut.”",
				{"strike":"Accept the deal. Void the fine."})
		"dahl":
			var ruling_text := {"strike":"You tore up the eight-coin fine.", "hold":"The fine is frozen until a retest.", "unpaid":"The city still wants eight coins."}
			card("dahl","Dahl    /    The other debt","Still owing",
				ruling_text[ruling]+" Dahl still owes thirty for the pitch.\n\n“My wife’s grey shawl is folded on the bed. I haven’t been back since the funeral. Would you fetch it?”",
				{"offer":"“What did the Exchange offer you?”","extension":"Fetch the shawl. Give him a week."})
		"offer":
			card("dahl","Dahl    /    A voluntary sale","Thirty-six",
				"“They’ll take the grief. I’ll still know her name, they say.”\n\nDahl hands you the offer. The return price is already filled in. Fifty-two Sundays. He hasn’t even sold it yet.",
				{"trace":"“Who set the return price?”","terms":"Read him the risk. Ask again.","extension":"Leave his grief. Fetch the shawl."})
		"trace":
			card("hearing","The advance    /    Private files","Two lies",
				"Only the rent office and the clinic see the files before auction. One is feeding a buyer.\n\nSend each a different invented last word. Both letters go out sealed.",
				{"train":"Rent gets “train”. Clinic gets “orchard”.","orchard":"Rent gets “orchard”. Clinic gets “train”.","terms":"Don’t risk it. Speak to Dahl."})
		"bid":
			card("bench","Private bid    /    Received","A buyer bites",
				"Unsigned order   /   “Dahl. Last word, "+tips[leak]+". Take grief at thirty-six. Resell for Sunday occupancy.”\n\nWhich office leaked your report?",
				{"rent":"Seize the rent office register.","clinic":"Seize the clinic register.","notes":"Check your copies.","terms":"Let the buyer walk."})
		"notes":
			card("bench","Carbon copies    /    Imara","The sealed tips",
				"Rent office     /     "+tips.rent+"\nClinic     /     "+tips.clinic+"\n\nNeither word is true. The auction house has received neither letter.",
				{"bid":"Go back to the order."})
		"raid":
			if investigation == "found":
				card("hearing","Twelve stalls    /    Sunday leases","The patron",
					"The register lists twelve widowers. All fined. All offered a buy-back. The inspector’s pension fund owns their Sunday pitches.\n\nDahl reads the last line. “My wife ran his stall.”",
					{"publish":"Print the names. Freeze the leases.","protect":"Seal the list. Protect the families."})
			else:
				card("alley","The wrong door    /    Ash","Too slow",
					"Your word is in the file. The buyer’s word isn’t. Across the lane smoke curls out of a chimney.\n\nThe other office has had ten minutes alone with a stove.",
					{"terms":"Tell Dahl the truth.","extension":"Leave the grief untouched."})
		"disclose":
			var result := "The leases freeze. By noon every name and memory on the list will be in print." if report == "publish" else "The families keep their secrets. The fund keeps collecting Sundays."
			card("dahl","Dahl    /    After the raid","He knew",
				result+"\n\n“My wife used to pick the stalls for them. Every seventh pear was her idea of an apology.”\n\nHe still wants to sleep.",
				{"terms":"Read him the risk. Ask again.","extension":"Fetch the shawl. Give him a week."})
		"terms":
			card("dahl","Consent    /    Core memory","His answer",
				"“You might lose the impulse to go back for her shawl. Buying the grief back later can’t give you that time.”\n\nHe holds your gaze. “I know. I want one good night’s sleep. Take it.”",
				{"extension":"Give him a week to reconsider.","extract":"Witness his mark. Take the grief."})
		"extract","deposit":
			card("bench","Memory Exchange    /    Core","The weight","",{})
		"held":
			card("bench","Dahl    /    Grief","In your hand",
				"In the glass, a woman is laughing.\n\nSomewhere behind you a man asks what the joke was.",
				{"seal":"Seal the memory for 36 coins."})
		"friday": _friday()
		"patron":
			if report == "publish":
				card("friday","Friday    /    Leases frozen","The injunction",
					"The fund must pay to restore what it bought. Dahl keeps his Sundays.\n\n“My name’s in every paper already. If I can’t have my privacy, I’d like my wife back.”",
					{"buy":"Witness his mark. Restore the grief.","end":"Leave the memory in the vault."})
				return
			card("friday","Friday    /    A buyer","A year of Sundays",
				"A patron will pay to return the grief if Dahl gives up his Sunday pitch for a year.\n\n“Fifty-two mornings,” Dahl says. “If you can get her back into my dreams, I’ll sign.”",
				{"buy":"Take his mark. Return the memory.","end":"Decline. Leave his Sundays free."})
		"restored":
			card("dahl","Dahl    /    "+("Injunction" if report == "publish" else "Fifty-two mornings"),"Weatherless",
				"“"+service.dialogue_lines(DAHL)[3]+"”\n\nThe girl has brought thirteen coins this time. She still won’t take a pear on credit.",
				{"end":"Close the ledger."})
		"error":
			card("bench","Ledger    /    Entry refused","No transfer",error,{"retry":"Return to the offer."})
		"end": _ending()

func _instrument():
	var words := test.reading()+"\n\n"
	if test.proved():
		words += "Removing the collar cancelled the bias. File your readings."
	elif test.loadout == Inspection.Load.EMPTY:
		words += "Check the mount on the right hanger." if test.private_visit else "The clerk stops you touching the mount."
	elif test.reversed_bias():
		words += "The right side still sinks. Try both pans empty."
	else:
		words += "Is the fault in the fruit, the weight or the balance?"
	var moves := {}
	if test.loadout == Inspection.Load.EMPTY:
		moves["unload"] = "Reload the two pans."
		if test.private_visit: moves["collar"] = "Remove the collar." if test.collar else "Refit the collar."
	else:
		moves["reverse"] = "Exchange the loads."
		moves["unload"] = "Empty both pans."
	if test.private_visit: moves["barrier"] = "Fight for the inspector’s book."
	moves["hearing"] = "File these readings."
	card("bench","Inspection    /    " + ("Private" if test.private_visit else "Witnessed"),"The balance",words,moves)

func _hearing():
	var warning: String = {"stay":"“I let you into my bed, Imara. Keep my name off that form.”","kiss":"“I want breakfast on Friday. Not a summons.”","friends":"“You got your minute. I need mine.”"}.get(relationship,"“My name stays out of this. You heard me.”")
	var moves := {}
	var summary := "One bad reading proves nothing."
	if fight and fight.extracted():
		summary = "The inspector signed the fine three days early."
		moves["strike"] = "Surrender the book. Void the fine."
	elif test.proved() and not test.caught:
		summary = "Your readings isolate a forty-gram collar."
		moves["strike"] = "Submit the proof. Void the fine."
	elif test.reversed_bias():
		summary = "The fault stayed on the right after a swap."
		moves["hold"] = "Freeze the fine. Order a retest."
	if not test.caught and not test.proved() and not moves.has("strike"): moves["summon"] = "Ask for a witness summons."
	moves["unpaid"] = "Let the fine stand."
	card("hearing","Weights office    /    Evidence","The witness",summary+"\n\nNessa watches the clerk uncap his pen. "+warning,moves)

func _friday():
	var state = service.npc_state(DAHL)
	if "grief_errand" in state.available_quests:
		card("dahl","Friday    /    Ledger Row","Two for one",
			"His wife’s shawl lies across his knees. The price is still twelve. Two kids split the seventh pear on the kerb.\n\n“Next week,” he tells the rent man again.",
			{"end":"Close the ledger."})
	else:
		card("friday","Friday    /    Ledger Row","Eleven coins",
			"“"+service.dialogue_lines(DAHL)[1]+"”\n\nThe girl can afford six now. Her brother waits for the seventh. Dahl wipes the counter where it used to sit.",
			{"patron":"Hear the patron’s offer.","end":"Let the sale stand."})

func _ending():
	var last := "Nessa sends a patrol map folded into a bird. Another stall is marked in red."
	if named:
		last = "The Bell sends your note back unopened. Under your name Nessa has written just one word. Witness."
	elif relationship == "stay":
		last = "Nessa knocks at your door. “You’re out of coffee, love. And this time the badge stays at work.”"
	elif relationship == "kiss":
		last = "At breakfast Nessa has ordered a pear and two spoons. She slides one across the table."
	elif relationship == "friends":
		last = "A note arrives from Nessa. “I have a minute, if you’ve got one.”"
	var verdict: String = {"strike":"Fine voided","hold":"Retest pending","unpaid":"Fine stands"}[ruling]
	var cost: String = {"personal":"A week on credit","cold_efficient":"Grief sold","restored_but_changed":"52 Sundays lost"}[service.npc_state(DAHL).dialogue_state]
	if report == "publish":
		cost = "Files public  /  "+("Sundays saved" if service.npc_state(DAHL).dialogue_state=="restored_but_changed" else cost)
	if fight and fight.extracted():
		last += "\n\nA second knock. Vault Security."
	elif fight and fight.wounds:
		last += "\n\nIt hurts to smile."
	card("imara",verdict+"    /    "+cost,"After Hours",last,{"again":"Play another night.","quit":"Leave the city."})

func act(action: String) -> bool:
	if not choices.has(action): return false
	match action:
		"train","orchard":
			tips = {"rent":action, "clinic":"orchard" if action=="train" else "train"}
			page = "bid"
		"rent","clinic":
			investigation = "found" if action == leak else "burned"
			page = "raid"
		"publish","protect":
			report = action
			page = "disclose"
		"play","slow":
			if action == "play": deal = Wager.new(rng)
			else: deal.replayed = true
			page = "shuffle"
		"left","middle","right":
			chosen = ["left","middle","right"].find(action)
			bonus = 12 if chosen == deal.answer() else 0
			page = "reveal"
		"stay","kiss","friends":
			relationship = action
			page = action
		"private","audit":
			test = Inspection.new(action == "private",bonus)
			page = "weigh"
		"reverse","unload","collar":
			test.move(action)
		"fight":
			if fight == null: fight = Fight.new(rng)
			else: fight._next()
			page = "fight"
		"named":
			named = true
			page = action
		"strike","hold","unpaid":
			ruling = action
			page = "dahl"
		"extension": page = "friday"
		"extract","buy":
			error = service.extract(DAHL,TAG,"core") if action == "extract" else service.buy_back(DAHL,TAG)
			page = ("extract" if action == "extract" else "restored") if error.is_empty() else "error"
		"retry": page = "terms" if service.npc_state(DAHL).dialogue_state == "personal" else "patron"
		"seal": page = "deposit"
		"again","quit": return false
		_: page = action
	render()
	return true

func complete():
	match page:
		"shuffle": page = "guess"
		"reveal": page = "result"
		"extract": page = "held"
		"deposit": page = "friday"
		_: return
	render()

func tick(delta: float) -> bool:
	if page != "weigh" or not test.tick(delta): return false
	page = "caught"
	render()
	return true

func combat(dt: float, pulling: bool) -> String:
	if page != "fight": return ""
	var cue := fight.tick(dt,pulling)
	match cue:
		"injured": page = "injured"
		"down": page = "book"
		"blocked": page = "hearing"
	if page != "fight": render()
	return cue

func withdraw():
	if page != "fight" or fight.extracted(): return
	page = "hearing"
	render()
