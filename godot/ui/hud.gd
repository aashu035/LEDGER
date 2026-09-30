extends Control

@onready var interact_prompt = $InteractPrompt

func _ready():
	interact_prompt.visible = false

func show_prompt(text: String):
	interact_prompt.text = text
	interact_prompt.visible = true

func hide_prompt():
	interact_prompt.visible = false

func show_dialogue(text: String):
	if has_node("DialogueLabel"):
		$DialogueLabel.text = text
		$DialogueLabel.visible = true

func hide_dialogue():
	if has_node("DialogueLabel"):
		$DialogueLabel.visible = false
