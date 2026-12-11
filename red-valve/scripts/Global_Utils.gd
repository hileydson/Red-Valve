extends Node


var current_time_tween: Tween = null

# --- SISTEMA DE MENSAGENS CENTRAIS GLOBAIS ---
var message_canvas_layer: CanvasLayer
var message_vbox: VBoxContainer
var active_messages: Dictionary = {}
## As mensagens do meio da tela SEM prazo (os prompts "Entrar?", "Pegar X?").
## Com uma delas na tela, o A/espaço é do prompt: o parasita não pula
## (`tem_prompt_na_tela`).
var _mensagens_fixas: Dictionary = {}
var _prompt_sumiu_ms: int = -100000

# --- SISTEMA GLOBAL DE TEXTOS CINEMÁTICOS ---
var in_cinematic_cutscene: bool = false
var _cutscene_overlay: ColorRect
var _cutscene_label: Label
var _cutscene_audio: AudioStreamPlayer
var _cutscene_texts: Array = []
var _current_cutscene_idx: int = 0
var _cutscene_text_transitioning: bool = false
var _cutscene_text_gen: int = 0
var _cutscene_bars_node: Node = null
var _cutscene_skip_ui: Control = null
var _cutscene_skip_layer: CanvasLayer = null

signal cinematic_cutscene_finished

# ---------------------------------------------------------------------------
# Troca de estado de AnimationTree à prova de estado inexistente
# ---------------------------------------------------------------------------
## UM ÚNICO `playback.travel()` para um estado que a máquina não tem deixa a
## AnimationTree tentando resolver aquele estado PARA SEMPRE: o próprio motor
## reimprime o erro todo quadro dali em diante, mesmo que ninguém chame
## `travel()` de novo. Num PC rápido o spam passa batido; num aparelho mais
## lento (foi relatado num Steam Deck rodando o build via Proton) só o custo de
## imprimir isso 60x por segundo já trava o jogo de vez.
##
## Por isso NINGUÉM deve chamar `playback.travel()` direto — use isto.
## Devolve true se o travel realmente aconteceu.
var _travels_ja_avisados: Dictionary = {}

## Onde mora o `playback` depende de COMO a arvore esta montada: com a maquina
## de estados na raiz o caminho e' "parameters/playback"; aninhada dentro de um
## BlendTree (caso do Maycow normal, que ganhou um TimeScale pra rampa de
## velocidade do giro) vira "parameters/<no>/playback". Procurar em vez de
## assumir deixa os dois formatos funcionando — inclusive se a montagem de
## alguma arvore mudar de novo la' na frente.
func achar_playback(tree: AnimationTree):
	if not is_instance_valid(tree):
		return null
	var pb = tree.get("parameters/playback")
	if pb != null:
		return pb
	var blend := tree.tree_root as AnimationNodeBlendTree
	if blend != null:
		for nome in blend.get_node_list():
			pb = tree.get("parameters/%s/playback" % nome)
			if pb != null:
				return pb
	return null


func safe_travel(tree: AnimationTree, estado: StringName) -> bool:
	if not is_instance_valid(tree):
		return false
	var playback = achar_playback(tree)
	if playback == null:
		return false

	var maquina := _achar_state_machine(tree.tree_root)
	if maquina == null or not maquina.has_node(estado):
		# Avisa UMA vez por (árvore, estado): o objetivo é aparecer no log sem
		# virar o mesmo spam que estamos evitando.
		var caminho := str(tree.get_path()) if tree.is_inside_tree() else str(tree)
		var chave := "%s|%s" % [caminho, estado]
		if not _travels_ja_avisados.has(chave):
			_travels_ja_avisados[chave] = true
			push_warning("safe_travel: estado '%s' nao existe na AnimationTree '%s' — travel ignorado." % [estado, caminho])
		return false

	playback.travel(estado)
	return true


## O `tree_root` nem sempre É a máquina de estados: pode ser um
## AnimationNodeBlendTree com a máquina pendurada dentro. Nesse caso um
## `as AnimationNodeStateMachine` seco devolve null e a checagem seria pulada.
func _achar_state_machine(no: AnimationNode) -> AnimationNodeStateMachine:
	if no == null:
		return null
	var direto := no as AnimationNodeStateMachine
	if direto != null:
		return direto
	var blend := no as AnimationNodeBlendTree
	if blend != null:
		for nome in blend.get_node_list():
			var achado := _achar_state_machine(blend.get_node(nome))
			if achado != null:
				return achado
	return null


## Rede de segurança da volta da arena.
##
## A sequência final da batalha liga `GlobalEvents.in_cutscene` (que bloqueia
## TODO o input do jogador) e só desliga depois de uma espera longa + troca de
## cena. Essa corrotina vive no nó da arena — justamente o nó que a troca
## destrói. Se ela morrer no meio, `in_cutscene` fica ligado para sempre: sem
## input, câmera parada na arena, e o áudio da stage_1 (que nunca parou, porque
## AudioStreamPlayer tocando ignora process_mode) continuando por cima. Era
## exatamente esse o travamento relatado.
##
## Este watchdog roda num autoload, então sobrevive à troca de cena.
func watchdog_volta_da_arena(segundos: float) -> void:
	await get_tree().create_timer(segundos, true, false, true).timeout
	if not GlobalEvents.arena_retorno_pendente:
		return # a volta terminou direitinho

	GlobalEvents.arena_retorno_pendente = false
	push_warning("Volta da arena nao terminou em %.0fs — destravando input e time_scale." % segundos)
	GlobalEvents.in_cutscene = false
	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0


