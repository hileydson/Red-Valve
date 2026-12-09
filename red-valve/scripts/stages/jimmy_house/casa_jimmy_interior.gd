extends Node3D

## Interior da casa do Jimmy.
##
## Mesma lógica da the_house (casa do Maycow): cena fechada, atmosfera pesada,
## e uma porta que devolve o jogador ao mapa. A diferença é que aqui a volta
## precisa cair no ponto exato em frente à casa lá no stage_1 — quem cuida
## disso é GlobalEvents.voltando_da_casa_jimmy, lido pelo stage_1 no spawn.

const CENA_MAPA := "res://scenes/stages/stage_1/stage_1.tscn"
const DiarioJimmy := preload("res://scripts/stages/jimmy_house/diario_jimmy.gd")
const GavetaPistola := preload("res://scripts/stages/jimmy_house/gaveta_pistola.gd")
const Municao := preload("res://scripts/stages/escola/municao_espalhada.gd")
const Balcao := preload("res://scripts/stages/hospital/item_de_balcao.gd")

## Balas da pistola espalhadas pela casa, além da caixa da gaveta:
## [id do save, (x, altura do raio, z), balas]. O raio desce até o tampo.
## A cômoda do quarto 2 tem o tampo rebaixado (bandeja a 1,182 m dentro de uma
## borda de 1,355 m) e o raio parava na caixa de colisão, na altura da borda: a
## bala flutuava. Ela vai na altura exata da bandeja (y < 1,5 = sem raio).
const MUNICAO_CASA := [
	["casa_jimmy_municao_aparador", Vector3(8.0, 2.5, 1.2), 8],
	["casa_jimmy_municao_q2", Vector3(9.16, 1.182, 13.7), 6],
]

@onready var fade: ColorRect = $fade

var player_na_porta: bool = false
var _saindo: bool = false
## O prompt da porta está na tela agora (some enquanto um item ao lado está
## selecionado, e enquanto o Maycow não tem a pistola).
var _prompt_da_porta := false
## A sugestão de procurar uma arma está embaixo do objetivo.
var _sugerindo_arma := false

## Lâmpadas com metadata "piscar"; cada uma guarda a energia original para o
## piscar oscilar em torno dela em vez de um valor fixo.
var _lampadas_piscando: Array[Dictionary] = []


func _ready() -> void:
	GlobalEvents.in_cutscene = false
	GlobalEvents.is_maycow_normal = not Eventos.maycow_amaldicoado()  # Cap. 5: amuleto quebrado = parasita
	# A poeira fina do ar é a mesma da the_house: partículas do próprio player.
	GlobalEvents.set_minimum_nevoa()

	# save_game() já toma o caminho da cena atual como checkpoint.
	SaveManager.save_game()

	_preparar_lampadas()
	_preparar_diario()
	_preparar_gaveta()
	Municao.espalhar(self, MUNICAO_CASA)


## O diário do Jimmy na mesa de jantar: a pista do Capítulo 1 que manda o
## Maycow para a escola. Some depois de lido (ver `diario_jimmy.gd`).
func _preparar_diario() -> void:
	if Eventos.capitulo_atual() != Eventos.CAPITULO_1 or Eventos.feito(Eventos.CAP1_DIARIO_JIMMY):
		return
	var mesa := get_node_or_null("mobilia/mesa_jantar") as Node3D
	if mesa == null:
		return
	var diario = DiarioJimmy.new()
	diario.name = "diario_jimmy"
	add_child(diario)
	diario.pousar_em(mesa)
	GlobalUtils.mostrar_objetivo(tr("OBJ_CAP1_PROCURAR_PISTA"), 30.0)


## A pistola do Jimmy, na gaveta do criado-mudo do quarto dele (q3).
func _preparar_gaveta() -> void:
	var movel := get_node_or_null("mobilia/criado_mudo_q3") as Node3D
	if movel == null:
		return
	var gaveta = GavetaPistola.new()
	gaveta.name = "gaveta_pistola"
	add_child(gaveta)
	gaveta.instalar(movel)


func _preparar_lampadas() -> void:
	for luz in $luzes.get_children():
		if not (luz is Light3D):
			continue
		if not luz.has_meta("piscar"):
			continue
		_lampadas_piscando.append({
			"luz": luz,
			"tipo": String(luz.get_meta("piscar")),
			"base": (luz as Light3D).light_energy,
			"proximo": 0.0,
		})


