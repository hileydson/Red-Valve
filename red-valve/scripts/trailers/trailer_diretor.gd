extends Node

## DIRETOR DOS TRAILERS (menu principal > Trailers).
##
## Os trailers rodam em tempo real, com os cenários, inimigos e efeitos do
## próprio jogo, mas SEGREGADOS do jogo: nada que acontece durante um trailer
## pode sobrar depois dele. Por isso o diretor:
##
##  - fotografa as variáveis dos autoloads (SaveManager, GlobalEvents, Eventos,
##    GlobalUtils) antes de começar e devolve tudo no fim — inventário, eventos
##    da história, flags do Maycow, slot, magia...;
##  - liga `SaveManager.sem_slot_escolhido` e aponta o slot para um número que
##    não existe (SLOT_DESCARTAVEL): nenhum save, histórico ou config é gravado;
##  - devolve time_scale, pausa, velocidade do áudio, volumes dos barramentos,
##    mouse e as ações que ele mesmo segurou;
##  - libera qualquer nó que tenha aparecido pendurado na root durante o trailer;
##  - nunca mexe em recurso compartilhado (stream/material): tudo que ele muda
##    é cópia.
##
## Ele vive na root (sobrevive às trocas de cena) e é quem desenha por cima de
## tudo: tarjas, cartelas de texto, clarões, cartela final com "Coming soon on
## Steam" e a dica de pular. O acabamento de imagem (grade, grão, halação,
## tremor, relâmpago) é o FiltroCinema das cutscenes do jogo.
##
## O roteiro de cada trailer é um script à parte (trailer_cinematico.gd,
## trailer_gameplay.gd) com `func rodar(d) -> void` que usa os helpers daqui.
## O tempo do roteiro é o relógio de parede desde o começo da trilha
## (`ate(segundos)`), então engasgo de carregamento não tira a edição do ritmo
## da música.

const FiltroCinema := preload("res://scripts/cutscenes/filtro_cinema.gd")
const LogoSteam := preload("res://scripts/trailers/logo_steam.gd")

const CENA_MENU := "res://scenes/configs/main_menu_v2.tscn"
## Ordem importa na volta: o GlobalEvents primeiro, porque propriedades do
## SaveManager são calculadas a partir dele (`inventory` lê/grava a lista do
## Maycow normal OU do parasita conforme `is_maycow_normal`).
const AUTOLOADS: Array[String] = ["GlobalEvents", "Eventos", "GlobalUtils", "SaveManager"]
## Propriedades derivadas (getter/setter sobre outras): não se fotografam.
const DERIVADAS: Array[String] = ["inventory"]
## Slot que não existe: se alguma gravação escapar do `sem_slot_escolhido`,
## ela cai num arquivo que o diretor apaga no fim (e nunca no save do jogador).
const SLOT_DESCARTAVEL := 77

const FONTE_TITULO := "res://assets/fonts/Oswald.ttf"
const FONTE_MAQUINA := "res://assets/fonts/SpecialElite-Regular.ttf"
const FONTE_FORTE := "res://assets/fonts/Montserrat-ExtraBold.ttf"
const LOGO_JOGO := "res://assets/images/menu/red_valve.png"
const SOM_DIGITAR := "res://assets/sounds/episodios/prologo/typing.mp3"

signal acabou

## Quando o roteiro termina (ou o jogador pula), o menu de trailers reabre.
var reabrir_menu_de_trailers: bool = true

## Gravação pelo Movie Maker (ferramenta de produção, tools/trailers): relógio
## de quadros, sai do jogo no fim e esconde TODA interface do jogo, inclusive
## nos trechos de gameplay.
var gravando: bool = false
var fps_gravacao: float = 30.0
var _f0: int = 0
var esconder_tudo_no_jogo: bool = false

var pulando: bool = false
var _terminando: bool = false
var _abrindo: bool = false
var _t0_us: int = 0
var _rodando: bool = false
# Fotos de conferência (só pelo terminal: env TRAILER_FOTOS=<pasta>).
var _fotos_pasta: String = ""
var _fotos_prox: float = 0.0
var _fotos_n: int = 0
var _capas: Array = []
var _sem_texto: bool = false
var _varredura: float = 0.0
var _camadas_do_jogo: Array = []
var _jogador_escondido: bool = false

# --- estado fotografado ---
var _foto: Dictionary = {}
var _foto_motor: Dictionary = {}
var _filhos_da_root: Array = []
var _acoes_seguradas: Dictionary = {}
var _save_descartavel_existia: bool = false

# --- imagem ---
var filtro = null
var cam: Camera3D = null
var modo_jogo: bool = false   # true: a câmera é a do jogador (gameplay)
var _jogador: Node3D = null
var _plano: Dictionary = {}
var _plano_t0_us: int = 0
var esconder_interface_do_jogo: bool = true

# --- camada de cima ---
var _camada: CanvasLayer
var _preto: ColorRect
var _branco: ColorRect
var _textos: Control
var _final: Control
var _dica_pular: Label
var _dica_t: float = 0.0
var _segurando_pular: float = 0.0
var _fonte_titulo: FontVariation
var _fonte_maquina: Font
var _fonte_forte: Font

# --- som ---
var musica: AudioStreamPlayer = null
var _ambientes: Dictionary = {}
var _sons: Array = []


# =============================================================================
# CICLO
# =============================================================================

func _ready() -> void:
	name = "TrailerDiretor"
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 4096
	get_tree().node_added.connect(_nasceu_no)
	gravando = OS.get_cmdline_args().has("--write-movie") or OS.get_environment("TRAILER_GRAVAR") != ""
	if gravando:
		fps_gravacao = float(OS.get_environment("TRAILER_FPS")) if OS.get_environment("TRAILER_FPS") != "" else 30.0
		esconder_tudo_no_jogo = true
		reabrir_menu_de_trailers = false
	_fotos_pasta = OS.get_environment("TRAILER_FOTOS")
	if OS.get_environment("TRAILER_SEM_TEXTO") != "":
		_sem_texto = true
	for t in OS.get_environment("TRAILER_CAPAS").split(",", false):
		_capas.append(float(t))
	_montar_camada()


