extends Control

## Aba HABILIDADES do menu do Maycow (2026-12-05): os upgrades comprados com
## IRON RUSKS (`habilidades.gd`). Quatro sub-abas:
##
##   ARMAS     cada arma de fogo que ele tem (3 níveis: dano e recarga);
##   PODERES   cada poder da cogblade liberado (3 níveis: dano e rapidez);
##   COGBLADE  a própria cogblade (5 níveis: dano, rapidez e a aura da cor do
##             nível na lâmina);
##   FÍSICO    velocidade (só o parasita), alcance do dash e o dash de impacto.
##
## Esquerda/direita trocam de sub-aba, cima/baixo escolhem o cartão, e para
## comprar o próximo nível SEGURA o confirmar em cima dele: um anel enche no
## cartão (com o controle tremendo cada vez mais), e ao fechar o cartão estoura
## na cor, o controle dá um tranco e o menu espera um instante (`ESPERA`) antes
## de aceitar o próximo comando. Soltar antes esvazia o anel sem comprar.
## Mesmo acordo das outras abas: `ativar()`/`desativar()` do `in_game_menu.gd`.

const Habilidades := preload("res://scripts/systems/habilidades.gd")
const AuraDoAmuleto := preload("res://scripts/systems/aura_do_amuleto.gd")
const SOM_MUDAR := "res://assets/sounds/menu_itens/mudar_selecao.mp3"
const SOM_ABA := "res://assets/sounds/menu_itens/sair_menu.mp3"
const SOM_COMPROU := "res://assets/sounds/menu_itens/entrar_super.mp3"
const SOM_NAO := "res://assets/sounds/menu_itens/negacao.mp3"
const SOM_CARGA := "res://assets/sounds/menu_itens/mudar_selecao.mp3"
## Quanto tempo segurando pra comprar, e a espera depois da compra.
const SEGURAR := 0.75
const ESPERA := 0.45
## O tamanho do cartão (menor que a coluna: o "respirar" do escolhido não corta).
const CARTAO := Vector2(520, 80)
## O último nível selado (até a Válvula Rubra do inferno 5).
const COR_SELADO := Color(0.75, 0.16, 0.14)

const SUB_ABAS := ["armas", "poderes", "cogblade", "fisico"]
const ROTULO_SUB := {"armas": "SKILL_SUB_ARMAS", "poderes": "SKILL_SUB_PODERES",
	"cogblade": "SKILL_SUB_COGBLADE", "fisico": "SKILL_SUB_FISICO"}
const COR_SUB := {"armas": Color(1.0, 0.72, 0.3), "poderes": Color(0.72, 0.4, 1.0),
	"cogblade": Color(0.35, 0.9, 1.0), "fisico": Color(0.45, 1.0, 0.5)}
const NOME_FISICO := {"fisico_velocidade": "SKILL_FIS_VELOCIDADE", "fisico_dash": "SKILL_FIS_DASH",
	"fisico_dash_impacto": "SKILL_FIS_DASH_IMPACTO"}
const DESC_FISICO := {"fisico_velocidade": "SKILL_DESC_FIS_VELOCIDADE", "fisico_dash": "SKILL_DESC_FIS_DASH",
	"fisico_dash_impacto": "SKILL_DESC_FIS_DASH_IMPACTO"}

var _sub := 0
var _sel := 0
var _ativo := false
var _t := 0.0
var _itens: Array = []          # ids da sub-aba atual
var _cartoes: Array[PanelContainer] = []

var _abas_box: HBoxContainer
var _abas: Array[Label] = []
var _lista: VBoxContainer
var _nome: Label
var _nivel: Label
var _pips: HBoxContainer
var _efeito: Label
var _desc: Label
var _custo: Label
var _cores: HBoxContainer
var _rusks: Label
var _nivel_geral: Label
var _ajuda: Label
var _vazio: Label
var _detalhe: PanelContainer
## O "melhorou!" que ainda está subindo (some na troca de sub-aba).
var _aviso: Label
## A compra segurada: carga 0..1 do anel, se está segurando, e a espera.
var _carga := 0.0
var _segurando := false
var _espera := 0.0
var _proximo_tique := 0.25
## O anel de carga e o estouro (desenhados por cima do cartão escolhido).
var _anel: Control
var _estouro := 1.0
var _estouro_cor := Color.WHITE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_PASS
	_montar()
	set_process_input(false)
	set_process(false)


