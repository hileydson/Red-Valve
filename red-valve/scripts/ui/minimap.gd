extends CanvasLayer
## Minimapa no canto superior esquerdo, girando com o player.
##
## Existe no stage_1 e no interior da igreja, e só aparece no gameplay com o
## Maycow normal. O mapa em tamanho grande é outra coisa: fica na aba MAPA do
## menu do jogo (scenes/ui/mapa_painel.tscn).
##
## A textura é assada a partir dos DADOS — da cidade em
## tools/blender/citygen/textures/make_minimap.py, da igreja em
## tools/godot/igreja/make_mapa_igreja.py — e não é um render da cena: fica
## legível a 190 px, não depende da hora do dia nem da iluminação, e regerar
## custa dois segundos. No caso da igreja tem um motivo a mais: é um interior
## com teto, e uma câmera de cima só veria a abóbada.
##
## Nos INTERIORES a prancha começa apagada e vai acendendo conforme o jogador
## anda: quem guarda o que já foi descoberto é o `MapaNevoa`, e este nó é quem
## o alimenta — ele já tem a posição do player a cada quadro. Planta sem bloco
## `nevoa` no JSON (o mapa da cidade) nasce toda acesa, como sempre foi.
##
## O grupo "mapa_cidade" é como o menu descobre que esta fase tem mapa — e,
## desde o mapa do interior da igreja, também QUAL mapa. Este nó é o perfil de
## mapa da cena: o JSON, a textura e as faixas de zoom saem daqui, e a aba MAPA
## do menu pergunta a ele. Cena com mapa próprio é só instanciar uma variante
## desta cena lá dentro (ver `scenes/ui/minimap_igreja.tscn`).

## Dados do recorte e os pontos de interesse. A cena da cidade fica com o
## padrão; o interior da igreja aponta para o mapa dele.
@export_file("*.json") var dados_json: String = MapaDados.CAMINHO
## Textura do mapa. Vazio = a que já está no material da cena.
@export var textura_mapa: Texture2D = null

## Diâmetro, em metros de mundo, do que cabe dentro do círculo.
@export var alcance_m: float = 130.0
## Lado do minimapa em pixels.
@export var tamanho_px: float = 190.0
## Distância até o canto da tela.
@export var margem_px: Vector2 = Vector2(26.0, 26.0)
## Suavização do giro. 0 = acompanha na hora.
@export var suavidade: float = 12.0
## Mostrar os pontos de interesse também no minimapa (sem rótulo).
@export var pontos_no_minimapa: bool = true
## O mapa só existe para o Maycow normal (o padrão: cidade e prédios). Os
## infernos são jogados com o parasita e desligam isto — sem isso o minimapa e
## a aba MAPA deles nunca apareceriam.
@export var so_maycow_normal: bool = true

@export_group("Prédio de dois andares")
## Planta do andar de cima. Vazio = esta cena tem um andar só, e nada disto
## roda. Preenchido, o mapa TROCA sozinho quando o jogador muda de andar.
##
## São duas plantas e não uma porque os dois andares do hospital são andares
## inteiros, 56 x 68 m um em cima do outro, com plantas diferentes —
## sobrepostos com hachura (o truque das galerias da igreja) viram rabisco.
@export_file("*.json") var dados_json_andar_2: String = ""
@export var textura_mapa_andar_2: Texture2D = null
## Altura de mundo a partir da qual o jogador está no andar de cima.
@export var altura_andar_2: float = 2.10

@export_group("Aba MAPA do menu")
## Altura da janela visível, em metros, nos extremos do zoom do painel grande.
## Ficam aqui, e não no painel, porque dependem do mapa: 80 m é zoom fechado
## numa cidade de 680 m e é a igreja inteira dentro da tela.
@export var zoom_min_m: float = 80.0
@export var zoom_max_m: float = 560.0
@export var zoom_inicial_m: float = 260.0
## Espaçamento da grade do painel, em metros.
@export var grade_m: float = 100.0

const COR_TIPO := {
	"marco": Color(0.55, 0.86, 0.70),
	"local": Color(0.95, 0.62, 0.30),
	"casa": Color(0.62, 0.80, 0.96),
	"sala": Color(0.80, 0.77, 0.64),
	# gente que ficou num lugar (o Jonny deixado no hospital): vermelho de
	# ferido, que nenhum outro tipo usa
	"pessoa": Color(0.95, 0.38, 0.36),
}
const COR_PADRAO := Color(0.85, 0.85, 0.85)
const MarcaSaida := preload("res://scripts/ui/marca_saida.gd")
const COR_SAIDA := Color(0.25, 0.95, 0.45)
## Amarelo de interrogação: nenhum tipo de ponto usa esta cor, então "amarelo"
## passa a significar "tem coisa aqui e o jogo não vai dizer o quê".
const COR_INTERROGACAO := Color(1.0, 0.86, 0.25)
## "?" de ITEM (bala, seringa...): branco translúcido, sutil — só pra dizer
## que vale procurar por ali. Arma e poder da cogblade usam o amarelo.
const COR_ITEM := Color(1.0, 1.0, 1.0, 0.45)

