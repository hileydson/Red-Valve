extends CanvasLayer

## O HUD DOS ATALHOS — a cruz do direcional que aparece por um instante no canto
## inferior esquerdo quando o jogador aperta um direcional pra trocar de item
## (`player_atalhos.gd`).
##
## Cada braço da cruz mostra o ícone do item amarrado àquela direção (o mesmo
## ícone do inventário) e, nas armas de fogo, o pente / o que sobra na caixa —
## do jeito dos survival horror: bate o olho e sabe o que pegou e quanto tem. O
## braço apertado acende e cresce; um braço sem item fica vazio e apagado. O
## nome do item escolhido aparece em cima da cruz.
##
## Fica em cima do HUD do jogador (camada 100) e some sozinho depois de
## `TEMPO_NA_TELA`; apertar de novo reinicia a contagem. Esconde em cutscene,
## com o jogo pausado e quando a cena foi desligada por trás da arena.

const TEMPO_NA_TELA := 1.6
const TEMPO_SUMIR := 0.35
const TAMANHO_BRACO := Vector2(116, 68)
## Distância do centro da cruz até o meio de cada braço.
const AFASTA := Vector2(124, 76)
## O centro da cruz, medido do canto inferior esquerdo: logo acima do coração
## da vida (que ocupa de 30 a 230 px, até 110 px do pé da tela).
## (Em coordenadas da raiz, um quadro de ALTURA px colado no canto.)
const ALTURA := 420.0
const CENTRO := Vector2(30 + 124 + 58, ALTURA - (125 + 76 + 34))
const ORDEM := ["cima", "direita", "baixo", "esquerda"]
const MUNICAO_DA_ARMA := {"pistol": "clip_pistol_ammo", "shotgun": "clip_shotgun_ammo",
	"mk3": "clip_mk3_ammo", "granola": "clip_granola_ammo"}

const COR_FUNDO := Color(0.04, 0.04, 0.05, 0.72)
const COR_BORDA := Color(0.45, 0.45, 0.48, 0.85)
const COR_FUNDO_ACESO := Color(0.30, 0.04, 0.04, 0.85)
const COR_BORDA_ACESA := Color(1.0, 0.86, 0.80, 1.0)

var player: Node
var _raiz: Control
var _bracos := {}
var _nome: Label
var _cruz: Control
var _tween: Tween
var _ate := 0.0


func _ready() -> void:
	layer = 101
	process_mode = Node.PROCESS_MODE_ALWAYS
	_raiz = Control.new()
	_raiz.anchor_top = 1.0
	_raiz.anchor_bottom = 1.0
	_raiz.offset_top = -ALTURA
	_raiz.offset_right = 520.0
	_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.modulate.a = 0.0
	add_child(_raiz)

	# o desenho do direcional no meio da cruz
	_cruz = Control.new()
	_cruz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cruz.size = Vector2(64, 64)
	_cruz.position = Vector2(CENTRO.x - 32, CENTRO.y - 32)
	_cruz.draw.connect(_desenhar_cruz)
	_raiz.add_child(_cruz)

	for direcao in ORDEM:
		_bracos[direcao] = _montar_braco(direcao)

	_nome = Label.new()
	_nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nome.size = Vector2(AFASTA.x * 2 + TAMANHO_BRACO.x, 30)
	_nome.position = Vector2(CENTRO.x - _nome.size.x * 0.5, CENTRO.y - AFASTA.y - TAMANHO_BRACO.y * 0.5 - 36)
	_nome.add_theme_font_size_override("font_size", 20)
	_nome.add_theme_color_override("font_color", Color(1, 1, 1))
	_nome.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_nome.add_theme_constant_override("outline_size", 6)
	_raiz.add_child(_nome)


func _montar_braco(direcao: String) -> Dictionary:
	var meio := CENTRO
	match direcao:
		"cima": meio.y -= AFASTA.y
		"baixo": meio.y += AFASTA.y
		"esquerda": meio.x -= AFASTA.x
		"direita": meio.x += AFASTA.x
	var painel := Panel.new()
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.size = TAMANHO_BRACO
	painel.position = meio - TAMANHO_BRACO * 0.5
	painel.pivot_offset = TAMANHO_BRACO * 0.5
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = COR_FUNDO
	estilo.border_color = COR_BORDA
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(3)
	painel.add_theme_stylebox_override("panel", estilo)
	_raiz.add_child(painel)

	var icone := TextureRect.new()
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.position = Vector2(8, 4)
	icone.size = TAMANHO_BRACO - Vector2(16, 22)
	painel.add_child(icone)

	var municao := Label.new()
	municao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	municao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	municao.position = Vector2(0, TAMANHO_BRACO.y - 22)
	municao.size = Vector2(TAMANHO_BRACO.x, 20)
	municao.add_theme_font_size_override("font_size", 15)
	municao.add_theme_color_override("font_color", Color(1, 1, 1))
	municao.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	municao.add_theme_constant_override("outline_size", 4)
	painel.add_child(municao)
	return {"painel": painel, "estilo": estilo, "icone": icone, "municao": municao}