func _montar() -> void:
	var raiz := VBoxContainer.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_theme_constant_override("separation", 18)
	add_child(raiz)

	_abas_box = HBoxContainer.new()
	_abas_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_abas_box.add_theme_constant_override("separation", 46)
	raiz.add_child(_abas_box)
	for s in SUB_ABAS:
		var l := Label.new()
		l.text = tr(ROTULO_SUB[s])
		l.add_theme_font_size_override("font_size", 26)
		l.add_theme_constant_override("outline_size", 5)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		_abas_box.add_child(l)
		_abas.append(l)

	var meio := HBoxContainer.new()
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	meio.add_theme_constant_override("separation", 30)
	raiz.add_child(meio)

	var rolagem := ScrollContainer.new()
	rolagem.custom_minimum_size = Vector2(560, 0)
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	meio.add_child(rolagem)
	# folga em volta dos cartões: o escolhido cresce um pouco e não pode cortar
	var folga := MarginContainer.new()
	folga.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for lado in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		folga.add_theme_constant_override(lado, 10)
	rolagem.add_child(folga)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 12)
	folga.add_child(_lista)

	_detalhe = PanelContainer.new()
	_detalhe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meio.add_child(_detalhe)
	var d := VBoxContainer.new()
	d.add_theme_constant_override("separation", 14)
	_detalhe.add_child(d)
	_nome = _rotulo(d, 40, Color.WHITE)
	_nivel = _rotulo(d, 20, Color(0.8, 0.8, 0.85))
	_pips = HBoxContainer.new()
	_pips.add_theme_constant_override("separation", 10)
	d.add_child(_pips)
	_efeito = _rotulo(d, 24, Color(1.0, 0.95, 0.7))
	_desc = _rotulo(d, 22, Color(0.9, 0.9, 0.92))
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cores = HBoxContainer.new()
	_cores.add_theme_constant_override("separation", 12)
	d.add_child(_cores)
	var mola := Control.new()
	mola.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d.add_child(mola)
	_custo = _rotulo(d, 30, Color(1.0, 0.8, 0.35))
	_ajuda = _rotulo(d, 18, Color(0.75, 0.75, 0.8))

	# o nível do Maycow: em negrito, à esquerda, na linha das sub-abas (acima
	# do primeiro cartão — a pistola, na aba ARMAS)
	_nivel_geral = Label.new()
	_nivel_geral.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_nivel_geral.position = Vector2(12, -2)
	_nivel_geral.add_theme_font_size_override("font_size", 28)
	_nivel_geral.add_theme_color_override("font_color", Color(1.0, 0.93, 0.8))
	_nivel_geral.add_theme_constant_override("outline_size", 6)
	_nivel_geral.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	var negrito := FontVariation.new()
	negrito.base_font = get_theme_default_font()
	negrito.variation_embolden = 1.1
	_nivel_geral.add_theme_font_override("font", negrito)
	_nivel_geral.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_nivel_geral)

	_rusks = Label.new()
	_rusks.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_rusks.position = Vector2(-330, -6)
	_rusks.custom_minimum_size = Vector2(320, 0)
	_rusks.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rusks.add_theme_font_size_override("font_size", 24)
	_rusks.add_theme_color_override("font_color", Color(1.0, 0.82, 0.4))
	_rusks.add_theme_constant_override("outline_size", 5)
	_rusks.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	add_child(_rusks)

	_vazio = Label.new()
	_vazio.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vazio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vazio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_vazio.add_theme_font_size_override("font_size", 28)
	_vazio.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	_vazio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vazio)

	_anel = Control.new()
	_anel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_anel.draw.connect(_desenhar_anel)
	add_child(_anel)


