extends Node2D

enum Padrao { LINHA, ARCO, ONDA }

@export var cena_moscas: PackedScene = preload("res://Cenas/Run/mosca_moeda.tscn")
@export var velocidade_moscas: float = 300.0
@export var espacamento_x: float = 55.0
@export var altura_arco: float = 70.0
@export var quantidade_moscas: int = 4
@export var spawn_x: float = 1250.0
# Alinhado com as lanes do Player (0 = superior 450.0, 1 = inferior 540.0)
@export var lanes_y: Array[float] = [450.0, 540.0]

# Opcional: arraste o nó Player no Inspetor para o gerenciador já saber a lane inicial
@export var player: Node2D

var _lane_player_atual: int = 1


func _ready() -> void:
	add_to_group("spawner")
	if player != null and "lane_atual" in player:
		_lane_player_atual = player.lane_atual


func spawner_padrao(pos_inicial: Vector2, padrao: Padrao, lane_idx: int = -1) -> void:
	if cena_moscas == null or quantidade_moscas <= 0:
		return

	var offsets := _gerar_offsets(padrao)
	var pai_destino: Node = get_parent()
	var deve_colidir: bool = (lane_idx == -1) or (lane_idx == _lane_player_atual)

	for i in range(offsets.size()):
		var mosca: Node = cena_moscas.instantiate()

		if "velocidade" in mosca:
			mosca.velocidade = velocidade_moscas

		if lane_idx != -1:
			mosca.set_meta("lane", lane_idx)
		mosca.add_to_group("moscas_moeda")

		pai_destino.add_child(mosca)
		if mosca.has_method("aplicar_lane_inicial"):
			mosca.aplicar_lane_inicial(lane_idx, pos_inicial + offsets[i])
		elif mosca is Node2D:
			(mosca as Node2D).global_position = pos_inicial + offsets[i]

		_set_colisao_ativa(mosca, deve_colidir)


func atualizar_colisao_obstaculos_por_lane(lane_player: int) -> void:
	_lane_player_atual = lane_player
	for mosca in get_tree().get_nodes_in_group("moscas_moeda"):
		if not is_instance_valid(mosca):
			continue
		var lane_mosca: int = mosca.get_meta("lane", -1)
		if lane_mosca == -1:
			continue
		_set_colisao_ativa(mosca, lane_mosca == _lane_player_atual)


func _set_colisao_ativa(mosca: Node, ativa: bool) -> void:
	if not is_instance_valid(mosca):
		return
	# Mantém desativada se a mosca já estiver rodando a animação de coleta
	if "_coletada" in mosca and mosca._coletada:
		return

	if mosca is Area2D:
		var area := mosca as Area2D
		area.set_deferred("monitoring", ativa)
		area.set_deferred("monitorable", ativa)

	for shape in mosca.find_children("*", "CollisionShape2D", true, false):
		(shape as CollisionShape2D).set_deferred("disabled", not ativa)


func _gerar_offsets(padrao: Padrao) -> Array[Vector2]:
	var lista: Array[Vector2] = []
	for i in range(quantidade_moscas):
		var x: float = i * espacamento_x
		var y: float = 0.0

		match padrao:
			Padrao.LINHA:
				y = 0.0
			Padrao.ARCO:
				var divisor: float = max(float(quantidade_moscas - 1), 1.0)
				var t: float = float(i) / divisor
				y = -sin(t * PI) * altura_arco
			Padrao.ONDA:
				y = -sin(i * 1.1) * (altura_arco * 0.6)
		lista.append(Vector2(x, y))

	return lista


func _spawn_sorteado() -> void:
	if lanes_y.is_empty():
		return
	var lane_idx: int = randi() % lanes_y.size()
	var y_escolhido: float = lanes_y[lane_idx]
	var pos_spawn := Vector2(spawn_x, y_escolhido)
	var padrao_escolhido: Padrao = Padrao.values().pick_random()
	spawner_padrao(pos_spawn, padrao_escolhido, lane_idx)


func _on_spawn_timer_timeout() -> void:
	_spawn_sorteado()


func _on_timer_timeout() -> void:
	_spawn_sorteado()