## Mesma rede de segurança, para a cinemática do agarrão (player_grab.gd).
##
## A sequência vive num componente filho do jogador e liga `in_cutscene`. Se a
## cena trocar no meio (o jogador morreu e caiu no game over, ou pisou num
## gatilho que carrega outro mapa), esse componente morre com o jogador e
## `in_cutscene` ficaria ligado para sempre no mapa seguinte: sem input e com a
## câmera que o novo jogador nem usa.
##
## Este watchdog roda num autoload, então sobrevive à troca de cena.
##
## `id` é o número de série daquele agarrão. Sem ele, o watchdog armado pelo
## primeiro agarrão acordaria no meio do SEGUNDO (o teto de 14 s é maior que a
## espera entre um agarrão e o próximo) e cortaria uma cinemática que estava
## perfeitamente viva. Testado: acontecia toda vez.
func watchdog_agarrao(segundos: float, id: int) -> void:
	await get_tree().create_timer(segundos, true, false, true).timeout
	if not GlobalEvents.agarrao_rodando or GlobalEvents.agarrao_id != id:
		return # a cena terminou direitinho (ou já é outra)

	GlobalEvents.agarrao_rodando = false
	push_warning("Agarrao nao terminou em %.0fs — destravando input e time_scale." % segundos)
	GlobalEvents.in_cutscene = false
	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0
	var jogador := get_tree().get_first_node_in_group("player")
	if is_instance_valid(jogador):
		if jogador.has_method("cutscene_set_camera_current"):
			jogador.cutscene_set_camera_current(true)
		if jogador.has_method("cutscene_set_hud_enabled"):
			jogador.cutscene_set_hud_enabled(true)
		# A trava vem ANTES de devolver a visibilidade: o `_physics_process` do
		# player reescreve `modelo_visual.visible` todo quadro, e sem soltar a
		# trava o corpo voltaria a sumir no quadro seguinte — o resgate deixaria o
		# jogador invisível.
		if jogador.has_method("cutscene_set_model_hidden"):
			jogador.cutscene_set_model_hidden(false)
		var modelo = jogador.get("modelo_visual")
		if is_instance_valid(modelo):
			modelo.visible = true


# ---------------------------------------------------------------------------
# OBJETIVOS / PISTAS — aviso discreto no canto superior esquerdo
# ---------------------------------------------------------------------------
## Diferente do `show_center_message`, que planta o texto no meio da tela e
## interrompe, este e' periferico e informativo: entra devagar, fica um tempo e
## sai sozinho, sem pedir atencao. E' a pista do que o jogador deve fazer agora.
##
## Uso: GlobalUtils.mostrar_objetivo(tr("OBJ_X"))  -> fica até ser trocado ou escondido
##      GlobalUtils.mostrar_objetivo(tr("OBJ_X"), 0.0)  -> fica ate' mandarem sair
##      GlobalUtils.esconder_objetivo()
##
## Entra e sai sempre em fade (OBJETIVO_FADE), nos dois sentidos.
##
## So aparece para o Maycow NORMAL. Na arena (Maycow de combate) e durante
## cutscene ele some sozinho e volta depois — inclusive um objetivo de duracao
## longa sobrevive a ida e volta da batalha sem precisar ser remontado.
const OBJETIVO_MARGEM_ESQ := 30.0
## Abaixo do minimapa, que ocupa y 26..216 nesse mesmo canto — sem isto o texto
## cairia em cima dele.
const OBJETIVO_MARGEM_TOPO := 232.0
const OBJETIVO_FADE := 0.6
const OBJETIVO_DURACAO_PADRAO := 30.0

var _objetivo_layer: CanvasLayer
var _objetivo_label: Label
## Texto do objetivo acabou de mudar e o aviso (deslize + brilho + som) ainda
## não foi dado — espera a camada estar à vista (fora de cutscene).
var _objetivo_novo: bool = false
const SOM_OBJETIVO_NOVO := "res://assets/sounds/menu_itens/novo_objetivo.wav"
## Cada chamada recebe um numero. Se outro objetivo entrar antes de o tempo do
## anterior acabar, o timer do antigo percebe que ficou pra tras e nao apaga o
## texto novo.
var _objetivo_geracao: int = 0


func mostrar_objetivo(texto: String, duracao: float = OBJETIVO_DURACAO_PADRAO) -> void:
	_montar_objetivo()
	_objetivo_geracao += 1
	var geracao := _objetivo_geracao

	# objetivo NOVO (texto diferente do que estava): anima e toca o aviso
	# assim que a camada estiver à vista (ver `_animar_objetivo_novo`)
	# (só LIGA: a mesma frase chegando de novo antes da animação sair — o
	# diário do Jimmy pede o objetivo logo depois de o evento já tê-lo posto —
	# zerava o aviso, e o objetivo novo entrava mudo)
	if texto != _objetivo_label.text:
		_objetivo_novo = true
	_objetivo_label.text = texto
	var entrada := create_tween()
	entrada.bind_node(_objetivo_label)
	entrada.tween_property(_objetivo_label, "modulate:a", 1.0, OBJETIVO_FADE)

	# A frase fica até o jogador fazer o que ela pede: quem cumpre troca o
	# objetivo ou chama `esconder_objetivo`. A `duracao` (de antes, quando ela
	# sumia sozinha) é ignorada de propósito — sumir no meio do caminho
	# deixava o jogador sem saber o que fazer (2026-12-03).
	if duracao <= 0.0 or geracao != _objetivo_geracao:
		return