@onready var _raiz: Control = $Raiz
@onready var _mini: ColorRect = $Raiz/Mapa
@onready var _marcas: Control = $Raiz/Marcadores
@onready var _seta: Polygon2D = $Raiz/Seta

var _dados: MapaDados
var _mat: ShaderMaterial
var _player: Node3D = null
var _giro: float = 0.0
## Prancha em uso. Guardo a do térreo à parte porque `dados_json` e
## `textura_mapa` são REESCRITOS ao trocar de andar: é por eles que a aba MAPA
## do menu pergunta qual mapa esta cena está mostrando agora (ver
## `MapaDados.caminho_da_cena`), então eles têm de apontar para o andar atual.
var _json_terreo: String = ""
var _textura_terreo: Texture2D = null
var _no_andar_2: bool = false
## A descoberta desta prancha, ou null quando a planta não tem névoa.
var _nevoa: MapaNevoa = null
## A textura que veio na cena (a da cidade), pra voltar a ela depois de uma
## prancha emprestada (`usar_prancha`).
var _textura_cena: Texture2D = null
## Prancha emprestada em uso (a floresta do Capítulo 3), "" = a da cena.
var _emprestada: String = ""


func _ready() -> void:
	# PROCESS_MODE_ALWAYS: sem isto o `_process` para junto com a árvore
	# quando o jogo pausa, e o minimapa ficaria congelado por cima do menu em
	# vez de sumir.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dados = MapaDados.new(dados_json)
	if not _dados.ok:
		visible = false
		set_process(false)
		return
	# duplicate(): o ShaderMaterial é sub-recurso da cena base, e a variante da
	# igreja é uma INSTÂNCIA dela. Sem a cópia, trocar a textura aqui trocaria
	# também a do minimapa da cidade — as duas usariam o mesmo material.
	_mat = (_mini.material as ShaderMaterial).duplicate() as ShaderMaterial
	_mini.material = _mat
	if textura_mapa:
		_mat.set_shader_parameter("mapa", textura_mapa)
	_raiz.position = margem_px
	_raiz.size = Vector2(tamanho_px, tamanho_px)
	_mini.position = Vector2.ZERO
	_mini.size = _raiz.size
	_seta.position = _raiz.size * 0.5
	_mat.set_shader_parameter("raio_uv", (alcance_m * 0.5) / _dados.tam)
	_json_terreo = dados_json
	_textura_terreo = textura_mapa
	_textura_cena = _mat.get_shader_parameter("mapa")
	_ligar_nevoa()
	_criar_marcadores()
	visible = false


## Sair da fase grava o que foi descoberto.
##
## Aqui, e não na porta de cada prédio: é o mesmo caminho para a igreja, para
## a escola, para o porão e para os dois andares do hospital, e vale também
## para quem sai por onde ninguém planejou. `gravar_mapas` não mexe no
## checkpoint — ele só carimba o mapa no arquivo que já existe.
func _exit_tree() -> void:
	if _nevoa != null and MapaNevoa.ha_novidade():
		SaveManager.gravar_mapas()


## Liga o shader na máscara desta prancha. Chamado no _ready e a cada troca
## de andar: cada prancha tem a SUA máscara, senão descobrir o térreo
## acenderia o segundo andar do hospital de brinde.
func _ligar_nevoa() -> void:
	_nevoa = MapaNevoa.para(_dados, dados_json)
	_mat.set_shader_parameter("nevoa_ligada", _nevoa != null)
	if _nevoa != null:
		_mat.set_shader_parameter("nevoa", _nevoa.tex)


