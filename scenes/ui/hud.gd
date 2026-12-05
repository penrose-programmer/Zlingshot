class_name HUD
extends Control

signal restart_pressed
signal home_pressed

@export var restart_button: Button
@export var home_button: Button

func _ready() -> void:
	restart_button.pressed.connect(on_restart_pressed)
	home_button.pressed.connect(on_home_pressed)

func on_restart_pressed() -> void:
	restart_pressed.emit()

func on_home_pressed() -> void:
	home_pressed.emit()