## Começa o trailer: fotografa o jogo, isola e roda o roteiro até o fim.
func comecar(script_roteiro: Script) -> void:
	_fotografar()
	_isolar()
	if script_roteiro == null or not script_roteiro.can_instantiate():
		push_error("Trailer: roteiro não carregou")
		await terminar()
		return
	var roteiro: Node = script_roteiro.new()
	roteiro.name = "Roteiro"
	add_child(roteiro)
	_t0_us = Time.get_ticks_usec()
	_rodando = true
	await roteiro.call("rodar", self)
	await terminar()


func _process(delta: float) -> void:
	if not _rodando:
		return
	_isolar_por_quadro()
	_atualizar_camera()
	_vigiar_pular(delta)
	if _fotos_pasta != "" and not _capas.is_empty() and agora() >= float(_capas[0]):
		var t_capa: float = _capas.pop_front()
		get_viewport().get_texture().get_image().save_png("%s/capa_%05.1f.png" % [_fotos_pasta, t_capa])
	if _fotos_pasta != "" and agora() >= _fotos_prox:
		_fotos_prox = agora() + 0.5
		_fotos_n += 1
		var img := get_viewport().get_texture().get_image()
		img.resize(480, 270, Image.INTERPOLATE_BILINEAR)
		img.save_jpg("%s/q_%04d_%05.1f.jpg" % [_fotos_pasta, _fotos_n, agora()], 0.8)


## Fim normal ou pulado: apaga tudo, devolve o estado do jogo e volta pro menu.
func terminar() -> void:
	if _terminando:
		return
	_terminando = true
	pulando = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_preto, "modulate:a", 1.0, 0.6)
	for p in _todos_os_players_de_som():
		tw.tween_property(p, "volume_db", -60.0, 0.8)
	await get_tree().create_timer(0.85, true, false, true).timeout
	# uma troca de cena do roteiro ainda em curso termina antes da nossa
	while _abrindo:
		await get_tree().process_frame
	_rodando = false
	_soltar_todas_as_acoes()
	for p in _todos_os_players_de_som():
		p.stop()
	if filtro and is_instance_valid(filtro):
		filtro.desligar()
	if _filme_camada and is_instance_valid(_filme_camada):
		_filme_camada.visible = false
	# primeiro sai do cenário (os _exit_tree dele ainda mexem nos autoloads),
	# depois devolve a foto, e só então abre o menu
	var vazio := Node.new()
	vazio.name = "TrailerVazio"
	get_tree().change_scene_to_node(vazio)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	_devolver()
	_liberar_sobras_da_root()
	if _fotos_pasta != "" or gravando:
		get_tree().quit()
		return
	get_tree().change_scene_to_file(CENA_MENU)
	acabou.emit()
	if reabrir_menu_de_trailers:
		await _reabrir_menu()
	queue_free()


func _reabrir_menu() -> void:
	# o menu trava a entrada por 2 s no _ready; o menu de trailers abre depois
	var limite := Time.get_ticks_msec() + 6000
	while Time.get_ticks_msec() < limite:
		await get_tree().process_frame
		var menu := get_tree().current_scene
		if menu and menu.scene_file_path == CENA_MENU and menu.get("input_locked") == false:
			var botao := menu.get_node_or_null("UI/Control/VBoxContainer/trailers")
			if botao and botao.has_method("abrir_menu"):
				botao.call("abrir_menu")
			return


# =============================================================================
# ISOLAMENTO DO JOGO
# =============================================================================

func _fotografar() -> void:
	_foto.clear()
	for nome in AUTOLOADS:
		var n := get_tree().root.get_node_or_null(nome)
		if n == null:
			continue
		var d: Dictionary = {}
		for p in n.get_property_list():
			if not (int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
				continue
			var nome_p: String = p["name"]
			if DERIVADAS.has(nome_p):
				continue
			var v: Variant = n.get(nome_p)
			match typeof(v):
				TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
					continue
				TYPE_ARRAY, TYPE_DICTIONARY:
					d[nome_p] = v.duplicate(true)
				_:
					d[nome_p] = v
		_foto[nome] = d
	_foto_motor = {
		"time_scale": Engine.time_scale,
		"pausado": get_tree().paused,
		"audio_velocidade": AudioServer.playback_speed_scale,
		"mouse": Input.get_mouse_mode(),
	}
	var barramentos: Array = []
	for i in AudioServer.bus_count:
		var efeitos: Array = []
		for e in AudioServer.get_bus_effect_count(i):
			efeitos.append(AudioServer.is_bus_effect_enabled(i, e))
		barramentos.append({"db": AudioServer.get_bus_volume_db(i), "mudo": AudioServer.is_bus_mute(i), "efeitos": efeitos})
	_foto_motor["barramentos"] = barramentos
	_filhos_da_root = get_tree().root.get_children()
	var arquivo := "user://save_game_%d.json" % SLOT_DESCARTAVEL
	_save_descartavel_existia = FileAccess.file_exists(arquivo)


func _isolar() -> void:
	SaveManager.sem_slot_escolhido = true
	SaveManager.current_slot = SLOT_DESCARTAVEL
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)


func _isolar_por_quadro() -> void:
	# garante a cada quadro: alguma cena pode ter religado
	SaveManager.sem_slot_escolhido = true
	if SaveManager.current_slot != SLOT_DESCARTAVEL:
		SaveManager.current_slot = SLOT_DESCARTAVEL
	if get_tree().paused:
		# tutoriais e avisos pausam o jogo; no trailer ninguém pausa
		get_tree().paused = false
	# a trilha é a do trailer: a música que o jogo puxa (chefe, capítulo) sai
	if String(GlobalUtils.get("musica_atual")) != "":
		GlobalUtils.parar_musica(0.0)
	# a HUD do jogador e os avisos voltam sozinhos: varre de novo de tempos em tempos
	# na cartela final nada do jogo aparece; no gameplay, só os tutoriais somem
	var so_tutoriais := modo_jogo and not _final.visible and not esconder_tudo_no_jogo
	if esconder_interface_do_jogo:
		# a HUD do jogador é religada por ele mesmo a cada quadro: as camadas
		# achadas são apagadas TODO quadro, e a árvore é varrida de novo a cada
		# meio segundo (a varredura inteira é cara na cidade)
		_varredura -= get_process_delta_time()
		if _varredura <= 0.0:
			_varredura = 0.5
			_varrer_interface(so_tutoriais)
			if _jogador_escondido:
				esconder_jogador()
		for c in _camadas_do_jogo:
			if is_instance_valid(c):
				(c as CanvasLayer).visible = false


