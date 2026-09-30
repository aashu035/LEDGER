extends StaticBody3D

@onready var interact_area = $InteractArea
var player_in_range = false
var hud_node: Control

const NPC_ID = "npc.dahl_merchant"
const MEMORY_TAG = "grief.wife_death"
const WEIGHT_TIER = "core"

func _ready():
	interact_area.body_entered.connect(_on_body_entered)
	interact_area.body_exited.connect(_on_body_exited)
	
	hud_node = get_tree().root.find_child("HUD", true, false)
	
	if LedgerService:
		LedgerService.npc_changed.connect(_on_npc_changed)

func _on_body_entered(body):
	if body.name == "Player":
		player_in_range = true
		_update_hud_prompt()
		if LedgerService and hud_node:
			var lines = LedgerService.dialogue_lines(NPC_ID)
			if lines.size() > 0:
				hud_node.show_dialogue(lines[0])

func _on_body_exited(body):
	if body.name == "Player":
		player_in_range = false
		if hud_node:
			hud_node.hide_prompt()
			hud_node.hide_dialogue()

func _update_hud_prompt():
	if not player_in_range or not hud_node or not LedgerService:
		return
		
	var state = LedgerService.npc_state(NPC_ID)
	if MEMORY_TAG in state.restored_tags:
		hud_node.hide_prompt()
	elif MEMORY_TAG in state.active_extracted_tags:
		hud_node.show_prompt("Press E to buy back")
	else:
		hud_node.show_prompt("Press E to extract")

func _on_npc_changed(id: String):
	if id == NPC_ID:
		_update_hud_prompt()
		if LedgerService and player_in_range:
			var lines = LedgerService.dialogue_lines(NPC_ID)
			if lines.size() > 0:
				print(NPC_ID, " says: ", lines[0])
				if hud_node:
					hud_node.show_dialogue(lines[0])

func _input(event):
	if player_in_range and event.is_action_pressed("interact"):
		if not LedgerService:
			print("LedgerService not found")
			return
			
		var state = LedgerService.npc_state(NPC_ID)
		if MEMORY_TAG in state.restored_tags:
			return
			
		var result = ""
		
		if MEMORY_TAG in state.active_extracted_tags:
			result = LedgerService.buy_back(NPC_ID, MEMORY_TAG)
		else:
			result = LedgerService.extract(NPC_ID, MEMORY_TAG, WEIGHT_TIER)
			
		if result != "":
			if hud_node:
				hud_node.show_prompt("Refused: " + result)
			print("Action refused: ", result)
