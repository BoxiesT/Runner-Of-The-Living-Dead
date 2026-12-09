extends Node2D

@export var lista_obstaculos: Array[PackedScene] = []
# Índice 0 = lane superior (450.0), índice 1 = lane inferior (540.0) — igual ao Player
@export var lanes_y: Array[float] = [450.0, 540.0]

@export var tempo_minimo: float = 2.0
@export var tempo_maximo: float = 5.0

# Opcional: arraste o nó Player no Inspetor para o spawner já saber a lane inicial dele
@export var player: Node2D

@onready var timer: Timer = $Timer

var _lane_player_atual: int = 1


func _ready() -> void:
	add_to_group("spawner")
	if player != null and "lane_atual" in player:
		_lane_player_atual = player.lane_atual
	definir_proximo_tempo()


func _on_timer_timeout() -> void:
	if lista_obstaculos.size() > 0 and not lanes_y.is_empty():
		var cena_sorteada: PackedScene = lista_obstaculos.pick_random()

		if cena_sorteada != null:
			var novo_obstaculo: Node = cena_sorteada.instantiate()
			var lane_idx: int = _sortear_lane_idx()
			var y_escolhido: float = _obter_y_da_lane(lane_idx)

			novo_obstaculo.set_meta("lane", lane_idx)
			novo_obstaculo.add_to_group("obstaculos")

			# Define a posição antes de adicionar à árvore para o _ready() já ler a posição certa
			if novo_obstaculo is Node2D:
				(novo_obstaculo as Node2D).global_position = Vector2(global_position.x, y_escolhido)

			_set_colisao_ativa(novo_obstaculo, lane_idx == _lane_player_atual)
			get_parent().add_child(novo_obstaculo)

	definir_proximo_tempo()


func atualizar_colisao_obstaculos_por_lane(lane_player: int) -> void:
	_lane_player_atual = lane_player
	for obs in get_tree().get_nodes_in_group("obstaculos"):
		if not is_instance_valid(obs):
			continue
		var lane_obs: int = obs.get_meta("lane", -1)
		_set_colisao_ativa(obs, lane_obs == _lane_player_atual)


func _set_colisao_ativa(obs: Node, ativa: bool) -> void:
	if obs is Area2D:
		(obs as Area2D).set_deferred("monitoring", ativa)

	if obs is CollisionObject2D:
		for shape in (obs as CollisionObject2D).find_children("*", "CollisionShape2D", true, false):
			(shape as CollisionShape2D).set_deferred("disabled", not ativa)
	else:
		for area in obs.find_children("*", "Area2D", true, false):
			(area as Area2D).set_deferred("monitoring", ativa)
		for shape in obs.find_children("*", "CollisionShape2D", true, false):
			(shape as CollisionShape2D).set_deferred("disabled", not ativa)


func _sortear_lane_idx() -> int:
	if lanes_y.is_empty():
		return -1
	return randi() % lanes_y.size()


func _obter_y_da_lane(lane_idx: int) -> float:
	if lane_idx < 0 or lane_idx >= lanes_y.size():
		return global_position.y
	return lanes_y[lane_idx]


func definir_proximo_tempo() -> void:
	var tempo_sorteado: float = randf_range(tempo_minimo, tempo_maximo)
	timer.wait_time = tempo_sorteado
	timer.start()