func _devolver() -> void:
	for nome in AUTOLOADS:
		if not _foto.has(nome):
			continue
		var n := get_tree().root.get_node_or_null(nome)
		if n == null:
			continue
		var d: Dictionary = _foto[nome]
		for nome_p in d.keys():
			var v: Variant = d[nome_p]
			if typeof(v) == TYPE_ARRAY or typeof(v) == TYPE_DICTIONARY:
				v = v.duplicate(true)
			n.set(nome_p, v)
	Engine.time_scale = float(_foto_motor.get("time_scale", 1.0))
	get_tree().paused = bool(_foto_motor.get("pausado", false))
	AudioServer.playback_speed_scale = float(_foto_motor.get("audio_velocidade", 1.0))
	Input.set_mouse_mode(int(_foto_motor.get("mouse", Input.MOUSE_MODE_VISIBLE)) as Input.MouseMode)
	var barramentos: Array = _foto_motor.get("barramentos", [])
	for i in mini(barramentos.size(), AudioServer.bus_count):
		var b: Dictionary = barramentos[i]
		AudioServer.set_bus_volume_db(i, float(b["db"]))
		AudioServer.set_bus_mute(i, bool(b["mudo"]))
		var efeitos: Array = b["efeitos"]
		for e in mini(efeitos.size(), AudioServer.get_bus_effect_count(i)):
			AudioServer.set_bus_effect_enabled(i, e, bool(efeitos[e]))
	RenderingServer.set_default_clear_color(Color.BLACK)
	var arquivo := "user://save_game_%d.json" % SLOT_DESCARTAVEL
	if not _save_descartavel_existia:
		for extra in [arquivo, "user://save_game_%d_historico.json" % SLOT_DESCARTAVEL]:
			if FileAccess.file_exists(extra):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(extra))


func _liberar_sobras_da_root() -> void:
	for filho in get_tree().root.get_children():
		if filho == self or filho == get_tree().current_scene:
			continue
		if not _filhos_da_root.has(filho):
			filho.queue_free()


# =============================================================================
# TEMPO
# =============================================================================

## Segundos desde o começo do trailer (relógio de parede, igual à trilha). Na
## gravação (Movie Maker, `--write-movie`) o jogo não roda em tempo real: aí o
## relógio é o de QUADROS, senão a edição sairia da cadência do vídeo.
func agora() -> float:
	if gravando:
		return float(Engine.get_process_frames() - _f0) / fps_gravacao
	return float(Time.get_ticks_usec() - _t0_us) / 1000000.0


## Zera o relógio do trailer (o roteiro chama quando a trilha começa).
func marcar(desde: float = 0.0) -> void:
	_t0_us = Time.get_ticks_usec() - int(desde * 1000000.0)
	_f0 = Engine.get_process_frames() - int(desde * fps_gravacao)
	_fotos_prox = 0.0


## Espera até o segundo `t` do trailer.
func ate(t: float) -> void:
	while not pulando and agora() < t:
		await get_tree().process_frame


## Espera `s` segundos de relógio de parede.
func esperar(s: float) -> void:
	var fim := agora() + s
	while not pulando and agora() < fim:
		await get_tree().process_frame


func quadro() -> void:
	await get_tree().process_frame


# =============================================================================
# CENÁRIOS
# =============================================================================

## Pede o carregamento em segundo plano (chamar bem antes do `abrir`).
func pre_carregar(caminho: String) -> void:
	if ResourceLoader.load_threaded_get_status(caminho) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		# sem sub-threads: com elas o jogo travava/caía ao FECHAR depois de um
		# trailer (tarefas do WorkerThreadPool sobrando na saída)
		ResourceLoader.load_threaded_request(caminho, "PackedScene", false)


## Espera o preto cobrir a tela de verdade (o fade terminar e dois quadros
## pretos irem pra tela). Abrir um cenário trava o quadro: a trava tem de cair
## no preto, não congelar o último quadro do plano anterior.
func esperar_preto() -> void:
	var limite := agora() + 0.6
	while not pulando and _preto.modulate.a < 0.99 and agora() < limite:
		await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame


## Troca para o cenário (por baixo do preto). Devolve a cena nova já pronta.
## `jogo` = true mantém o jogador e a câmera dele (trechos de gameplay).
## `antes(cena)` mexe na cópia instanciada ANTES dela entrar na árvore (metas,
## nós que não devem rodar) — só nesta cópia, o arquivo do cenário não muda.
func abrir(caminho: String, jogo: bool = false, limpar: bool = true, antes: Callable = Callable()) -> Node:
	if pulando:
		return null
	pre_carregar(caminho)
	var ps: PackedScene = ResourceLoader.load_threaded_get(caminho) as PackedScene
	if ps == null:
		push_warning("Trailer: cenário não abriu: " + caminho)
		return null
	cam = null
	_jogador = null
	_jogador_escondido = false
	_camadas_do_jogo.clear()
	_plano = {}
	modo_jogo = jogo
	if limpar:
		limpar_textos()
	_abrindo = true
	if antes.is_valid():
		var inst := ps.instantiate()
		antes.call(inst)
		get_tree().change_scene_to_node(inst)
	else:
		get_tree().change_scene_to_packed(ps)
	await get_tree().scene_changed
	await get_tree().process_frame
	_abrindo = false
	if pulando:
		return null
	var cena := get_tree().current_scene
	_preparar_cena(cena)
	return cena


## Troca para uma cena montada pelo roteiro (estúdio de monstros etc.).
func abrir_no(cena: Node, jogo: bool = false) -> Node:
	if pulando:
		cena.free()
		return null
	cam = null
	_jogador = null
	_jogador_escondido = false
	_camadas_do_jogo.clear()
	_plano = {}
	modo_jogo = jogo
	limpar_textos()
	_abrindo = true
	get_tree().change_scene_to_node(cena)
	await get_tree().scene_changed
	await get_tree().process_frame
	_abrindo = false
	if pulando:
		return null
	_preparar_cena(cena)
	return cena


