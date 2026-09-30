extends Control

@onready var interact_prompt = $InteractPrompt

func _ready():
	interact_prompt.visible = false

func show_prompt(text: String):
	interact_prompt.text = text
	interact_prompt.visible = true

func hide_prompt():
	interact_prompt.visible = false
