extends Area2D

enum Padrao { FIGURA_OITO, ZIGUE_ZAGUE }

@export var velocidade: float = 350.0
@export var valor_moedas: int = 1

@export_group("Voo - traçado rápido")
## Metade da largura do traçado, em pixels.
@export var amplitude_lateral: float = 22.0
## Metade da altura do traçado, em pixels.
@export var amplitude_flutuar: float = 20.0
## Duração de um traçado completo, em segundos.
@export var duracao_ciclo: float = 1.0
## Chance (0 a 1) de a mosca usar zigue-zague em vez de figura de 8.
@export_range(0.0, 1.0, 0.05) var chance_zigue_zague: float = 0.35
## Marque se a arte da mosca está virada para a esquerda.
@export var inverter_flip: bool = false

@export_group("Voo - percurso")
## Quanto ela vagueia para os lados, em pixels.
@export var amplitude_percurso_x: float = 45.0
## Quanto ela vagueia para cima e para baixo, em pixels.
@export var amplitude_percurso_y: float = 28.0
## Duração de um ciclo de vagueio, em segundos. Alto = percorre devagar.
@export var duracao_percurso: float = 3.5

@export_group("Zumbido")
@export_range(0.0, 6.0, 0.5) var amplitude_zumbido: float = 2.2

var _coletada: bool = false
var _offset_base: Vector2
var _y_base: float = 0.0
var _fase: float = 0.0
var _fase_zumbido: float = 0.0
var _fase_percurso: Vector2 = Vector2.ZERO
var _tempo: float = 0.0
var _tempo_zumbido: float = 0.0
var _agitacao: float = 1.0
var _modulacao: float = 1.0
var _x_anterior: float = 0.0
var _padrao: Padrao = Padrao.FIGURA_OITO

@onready var sprite: Sprite2D = $CollisionShape2D/Visual


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if sprite == null:
		push_warning("Sprite2D nao encontrado em %s" % name)
		return

	_offset_base = sprite.offset
	_y_base = position.y
	_fase = randf() * TAU
	_fase_zumbido = randf() * TAU
	_agitacao = randf_range(0.8, 1.5)
	_padrao = Padrao.ZIGUE_ZAGUE if randf() < chance_zigue_zague else Padrao.FIGURA_OITO

	# Cada mosca começa o percurso indo para um lado sorteado
	var lado := 1.0 if randf() < 0.5 else -1.0
	_fase_percurso = Vector2(0.0 if lado > 0.0 else PI, randf() * TAU)


func aplicar_lane_inicial(lane_idx: int, pos_global: Vector2) -> void:
	if lane_idx != -1:
		set_meta("lane", lane_idx)
	global_position = pos_global
	_y_base = position.y


func _triangular(fase: float) -> float:
	# Onda triangular de -1 a 1, com rampas retas e cantos vivos
	var u := fposmod(fase / TAU, 1.0)
	return 1.0 - 4.0 * absf(u - 0.5)


func _process(delta: float) -> void:
	# Move para esquerda junto com a pista
	position.x -= velocidade * delta

	_tempo += delta
	_tempo_zumbido += delta

	# Percurso lento: vagueia por uma área (fator 0.73 para X e Y dessincronizados)
	var omega_percurso := TAU / duracao_percurso
	var px := sin(_tempo * omega_percurso + _fase_percurso.x) * amplitude_percurso_x
	var py := sin(_tempo * omega_percurso * 0.73 + _fase_percurso.y) * amplitude_percurso_y

	# Traçado rápido por cima do percurso
	var omega := (TAU / duracao_ciclo) * _agitacao
	_fase += omega * delta
	_modulacao = 0.75 + 0.25 * sin(_tempo * 0.7 + _fase_zumbido)

	var x := 0.0
	var y := 0.0
	if _padrao == Padrao.FIGURA_OITO:
		x = sin(_fase)
		y = sin(_fase * 2.0) * 0.5
	else:
		x = _triangular(_fase)
		y = _triangular(_fase * 2.0) * 0.5

	var x_px := px + x * amplitude_lateral * _modulacao
	sprite.offset = _offset_base + Vector2(x_px, py + y * amplitude_flutuar * _modulacao)

	# Velocidade horizontal por diferença de frames
	var vx := (x_px - _x_anterior) / delta if delta > 0.0 else 0.0
	_x_anterior = x_px

	# Vira o sprite para o lado em que está indo
	if absf(vx) > 20.0:
		sprite.flip_h = (vx > 0.0) if inverter_flip else (vx < 0.0)

	# Inclina de acordo com a velocidade horizontal
	var inclinacao := clampf(vx / 900.0, -0.45, 0.45)
	sprite.rotation = lerpf(sprite.rotation, inclinacao, 12.0 * delta)

	# Zumbido: duas senoides de frequências incomensuráveis = tremida irregular
	position.y = _y_base + (
		sin(_tempo_zumbido * 41.0 * _agitacao + _fase_zumbido)
		+ sin(_tempo_zumbido * 67.0 * _agitacao + _fase_zumbido * 2.3) * 0.55
	) * amplitude_zumbido * _agitacao

	# Remove a mosca ao sair da tela do lado esquerdo
	if global_position.x < -150.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _coletada:
		return
	if body.name != "Player" and not body.is_in_group("player"):
		return

	_coletada = true
	set_deferred("monitoring", false)
	$CollisionShape2D.set_deferred("disabled", true)

	if body.has_method("coletar_moedas"):
		body.coletar_moedas(valor_moedas)

	var tween_coleta := create_tween()
	tween_coleta.set_parallel(true)
	tween_coleta.set_trans(Tween.TRANS_BACK)
	tween_coleta.set_ease(Tween.EASE_OUT)
	tween_coleta.tween_property(sprite, "scale", sprite.scale * 1.35, 0.12)
	tween_coleta.tween_property(sprite, "modulate:a", 0.0, 0.12)
	tween_coleta.chain().tween_callback(queue_free)