func _process(delta: float) -> void:
	_atualizar_lampadas(delta)
	_sugerir_arma()

	if _saindo or GlobalEvents.in_cutscene or GlobalUtils.in_cinematic_cutscene:
		return

	# (2026-12-08) a bala do aparador fica do lado da porta: com os dois
	# prompts, o aperto é do item; a porta só responde quando nada está
	# selecionado. E sem a pistola a porta não abre (nem mostra o prompt).
	var porta_livre := player_na_porta and _pode_sair() and not Balcao.aperto_do_item() \
		and not GlobalUtils.troca_de_lugar_bloqueada()
	_mostrar_prompt_da_porta(porta_livre)
	if porta_livre and Input.is_action_just_pressed("ui_accept"):
		_sair_da_casa()


func _exit_tree() -> void:
	if _sugerindo_arma:
		GlobalUtils.esconder_orientacao_local()


## Só se sai da casa com a pistola do Jimmy (a gaveta do quarto dele): lá fora
## é o Capítulo 1, cheio de lekroso.
func _pode_sair() -> bool:
	return SaveManager.tem_item("pistol")


## Lida a pista (o diário) e ainda sem a pistola: embaixo do objetivo, a
## sugestão de procurar com o que se defender. Some quando ele acha a arma.
func _sugerir_arma() -> void:
	var sugerir := not _pode_sair() and (Eventos.feito(Eventos.CAP1_DIARIO_JIMMY) \
		or Eventos.capitulo_atual() != Eventos.CAPITULO_1)
	if sugerir == _sugerindo_arma:
		return
	_sugerindo_arma = sugerir
	if sugerir:
		GlobalUtils.mostrar_orientacao_local(tr("ORI_JIMMY_PROCURAR_ARMA"))
	else:
		GlobalUtils.esconder_orientacao_local()


func _mostrar_prompt_da_porta(ligado: bool) -> void:
	if ligado == _prompt_da_porta:
		return
	_prompt_da_porta = ligado
	if ligado:
		GlobalUtils.show_center_message("interacao_casa_jimmy", tr("PROMPT_LEAVE_HOUSE"), 16)
	else:
		GlobalUtils.hide_center_message("interacao_casa_jimmy")


## Duas falhas diferentes: a "nervosa" é uma lâmpada velha que treme; a
## "quebrada" fica apagada e só dá estouros curtos de vez em quando.
func _atualizar_lampadas(delta: float) -> void:
	for lamp in _lampadas_piscando:
		var luz: Light3D = lamp["luz"]
		if not is_instance_valid(luz):
			continue
		lamp["proximo"] -= delta
		if lamp["proximo"] > 0.0:
			continue
		if lamp["tipo"] == "nervoso":
			luz.light_energy = lamp["base"] * randf_range(0.55, 1.15)
			lamp["proximo"] = randf_range(0.04, 0.18)
		else:
			var acesa := randf() < 0.12
			luz.light_energy = lamp["base"] * (randf_range(0.9, 1.6) if acesa else 0.0)
			lamp["proximo"] = randf_range(0.05, 0.35) if acesa else randf_range(0.6, 3.2)


func _sair_da_casa() -> void:
	_saindo = true
	player_na_porta = false
	_mostrar_prompt_da_porta(false)
	GlobalEvents.in_cutscene = true

	# Marca a volta antes de trocar de cena: o stage_1 usa isto para pôr o
	# jogador de volta na porta, e não no spawn padrão do mapa.
	GlobalEvents.voltando_da_casa_jimmy = true

	fade.fade_out()
	await get_tree().create_timer(2.0).timeout
	LoadingScreen.load_scene(CENA_MAPA)


func _ao_entrar_na_porta(body: Node3D) -> void:
	if not _eh_player(body):
		return
	player_na_porta = true


func _ao_sair_da_porta(body: Node3D) -> void:
	if not _eh_player(body):
		return
	player_na_porta = false
	_mostrar_prompt_da_porta(false)


func _eh_player(body: Node3D) -> bool:
	return body.is_in_group("player") or body.name.to_lower() == "player"
