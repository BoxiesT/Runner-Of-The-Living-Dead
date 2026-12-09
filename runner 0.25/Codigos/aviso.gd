extends Node2D

@export var velocidade_piscar: float = 8.0 
func _process(delta: float) -> void:
	#aviso pisca 
	var alpha = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * velocidade_piscar)
	modulate.a = alpha