func _preparar_cena(cena: Node) -> void:
	if cena == null:
		return
	_jogador = cena.find_child("Player", true, false) as Node3D
	if not modo_jogo:
		GlobalEvents.in_cutscene = true
		cam = Camera3D.new()
		cam.name = "CameraDoTrailer"
		cam.near = 0.05
		cam.far = 4000.0
		cam.fov = 50.0
		cena.add_child(cam)
		cam.make_current()
		if is_instance_valid(_jogador):
			_jogador.set("_cutscene_camera_disabled", true)
		esconder_interface()
	else:
		GlobalEvents.in_cutscene = false


## Jogador da cena atual (o Player do jogo), se houver.
func jogador() -> Node3D:
	if not is_instance_valid(_jogador):
		var cena := get_tree().current_scene
		if cena:
			_jogador = cena.find_child("Player", true, false) as Node3D
	return _jogador


## Some com o jogador (planos de cenário vazio).
func esconder_jogador() -> void:
	_jogador_escondido = true
	var p := jogador()
	if p:
		p.visible = false
		p.process_mode = Node.PROCESS_MODE_DISABLED


## Esconde HUD, prompts e tutoriais do jogo (todas as CanvasLayer que não são
## do trailer).
func esconder_interface() -> void:
	esconder_interface_do_jogo = true
	_varrer_interface()


## Camada de HUD/aviso criada no meio de um plano: some na hora em que nasce
## (a varredura de meio em meio segundo deixava ela aparecer por um instante).
func _nasceu_no(no: Node) -> void:
	if not _rodando or not esconder_interface_do_jogo or not (no is CanvasLayer):
		return
	if no == _camada or is_ancestor_of(no) or no == filtro or no.is_in_group("filtro_cinema"):
		return
	if modo_jogo and not _final.visible and not esconder_tudo_no_jogo:
		var scr: Script = no.get_script()
		if scr == null or not scr.resource_path.contains("tutorial"):
			return
	(no as CanvasLayer).visible = false
	_camadas_do_jogo.append(no)


func _varrer_interface(so_tutoriais: bool = false) -> void:
	_camadas_do_jogo.clear()
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if c == _camada or is_ancestor_of(c) or c == filtro:
			continue
		if c.is_in_group("filtro_cinema"):
			continue
		if so_tutoriais:
			var scr: Script = c.get_script()
			if scr == null or not scr.resource_path.contains("tutorial"):
				continue
		(c as CanvasLayer).visible = false
		_camadas_do_jogo.append(c)
	# mira e avisos que o jogo desenha direto no canvas da tela (sem camada)
	if esconder_tudo_no_jogo and get_tree().current_scene:
		for ctl in get_tree().current_scene.find_children("*", "Control", true, false):
			var c2 := ctl as Control
			if c2.get_canvas_layer_node() == null and c2.visible:
				c2.visible = false


# =============================================================================
# CÂMERA
# =============================================================================

## Em trecho de gameplay: liga/desliga uma câmera do trailer por cima da do
## jogador (o jogo continua rodando e respondendo às entradas). Tiro sai do
## centro da câmera atual — com ela ligada, ninguém atira mirando.
func camera_externa(sim: bool) -> void:
	var p := jogador()
	if sim:
		if cam == null or not is_instance_valid(cam):
			cam = Camera3D.new()
			cam.name = "CameraDoTrailer"
			cam.near = 0.05
			cam.far = 4000.0
			cam.fov = 50.0
			get_tree().current_scene.add_child(cam)
			var atual := get_viewport().get_camera_3d()
			if atual:
				cam.global_transform = atual.global_transform
		cam.make_current()
	else:
		if cam and is_instance_valid(cam):
			cam.queue_free()
		cam = null
		_plano = {}
		if p:
			p.set("_cutscene_camera_disabled", false)


## Transform olhando de `pos` para `alvo`, com rolagem (graus).
static func olhando(pos: Vector3, alvo: Vector3, rolagem: float = 0.0) -> Transform3D:
	var t := Transform3D(Basis(), pos)
	var cima := Vector3.UP
	if absf((alvo - pos).normalized().dot(Vector3.UP)) > 0.98:
		cima = Vector3.FORWARD
	t = t.looking_at(alvo, cima)
	if rolagem != 0.0:
		t.basis = t.basis * Basis(Vector3(0, 0, 1), deg_to_rad(rolagem))
	return t


## Plano em linha: da posição/alvo A para a posição/alvo B em `dur` segundos.
func plano(pos_a: Vector3, alvo_a: Vector3, pos_b: Vector3, alvo_b: Vector3, dur: float,
		fov_a: float = 50.0, fov_b: float = -1.0, rol_a: float = 0.0, rol_b: float = 0.0,
		curva: String = "suave") -> void:
	_plano = {"tipo": "linha", "pa": pos_a, "aa": alvo_a, "pb": pos_b, "ab": alvo_b, "dur": maxf(dur, 0.01),
		"fa": fov_a, "fb": fov_a if fov_b < 0.0 else fov_b, "ra": rol_a, "rb": rol_b, "curva": curva}
	_plano_t0_us = Time.get_ticks_usec()
	_atualizar_camera()


## Plano parado.
func fixo(pos: Vector3, alvo: Vector3, fov: float = 50.0, rolagem: float = 0.0) -> void:
	plano(pos, alvo, pos, alvo, 1.0, fov, fov, rolagem, rolagem)


## Órbita em volta de `centro`: ângulos em graus, altura relativa ao centro.
func orbita(centro: Vector3, raio_a: float, raio_b: float, alt_a: float, alt_b: float,
		ang_a: float, ang_b: float, dur: float, alvo_alt: float = 0.0, fov: float = 50.0,
		fov_b: float = -1.0) -> void:
	_plano = {"tipo": "orbita", "c": centro, "ra": raio_a, "rb": raio_b, "ha": alt_a, "hb": alt_b,
		"aa": ang_a, "ab": ang_b, "dur": maxf(dur, 0.01), "alvo_alt": alvo_alt, "fa": fov,
		"fb": fov if fov_b < 0.0 else fov_b, "curva": "suave"}
	_plano_t0_us = Time.get_ticks_usec()
	_atualizar_camera()


