extends "res://scripts/stages/cenario_aberto.gd"

## A CAPELA DOS OSSOS — por dentro (2026-12-07).
##
## A capela grande do fundo do cemitério. Modelo e cena de
## `tools/godot/capela/gerar_cena_capela.py` (luz, prop e navmesh mexidos no
## editor somem na próxima geração); este script é só comportamento:
##
##  - entra-se pela porta da fachada (`cemiterio.gd`, depois da Drizzi) e
##    sai-se pela mesma ("Sair da capela?"), de volta à escadaria lá fora;
##  - uns lekrosos pela nave e pelas capelas laterais (ids no save: morto
##    fica morto);
##  - no FUNDO, atrás do retábulo, a porta RED VALVE pro inferno 5. Ela só
##    existe pra quem está com o amuleto: se a Drizzi o derrubou e ele ainda
##    não foi buscar, a porta nem aparece (nem a luz, nem o zumbido);
##  - quem volta do inferno 5 sai cuspido por ela;
##  - o órgão gótico de fundo (a mesma faixa do inferno 5, mais baixa).

const LekrososPostos := preload("res://scripts/enemies/lekrosos/lekrosos_postos.gd")
const Municao := preload("res://scripts/stages/escola/municao_espalhada.gd")

const CENA_CEMITERIO := "res://scenes/stages/cemiterio/cemiterio.tscn"
## O ponto de chegada lá fora (o `cemiterio.gd` põe o jogador na escadaria).
const CHEGADA_NO_CEMITERIO := "porta_da_capela"
const MUSICA := "res://assets/sounds/musicas/orgao_gotico.ogg"
const VOLUME_MUSICA := -17.0
## Munição de cada arma (a que ele tem entra no rodízio dos itens).
const MUNICAO_DE_CADA_ARMA := [
	["pistol", "municao", 5], ["shotgun", "shotgun_municao", 2], ["mk3", "mk3_municao", 18],
]

var _na_porta := false
var _saindo := false
var _red_valve: Node3D


func _preparar() -> void:
	# o Maycow da cidade (no Capítulo 5 o amuleto quebrado o deixa parasita)
	GlobalEvents.is_maycow_normal = not Eventos.maycow_amaldicoado()
	_red_valve = get_node_or_null("red_valve") as Node3D
	_mostrar_red_valve(_esta_com_o_amuleto())
	_espalhar_lekrosos()
	_espalhar_itens()
	var porta := get_node_or_null("porta") as Area3D
	if porta:
		porta.body_entered.connect(_ao_entrar_na_porta)
		porta.body_exited.connect(_ao_sair_da_porta)
	GlobalUtils.tocar_musica(MUSICA, VOLUME_MUSICA, 3.0, self)
	var ponto := ViagemPortal.pegar_chegada(scene_file_path)
	if ponto != "":
		var no := get_node_or_null(ponto)
		var jogador := get_node_or_null("Player") as CharacterBody3D
		if no and no.has_method("chegar") and jogador:
			no.chegar(jogador)


## Com o amuleto: no inventário e NÃO caído no chão do cemitério.
func _esta_com_o_amuleto() -> bool:
	return SaveManager.tem_item("amuleto") and SaveManager.amuleto_no_chao.is_empty()


func _mostrar_red_valve(sim: bool) -> void:
	if _red_valve == null:
		return
	_red_valve.visible = sim
	_red_valve.set("bloqueada", not sim)
	var zumbido := _red_valve.get_node_or_null("zumbido") as AudioStreamPlayer3D
	if zumbido:
		if sim and not zumbido.playing:
			zumbido.play()
		elif not sim:
			zumbido.stop()


func _espalhar_lekrosos() -> void:
	var raiz := get_node_or_null("lekrosos")
	if raiz == null:
		return
	var lista: Array = []
	for m in raiz.get_children():
		if not (m is Marker3D):
			continue
		var ronda: Array = []
		for p in m.get_meta("ronda", []):
			ronda.append(p)
		lista.append([String(m.name), LekrososPostos.proximo(), (m as Marker3D).global_position, ronda])
	LekrososPostos.espalhar(self, lista)


func _espalhar_itens() -> void:
	var raiz := get_node_or_null("itens")
	if raiz == null:
		return
	var armas: Array = []
	for m in MUNICAO_DE_CADA_ARMA:
		if SaveManager.tem_item(String(m[0])):
			armas.append(m)
	if armas.is_empty():
		armas.append(MUNICAO_DE_CADA_ARMA[0])
	var itens: Array = []
	var k := 0
	for m in raiz.get_children():
		if not (m is Marker3D):
			continue
		var tipo := String(m.get_meta("tipo", "municao"))
		if tipo == "municao":
			var a: Array = armas[k % armas.size()]
			k += 1
			itens.append([String(m.name), (m as Marker3D).global_position, int(a[2]), String(a[1])])
		else:
			itens.append([String(m.name), (m as Marker3D).global_position, 1, tipo])
	Municao.espalhar(self, itens, false, true)


func _passo(_delta: float) -> void:
	if _na_porta and not _saindo and not GlobalEvents.in_cutscene and not get_tree().paused \
			and not GlobalUtils.troca_de_lugar_bloqueada() \
			and Input.is_action_just_pressed("ui_accept"):
		_sair()


func _ao_entrar_na_porta(corpo: Node3D) -> void:
	if not _eh_player(corpo) or _saindo:
		return
	_na_porta = true
	GlobalUtils.show_center_message("capela_porta", tr("PROMPT_SAIR_CAPELA"), 16)


func _ao_sair_da_porta(corpo: Node3D) -> void:
	if not _eh_player(corpo):
		return
	_na_porta = false
	GlobalUtils.hide_center_message("capela_porta")


func _sair() -> void:
	_saindo = true
	_na_porta = false
	GlobalUtils.hide_center_message("capela_porta")
	GlobalEvents.in_cutscene = true
	ViagemPortal.chegada = {"cena": CENA_CEMITERIO, "ponto": CHEGADA_NO_CEMITERIO}
	var fade := get_node_or_null("fade")
	if fade and fade.has_method("fade_out"):
		fade.fade_out()
	await get_tree().create_timer(2.0).timeout
	LoadingScreen.load_scene(CENA_CEMITERIO)


func _eh_player(corpo: Node3D) -> bool:
	return corpo.is_in_group("player") or corpo.name.to_lower() == "player"