## Losango sem rótulo: nome escrito não cabe em 190 px. A exceção é a
## interrogação, que é um caractere só e cabe — e que, aliás, É o rótulo: o
## ponto existe justamente para não dizer o que tem lá.
##
## Os pontos VIVOS (`ponto_no_mapa.gd` — o Jonny deixado no hospital) entram
## mesmo com `pontos_no_minimapa` desligado: sao poucos e sao exatamente o que
## o jogador precisa achar de volta.
func _criar_marcadores() -> void:
	var pontos: Array = MapaDados.pontos_vivos(get_tree(), dados_json)
	if pontos_no_minimapa:
		pontos = _dados.pontos + pontos
	else:
		# a SAÍDA entra sempre (2026-12-06: no minimapa da escola, que esconde
		# os pontos fixos, não havia marca nenhuma de por onde sair)
		for fixo in _dados.pontos:
			if String(fixo.get("tipo", "")) == "saida":
				pontos.append(fixo)
	_marcas.visible = not pontos.is_empty()
	for p in pontos:
		var no := Control.new()
		no.mouse_filter = Control.MOUSE_FILTER_IGNORE
		no.set_meta("mundo", Vector2(float(p["x"]), float(p["z"])))
		no.set_meta("ponto", p)
		var tipo := String(p.get("tipo", ""))
		if tipo == "interrogacao" or tipo == "item":
			no.add_child(_interrogacao(20 if tipo == "interrogacao" else 15,
				COR_INTERROGACAO if tipo == "interrogacao" else COR_ITEM))
			_marcas.add_child(no)
			continue
		if tipo == "saida":
			# a saída: disco verde com seta e anel pulsando, e "SAÍDA" escrito
			# do lado — como no mapa do menu (ver mapa_painel), só que menor
			no.add_child(MarcaSaida.desenhar(9.0, COR_SAIDA, true))
			var lb := Label.new()
			lb.text = tr("MAP_SAIDA_CURTA")
			lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lb.position = Vector2(12.0, -10.0)
			lb.add_theme_font_size_override("font_size", 12)
			lb.add_theme_color_override("font_color", COR_SAIDA)
			lb.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
			lb.add_theme_constant_override("outline_size", 5)
			no.add_child(lb)
			_marcas.add_child(no)
			continue
		var cor: Color = COR_TIPO.get(tipo, COR_PADRAO)
		# gente (o Jonny) um pouco maior: e' o ponto que se vem buscar
		var r := 5.0 if tipo == "pessoa" else 3.5
		var losango := Polygon2D.new()
		losango.polygon = PackedVector2Array([
			Vector2(0, -r), Vector2(r, 0), Vector2(0, r), Vector2(-r, 0)])
		losango.color = cor
		no.add_child(losango)
		var borda := Line2D.new()
		borda.points = PackedVector2Array([
			Vector2(0, -r), Vector2(r, 0), Vector2(0, r),
			Vector2(-r, 0), Vector2(0, -r)])
		borda.width = 1.4
		borda.default_color = Color(0.05, 0.05, 0.05, 0.85)
		no.add_child(borda)
		_marcas.add_child(no)


## Um ponto vivo entrou ou saiu (o Jonny deixado no chao, pego de volta):
## refaz os marcadores desta prancha na hora.
func atualizar_pontos_vivos() -> void:
	if _dados == null or not is_instance_valid(_marcas):
		return
	for velho in _marcas.get_children():
		_marcas.remove_child(velho)
		velho.queue_free()
	_criar_marcadores()


## O "?" propriamente dito. Label e não Polygon2D: o contorno grosso é o que
## faz o caractere sobreviver por cima do piso claro da planta, e desenhar a
## curva do "?" à mão em polígono seria trabalho para um resultado pior.
##
## `position` negativo e não `anchors`: um Label solto dentro de um Control de
## tamanho zero não tem retângulo para se ancorar, então o jeito de centrá-lo
## no ponto é descontar metade do próprio tamanho.
static func _interrogacao(tamanho: int, cor: Color = COR_INTERROGACAO) -> Label:
	var lb := Label.new()
	lb.text = "?"
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lb.add_theme_font_size_override("font_size", tamanho)
	lb.add_theme_color_override("font_color", cor)
	lb.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02, cor.a))
	lb.add_theme_constant_override("outline_size", max(4, tamanho / 3))
	lb.position = Vector2(-tamanho * 0.28, -tamanho * 0.78)
	return lb


func _process(delta: float) -> void:
	if get_tree().paused or not MapaDados.disponivel(get_tree()):
		visible = false
		return

	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
		if _player == null:
			visible = false
			return

	var p := _player.global_position
	_ver_andar(p.y)
	if _nevoa != null:
		_nevoa.visitar(p.x, p.z)
	var uv := _dados.uv(p.x, p.z)

	# -rotation.y, e não +. Um nó com rotation.y = θ olha para
	# (-sen θ, 0, -cos θ). Para essa direção cair em CIMA na tela, a matriz
	# que gira a amostragem tem de ser a inversa — ou seja, ângulo -θ.
	var alvo := -_player.global_rotation.y
	if suavidade > 0.0:
		_giro = lerp_angle(_giro, alvo, clampf(delta * suavidade, 0.0, 1.0))
	else:
		_giro = alvo

	_mat.set_shader_parameter("centro_uv", uv)
	_mat.set_shader_parameter("giro", _giro)
	_pos_marcas(uv)
	_abaixo_da_cogblade()
	visible = true