## Câmera que acompanha um nó: posição = nó + `offset` (no espaço do MUNDO ou
## do nó), olhando para o nó + `alvo_offset`, com atraso suave.
func seguir(no: Node3D, offset: Vector3, alvo_offset: Vector3 = Vector3(0, 1.4, 0),
		local: bool = true, fov: float = 50.0, suavidade: float = 5.0) -> void:
	_plano = {"tipo": "seguir", "no": no, "off": offset, "alvo": alvo_offset, "local": local,
		"fa": fov, "suav": suavidade, "dur": 1.0}
	_plano_t0_us = Time.get_ticks_usec()
	if cam and is_instance_valid(no):
		cam.global_transform = _transform_seguir(1.0)


func _progresso() -> float:
	var dur: float = _plano.get("dur", 1.0)
	return clampf(float(Time.get_ticks_usec() - _plano_t0_us) / 1000000.0 / dur, 0.0, 1.0)


func _curva(t: float, curva: String) -> float:
	match curva:
		"linear": return t
		"entra": return t * t
		"sai": return 1.0 - (1.0 - t) * (1.0 - t)
		_: return t * t * (3.0 - 2.0 * t)


func _atualizar_camera() -> void:
	if cam == null or not is_instance_valid(cam):
		return
	if not cam.current:
		cam.make_current()
	if is_instance_valid(_jogador):
		_jogador.set("_cutscene_camera_disabled", true)
	if _plano.is_empty():
		return
	var tipo: String = _plano["tipo"]
	if tipo == "linha":
		var k := _curva(_progresso(), String(_plano["curva"]))
		var pa: Vector3 = _plano["pa"]
		var pb: Vector3 = _plano["pb"]
		var aa: Vector3 = _plano["aa"]
		var ab: Vector3 = _plano["ab"]
		var ra: float = _plano["ra"]
		var rb: float = _plano["rb"]
		cam.global_transform = olhando(pa.lerp(pb, k), aa.lerp(ab, k), lerpf(ra, rb, k))
		cam.fov = lerpf(float(_plano["fa"]), float(_plano["fb"]), k)
	elif tipo == "orbita":
		var k := _curva(_progresso(), "suave")
		var c: Vector3 = _plano["c"]
		var ang := deg_to_rad(lerpf(float(_plano["aa"]), float(_plano["ab"]), k))
		var r := lerpf(float(_plano["ra"]), float(_plano["rb"]), k)
		var h := lerpf(float(_plano["ha"]), float(_plano["hb"]), k)
		var pos := c + Vector3(sin(ang) * r, h, cos(ang) * r)
		cam.global_transform = olhando(pos, c + Vector3(0, float(_plano["alvo_alt"]), 0))
		cam.fov = lerpf(float(_plano["fa"]), float(_plano["fb"]), k)
	elif tipo == "seguir":
		var no: Node3D = _plano["no"] as Node3D
		if not is_instance_valid(no):
			return
		var suav: float = _plano["suav"]
		var alvo := _transform_seguir(1.0)
		var peso := clampf(get_process_delta_time() * suav, 0.0, 1.0)
		cam.global_position = cam.global_position.lerp(alvo.origin, peso)
		var olha: Vector3 = no.global_position + (_plano["alvo"] as Vector3)
		if cam.global_position.distance_to(olha) > 0.05:
			cam.global_transform = olhando(cam.global_position, olha)
		cam.fov = float(_plano["fa"])


func _transform_seguir(_k: float) -> Transform3D:
	var no: Node3D = _plano["no"] as Node3D
	var off: Vector3 = _plano["off"]
	var pos: Vector3
	if bool(_plano["local"]):
		pos = no.global_transform * off
	else:
		pos = no.global_position + off
	return olhando(pos, no.global_position + (_plano["alvo"] as Vector3))


# =============================================================================
# FILTRO DE CINEMA
# =============================================================================

const SHADER_FILME := "res://shaders/cutscenes/trailer_filme.gdshader"

var _filme_camada: CanvasLayer = null
var _filme_mat: ShaderMaterial = null
var _filme_tweens: Dictionary = {}


## Liga o acabamento de cinema (presets do FiltroCinema: tempestade, chuva_noite,
## interior, inferno, cemiterio, escola_escura, arena...) e, por cima dele, a
## película/VHS do trailer (`trailer_filme.gdshader`).
func cinema(preset: String, tarja: float = 0.12) -> void:
	_montar_filme()
	if filtro == null or not is_instance_valid(filtro):
		filtro = FiltroCinema.criar(self, preset)
		await get_tree().process_frame
		filtro.entrar(0.01, tarja)
	else:
		filtro.aplicar_preset(preset, 0.0)
		filtro.set_letterbox(tarja, 0.01)
	_suavizar_filtro(preset)


func _montar_filme() -> void:
	if _filme_camada != null:
		return
	_filme_camada = CanvasLayer.new()
	_filme_camada.name = "FilmeDoTrailer"
	_filme_camada.layer = 0
	add_child(_filme_camada)
	var copia := BackBufferCopy.new()
	copia.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_filme_camada.add_child(copia)
	var r := ColorRect.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_filme_mat = ShaderMaterial.new()
	_filme_mat.shader = load(SHADER_FILME)
	r.material = _filme_mat
	_filme_camada.add_child(r)


## Um parâmetro da película (grain, scratch, flicker, vignette, sepia,
## aberration, smear, mal_contato, borrao), na hora ou em `dur` segundos.
func filme(nome: String, valor: float, dur: float = 0.0) -> void:
	if _filme_mat == null:
		return
	if _filme_tweens.has(nome):
		var velho: Tween = _filme_tweens[nome]
		if velho and velho.is_valid():
			velho.kill()
	if dur <= 0.0:
		_filme_mat.set_shader_parameter(nome, valor)
		return
	var atual: float = float(_filme_mat.get_shader_parameter(nome))
	var tw := create_tween()
	tw.tween_method(func(v: float): _filme_mat.set_shader_parameter(nome, v), atual, valor, dur)
	_filme_tweens[nome] = tw


