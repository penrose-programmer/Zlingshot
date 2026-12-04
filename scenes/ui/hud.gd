class_name HUD
extends Control

signal restart_pressed
signal pause_pressed

@export var restart_button: Button
@export var pause_button: Button

func _ready() -> void:
	restart_button.pressed.connect(on_restart_pressed)
	pause_button.pressed.connect(on_pause_pressed)

func on_restart_pressed() -> void:
	restart_pressed.emit()

func on_pause_pressed() -> void:
	pause_pressed.emit()