func _rotulo(pai: Control, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	pai.add_child(l)
	return l


## A borda na cor da sub-aba é discreta (2026-12-05: estava forte demais):
## meio apagada, fina, e só um fio de brilho em volta do escolhido.
func _estilo(cor: Color, fundo: Color, borda: int) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = fundo
	e.border_color = Color(cor.r, cor.g, cor.b, 0.55 if borda > 1 else cor.a)
	e.set_border_width_all(mini(borda, 2))
	e.set_corner_radius_all(6)
	e.shadow_color = Color(cor.r, cor.g, cor.b, 0.12 if borda > 1 else 0.0)
	e.shadow_size = 5 if borda > 1 else 0
	e.content_margin_left = 22
	e.content_margin_right = 22
	e.content_margin_top = 14
	e.content_margin_bottom = 14
	return e


# ============================================================ abrir e fechar

func ativar() -> void:
	_ativo = true
	set_process_input(true)
	set_process(true)
	_montar_sub(true)


func desativar() -> void:
	_ativo = false
	_segurando = false
	_carga = 0.0
	set_process_input(false)
	set_process(false)


func _itens_da_sub(sub: String) -> Array:
	var ids: Array = []
	# No prólogo a aba fica vazia (2026-12-06): as habilidades só aparecem do Cap. 1 em diante.
	if not SaveManager.prolog_finished:
		return ids
	match sub:
		"armas":
			for a in Habilidades.ARMAS:
				if SaveManager.tem_item(String(a)):
					ids.append("arma_" + String(a))
		"poderes":
			for p in Habilidades.PODERES:
				if SaveManager.poderes_cogblade.has(String(p)):
					ids.append("poder_" + String(p))
		"cogblade":
			if SaveManager.tem_item("cogblade"):
				ids.append("cogblade")
		"fisico":
			ids = ["fisico_velocidade", "fisico_dash", "fisico_dash_impacto"]
	return ids


## Monta os cartões da sub-aba; `animar` = entram pipocando da esquerda.
func _montar_sub(animar: bool) -> void:
	var sub: String = SUB_ABAS[_sub]
	var cor: Color = COR_SUB[sub]
	for i in _abas.size():
		var l := _abas[i]
		var ativa := i == _sub
		l.add_theme_color_override("font_color", COR_SUB[SUB_ABAS[i]] if ativa else Color(0.55, 0.55, 0.6))
		l.scale = Vector2.ONE * (1.15 if ativa else 1.0)
		l.pivot_offset = l.size * 0.5
	if is_instance_valid(_aviso):
		_aviso.queue_free()
	for c in _lista.get_children():
		c.queue_free()
	_cartoes.clear()
	_itens = _itens_da_sub(sub)
	_sel = clampi(_sel, 0, maxi(_itens.size() - 1, 0))
	_vazio.visible = _itens.is_empty()
	_vazio.text = tr("SKILL_VAZIO")
	_detalhe.visible = not _itens.is_empty()
	# borda de 2 px (2026-12-10): a tela é desenhada em 1920x1080 e reduzida pra
	# janela; o fio de 1 px a 60% se misturava com o vizinho e sumia onde o
	# fundo atrás do painel era escuro (o lado esquerdo parecia cortado)
	var estilo_detalhe := _estilo(Color(cor.r, cor.g, cor.b, 0.6), Color(0.04, 0.035, 0.06, 0.92), 1)
	estilo_detalhe.set_border_width_all(2)
	estilo_detalhe.border_color = Color(cor.r, cor.g, cor.b, 0.75)
	_detalhe.add_theme_stylebox_override("panel", estilo_detalhe)
	for i in _itens.size():
		var cartao := _cartao(String(_itens[i]), cor)
		_lista.add_child(cartao)
		_cartoes.append(cartao)
		if animar:
			cartao.modulate.a = 0.0
			var t := create_tween()
			t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			t.tween_interval(0.05 * i)
			t.tween_property(cartao, "modulate:a", 1.0, 0.22)
	_atualizar()


func _cartao(id: String, cor: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = CARTAO
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	p.add_child(h)
	var icone := TextureRect.new()
	icone.custom_minimum_size = Vector2(58, 58)
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var tex := _icone(id)
	if tex:
		icone.texture = tex
	if id.begins_with("poder_"):
		icone.modulate = AuraDoAmuleto.COR_DO_PODER.get(id.trim_prefix("poder_"), Color.WHITE).lerp(Color.WHITE, 0.3)
	elif id == "cogblade":
		var c := Habilidades.cor_da_cogblade()
		icone.modulate = Color.WHITE if c.a <= 0.0 else c.lerp(Color.WHITE, 0.45)
	h.add_child(icone)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	var nome := _rotulo(v, 24, Color.WHITE)
	nome.text = _nome_de(id)
	var pips := HBoxContainer.new()
	pips.name = "pips"
	pips.add_theme_constant_override("separation", 6)
	v.add_child(pips)
	_encher_pips(pips, id, cor, 14)
	var preco := _rotulo(h, 20, Color(1.0, 0.8, 0.35))
	preco.name = "preco"
	preco.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	preco.text = _texto_custo(id, true)
	p.set_meta("id", id)
	return p


## (2026-12-09: "comecei do zero e os itens já estavam com o primeiro nível
## preenchido") O nível 1 é a BASE — os valores de sempre — e não aparece: um
## pip por nível que se COMPRA (`nivel_maximo - 1`), e o save novo começa com
## todos vazios. O pip `i` é o nível `i + 2`.
func _encher_pips(caixa: HBoxContainer, id: String, cor: Color, lado: int) -> void:
	for c in caixa.get_children():
		c.queue_free()
	var n := Habilidades.nivel(id) - 1
	for i in Habilidades.nivel_maximo(id) - 1:
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(lado * 2, lado)
		var e := StyleBoxFlat.new()
		e.set_corner_radius_all(3)
		var cheio := i < n
		var cor_pip := cor
		if id == "cogblade":
			cor_pip = Habilidades.COR_COGBLADE[i + 1]
		e.bg_color = cor_pip if cheio else Color(0.12, 0.12, 0.15)
		e.border_color = cor_pip
		if not cheio and i == n and Habilidades.trancado(id):
			# o último nível, selado até a Válvula Rubra
			e.bg_color = Color(0.08, 0.05, 0.05)
			e.border_color = COR_SELADO
		e.set_border_width_all(2)
		pip.add_theme_stylebox_override("panel", e)
		caixa.add_child(pip)


func _icone(id: String) -> Texture2D:
	var item := ""
	if id.begins_with("arma_"):
		item = id.trim_prefix("arma_")
	elif id == "cogblade":
		item = "cogblade"
	if item != "":
		var caminho := String(SaveManager.item_db.get(item, {}).get("icon_path", ""))
		if caminho != "" and ResourceLoader.exists(caminho):
			return load(caminho)
		return null
	if id.begins_with("poder_"):
		return load(AuraDoAmuleto.icone_atual())
	return null


func _nome_de(id: String) -> String:
	if id.begins_with("arma_") or id == "cogblade":
		var item := "cogblade" if id == "cogblade" else id.trim_prefix("arma_")
		return tr(String(SaveManager.item_db.get(item, {}).get("name_key", item)))
	if id.begins_with("poder_"):
		for p in Eventos.PODERES_COGBLADE:
			if "poder_" + String(p["id"]) == id:
				return tr(String(p["rotulo"]))
	return tr(String(NOME_FISICO.get(id, id)))


func _texto_custo(id: String, curto: bool) -> String:
	var c := Habilidades.custo(id)
	if c < 0:
		return tr("SKILL_MAXIMO")
	if Habilidades.trancado(id):
		return tr("SKILL_SELADO")
	return tr("SKILL_CUSTO") % c if not curto else "%d" % c


## O que o nível de agora faz e o que o próximo fará.
func _texto_efeito(id: String) -> String:
	var n := Habilidades.nivel(id)
	var prox := mini(n + 1, Habilidades.nivel_maximo(id))
	var partes: Array = []
	if id.begins_with("arma_"):
		partes.append(_seta("SKILL_EFEITO_DANO", Habilidades.DANO_ARMA, n, prox, true))
		partes.append(_seta("SKILL_EFEITO_RAPIDEZ", Habilidades.RECARGA_ARMA, n, prox, false))
		# o pente cresce (menos a caçadeira e a Granola, que são fixas)
		var tabela: Array = Habilidades.PENTE.get(id.trim_prefix("arma_"), [])
		if not tabela.is_empty():
			var a := int(tabela[n - 1])
			var b := int(tabela[prox - 1])
			partes.append(("%s  %d" % [tr("SKILL_EFEITO_PENTE"), a]) if n == prox
				else ("%s  %d   ▶   %d" % [tr("SKILL_EFEITO_PENTE"), a, b]))
	elif id.begins_with("poder_"):
		partes.append(_seta("SKILL_EFEITO_DANO", Habilidades.DANO_PODER, n, prox, true))
		partes.append(_seta("SKILL_EFEITO_RAPIDEZ", Habilidades.RAPIDEZ_PODER, n, prox, false))
	elif id == "cogblade":
		partes.append(_seta("SKILL_EFEITO_DANO", Habilidades.DANO_COGBLADE, n, prox, true))
		partes.append(_seta("SKILL_EFEITO_RAPIDEZ", Habilidades.RAPIDEZ_COGBLADE, n, prox, false))
	elif id == "fisico_velocidade":
		partes.append(_seta("SKILL_EFEITO_VELOCIDADE", Habilidades.VELOCIDADE, n, prox, true))
	elif id == "fisico_dash":
		partes.append(_seta("SKILL_EFEITO_ALCANCE", Habilidades.ALCANCE_DASH, n, prox, true))
	elif id == "fisico_dash_impacto":
		partes.append(tr("SKILL_EFEITO_LIBERADO" if n >= 2 else "SKILL_EFEITO_BLOQUEADO"))
	return "\n".join(partes)


## "Dano ×1.35  →  ×1.75" (multiplicador) ou "Rapidez +18%  →  +34%" (tempo).
func _seta(chave: String, tabela: Array, n: int, prox: int, mult: bool) -> String:
	var a := float(tabela[n - 1])
	var b := float(tabela[prox - 1])
	var fa := ("×%.2f" % a) if mult else ("+%d%%" % int(round((1.0 - a) * 100.0)))
	var fb := ("×%.2f" % b) if mult else ("+%d%%" % int(round((1.0 - b) * 100.0)))
	if n == prox:
		return "%s  %s" % [tr(chave), fa]
	return "%s  %s   ▶   %s" % [tr(chave), fa, fb]


func _desc_de(id: String) -> String:
	if id.begins_with("arma_"):
		return tr("SKILL_DESC_ARMA")
	if id.begins_with("poder_"):
		return tr("SKILL_DESC_PODER")
	if id == "cogblade":
		return tr("SKILL_DESC_COGBLADE")
	return tr(String(DESC_FISICO.get(id, "")))


func _atualizar() -> void:
	_rusks.text = tr("SKILL_RUSKS") % SaveManager.iron_rusks
	if is_instance_valid(_nivel_geral):
		_nivel_geral.text = tr("SKILL_NIVEL_GERAL") % Habilidades.nivel_geral()
	var sub: String = SUB_ABAS[_sub]
	var cor: Color = COR_SUB[sub]
	for i in _cartoes.size():
		var sel := i == _sel
		var id := String(_cartoes[i].get_meta("id"))
		var barato := Habilidades.pode_comprar(id)
		var borda := cor if sel else Color(0.3, 0.3, 0.35, 0.7)
		_cartoes[i].add_theme_stylebox_override("panel",
			_estilo(borda, Color(0.07, 0.06, 0.09, 0.95) if sel else Color(0.04, 0.04, 0.05, 0.85), 2 if sel else 1))
		var preco := _cartoes[i].find_child("preco", true, false) as Label
		if preco:
			preco.text = _texto_custo(id, true)
			preco.add_theme_color_override("font_color", COR_SELADO if Habilidades.trancado(id)
				else Color(1.0, 0.8, 0.35) if barato or Habilidades.custo(id) < 0
				else Color(0.6, 0.4, 0.35))
	if _itens.is_empty():
		return
	var id_sel := String(_itens[_sel])
	_nome.text = _nome_de(id_sel)
	_nome.add_theme_color_override("font_color", cor.lerp(Color.WHITE, 0.35))
	# o nível 1 é a base: a conta mostrada começa do zero (ver `_encher_pips`)
	_nivel.text = tr("SKILL_NIVEL") % [Habilidades.nivel(id_sel) - 1, Habilidades.nivel_maximo(id_sel) - 1]
	_encher_pips(_pips, id_sel, cor, 22)
	_efeito.text = _texto_efeito(id_sel)
	_desc.text = _desc_de(id_sel)
	var c := Habilidades.custo(id_sel)
	_custo.text = _texto_custo(id_sel, false)
	_custo.add_theme_color_override("font_color", COR_SELADO if Habilidades.trancado(id_sel)
		else Color(1.0, 0.8, 0.35) if c < 0 or Habilidades.pode_comprar(id_sel)
		else Color(0.85, 0.35, 0.3))
	_ajuda.text = "" if c < 0 else tr("SKILL_SELADO_AJUDA") if Habilidades.trancado(id_sel) \
		else tr("SKILL_MELHORAR_PAD" if GlobalEvents.usando_controle else "SKILL_MELHORAR_KEY")
	# a cogblade mostra as cores de cada nível (a aura que a lâmina veste)
	for x in _cores.get_children():
		x.queue_free()
	_cores.visible = id_sel == "cogblade"
	if id_sel == "cogblade":
		for i in Habilidades.COR_COGBLADE.size():
			var bola := Panel.new()
			bola.custom_minimum_size = Vector2(38, 38)
			var e := StyleBoxFlat.new()
			e.set_corner_radius_all(19)
			var cc: Color = Habilidades.COR_COGBLADE[i]
			e.bg_color = Color(0.25, 0.25, 0.28) if cc.a <= 0.0 else cc
			e.border_color = Color.WHITE if i == Habilidades.nivel("cogblade") - 1 else Color(0, 0, 0, 0.6)
			e.set_border_width_all(3)
			bola.add_theme_stylebox_override("panel", e)
			_cores.add_child(bola)


func _process(delta: float) -> void:
	_t += delta
	_espera = maxf(_espera - delta, 0.0)
	_carregar(delta)
	# o cartão escolhido respira na cor da sub-aba (e encolhe um tico segurando)
	if _sel < _cartoes.size() and is_instance_valid(_cartoes[_sel]):
		var k := 1.0 + 0.012 * sin(_t * 5.0) - 0.03 * _carga
		_cartoes[_sel].pivot_offset = _cartoes[_sel].size * 0.5
		_cartoes[_sel].scale = Vector2.ONE * k
	_anel.queue_redraw()
	if is_instance_valid(_custo) and not _itens.is_empty() and Habilidades.pode_comprar(String(_itens[_sel])):
		_custo.modulate.a = 0.7 + 0.3 * (0.5 + 0.5 * sin(_t * 6.0))


func _input(event: InputEvent) -> void:
	if not _ativo or event is InputEventJoypadMotion:
		return
	# depois de uma compra o menu espera um instante; segurando, só vale soltar
	if _espera > 0.0 or _segurando:
		if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_left") \
				or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up") \
				or event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_left"):
		get_viewport().set_input_as_handled()
		var passo := 1 if event.is_action_pressed("ui_right") else -1
		_sub = (_sub + passo + SUB_ABAS.size()) % SUB_ABAS.size()
		_sel = 0
		_som(SOM_ABA, 0.0, 1.1)
		_montar_sub(true)
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up"):
		get_viewport().set_input_as_handled()
		if _itens.size() < 2:
			return
		var passo2 := 1 if event.is_action_pressed("ui_down") else -1
		_sel = (_sel + passo2 + _itens.size()) % _itens.size()
		_som(SOM_MUDAR, 0.0, 1.0)
		_atualizar()
	elif event.is_action_pressed("ui_accept") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_comecar_a_segurar()


## Apertou o confirmar: se dá pra comprar, começa a encher o anel; se não
## (máximo ou sem rusks), nega na hora.
func _comecar_a_segurar() -> void:
	if _itens.is_empty():
		return
	var id := String(_itens[_sel])
	if Habilidades.custo(id) < 0:
		_som(SOM_NAO, 0.0, 1.0)
		return
	if Habilidades.trancado(id):
		_som(SOM_NAO, 0.0, 1.0)
		_tremer(_custo)
		GlobalUtils.show_center_message("habilidade_selada", tr("SKILL_SELADO_AJUDA"), 20, 2.4)
		return
	if not Habilidades.pode_comprar(id):
		_som(SOM_NAO, 0.0, 1.0)
		_tremer(_custo)
		GlobalUtils.show_center_message("habilidade_sem_rusks", tr("SKILL_SEM_RUSKS"), 20, 1.6)
		return
	_segurando = true
	_proximo_tique = 0.25
	_som(SOM_CARGA, -6.0, 0.8)


## O anel enche enquanto o confirmar está apertado (o controle treme cada vez
## mais, e um tique sobe de tom a cada quarto); soltou, esvazia rápido.
func _carregar(delta: float) -> void:
	if _segurando:
		if not Input.is_action_pressed("ui_accept"):
			_segurando = false
		else:
			_carga = minf(_carga + delta / SEGURAR, 1.0)
			if _carga >= _proximo_tique and _carga < 1.0:
				_som(SOM_CARGA, -6.0, 0.8 + _proximo_tique * 0.8)
				GlobalUtils.vibrate_controller(null, 0.1 + 0.35 * _carga, 0.0, 0.12)
				_proximo_tique += 0.25
			if _carga >= 1.0:
				_segurando = false
				_carga = 0.0
				_comprar()
			return
	if _carga > 0.0:
		_carga = maxf(_carga - delta * 4.0, 0.0)


func _comprar() -> void:
	if _itens.is_empty():
		return
	var id := String(_itens[_sel])
	if Habilidades.custo(id) < 0:
		_som(SOM_NAO, 0.0, 1.0)
		return
	if not Habilidades.comprar(id):
		_som(SOM_NAO, 0.0, 1.0)
		_tremer(_custo)
		GlobalUtils.show_center_message("habilidade_sem_rusks", tr("SKILL_SEM_RUSKS"), 20, 1.6)
		return
	_som(SOM_COMPROU, 0.0, 1.0)
	GlobalUtils.vibrate_controller(null, 0.6, 1.0, 0.28)
	_espera = ESPERA
	_estourar(id)
	var cartao := _cartoes[_sel] if _sel < _cartoes.size() else null
	if cartao:
		var pips := cartao.find_child("pips", true, false) as HBoxContainer
		if pips:
			_encher_pips(pips, id, COR_SUB[SUB_ABAS[_sub]], 14)
	_atualizar()
	# o pip novo pipoca
	# os pips velhos ainda estão na caixa (queue_free): os novos são os do fim
	var i_novo := _pips.get_child_count() - (Habilidades.nivel_maximo(id) - 1) + Habilidades.nivel(id) - 2
	var novo := _pips.get_child(i_novo) as Control if i_novo >= 0 and _pips.get_child_count() > i_novo else null
	if novo:
		novo.pivot_offset = novo.custom_minimum_size * 0.5
		var t := create_tween()
		t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		t.tween_property(novo, "scale", Vector2.ONE, 0.35).from(Vector2.ONE * 2.2).set_trans(Tween.TRANS_BACK)


## Um clarão na cor do upgrade em cima do detalhe, e o texto "melhorou!".
func _estourar(id: String) -> void:
	var cor: Color = COR_SUB[SUB_ABAS[_sub]]
	if id == "cogblade":
		var cc := Habilidades.cor_da_cogblade()
		if cc.a > 0.0:
			cor = cc
	# (o clarão do cartão e do detalhe é desenhado em `_desenhar_anel`, por
	# cima da caixa inteira — um ColorRect dentro do PanelContainer só cobria o
	# miolo, e a borda ficava de fora)
	_estourar_cartao(cor)
	var aviso := Label.new()
	aviso.text = tr("SKILL_COMPROU")
	aviso.add_theme_font_size_override("font_size", 52)
	aviso.add_theme_color_override("font_color", cor.lerp(Color.WHITE, 0.5))
	aviso.add_theme_constant_override("outline_size", 10)
	aviso.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(aviso)
	# no vão vazio da metade de baixo do detalhe, longe da descrição
	aviso.size = Vector2(_detalhe.size.x, 70.0)
	aviso.global_position = _detalhe.global_position + Vector2(0.0, _detalhe.size.y * 0.6)
	if is_instance_valid(_aviso):
		_aviso.queue_free()
	_aviso = aviso
	# o tween é do próprio aviso: se a troca de sub-aba apagar ele antes, morre junto
	var ta := aviso.create_tween().set_parallel(true)
	ta.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	ta.tween_property(aviso, "position:y", aviso.position.y - 70.0, 0.9).set_trans(Tween.TRANS_CUBIC)
	ta.tween_property(aviso, "modulate:a", 0.0, 0.9).set_delay(0.3)
	ta.chain().tween_callback(aviso.queue_free)


## O cartão comprado: acende na cor, dá um soco de escala e solta uma onda com
## faíscas a partir do anel.
func _estourar_cartao(cor: Color) -> void:
	if _sel >= _cartoes.size() or not is_instance_valid(_cartoes[_sel]):
		return
	var cartao := _cartoes[_sel]
	cartao.modulate = Color(1.6, 1.6, 1.6)
	var tc := cartao.create_tween()
	tc.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tc.tween_property(cartao, "modulate", Color.WHITE, 0.35)
	_estouro_cor = cor
	var te := create_tween()
	te.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	te.tween_property(self, "_estouro", 1.0, 0.5).from(0.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Onde o anel fica: na ponta direita do cartão escolhido (em cima do preço).
func _centro_do_anel() -> Vector2:
	if _sel >= _cartoes.size() or not is_instance_valid(_cartoes[_sel]):
		return Vector2(-1000, -1000)
	var c := _cartoes[_sel]
	var r := c.get_global_rect()
	return (r.position + Vector2(r.size.x - 46.0, r.size.y * 0.5)) - get_global_rect().position


func _desenhar_anel() -> void:
	if _itens.is_empty():
		return
	var centro := _centro_do_anel()
	var cor: Color = COR_SUB[SUB_ABAS[_sub]]
	var raio := 27.0
	if _carga > 0.0:
		_anel.draw_circle(centro, raio + 4.0, Color(0.03, 0.03, 0.04, 0.92 * minf(_carga * 4.0, 1.0)))
		_anel.draw_arc(centro, raio, 0.0, TAU, 48, Color(1, 1, 1, 0.12), 5.0, true)
		_anel.draw_arc(centro, raio, -PI * 0.5, -PI * 0.5 + TAU * _carga, 48, cor.lerp(Color.WHITE, _carga * 0.4), 5.0, true)
		# a ponta do arco brilha
		var ang := -PI * 0.5 + TAU * _carga
		_anel.draw_circle(centro + Vector2(cos(ang), sin(ang)) * raio, 4.5, Color(1, 1, 1, 0.9))
		var fonte := get_theme_default_font()
		_anel.draw_string(fonte, centro + Vector2(-raio, 7.0), "%d%%" % int(_carga * 100.0),
			HORIZONTAL_ALIGNMENT_CENTER, raio * 2.0, 17, Color(1, 1, 1, 0.9))
	if _estouro < 1.0:
		var a := 1.0 - _estouro
		var base := get_global_rect().position
		if _sel < _cartoes.size() and is_instance_valid(_cartoes[_sel]):
			var rc := _cartoes[_sel].get_global_rect()
			_anel.draw_rect(Rect2(rc.position - base, rc.size), Color(_estouro_cor.r, _estouro_cor.g, _estouro_cor.b, 0.5 * a * a))
		var rd := _detalhe.get_global_rect()
		_anel.draw_rect(Rect2(rd.position - base, rd.size), Color(_estouro_cor.r, _estouro_cor.g, _estouro_cor.b, 0.22 * a * a))
		_anel.draw_arc(centro, raio + 70.0 * _estouro, 0.0, TAU, 64,
			Color(_estouro_cor.r, _estouro_cor.g, _estouro_cor.b, a), 4.0 * a + 1.0, true)
		for i in 10:
			var ang2 := TAU * i / 10.0 + 0.3
			var dir := Vector2(cos(ang2), sin(ang2))
			var p0 := centro + dir * (raio + 10.0 + 60.0 * _estouro)
			_anel.draw_line(p0, p0 + dir * 14.0 * a, Color(_estouro_cor.lerp(Color.WHITE, 0.5), a), 3.0, true)


func _tremer(c: Control) -> void:
	var x0 := c.position.x
	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	for i in 4:
		t.tween_property(c, "position:x", x0 + (8.0 if i % 2 == 0 else -8.0), 0.04)
	t.tween_property(c, "position:x", x0, 0.04)


func _som(caminho: String, volume: float, tom: float) -> void:
	if not ResourceLoader.exists(caminho):
		return
	var a := AudioStreamPlayer.new()
	a.stream = load(caminho)
	a.volume_db = volume
	a.pitch_scale = tom
	a.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(a)
	a.play()
	a.finished.connect(a.queue_free)