## O sinal falhando ("mal contato"): 0 = limpo, 1 = quase caindo.
func mal_contato(valor: float, dur: float = 0.0) -> void:
	filme("mal_contato", valor, dur)


## Corte com borrão de movimento: o quadro novo entra arrastado e assenta.
## `dir` (0,0) = zoom radial; senão, a direção do arrasto na tela.
func corte_borrado(forca: float = 0.8, dur: float = 0.2, dir: Vector2 = Vector2.ZERO) -> void:
	if _filme_mat == null:
		return
	_filme_mat.set_shader_parameter("borrao_dir", dir)
	_filme_mat.set_shader_parameter("borrao", forca)
	filme("borrao", 0.0, dur)
	if filtro and is_instance_valid(filtro):
		filtro.pulso("borrao_radial", forca * 0.6, dur)


## Motion blur só numa região da tela (centro e raio em UV, `vetor` = o
## arrasto em UV). `forca` 0 desliga.
func borrao_no_ponto(forca: float, centro: Vector2 = Vector2(0.5, 0.5), raio: float = 0.2,
		vetor: Vector2 = Vector2.ZERO) -> void:
	if _filme_mat == null:
		return
	_filme_mat.set_shader_parameter("borrao_local", forca)
	_filme_mat.set_shader_parameter("borrao_centro", centro)
	_filme_mat.set_shader_parameter("borrao_raio", raio)
	_filme_mat.set_shader_parameter("borrao_vetor", vetor)


func clima(preset: String, dur: float = 0.0) -> void:
	if filtro and is_instance_valid(filtro):
		filtro.aplicar_preset(preset, dur)
		_suavizar_filtro(preset)


## O trailer usa o clima do FiltroCinema com menos halo, aberração e grão
## que as cutscenes (a película do trailer já vem por cima): imagem mais nítida.
func _suavizar_filtro(preset: String) -> void:
	if filtro == null or not is_instance_valid(filtro):
		return
	var tabela: Dictionary = FiltroCinema.PRESETS.get(preset, FiltroCinema.PRESETS["padrao"])
	for par in [["halation", 0.55], ["aberration", 0.4], ["grain_amount", 0.5], ["haze", 0.6]]:
		var nome: String = par[0]
		if tabela.has(nome):
			filtro.ajustar(nome, float(tabela[nome]) * float(par[1]), 0.0)


## Mexe num parâmetro do clima por cima do preset (vale até o próximo `clima`).
func ajustar_filtro(nome: String, valor: float, dur: float = 0.0) -> void:
	if filtro and is_instance_valid(filtro):
		filtro.ajustar(nome, valor, dur)


func tremer(forca: float) -> void:
	if filtro and is_instance_valid(filtro):
		filtro.tremer(forca)


func impacto(forca: float = 1.0, cor: Color = Color(1.0, 0.94, 0.86)) -> void:
	if filtro and is_instance_valid(filtro):
		filtro.impacto(forca, cor, false)


func relampago(forca: float = 1.0) -> void:
	if filtro and is_instance_valid(filtro):
		filtro.relampago(forca)


func atmosfera(tipo: String = "poeira", quantidade: int = -1) -> void:
	if filtro and is_instance_valid(filtro) and cam:
		filtro.atmosfera(cam, tipo, quantidade)


func foco(distancia: float, quanto: float = 0.06) -> void:
	if filtro and is_instance_valid(filtro) and cam:
		filtro.foco(cam, distancia, 12.0, quanto)


# =============================================================================
# CAMADA DE CIMA (preto, clarão, textos, cartela final)
# =============================================================================

func _montar_camada() -> void:
	_camada = CanvasLayer.new()
	_camada.layer = 128
	_camada.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_camada)

	_fonte_titulo = FontVariation.new()
	_fonte_titulo.base_font = load(FONTE_TITULO)
	_fonte_titulo.spacing_glyph = 10
	_fonte_maquina = load(FONTE_MAQUINA)
	_fonte_forte = load(FONTE_FORTE)

	_textos = Control.new()
	_textos.set_anchors_preset(Control.PRESET_FULL_RECT)
	_textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camada.add_child(_textos)

	_final = Control.new()
	_final.set_anchors_preset(Control.PRESET_FULL_RECT)
	_final.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_final.visible = false
	_camada.add_child(_final)

	_branco = _retangulo(Color(1, 1, 1))
	_branco.modulate.a = 0.0
	_camada.add_child(_branco)

	_preto = _retangulo(Color(0, 0, 0))
	_preto.modulate.a = 1.0
	_camada.add_child(_preto)
	# os textos ficam por cima do preto (cartelas em fundo preto)
	_camada.move_child(_textos, -1)
	_camada.move_child(_final, -1)

	_dica_pular = Label.new()
	_dica_pular.text = "HOLD  B / ESC  TO SKIP"
	_dica_pular.add_theme_font_override("font", _fonte_titulo)
	_dica_pular.add_theme_font_size_override("font_size", 18)
	_dica_pular.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	_dica_pular.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_dica_pular.offset_left = -360
	_dica_pular.offset_top = -56
	_dica_pular.offset_right = -36
	_dica_pular.offset_bottom = -24
	_dica_pular.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dica_pular.modulate.a = 0.0
	_camada.add_child(_dica_pular)


