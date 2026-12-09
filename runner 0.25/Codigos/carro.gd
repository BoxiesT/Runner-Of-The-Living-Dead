extends Area2D

@export var velocidade: float = 550.0 
@export var precisa_aviso: bool = true
@export var tempo_aviso: float = 1.0 
@export var offset_aviso: Vector2 = Vector2.ZERO
@export var cena_aviso:  PackedScene = preload("res://Cenas/Run/aviso.tscn") 

var pode_mover: bool = false
var instancia_aviso: Node2D = null 

func _ready() -> void:
	add_to_group("obstaculos")
	if precisa_aviso and cena_aviso != null:
		_iniciar_com_aviso()
	else:
		pode_mover = true
		

func _iniciar_com_aviso() -> void:
	if not is_inside_tree() or cena_aviso == null:
		return
		
	instancia_aviso = cena_aviso.instantiate()                     
	#o offset aviso tem sua posição declaada no inspetor do carro 
	#O aviso esta aparcendo no final da Run 
	instancia_aviso.global_position = global_position + offset_aviso
	get_parent().add_child(instancia_aviso)
	#print("aviso esta aparecendo fora da tela", instancia_aviso.global_position)
	
	await get_tree().create_timer(tempo_aviso).timeout
	
	_remover_aviso()
	
	if is_inside_tree():
		pode_mover = true

func _remover_aviso()-> void:
	if is_instance_valid(instancia_aviso):
		instancia_aviso.queue_free()
		instancia_aviso = null
		
		
func _process(delta: float) -> void:
	if pode_mover:
		position.x -= velocidade * delta 
	
func _exit_tree() -> void:
	#evita aviso preso na tela se o obtaculo for removido antes da hora 
	_remover_aviso()

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("tomar_dano"):
		body.tomar_dano()
		if position.x > -20:
			queue_free()
	
	