## Mostra a cruz com `direcao` acesa (a que acabou de ser apertada); vazio
## mostra sem nenhum braço aceso e sem nome (a saída do inventário, que mostra
## por um instante como ficaram os atalhos). `tempo` < 0 usa `TEMPO_NA_TELA`.
func mostrar(direcao: String, tempo: float = -1.0) -> void:
	for d in ORDEM:
		_atualizar_braco(d, d == direcao)
	var item := SaveManager.item_do_atalho(direcao)
	if item != "" and SaveManager.tem_item(item):
		_nome.text = tr(String(SaveManager.item_db.get(item, {}).get("name_key", "")))
	else:
		_nome.text = ""
	_cruz.set_meta("acesa", direcao)
	_cruz.queue_redraw()
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_raiz, "modulate:a", 1.0, 0.08)
	_ate = TEMPO_NA_TELA if tempo < 0.0 else tempo


func _atualizar_braco(direcao: String, aceso: bool) -> void:
	var b: Dictionary = _bracos[direcao]
	var item := SaveManager.item_do_atalho(direcao)
	var tem := item != "" and SaveManager.tem_item(item)
	# o cogblade não vale pro Maycow normal (o atalho não faz nada com ele)
	if tem and item == "cogblade" and GlobalEvents.is_maycow_normal:
		tem = false
	var icone: TextureRect = b["icone"]
	icone.texture = null
	if tem:
		var caminho := String(SaveManager.item_db.get(item, {}).get("icon_path", ""))
		if caminho != "" and ResourceLoader.exists(caminho):
			icone.texture = load(caminho)
	var municao: Label = b["municao"]
	municao.text = ""
	if tem and MUNICAO_DA_ARMA.has(item) and is_instance_valid(player):
		municao.text = "%d/%d" % [int(player.get(MUNICAO_DA_ARMA[item])), SaveManager.get_item_amount(item + "_ammo")]
		icone.size = TAMANHO_BRACO - Vector2(16, 22)
	else:
		icone.size = TAMANHO_BRACO - Vector2(16, 8)
	var estilo: StyleBoxFlat = b["estilo"]
	estilo.bg_color = COR_FUNDO_ACESO if aceso else COR_FUNDO
	estilo.border_color = COR_BORDA_ACESA if aceso else COR_BORDA
	estilo.set_border_width_all(3 if aceso else 2)
	var painel: Panel = b["painel"]
	painel.scale = Vector2.ONE * (1.1 if aceso else 1.0)
	painel.modulate = Color(1, 1, 1, 1.0 if (aceso or tem) else 0.45)
	painel.z_index = 1 if aceso else 0


func _desenhar_cruz() -> void:
	var acesa := String(_cruz.get_meta("acesa", ""))
	var c := _cruz.size * 0.5
	var braco := 11.0
	var comprido := 28.0
	var base := Color(0.12, 0.12, 0.13, 0.9)
	var borda := Color(0.7, 0.7, 0.72, 0.9)
	_cruz.draw_rect(Rect2(c.x - braco, c.y - comprido, braco * 2, comprido * 2), base)
	_cruz.draw_rect(Rect2(c.x - comprido, c.y - braco, comprido * 2, braco * 2), base)
	_cruz.draw_rect(Rect2(c.x - braco, c.y - comprido, braco * 2, comprido * 2), borda, false, 1.5)
	_cruz.draw_rect(Rect2(c.x - comprido, c.y - braco, comprido * 2, braco * 2), borda, false, 1.5)
	var aceso := Color(1.0, 0.2, 0.15, 1.0)
	match acesa:
		"cima": _cruz.draw_rect(Rect2(c.x - braco + 2, c.y - comprido + 2, braco * 2 - 4, comprido - braco - 2), aceso)
		"baixo": _cruz.draw_rect(Rect2(c.x - braco + 2, c.y + braco, braco * 2 - 4, comprido - braco - 2), aceso)
		"esquerda": _cruz.draw_rect(Rect2(c.x - comprido + 2, c.y - braco + 2, comprido - braco - 2, braco * 2 - 4), aceso)
		"direita": _cruz.draw_rect(Rect2(c.x + braco, c.y - braco + 2, comprido - braco - 2, braco * 2 - 4), aceso)


func _process(delta: float) -> void:
	var escondido := has_meta("_was_visible_before_pause") or GlobalEvents.in_cutscene \
		or (is_instance_valid(player) and bool(player.get("_cutscene_hud_hidden")))
	visible = not escondido and not get_tree().paused
	if _ate <= 0.0:
		return
	_ate -= delta
	if _ate <= 0.0:
		if _tween and _tween.is_valid():
			_tween.kill()
		_tween = create_tween()
		_tween.tween_property(_raiz, "modulate:a", 0.0, TEMPO_SUMIR)