func _retangulo(cor: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = cor
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Tela preta: 1 = preto total.
func preto(alvo: float, dur: float = 0.0) -> void:
	if dur <= 0.0:
		_preto.modulate.a = alvo
		return
	var tw := create_tween()
	tw.tween_property(_preto, "modulate:a", alvo, dur)


## Clarão de tela inteira por cima da imagem.
func clarao(cor: Color = Color(1, 1, 1), forca: float = 1.0, dur: float = 0.35) -> void:
	_branco.color = cor
	_branco.modulate.a = forca
	var tw := create_tween()
	tw.tween_property(_branco, "modulate:a", 0.0, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


## Cartela de título no centro (letras espaçadas, sobe de leve e some).
## `tamanho` em px; `cor` do texto.
func titulo(texto: String, dur: float = 3.0, tamanho: int = 58, cor: Color = Color(0.92, 0.92, 0.92),
		y: float = 0.5, espacamento: int = 12) -> Label:
	var fonte := FontVariation.new()
	fonte.base_font = _fonte_titulo.base_font
	fonte.spacing_glyph = espacamento
	var l := _label(texto, fonte, tamanho, cor)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 0)
	l.add_theme_constant_override("shadow_outline_size", 18)
	_posicionar(l, y)
	_animar_texto(l, dur, 1.0, 1.045)
	return l


## Cartela que tem de sumir até o segundo `fim` do trailer (as que entram logo
## depois de carregar um cenário: a carga come um pedaço variável do tempo).
func titulo_ate(texto: String, fim: float, tamanho: int = 58, cor: Color = Color(0.92, 0.92, 0.92),
		y: float = 0.5, espacamento: int = 12) -> Label:
	return titulo(texto, maxf(fim - agora(), 0.9), tamanho, cor, y, espacamento)


## Legenda de fala (máquina de escrever, embaixo), com som de tecla.
func legenda(texto: String, dur: float = 3.5, quem: String = "", y: float = 0.80, tamanho: int = 34,
		com_som: bool = true) -> Label:
	var completo := texto if quem == "" else quem + ":  " + texto
	var l := _label(completo, _fonte_maquina, tamanho, Color(0.88, 0.86, 0.82))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("shadow_outline_size", 14)
	_posicionar(l, y)
	l.visible_ratio = 0.0
	l.modulate.a = 1.0
	var tempo_digitar := minf(completo.length() * 0.035, dur * 0.5)
	var tw := create_tween()
	tw.tween_property(l, "visible_ratio", 1.0, tempo_digitar)
	tw.tween_interval(maxf(dur - tempo_digitar - 0.5, 0.1))
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)
	if com_som:
		var p := som(SOM_DIGITAR, -14.0)
		if p:
			var tw2 := create_tween()
			tw2.tween_interval(tempo_digitar)
			tw2.tween_callback(func(): if is_instance_valid(p): p.stop())
	return l


## Carimbo de lugar/hora (pequeno, canto de baixo à esquerda).
func carimbo(texto: String, dur: float = 3.0) -> Label:
	var l := _label(texto, _fonte_maquina, 24, Color(0.85, 0.82, 0.78, 0.9))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	l.offset_left = 90
	l.offset_top = -210
	l.offset_right = 1400
	l.offset_bottom = -170
	l.visible_ratio = 0.0
	var tw := create_tween()
	tw.tween_property(l, "visible_ratio", 1.0, minf(texto.length() * 0.04, 1.2))
	tw.tween_interval(maxf(dur - 1.8, 0.2))
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)
	return l


func _label(texto: String, fonte: Font, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	if _sem_texto:
		l.visible = false
	l.text = texto
	l.add_theme_font_override("font", fonte)
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_textos.add_child(l)
	return l


func _posicionar(l: Label, y: float) -> void:
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = y
	l.anchor_bottom = y
	l.offset_left = 0
	l.offset_right = 0
	l.offset_top = -80
	l.offset_bottom = 80


func _animar_texto(l: Control, dur: float, escala_a: float, escala_b: float) -> void:
	l.modulate.a = 0.0
	l.pivot_offset = Vector2(960, 80)
	l.scale = Vector2.ONE * escala_a
	var entra := minf(0.6, dur * 0.3)
	var sai := minf(0.7, dur * 0.3)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE * escala_b, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 1.0, entra).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_interval(maxf(dur - entra - sai, 0.05))
	tw.chain().tween_property(l, "modulate:a", 0.0, sai).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_callback(l.queue_free)


## Apaga os textos que ainda estão na tela.
func limpar_textos() -> void:
	for c in _textos.get_children():
		c.queue_free()


## Cartela final: logo do jogo, COMING SOON e o selo da Steam.
func cartela_final(dur_logo: float = 4.0, frase: String = "") -> void:
	if pulando:
		return
	_final.visible = true
	_varredura = 0.0
	for c in _final.get_children():
		c.queue_free()
	var fundo := _retangulo(Color(0, 0, 0))
	_final.add_child(fundo)

	var brasas := CPUParticles2D.new()
	brasas.position = Vector2(960, 1120)
	brasas.amount = 70
	brasas.lifetime = 6.0
	brasas.preprocess = 4.0
	brasas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	brasas.emission_rect_extents = Vector2(1100, 10)
	brasas.direction = Vector2(0, -1)
	brasas.spread = 18.0
	brasas.gravity = Vector2(0, -10)
	brasas.initial_velocity_min = 60.0
	brasas.initial_velocity_max = 170.0
	brasas.scale_amount_min = 1.5
	brasas.scale_amount_max = 4.0
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.45, 0.15, 0.0))
	g.add_point(0.15, Color(1.0, 0.35, 0.1, 0.9))
	g.set_color(1, Color(0.6, 0.05, 0.0, 0.0))
	brasas.color_ramp = g
	_final.add_child(brasas)

	var logo := TextureRect.new()
	logo.texture = load(LOGO_JOGO)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.size = Vector2(1150, 464)
	logo.position = Vector2(960 - 575, 150)
	logo.pivot_offset = logo.size * 0.5
	logo.modulate = Color(1, 1, 1, 0)
	logo.scale = Vector2.ONE * 1.12
	_final.add_child(logo)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(logo, "modulate:a", 1.0, 0.25)
	tw.tween_property(logo, "scale", Vector2.ONE * 0.98, dur_logo + 6.0).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)

	if frase != "":
		var f := FontVariation.new()
		f.base_font = _fonte_titulo.base_font
		f.spacing_glyph = 8
		var lf := Label.new()
		lf.text = frase
		lf.add_theme_font_override("font", f)
		lf.add_theme_font_size_override("font_size", 30)
		lf.add_theme_color_override("font_color", Color(0.75, 0.72, 0.70))
		lf.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lf.position = Vector2(0, 600)
		lf.size = Vector2(1920, 50)
		lf.modulate.a = 0.0
		_final.add_child(lf)
		var twf := create_tween()
		twf.tween_interval(1.0)
		twf.tween_property(lf, "modulate:a", 1.0, 1.2)

	await esperar(dur_logo)
	if pulando:
		return

	var fs := FontVariation.new()
	fs.base_font = _fonte_titulo.base_font
	fs.spacing_glyph = 22
	var breve := Label.new()
	breve.text = "COMING SOON"
	breve.add_theme_font_override("font", fs)
	breve.add_theme_font_size_override("font_size", 50)
	breve.add_theme_color_override("font_color", Color(0.95, 0.93, 0.9))
	breve.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	breve.position = Vector2(0, 690)
	breve.size = Vector2(1920, 70)
	breve.modulate.a = 0.0
	_final.add_child(breve)

	var selo: Control = LogoSteam.new()
	selo.position = Vector2(960 - 250, 785)
	selo.size = Vector2(500, 120)
	selo.modulate.a = 0.0
	_final.add_child(selo)

	var fw := FontVariation.new()
	fw.base_font = _fonte_titulo.base_font
	fw.spacing_glyph = 10
	var lista := Label.new()
	lista.text = "WISHLIST NOW"
	lista.add_theme_font_override("font", fw)
	lista.add_theme_font_size_override("font_size", 28)
	lista.add_theme_color_override("font_color", Color(0.72, 0.70, 0.68))
	lista.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lista.position = Vector2(0, 925)
	lista.size = Vector2(1920, 40)
	lista.modulate.a = 0.0
	_final.add_child(lista)

	var tw2 := create_tween()
	tw2.tween_property(breve, "modulate:a", 1.0, 0.9)
	tw2.tween_property(selo, "modulate:a", 1.0, 0.8)
	tw2.tween_property(lista, "modulate:a", 1.0, 0.8)