## Objetivo novo: a frase entra deslizando da esquerda, acende dourada e volta
## ao cinza, com o som de "nova missão".
func _animar_objetivo_novo() -> void:
	var l := _objetivo_label
	l.position.x = OBJETIVO_MARGEM_ESQ - 46.0
	l.modulate = Color(1.6, 1.3, 0.6, 0.0)
	var tw := create_tween().set_parallel(true)
	tw.bind_node(l)
	tw.tween_property(l, "position:x", OBJETIVO_MARGEM_ESQ, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate", Color(1.6, 1.3, 0.6, 1.0), 0.25)
	tw.chain().tween_property(l, "modulate", Color.WHITE, 1.2).set_delay(0.5)
	# entra GRANDE (o aviso) e volta ao tamanho de sempre uns instantes depois
	l.pivot_offset = Vector2(0.0, l.size.y * 0.5)
	l.scale = Vector2.ONE * 1.35
	var tam := create_tween()
	tam.bind_node(l)
	tam.tween_interval(1.4)
	tam.tween_property(l, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if ResourceLoader.exists(SOM_OBJETIVO_NOVO):
		var som := AudioStreamPlayer.new()
		som.stream = load(SOM_OBJETIVO_NOVO)
		som.volume_db = -4.0
		som.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(som)
		som.play()
		som.finished.connect(som.queue_free)


## O objetivo (e o aviso) SEMPRE logo abaixo do minimapa que estiver na tela
## — no alto, ou embaixo do medidor da cogblade no Capítulo 5. Sem minimapa,
## abaixo do medidor (se houver) ou na altura de sempre.
func _posicionar_objetivo() -> void:
	var topo := OBJETIVO_MARGEM_TOPO
	var achou := false
	for m in get_tree().get_nodes_in_group("mapa_cidade"):
		if m is CanvasLayer and (m as CanvasLayer).visible and m.has_method("base_px") and m.is_inside_tree() \
				and m.can_process():
			topo = float(m.base_px()) + 16.0
			achou = true
			break
	if not achou:
		var p := get_tree().get_first_node_in_group("player")
		var cog = p.get("cogblade_hud") if p else null
		if cog is Control and is_instance_valid(cog) and (cog as Control).is_visible_in_tree():
			var c := cog as Control
			topo = maxf(topo, c.global_position.y + c.size.y * c.scale.y + 16.0)
	if is_instance_valid(_objetivo_label):
		_objetivo_label.position.y = topo
	var com_objetivo := is_instance_valid(_objetivo_label) and _objetivo_label.modulate.a > 0.01 \
		and _objetivo_label.text != ""
	var abaixo_local := 0.0
	if is_instance_valid(_local_label):
		_local_label.position.y = topo + (_objetivo_label.size.y + 6.0 if com_objetivo else 0.0)
		if _local_label.modulate.a > 0.01 and _local_texto != "":
			abaixo_local = _local_label.position.y - topo + _local_label.size.y + 6.0
	if is_instance_valid(_aviso_mapa_label):
		var abaixo := 24.0 if is_instance_valid(_objetivo_label) and _objetivo_label.modulate.a > 0.01 else 0.0
		_aviso_mapa_label.position.y = topo + maxf(abaixo, abaixo_local)


func esconder_objetivo() -> void:
	if not is_instance_valid(_objetivo_label):
		return
	# Invalida qualquer timer pendente, senao ele apagaria um objetivo futuro.
	_objetivo_geracao += 1
	var saida := create_tween()
	saida.bind_node(_objetivo_label)
	saida.tween_property(_objetivo_label, "modulate:a", 0.0, OBJETIVO_FADE)


func _montar_objetivo() -> void:
	if is_instance_valid(_objetivo_label):
		return

	# Camada propria (118, logo abaixo das mensagens centrais em 120): assim o
	# `clear_all_messages` nao leva o objetivo junto, e uma mensagem central
	# importante ainda aparece por cima dele.
	_objetivo_layer = CanvasLayer.new()
	_objetivo_layer.layer = 118
	add_child(_objetivo_layer)

	_objetivo_label = Label.new()
	_objetivo_label.position = Vector2(OBJETIVO_MARGEM_ESQ, OBJETIVO_MARGEM_TOPO)
	_objetivo_label.add_theme_font_size_override("font_size", 16)
	# Cinza claro, nao branco puro: informativo, nao um alerta.
	_objetivo_label.add_theme_color_override("font_color", Color(0.82, 0.80, 0.76))
	_objetivo_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_objetivo_label.add_theme_constant_override("outline_size", 4)
	_objetivo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objetivo_label.modulate.a = 0.0
	_objetivo_layer.add_child(_objetivo_label)


## O texto do objetivo na tela ("" sem nenhum). Quem esconde o objetivo pra uma
## cena (o `travar` das cutscenes) guarda isto e devolve depois.
func objetivo_texto() -> String:
	if not is_instance_valid(_objetivo_label) or _objetivo_label.modulate.a <= 0.01:
		return ""
	return _objetivo_label.text


# ---------------------------------------------------------------------------
# ORIENTAÇÃO DO LUGAR — uma orientação a mais, logo abaixo do objetivo
# ---------------------------------------------------------------------------
## O que fazer DENTRO de um mapa com regra própria (os selos do inferno 5).
## Não troca o objetivo da história: entra embaixo dele, com o mesmo aviso de
## orientação nova (desliza, acende e toca o som), e quem pôs tira ao sair do
## mapa (`esconder_orientacao_local` no `_exit_tree`) — o objetivo de antes
## fica como estava. Enquanto ela existe a camada acende com qualquer Maycow
## (o inferno 5 é com o parasita). Aceita BBCode (o selo rompido riscado).
##
## Uso: GlobalUtils.mostrar_orientacao_local("[b]Rompa os selos[/b]\n...")
##      GlobalUtils.esconder_orientacao_local()
const LOCAL_LARGURA := 470.0

var _local_label: RichTextLabel
## O texto pedido ("" = nenhuma orientação do lugar).
var _local_texto: String = ""
var _local_novo: bool = false


func mostrar_orientacao_local(texto: String) -> void:
	_montar_objetivo()
	if not is_instance_valid(_local_label):
		_local_label = RichTextLabel.new()
		_local_label.bbcode_enabled = true
		_local_label.fit_content = true
		_local_label.scroll_active = false
		_local_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_local_label.custom_minimum_size = Vector2(LOCAL_LARGURA, 0.0)
		_local_label.size = Vector2(LOCAL_LARGURA, 0.0)
		_local_label.position = Vector2(OBJETIVO_MARGEM_ESQ, OBJETIVO_MARGEM_TOPO)
		_local_label.add_theme_font_size_override("normal_font_size", 15)
		_local_label.add_theme_font_size_override("bold_font_size", 16)
		# um tom de brasa: é a regra do lugar, não a da história
		_local_label.add_theme_color_override("default_color", Color(0.93, 0.74, 0.62))
		_local_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		_local_label.add_theme_constant_override("outline_size", 4)
		_local_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_local_label.modulate.a = 0.0
		_objetivo_layer.add_child(_local_label)
	if texto != _local_texto:
		_local_novo = true
	_local_texto = texto
	_local_label.text = texto
	var entrada := create_tween()
	entrada.bind_node(_local_label)
	entrada.tween_property(_local_label, "modulate:a", 1.0, OBJETIVO_FADE)


func esconder_orientacao_local() -> void:
	_local_texto = ""
	_local_novo = false
	if not is_instance_valid(_local_label):
		return
	var saida := create_tween()
	saida.bind_node(_local_label)
	saida.tween_property(_local_label, "modulate:a", 0.0, OBJETIVO_FADE)


func orientacao_local() -> String:
	return _local_texto


## A orientação do lugar mudou: desliza da esquerda e acende, como o objetivo
## novo, com o mesmo som.
func _animar_local_novo() -> void:
	var l := _local_label
	l.position.x = OBJETIVO_MARGEM_ESQ - 46.0
	l.modulate = Color(1.5, 1.15, 0.7, 0.0)
	var tw := create_tween().set_parallel(true)
	tw.bind_node(l)
	tw.tween_property(l, "position:x", OBJETIVO_MARGEM_ESQ, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate", Color(1.5, 1.15, 0.7, 1.0), 0.25)
	tw.chain().tween_property(l, "modulate", Color.WHITE, 1.2).set_delay(0.5)
	if ResourceLoader.exists(SOM_OBJETIVO_NOVO):
		var som := AudioStreamPlayer.new()
		som.stream = load(SOM_OBJETIVO_NOVO)
		som.volume_db = -6.0
		som.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(som)
		som.play()
		som.finished.connect(som.queue_free)


## Aviso curto logo abaixo do minimapa — a resposta a um botao que nao fez nada
## (ex: o amuleto chamado dentro de um lugar). Mora na camada do objetivo, entao
## some junto com ele na arena e nas cutscenes. Com um objetivo na tela, desce
## uma linha pra nao cair em cima dele.
const AVISO_MAPA_DURACAO := 3.0
const AVISO_MAPA_FADE := 0.25

var _aviso_mapa_label: Label
## Mesmo truque do objetivo: apertar de novo antes de o aviso sair renova o
## tempo, e o timer antigo nao apaga o novo.
var _aviso_mapa_geracao: int = 0


func mostrar_aviso_no_mapa(texto: String, duracao: float = AVISO_MAPA_DURACAO) -> void:
	_montar_objetivo()
	if not is_instance_valid(_aviso_mapa_label):
		_aviso_mapa_label = Label.new()
		_aviso_mapa_label.add_theme_font_size_override("font_size", 16)
		_aviso_mapa_label.add_theme_color_override("font_color", Color(0.95, 0.78, 0.55))
		_aviso_mapa_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		_aviso_mapa_label.add_theme_constant_override("outline_size", 4)
		_aviso_mapa_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_aviso_mapa_label.modulate.a = 0.0
		_objetivo_layer.add_child(_aviso_mapa_label)

	_aviso_mapa_geracao += 1
	var geracao := _aviso_mapa_geracao
	var abaixo_do_objetivo := 24.0 if _objetivo_label.modulate.a > 0.01 else 0.0
	_aviso_mapa_label.position = Vector2(OBJETIVO_MARGEM_ESQ, OBJETIVO_MARGEM_TOPO + abaixo_do_objetivo)
	_aviso_mapa_label.text = texto
	var entrada := create_tween()
	entrada.bind_node(_aviso_mapa_label)
	entrada.tween_property(_aviso_mapa_label, "modulate:a", 1.0, AVISO_MAPA_FADE)

	await get_tree().create_timer(duracao, false).timeout
	if geracao != _aviso_mapa_geracao or not is_instance_valid(_aviso_mapa_label):
		return
	var saida := create_tween()
	saida.bind_node(_aviso_mapa_label)
	saida.tween_property(_aviso_mapa_label, "modulate:a", 0.0, AVISO_MAPA_FADE)


# =========================================================================
# MUSICA QUE ATRAVESSA AS CENAS
# =========================================================================
## Um tocador so', filho deste autoload: sobrevive a troca de cena (a luta do
## Grizzolito comeca na escola e termina na arena). `tocar_musica` cruza com a
## que estiver tocando; a mesma faixa de novo nao reinicia. Musica do jogo
## pausado continua (o menu nao corta a trilha).
const MUSICA_ESCOLA := "res://assets/sounds/musicas/escola_fim_de_tarde.ogg"
const MUSICA_HOSPITAL := "res://assets/sounds/musicas/hospital_urgente.ogg"
const MUSICA_NICE := "res://assets/sounds/musicas/tensao_dona_nice.ogg"
## A luta do Grizzolito (2026-12-04: a de antes, sintetizada, "nada a ver";
## a nova é metal de chefe). Sem o arquivo novo, toca a antiga.
const MUSICA_GRIZZOLITO := "res://assets/sounds/musicas/batalha_grizzolito_metal.ogg"
const MUSICA_GRIZZOLITO_ANTIGA := "res://assets/sounds/musicas/batalha_grizzolito.ogg"
var _musica: AudioStreamPlayer
var _musica_saindo: AudioStreamPlayer
var musica_atual := ""

## `dono` (opcional): a musica so' vale enquanto ele existir — a da escola e a
## do hospital param se o jogador sai da cena; a da luta nao tem dono.
func tocar_musica(caminho: String, volume_db: float = -10.0, fade: float = 2.0, dono: Node = null) -> void:
	if caminho == musica_atual and is_instance_valid(_musica) and _musica.playing:
		return
	var arquivo := caminho
	if arquivo == MUSICA_GRIZZOLITO and not ResourceLoader.exists(arquivo):
		arquivo = MUSICA_GRIZZOLITO_ANTIGA
	if not ResourceLoader.exists(arquivo):
		return
	parar_musica(fade)
	var stream = load(arquivo)
	if "loop" in stream:
		stream.loop = true
	_musica = AudioStreamPlayer.new()
	_musica.name = "musica"
	_musica.process_mode = Node.PROCESS_MODE_ALWAYS
	_musica.stream = stream
	_musica.volume_db = -60.0
	add_child(_musica)
	_musica.play()
	create_tween().tween_property(_musica, "volume_db", volume_db, maxf(fade, 0.05))
	musica_atual = caminho
	if dono != null:
		dono.tree_exiting.connect(func() -> void:
			if musica_atual == caminho:
				parar_musica(1.0), CONNECT_ONE_SHOT)


func parar_musica(fade: float = 2.0) -> void:
	musica_atual = ""
	if not is_instance_valid(_musica):
		return
	var velha := _musica
	_musica = null
	var tw := create_tween()
	tw.tween_property(velha, "volume_db", -60.0, maxf(fade, 0.05))
	tw.tween_callback(velha.queue_free)


func _ao_mudar_evento_musica(id: String, feito: bool) -> void:
	# o Grizzolito caiu: a trilha da luta acaba com ele
	if feito and id == Eventos.CAP1_GRIZZOLITO_DERROTADO and musica_atual == MUSICA_GRIZZOLITO:
		parar_musica(3.0)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not Eventos.mudou.is_connected(_ao_mudar_evento_musica):
		Eventos.mudou.connect(_ao_mudar_evento_musica)
	message_canvas_layer = CanvasLayer.new()
	message_canvas_layer.layer = 120
	add_child(message_canvas_layer)
	# primeira vez que vê cada inimigo -> arquivo novo (aba ARQUIVOS)
	var arquivos_de_inimigos: Node = load("res://scripts/systems/arquivos_de_inimigos.gd").new()
	arquivos_de_inimigos.name = "ArquivosDeInimigos"
	add_child(arquivos_de_inimigos)
	# todo inimigo derrotado devolve 0-2% da magia (2026-12-10; era 2-4%)
	var magia_por_abate: Node = load("res://scripts/systems/magia_por_abate.gd").new()
	magia_por_abate.name = "MagiaPorAbate"
	add_child(magia_por_abate)
	# inimigo comum morto vira partículas e se dissipa no ar (2026-12-10)
	var dissipar_mortos: Node = load("res://scripts/systems/dissipar_mortos.gd").new()
	dissipar_mortos.name = "DissiparMortos"
	add_child(dissipar_mortos)
	# a trilha do Capítulo 5 (teclado do amuleto -> metal dos infernos -> metal
	# da última luta), escolhida a cada cena e a cada evento
	var trilha_cap5: Node = load("res://scripts/systems/trilha_capitulo_5.gd").new()
	trilha_cap5.name = "TrilhaCapitulo5"
	add_child(trilha_cap5)
	
	message_vbox = VBoxContainer.new()
	message_vbox.set_anchors_preset(Control.PRESET_CENTER)
	message_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	message_vbox.add_theme_constant_override("separation", 20)
	message_vbox.process_mode = Node.PROCESS_MODE_PAUSABLE
	message_canvas_layer.add_child(message_vbox)

func play_ui_sound(sound_path: String) -> void:
	if ResourceLoader.exists(sound_path):
		var p = AudioStreamPlayer.new()
		p.stream = load(sound_path)
		add_child(p)
		p.play()
		p.finished.connect(p.queue_free)

func show_center_message(message_id: String, text: String, font_size: int = 18, duration: float = 0.0) -> void:
	var label: Label
	if active_messages.has(message_id):
		label = active_messages[message_id]
	else:
		label = Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD
		label.custom_minimum_size = Vector2(800, 0)
		label.add_theme_constant_override("outline_size", 5)
		label.modulate.a = 0.0
		message_vbox.add_child(label)
		active_messages[message_id] = label
		
		# Animação de entrada
		var tween = create_tween()
		tween.bind_node(label)
		tween.tween_property(label, "modulate:a", 1.0, 0.5)

	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	if duration <= 0.0:
		_mensagens_fixas[message_id] = true
	else:
		_mensagens_fixas.erase(message_id)
	
	if duration > 0.0:
		# Verifica se a label ainda existe e se o ID não foi sobrescrito ou apagado nesse meio tempo
		await get_tree().create_timer(duration, false).timeout
		hide_center_message(message_id)

func hide_center_message(message_id: String) -> void:
	if _mensagens_fixas.has(message_id):
		_mensagens_fixas.erase(message_id)
		_prompt_sumiu_ms = Time.get_ticks_msec()
	if active_messages.has(message_id):
		var label = active_messages[message_id]
		active_messages.erase(message_id)
		
		if is_instance_valid(label):
			var tween = create_tween()
			tween.bind_node(label)
			tween.tween_property(label, "modulate:a", 0.0, 0.5)
			await tween.finished
			if is_instance_valid(label):
				label.queue_free()

## Aviso de "novo arquivo desbloqueado", o unico aviso do jogo que nao nasce de
## uma acao do jogador — ele cai no meio do que estiver acontecendo. Por isso
## NUNCA entra durante cutscene: fica esperando a cutscene acabar e so entao
## aparece. Sem isso o aviso brigava com a cena (ex: a intro do Capitulo 1) e o
## setter de in_cutscene ainda podia apaga-lo no meio, via clear_all_messages().
func show_new_file_message(id: String) -> void:
	var cena := get_tree().current_scene
	while _em_cutscene():
		await get_tree().process_frame
		# Trocou de cena enquanto esperava: o aviso perdeu o contexto, desiste.
		if get_tree().current_scene != cena:
			return
		# Respiro depois da cutscene, pra nao emendar no ultimo quadro dela.
		if not _em_cutscene():
			await get_tree().create_timer(1.0, false).timeout
			if get_tree().current_scene != cena:
				return

	show_center_message("novo_arquivo",
		tr("FILES_NEW") % ArquivosDados.titulo(id), 18, 5.0)


func _em_cutscene() -> bool:
	return GlobalEvents.in_cutscene or in_cinematic_cutscene


## Prompt que a cena desenha por conta própria (o "Entrar?" da cidade): conta
## como mensagem fixa pro `tem_prompt_na_tela`.
func marcar_prompt(id: String, ligado: bool) -> void:
	if ligado:
		_mensagens_fixas[id] = true
	elif _mensagens_fixas.has(id):
		_mensagens_fixas.erase(id)
		_prompt_sumiu_ms = Time.get_ticks_msec()


## Há um prompt (mensagem fixa) na tela — ou acabou de sumir, porque quem
## aceitou o apaga no mesmo quadro em que o player lê o botão.
func tem_prompt_na_tela() -> bool:
	return not _mensagens_fixas.is_empty() or Time.get_ticks_msec() - _prompt_sumiu_ms < 250


func clear_all_messages() -> void:
	_mensagens_fixas.clear()
	for id in active_messages.keys():
		var label = active_messages[id]
		if is_instance_valid(label):
			label.queue_free()
	active_messages.clear()

# Limpa IMEDIATAMENTE (sem tween/await) qualquer mensagem central ou texto cinemático
# que esteja na tela. Usado ao sair pro menu principal, já que essas mensagens vivem
# neste autoload e não são destruídas junto com a cena do jogo.
func force_clear_all_screen_messages() -> void:
	clear_all_messages()

	# O objetivo mora neste autoload, entao sobrevive a troca de cena: sem isto
	# ele ficaria flutuando por cima do menu principal.
	_objetivo_geracao += 1
	if is_instance_valid(_objetivo_label):
		_objetivo_label.modulate.a = 0.0
	_aviso_mapa_geracao += 1
	if is_instance_valid(_aviso_mapa_label):
		_aviso_mapa_label.modulate.a = 0.0

	if is_instance_valid(_cutscene_skip_ui):
		_cutscene_skip_ui.queue_free()
	_cutscene_skip_ui = null

	if is_instance_valid(_cutscene_label):
		_cutscene_label.queue_free()
	_cutscene_label = null

	if is_instance_valid(_cutscene_overlay):
		_cutscene_overlay.queue_free()
	_cutscene_overlay = null

	_cutscene_text_transitioning = false
	in_cinematic_cutscene = false

func ativar_camera_lenta(escala: float, duracao: float, sound:bool):
	Engine.time_scale = escala
	
	if sound:
		AudioServer.set_playback_speed_scale(escala)
	
	await get_tree().create_timer(duracao * escala, true, false, true).timeout
	
	if current_time_tween and current_time_tween.is_valid():
		current_time_tween.kill()
		
	current_time_tween = create_tween()
	current_time_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	current_time_tween.tween_property(Engine, "time_scale", 1.0, 0.2)
	
	if sound:
		current_time_tween.finished.connect(func():
			AudioServer.set_playback_speed_scale(1.0)
		)


func ativar_camera_lenta_com_fim(escala: float, duracao: float, sound:bool):
	Engine.time_scale = escala
	
	if sound:
		AudioServer.set_playback_speed_scale(escala)
	
	await get_tree().create_timer(duracao * escala, true, false, true).timeout
	
	if current_time_tween and current_time_tween.is_valid():
		current_time_tween.kill()
		
	current_time_tween = create_tween()
	current_time_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	current_time_tween.tween_property(Engine, "time_scale", 1.0, 0.2)
	current_time_tween.finished.connect(func(): 
		remover_camera_lenta()
	)
	
func remover_camera_lenta():
	# 1. Volta a velocidade do motor ao normal imediatamente
	Engine.time_scale = 1.0
	
	# 2. Volta o áudio ao normal (usando o AudioServer que configuraste antes)
	AudioServer.set_playback_speed_scale(1.0)
	
	# 3. Se estiveres a usar Tweens para suavizar o tempo, é bom matá-los 
	# para evitar que eles tentem continuar a mudar o time_scale
	# Exemplo: se guardaste o tween numa variável 'tween_tempo'
	# if tween_tempo and tween_tempo.is_valid():
	#    tween_tempo.kill()
	

## (2026-12-08) Toda porta, buraco e portal que troca de lugar pergunta isto
## antes de sair. Sair no meio da batalha forçada, do agarrão, do ultimate ou de
## qualquer câmera lenta deixava o tempo a 25% e a trava ligada no mapa novo
## (a cutscene da Dona Nice saiu toda torta assim: HUD, pause lento, som dos
## lekrosos). Espera a coisa acabar e a porta volta a responder sozinha.
func troca_de_lugar_bloqueada() -> bool:
	if GlobalEvents.forced_battle_running or GlobalEvents.agarrao_rodando:
		return true
	if is_instance_valid(GlobalEvents.paused_scene_for_amulet):
		return true
	if Engine.time_scale < 0.99:
		return true
	var jogador := get_tree().get_first_node_in_group("player")
	if jogador == null:
		return false
	return jogador.get("is_teleporting_enemies") == true \
		or jogador.get("is_playing_return_effect") == true \
		or jogador.get("is_using_ultimate") == true


## A rede por baixo: a cena vai sair de qualquer jeito (cutscene, load, morte).
## O tempo volta ao normal e as travas de luta caem — o agarrão e a batalha
## forçada morrem junto com o jogador velho, e o vigia do agarrão (14 s depois)
## desligaria o `in_cutscene` no meio da cutscene do mapa novo.
func desfazer_luta_ao_trocar_de_cena() -> void:
	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0
	GlobalEvents.agarrao_rodando = false
	GlobalEvents.forced_battle_running = false
	if is_instance_valid(GlobalEvents.paused_scene_for_amulet):
		cleanup_gameplay_leftovers()


# --- LIMPEZA AO VOLTAR PARA O MENU PRINCIPAL ---
# Ao entrar na arena do amuleto, a cena anterior NÃO sai da árvore: ela vira
# irmã da current_scene, só escondida e sem processar (ver player_amulet.gd).
# Como change_scene_to_file() só destrói a current_scene, sair do jogo dali
# (morrendo na arena ou pelo menu de pausa) deixava aquela cena inteira viva
# por trás do menu principal. Sintomas:
#   - a HUD daquela cena continuava na tela (o CanvasLayer dela é
#     PROCESS_MODE_ALWAYS e se remarca visível todo frame, mesmo com a cena
#     desligada);
#   - o sangue dos inimigos, que é adicionado direto na root, também ficava;
#   - ao dar load, existiam dois Terrain3D na árvore ao mesmo tempo e o chão
#     perdia a textura.
# Esta função precisa ser chamada ANTES de trocar para o menu principal.
func cleanup_gameplay_leftovers() -> void:
	var tree := get_tree()
	if tree == null: return

	if is_instance_valid(GlobalEvents.paused_scene_for_amulet):
		var cena: Node = GlobalEvents.paused_scene_for_amulet
		# Tira da árvore na hora (não só queue_free) para o Terrain3D dela sair
		# de cena antes de qualquer outra ser carregada.
		if cena.get_parent():
			cena.get_parent().remove_child(cena)
		cena.queue_free()
	GlobalEvents.paused_scene_for_amulet = null
	GlobalEvents.amulet_captured_enemies.clear()

	# Nós soltos pendurados direto na root sobrevivem à troca de cena
	for child in tree.root.get_children():
		if child == tree.current_scene: continue
		if child.scene_file_path in ["res://scenes/enemies/blood.tscn", "res://scenes/effects/sangue_tiro.tscn"]:
			child.queue_free()

	force_clear_all_screen_messages()

	# Nenhum poder/cinemática pode deixar o tempo travado no menu
	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0

# --- ESCONDER/RESTAURAR CANVASLAYERS DE UMA CENA PAUSADA ---
# Node3D.visible = false NÃO esconde CanvasLayers (ex: HUD, textos de
# capítulo), pois eles não fazem parte da árvore de visibilidade 3D. Isso é
# usado ao pausar uma cena (ex: entrando na arena de batalha via amuleto) para
# que textos/UI daquela cena não fiquem "grudados" na tela por cima da nova
# cena. Guarda o estado de visibilidade original em cada CanvasLayer via meta,
# para restaurar exatamente como estava (em vez de forçar tudo para visível).
func set_canvas_layers_hidden(node: Node, hide: bool) -> void:
	for child in node.get_children():
		if child is CanvasLayer:
			if hide:
				child.set_meta("_was_visible_before_pause", child.visible)
				child.visible = false
			else:
				if child.has_meta("_was_visible_before_pause"):
					child.visible = child.get_meta("_was_visible_before_pause")
					child.remove_meta("_was_visible_before_pause")
				else:
					child.visible = true
		set_canvas_layers_hidden(child, hide)

func vibrate_controller(_input_obj:Variant, low_strengh:float, high_strengh:float, time:float):
	if Input:
		Input.start_joy_vibration(0,low_strengh, high_strengh, time)
	
var current_shake_tween: Tween = null
var base_h_offset: float = 0.0
var base_v_offset: float = 0.0

# No script da sua Camera3D
## (2026-12-05: "a tela precisa tremer menos em geral") toda tremida sai com
## metade da força pedida e nunca passa de TREMOR_MAX — vale pros golpes que
## acertam o Maycow (normal e parasita), que tremiam na medida do dano.
const TREMOR_FATOR := 0.5
const TREMOR_MAX := 0.16

func shake_camera(duracao: float, forca: float):
	var camera = get_viewport().get_camera_3d()
	if not is_instance_valid(camera): return
	forca = minf(forca * TREMOR_FATOR, TREMOR_MAX)
	duracao = minf(duracao, 0.45)
	
	if current_shake_tween and current_shake_tween.is_valid():
		# Se já está tremendo, nós matamos o tween antigo para prolongar com o novo,
		# mas NÃO pegamos a posição atual como original, usamos a que já tínhamos gravado!
		current_shake_tween.kill()
	else:
		# Se não estava tremendo, a posição atual é a original verdadeira
		base_h_offset = camera.h_offset
		base_v_offset = camera.v_offset
	
	current_shake_tween = create_tween()
	
	# Cria várias posições aleatórias rápidas
	for i in range(10):
		var offset_random = Vector2(randf_range(-forca, forca), randf_range(-forca, forca))
		current_shake_tween.tween_property(camera, "h_offset", base_h_offset + offset_random.x, duracao / 10)
		current_shake_tween.tween_property(camera, "v_offset", base_v_offset + offset_random.y, duracao / 10)
	
	# Volta para a posição original no final
	current_shake_tween.tween_property(camera, "h_offset", base_h_offset, 0.1)
	current_shake_tween.tween_property(camera, "v_offset", base_v_offset, 0.1)


# =========================================================================
# SISTEMA GLOBAL DE TEXTOS CINEMÁTICOS
# =========================================================================

func show_cutscene_bars() -> void:
	if get_tree().current_scene:
		_cutscene_bars_node = get_tree().current_scene.find_child("cutscene", true, false)
		if _cutscene_bars_node:
			_cutscene_bars_node.visible = true
			var t = create_tween().set_parallel(true)
			for child in _cutscene_bars_node.get_children():
				if child is ColorRect and child.name != "fade":
					child.modulate.a = 0.0
					t.tween_property(child, "modulate:a", 1.0, 1.0)

func hide_cutscene_bars() -> void:
	if _cutscene_bars_node:
		var t = create_tween().set_parallel(true)
		for child in _cutscene_bars_node.get_children():
			if child is ColorRect and child.name != "fade":
				t.tween_property(child, "modulate:a", 0.0, 1.0)
		t.chain().tween_callback(func():
			if is_instance_valid(_cutscene_bars_node):
				_cutscene_bars_node.visible = false
				_cutscene_bars_node = null
		)

## Tempo entre uma letra e a seguinte no texto cinemático (era 0,05: lento
## demais pra conversa do telefone).
const INTERVALO_DA_LETRA := 0.018

func start_cinematic_text_cutscene(texts: Array) -> void:
	in_cinematic_cutscene = true
	_cutscene_texts = texts
	_current_cutscene_idx = 0
	_cutscene_text_transitioning = true
	
	if not message_canvas_layer:
		_ready()
		
	if not _cutscene_skip_ui:
		# Camada própria, acima da barra preta do "cutscene" (CanvasLayer, layer 150),
		# pra garantir que o aparato de segurar-pra-skip fique sempre por CIMA das barras.
		if not is_instance_valid(_cutscene_skip_layer):
			_cutscene_skip_layer = CanvasLayer.new()
			_cutscene_skip_layer.layer = 155
			add_child(_cutscene_skip_layer)
		_cutscene_skip_ui = load("res://scripts/ui/skip_cutscene_ui.gd").new()
		_cutscene_skip_layer.add_child(_cutscene_skip_ui)
		_cutscene_skip_ui.skipped.connect(_on_cinematic_skipped)
			
	if not _cutscene_audio:
		_cutscene_audio = AudioStreamPlayer.new()
		var typing_sound_path = "res://assets/sounds/episodios/prologo/typing.mp3"
		if ResourceLoader.exists(typing_sound_path):
			_cutscene_audio.stream = load(typing_sound_path)
		add_child(_cutscene_audio)
		
	if not _cutscene_overlay:
		_cutscene_overlay = ColorRect.new()
		_cutscene_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		_cutscene_overlay.color = Color(0.05, 0.05, 0.05, 0.85)
		_cutscene_overlay.material = _material_faixa_de_legenda()
		_cutscene_overlay.modulate.a = 0.0
		message_canvas_layer.add_child(_cutscene_overlay)
		
		_cutscene_label = Label.new()
		_cutscene_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		_cutscene_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_cutscene_label.grow_vertical = Control.GROW_DIRECTION_BOTH
		_cutscene_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_cutscene_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_cutscene_label.add_theme_font_override("font", load("res://assets/fonts/Montserrat-ExtraBold.ttf"))
		# 21 (era 28): a fala do telefone ocupava a faixa inteira
		_cutscene_label.add_theme_font_size_override("font_size", 21)
		
		_cutscene_label.add_theme_color_override("font_color", Color.WHITE)
		_cutscene_label.add_theme_color_override("font_shadow_color", Color.BLACK)
		_cutscene_label.add_theme_constant_override("shadow_outline_size", 4)
		_cutscene_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_cutscene_label.custom_minimum_size = Vector2(720, 0)
		_cutscene_label.modulate.a = 0.0
		message_canvas_layer.add_child(_cutscene_label)
		
	# Adjust overlay to not cover the black cinematic bars if they are active
	if _cutscene_bars_node and _cutscene_bars_node.visible:
		_cutscene_overlay.offset_top = 157
		_cutscene_overlay.offset_bottom = -142
	else:
		_cutscene_overlay.offset_top = 0
		_cutscene_overlay.offset_bottom = 0
		
	var t = create_tween()
	t.tween_property(_cutscene_overlay, "modulate:a", 1.0, 1.0)
	await get_tree().create_timer(1.0).timeout
	
	_show_next_cinematic_text()

## O escuro atras do texto e' uma FAIXA, nao uma tampa: cheio no meio (onde
## a fala esta'), abrindo para cima e para baixo. A cena continua viva em
## volta, como legenda de filme, em vez de um slide preto.
func _material_faixa_de_legenda() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
	shader_type canvas_item;
	void fragment() {
		float d = abs(UV.y - 0.5) * 2.0;
		COLOR.a *= mix(1.0, 0.42, smoothstep(0.22, 1.0, d));
	}
	"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat


func _show_next_cinematic_text() -> void:
	if _current_cutscene_idx < _cutscene_texts.size():
		var full_text = tr(_cutscene_texts[_current_cutscene_idx])
		_cutscene_label.text = full_text
		_cutscene_label.visible_characters = 0
		_cutscene_label.modulate.a = 1.0
		
		_cutscene_text_transitioning = true
		_cutscene_text_gen += 1
		var my_gen = _cutscene_text_gen
		
		for i in range(full_text.length()):
			if my_gen != _cutscene_text_gen: return
			if _cutscene_label.visible_characters >= full_text.length(): break
			
			_cutscene_label.visible_characters += 1
			if full_text[i] != " " and is_instance_valid(_cutscene_audio) and _cutscene_audio.stream != null:
				# Variação sutil no som para aumentar a imersão
				# mais agudo = clique mais curto, no ritmo das letras rápidas
				_cutscene_audio.pitch_scale = randf_range(1.2, 1.5)
				_cutscene_audio.volume_db = randf_range(-22.0, -16.0)
				_cutscene_audio.play()
				
			await get_tree().create_timer(INTERVALO_DA_LETRA).timeout
			
		_cutscene_text_transitioning = false
	else:
		_end_cinematic_text()

func _on_cinematic_skipped() -> void:
	_current_cutscene_idx = _cutscene_texts.size()
	_cutscene_text_gen += 1
	_end_cinematic_text()

func _process(delta: float) -> void:
	# O objetivo e' informacao do Maycow NORMAL: some na arena (Maycow de
	# combate) e durante cutscene, em vez de ficar pendurado por cima delas.
	# Some, nao apaga — um objetivo permanente continua la' quando ele voltar.
	if is_instance_valid(_objetivo_layer):
		# a orientação do lugar não vai pra arena (o cemitério fica na árvore
		# enquanto o amuleto leva a briga pra lá)
		var cena_atual := get_tree().current_scene
		var na_arena := cena_atual != null and cena_atual.scene_file_path.contains("battlefield")
		if is_instance_valid(_local_label):
			_local_label.visible = not na_arena
		_objetivo_layer.visible = (GlobalEvents.is_maycow_normal or Eventos.maycow_amaldicoado() \
			or (_local_texto != "" and not na_arena)) and not _em_cutscene()
		if _objetivo_layer.visible:
			_posicionar_objetivo()
		if _objetivo_novo and _objetivo_layer.visible and is_instance_valid(_objetivo_label) \
				and _objetivo_label.text != "":
			_objetivo_novo = false
			_animar_objetivo_novo()
		if _local_novo and _objetivo_layer.visible and is_instance_valid(_local_label) \
				and _local_texto != "":
			_local_novo = false
			_animar_local_novo()

	if in_cinematic_cutscene:
		if Input.is_action_just_pressed("ui_accept"):
			if _cutscene_text_transitioning and _cutscene_label and _cutscene_label.visible_characters < _cutscene_label.text.length():
				_cutscene_label.visible_characters = _cutscene_label.text.length()
				_cutscene_text_transitioning = false
			elif not _cutscene_text_transitioning:
				_cutscene_text_transitioning = true
				var t = create_tween()
				if _cutscene_label:
					t.tween_property(_cutscene_label, "modulate:a", 0.0, 0.3)
				await t.finished
				_current_cutscene_idx += 1
				_show_next_cinematic_text()

func _end_cinematic_text() -> void:
	_cutscene_text_transitioning = true
	var t = create_tween()
	if _cutscene_overlay is CanvasItem: t.tween_property(_cutscene_overlay, "modulate:a", 0.0, 1.0)
	if _cutscene_label is CanvasItem: t.parallel().tween_property(_cutscene_label, "modulate:a", 0.0, 1.0)
	
	if _cutscene_skip_ui:
		if _cutscene_skip_ui is CanvasItem:
			var skip_t = create_tween()
			skip_t.tween_property(_cutscene_skip_ui, "modulate:a", 0.0, 0.5)
	
	# Start song immediately if skipped and we need to play battle song? 
	# Wait, user said: "quando acontece o skipe... o som que nao foi iniciado antes deve se iniciar já que nao houve a cutscene para iniciar ele... o nome é SongFirstBattle do som"
	# That logic should probably be in the stage script, or we emit a signal and pass skipped state.
	
	await t.finished
	
	if _cutscene_skip_ui:
		_cutscene_skip_ui.queue_free()
		_cutscene_skip_ui = null
		
	if _cutscene_label:
		_cutscene_label.queue_free()
		_cutscene_label = null
		
	if _cutscene_overlay:
		_cutscene_overlay.queue_free()
		_cutscene_overlay = null
	
	in_cinematic_cutscene = false

	cinematic_cutscene_finished.emit()
