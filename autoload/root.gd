extends Node2D

@export var world: Node2D
@export var menu: CanvasLayer
@export var hud: CanvasLayer
@export var transition: ColorRect

func _ready():
	SceneManager.register(world, menu, hud, transition)
	GameManager.start()