# =============================================================================
# SOM
# =============================================================================

## Trilha principal (uma por trailer). Começa no segundo `de` da faixa.
func tocar_musica(caminho: String, db: float = 0.0, de: float = 0.0) -> void:
	if musica == null:
		musica = AudioStreamPlayer.new()
		musica.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(musica)
	var s: AudioStream = load(caminho)
	if s == null:
		return
	musica.stream = s
	musica.volume_db = db
	musica.play(de)


## Som de uma vez. Devolve o player (já tocando).
func som(caminho: String, db: float = 0.0, tom: float = 1.0, de: float = 0.0) -> AudioStreamPlayer:
	if pulando or not ResourceLoader.exists(caminho):
		return null
	var p := AudioStreamPlayer.new()
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.stream = load(caminho)
	p.volume_db = db
	p.pitch_scale = tom
	add_child(p)
	p.play(de)
	p.finished.connect(p.queue_free)
	_sons.append(p)
	return p


## Camada contínua (chuva, vento). A stream é COPIADA antes de ligar o laço:
## o recurso do jogo não pode sair do trailer em laço.
func ambiente(nome: String, caminho: String, db: float = 0.0, entrada: float = 1.0) -> void:
	if pulando or not ResourceLoader.exists(caminho):
		return
	var original: AudioStream = load(caminho)
	var s: AudioStream = original.duplicate()
	if "loop" in s:
		s.set("loop", true)
	var p := AudioStreamPlayer.new()
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.stream = s
	p.volume_db = -60.0
	add_child(p)
	p.play()
	var tw := create_tween()
	tw.tween_property(p, "volume_db", db, maxf(entrada, 0.01))
	if _ambientes.has(nome) and is_instance_valid(_ambientes[nome]):
		parar_ambiente(nome, entrada)
	_ambientes[nome] = p


func parar_ambiente(nome: String, saida: float = 1.0) -> void:
	if not _ambientes.has(nome):
		return
	var p: AudioStreamPlayer = _ambientes[nome]
	_ambientes.erase(nome)
	if not is_instance_valid(p):
		return
	var tw := create_tween()
	tw.tween_property(p, "volume_db", -60.0, maxf(saida, 0.01))
	tw.tween_callback(p.queue_free)


func volume_ambiente(nome: String, db: float, dur: float = 1.0) -> void:
	if not _ambientes.has(nome):
		return
	var p: AudioStreamPlayer = _ambientes[nome]
	if is_instance_valid(p):
		create_tween().tween_property(p, "volume_db", db, maxf(dur, 0.01))


func _todos_os_players_de_som() -> Array:
	var lista: Array = []
	for c in get_children():
		if c is AudioStreamPlayer:
			lista.append(c)
	return lista


# =============================================================================
# ENTRADA (trechos de gameplay) E PULAR
# =============================================================================

## Segura uma ação (andar, mirar, correr) até `soltar`.
func segurar(acao: String, forca: float = 1.0) -> void:
	Input.action_press(acao, forca)
	_acoes_seguradas[acao] = true


func soltar(acao: String) -> void:
	Input.action_release(acao)
	_acoes_seguradas.erase(acao)


## Um aperto (chega no começo do próximo quadro, como botão de verdade).
func apertar(acao: String) -> void:
	var e := InputEventAction.new()
	e.action = acao
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame
	var s := InputEventAction.new()
	s.action = acao
	s.pressed = false
	Input.parse_input_event(s)


func _soltar_todas_as_acoes() -> void:
	for acao in _acoes_seguradas.keys():
		Input.action_release(acao)
	_acoes_seguradas.clear()


func _vigiar_pular(delta: float) -> void:
	if _terminando:
		return
	var segura := Input.is_key_pressed(KEY_ESCAPE) or Input.is_joy_button_pressed(0, JOY_BUTTON_B) \
		or Input.is_joy_button_pressed(0, JOY_BUTTON_START)
	if segura:
		_segurando_pular += delta
		_dica_t = 2.5
		if _segurando_pular > 0.6:
			terminar()
	else:
		_segurando_pular = 0.0
	if _dica_t > 0.0:
		_dica_t -= delta
	_dica_pular.modulate.a = move_toward(_dica_pular.modulate.a, 1.0 if _dica_t > 0.0 else 0.0, delta * 3.0)


func _input(event: InputEvent) -> void:
	if not _rodando:
		return
	# qualquer botão de verdade mostra a dica; o trailer não repassa nada pro jogo
	if (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton) and event.is_pressed():
		_dica_t = 2.5
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadMotion or event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