## O medidor da cogblade (o parasita do Capítulo 5) mora no mesmo canto: com
## ele na tela o minimapa desce pra baixo dele; sem ele, fica no alto (os
## infernos tinham a margem de 162 px fixa e o círculo caía em cima do
## objetivo com o Maycow normal — 2026-12-04).
func _abaixo_da_cogblade() -> void:
	var topo := margem_px.y
	var cog = _player.get("cogblade_hud")
	if cog is Control and is_instance_valid(cog) and (cog as Control).is_visible_in_tree():
		var c := cog as Control
		topo = maxf(topo, c.global_position.y + c.size.y * c.scale.y + 14.0)
	_raiz.position = Vector2(margem_px.x, topo)


## Onde o minimapa acaba (em px de tela): o objetivo vai logo abaixo.
func base_px() -> float:
	return _raiz.position.y + _raiz.size.y


## Em que andar o jogador está, e troca a prancha quando ele muda.
##
## Pela ALTURA e não por sinal do elevador: assim vale para qualquer forma de
## mudar de andar que venha a existir depois (escada, buraco no piso, queda), e
## um save carregado no andar de cima já abre com o mapa certo.
func _ver_andar(y: float) -> void:
	if dados_json_andar_2 == "" or _emprestada != "":
		return
	var cima: bool = y >= altura_andar_2
	if cima == _no_andar_2:
		return
	_no_andar_2 = cima
	_trocar_prancha(
		dados_json_andar_2 if cima else _json_terreo,
		textura_mapa_andar_2 if cima else _textura_terreo)


func _trocar_prancha(caminho: String, textura: Texture2D) -> void:
	var novos := MapaDados.new(caminho)
	if not novos.ok:
		return
	_dados = novos
	# reescreve os exports: é por eles que a aba MAPA do menu descobre qual
	# prancha mostrar, e ela lê isto quando o jogador abre o menu
	dados_json = caminho
	if textura:
		textura_mapa = textura
		_mat.set_shader_parameter("mapa", textura)
	_mat.set_shader_parameter("raio_uv", (alcance_m * 0.5) / _dados.tam)
	_ligar_nevoa()
	# remove_child ANTES do queue_free: o queue_free só apaga no fim do quadro,
	# e até lá os marcadores do andar velho continuariam na lista que
	# `_pos_marcas` percorre — o mapa de cima abriria com os pontos de baixo.
	for velho in _marcas.get_children():
		_marcas.remove_child(velho)
		velho.queue_free()
	_criar_marcadores()


## Troca a prancha por uma que não é desta cena — a FLORESTA do Capítulo 3,
## que fica além da borda do mapa da cidade e tem a textura desenhada em
## runtime (`mapa_da_floresta.gd`). `caminho` vazio volta à prancha da cena.
## A aba MAPA do menu acompanha sozinha: ela lê `dados_json`/`textura_mapa`.
func usar_prancha(caminho: String, textura: Texture2D = null) -> void:
	if _dados == null or caminho == _emprestada:
		return
	_emprestada = caminho
	if caminho == "":
		_no_andar_2 = false
		textura_mapa = _textura_terreo
		_trocar_prancha(_json_terreo, _textura_terreo if _textura_terreo else _textura_cena)
		textura_mapa = _textura_terreo
		return
	_trocar_prancha(caminho, textura)


func _pos_marcas(centro: Vector2) -> void:
	if _marcas.get_child_count() == 0:
		return
	var raio_uv: float = (alcance_m * 0.5) / _dados.tam
	var meio := _raiz.size * 0.5
	# inversa do shader: p = R(-giro) · (uv - centro) / raio
	var s := sin(-_giro)
	var c := cos(-_giro)
	for no in _marcas.get_children():
		# a cada quadro, e não uma vez só: a interrogação da lanterna some no
		# mesmo instante em que ela é pega, sem sair e voltar para a cena.
		# Com névoa, a pergunta passa por ela: ponto em cima de planta
		# apagada entregaria justo o que ainda não foi descoberto.
		if not _ponto_visivel(no.get_meta("ponto", {})):
			no.visible = false
			continue
		var m: Vector2 = no.get_meta("mundo")
		var d := (_dados.uv(m.x, m.y) - centro) / raio_uv
		var q := Vector2(d.x * c - d.y * s, d.x * s + d.y * c)
		if q.length() > 0.94:
			# o "?" amarelo (para onde ir, arma, poder) e a SAÍDA nao somem
			# longe: ficam presos na borda, apontando a direcao. O resto some.
			var ponto: Dictionary = no.get_meta("ponto", {})
			if not String(ponto.get("tipo", "")) in ["interrogacao", "saida"]:
				no.visible = false
				continue
			q = q.normalized() * 0.94
		no.visible = true
		no.position = meio + q * meio


func _ponto_visivel(ponto: Dictionary) -> bool:
	if _nevoa != null:
		return _nevoa.ponto_visivel(ponto)
	return MapaDados.ponto_visivel(ponto)
