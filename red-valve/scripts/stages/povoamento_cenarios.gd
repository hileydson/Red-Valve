extends RefCounted

## O QUE CADA CENÁRIO ABERTO TEM ESPALHADO: itens, lekrosos e inimigos comuns.
##
## Os infernos e o cemitério são gerados por script (`tools/godot/*`): nó posto
## à mão no .tscn some na próxima geração. Por isso o conteúdo mora aqui, e quem
## chama é o script da cena (`inferno.gd` no `_preparar`, que vale pros quatro
## infernos, e `cemiterio.gd`).
##
## - ITENS: os de `municao_espalhada.gd` (pega uma vez, some pra sempre; a bala
##   da MK3 vem em caixa de 18, um pente), com
##   `raio_sempre`: o y da entrada é ~2 m acima do navmesh e o item desce por
##   raio até o chão (ou o que estiver em cima dele). Ficam na BEIRA do
##   caminho, ~1 m pra dentro dela (encostados na pedra, no muro, na grade),
##   e longe dos portais (a sucção levaria o Maycow antes de ele pegar).
## - LEKROSOS: os de `lekrosos_postos.gd` (morto não volta, ferido volta como
##   ficou), cada um num marcador `enemies/enemy_N` do cenário.
## - INIMIGOS COMUNS (zumbi, vizinho, Cobalt Husker, Shadow Seraph, Shadow
##   Rock): também num marcador `enemies/enemy_N`. Esses nascem de novo a cada
##   visita, como os da cidade.
##
## Quem chega só pra uma cutscene (o prólogo passa pelo inferno 2) não ganha
## nada disto: o `inferno.gd` pergunta `_visita_de_cutscene()` antes.
##
## Os pontos saíram do navmesh de cada cena (beira da maior ilha), e os dos
## infernos 3 e 4 respeitam as linhas pedidas no mapa com grade (inferno 3:
## 40 m por linha a partir de z -440; inferno 4: 25 m a partir de z -400).

const Municao := preload("res://scripts/stages/escola/municao_espalhada.gd")
const LekrososPostos := preload("res://scripts/enemies/lekrosos/lekrosos_postos.gd")
## Os pontos tirados do navmesh (2026-12-07): itens puxados da beira, os
## extras espalhados pelo mapa todo e os inimigos longe dos cantos.
const Pontos := preload("res://scripts/stages/infernos_pontos.gd")

const CENAS_INIMIGO := {
	"zumbi": "res://scenes/enemies/zombie_1.tscn",
	"vizinho": "res://scenes/enemies/folded_neighbor.tscn",
	"cobalt": "res://scenes/enemies/the_cobalt_husker.tscn",
	"seraph": "res://scenes/enemies/shadow_seraph.tscn",
	"rock": "res://scenes/enemies/shadow_rock.tscn",
	"bizentty": "res://scenes/enemies/criaturas/bizentty.tscn",
	"rukist": "res://scenes/enemies/criaturas/rukist.tscn",
	"barat": "res://scenes/enemies/criaturas/barat.tscn",
	"brutoy": "res://scenes/enemies/criaturas/brutoy.tscn",
	"taran": "res://scenes/enemies/criaturas/taran.tscn",
}
## Teto da distância em que o inimigo posto percebe o Maycow: o Cobalt vem com
## 50 m e, no inferno 2, puxaria meia espiral de uma vez.
const PERCEPCAO_MAXIMA := 30.0

const ITENS_INFERNO_3 := [
	["inferno_3_municao_1", Vector3(-6.10, 3.10, 378.75), 5],
	["inferno_3_mk3_municao_1", Vector3(-11.40, 6.89, -61.25), 18, "mk3_municao"],
	["inferno_3_municao_3", Vector3(8.90, 16.20, -221.25), 5],
	["inferno_3_seringa_1", Vector3(-1.40, 3.90, 338.75), 1, "seringa"],
	["inferno_3_seringa_2", Vector3(-1.10, 8.03, -141.25), 1, "seringa"],
	["inferno_3_seringa_magia_1", Vector3(-8.90, 5.60, 138.75), 1, "seringa_magia"],
	["inferno_3_seringa_magia_2", Vector3(28.90, 5.00, 236.25), 1, "seringa_magia"],
]

const LEKROSOS_INFERNO_3 := [
	["inferno_3_lekroso_1", "lekroso_5", Vector3(-11.25, 3.62, 381.25)],
	["inferno_3_lekroso_30", "lekroso_6", Vector3(12.50, 24.27, -277.50)],
	["inferno_3_lekroso_15", "lekroso_7", Vector3(-5.00, 5.78, 55.00)],
	["inferno_3_lekroso_23", "lekroso_1", Vector3(-6.25, 8.61, -133.75)],
	["inferno_3_lekroso_9", "lekroso_2", Vector3(-2.50, 5.59, 197.50)],
]

const ITENS_INFERNO_4 := [
	["inferno_4_municao_1", Vector3(31.40, 22.31, -238.75), 5],
	["inferno_4_mk3_municao_1", Vector3(8.75, 38.35, -63.60), 18, "mk3_municao"],
	["inferno_4_municao_3", Vector3(31.40, 13.66, 61.25), 5],
	["inferno_4_seringa_1", Vector3(18.75, 35.60, -56.40), 1, "seringa"],
	["inferno_4_seringa_magia_1", Vector3(23.75, 44.66, -151.10), 1, "seringa_magia"],
	["inferno_4_seringa_magia_2", Vector3(26.25, 4.80, 121.40), 1, "seringa_magia"],
]

const LEKROSOS_INFERNO_4 := [
	["inferno_4_lekroso_2", "lekroso_3", Vector3(36.25, 7.07, 106.25)],
	["inferno_4_lekroso_17", "lekroso_4", Vector3(18.75, 18.22, -261.25)],
	["inferno_4_lekroso_9", "lekroso_5", Vector3(3.75, 42.41, -76.25)],
	["inferno_4_lekroso_14", "lekroso_6", Vector3(26.25, 42.88, -166.25)],
	# a subida da escada até o mirante (2026-12-06), entre a MK3 e a seringa
	["inferno_4_lekroso_subida_1", "lekroso_7", Vector3(11.62, 37.20, -60.00)],
	["inferno_4_lekroso_subida_2", "lekroso_1", Vector3(21.31, 32.50, -45.68)],
]

const ITENS_INFERNO_1 := [
	["inferno_municao_1", Vector3(41.25, 1.19, 386.40), 5],
	["inferno_shotgun_municao_1", Vector3(33.90, 3.35, -388.75), 2, "shotgun_municao"],
	["inferno_foguete_1", Vector3(71.40, 5.00, -1.25), 1, "foguete"],
	["inferno_seringa_magia_1", Vector3(-76.40, 3.55, -181.25), 1, "seringa_magia"],
	["inferno_seringa_1", Vector3(-46.40, -1.18, 183.75), 1, "seringa"],
	["inferno_mk3_municao_1", Vector3(21.40, 1.00, -261.25), 18, "mk3_municao"],
	["inferno_shotgun_municao_2", Vector3(26.25, 5.77, -113.90), 2, "shotgun_municao"],
	["inferno_foguete_2", Vector3(-33.75, 1.70, 63.60), 1, "foguete"],
	["inferno_seringa_magia_2", Vector3(38.90, -1.32, 266.25), 1, "seringa_magia"],
	["inferno_seringa_2", Vector3(-51.40, -1.75, 278.75), 1, "seringa"],
]

const LEKROSOS_INFERNO_1 := [
	["inferno_lekroso_32", "lekroso_7", Vector3(25.00, 2.56, -345.00)],
	["inferno_lekroso_11", "lekroso_1", Vector3(-45.00, -0.75, 135.00)],
]

const INIMIGOS_INFERNO_1 := [
	["zumbi", "enemy_3"],
	["vizinho", "enemy_18"],
	["cobalt", "enemy_23"],
	["seraph", "enemy_28"],
	["rock", "enemy_8"],
]

const ITENS_INFERNO_2 := [
	["inferno_2_municao_1", Vector3(-6.40, 34.02, 196.25), 5],
	["inferno_2_shotgun_municao_1", Vector3(26.25, 22.20, -141.40), 2, "shotgun_municao"],
	["inferno_2_foguete_1", Vector3(148.75, 27.87, 38.90), 1, "foguete"],
	["inferno_2_seringa_magia_1", Vector3(-123.90, 14.39, 13.75), 1, "seringa_magia"],
	["inferno_2_seringa_1", Vector3(-88.90, 19.56, -103.75), 1, "seringa"],
	["inferno_2_mk3_municao_1", Vector3(41.10, 9.35, 86.25), 18, "mk3_municao"],
	["inferno_2_shotgun_municao_2", Vector3(118.90, 23.80, -73.75), 2, "shotgun_municao"],
	["inferno_2_foguete_2", Vector3(-63.75, 12.12, 98.90), 1, "foguete"],
	["inferno_2_seringa_magia_2", Vector3(-13.75, -1.12, -71.10), 1, "seringa_magia"],
	["inferno_2_seringa_2", Vector3(83.60, 4.26, -3.75), 1, "seringa"],
]

const LEKROSOS_INFERNO_2 := [
	["inferno_2_lekroso_20", "lekroso_2", Vector3(-15.00, 21.77, -135.00)],
	["inferno_2_lekroso_16", "lekroso_3", Vector3(92.50, 23.76, -102.50)],
	["inferno_2_lekroso_39", "lekroso_4", Vector3(87.50, 4.82, -12.50)],
	["inferno_2_lekroso_35", "lekroso_5", Vector3(57.50, 9.28, 77.50)],
]

const INIMIGOS_INFERNO_2 := [
	["zumbi", "enemy_1"],
	["vizinho", "enemy_10"],
	["cobalt", "enemy_27"],
	["seraph", "enemy_24"],
	["zumbi", "enemy_6"],
	["rock", "enemy_31"],
	["vizinho", "enemy_45"],
	["cobalt", "enemy_18"],
	["zumbi", "enemy_12"],
	["seraph", "enemy_3"],
]

## Três foguetes da Granola, um em cada canto do campo de túmulos, encostados
## numa lápide (longe da praça do meio, onde é a luta com a Drizzi). Valem a
## qualquer hora, com ou sem a Granola no inventário.
const ITENS_CEMITERIO := [
	["cemiterio_foguete_1", Vector3(-39.90, 2.00, 39.50), 1, "foguete"],
	["cemiterio_foguete_2", Vector3(45.50, 2.00, 25.90), 1, "foguete"],
	["cemiterio_foguete_3", Vector3(-30.50, 2.00, -45.10), 1, "foguete"],
]

## Os lekrosos do cemitério só aparecem depois da Drizzi: no campo de túmulos,
## longe do portão (z 59,6), da porta da capela e do púlpito do meio. Quem os
## põe é `lekrosos_pos_chefe` (no `_preparar` do cemitério e na hora em que a
## Drizzi cai).
const LEKROSOS_CEMITERIO := [
	["cemiterio_lekroso_1", "lekroso_6", Vector3(-40.40, 2.50, 15.50)],
	["cemiterio_lekroso_2", "lekroso_7", Vector3(38.60, 2.50, -14.50)],
	["cemiterio_lekroso_3", "lekroso_1", Vector3(-18.60, 2.50, -32.50)],
	["cemiterio_lekroso_4", "lekroso_2", Vector3(24.50, 2.50, 29.40)],
]


## CAPÍTULO 4 (2026-12-04: "bem mais inimigos pelo caminho"): os inimigos do
## capítulo (vizinho, Cobalt, Shadow Rock) nos marcadores do caminho dos
## infernos 3 e 4 — longe dos postos dos lekrosos. Só no Capítulo 4.
const INIMIGOS_INFERNO_3_CAP4 := [
	["vizinho", "enemy_4"], ["cobalt", "enemy_6"], ["rock", "enemy_8"],
	["vizinho", "enemy_10"], ["cobalt", "enemy_13"], ["rock", "enemy_16"],
	["vizinho", "enemy_18"], ["cobalt", "enemy_20"], ["vizinho", "enemy_22"],
	["rock", "enemy_24"], ["cobalt", "enemy_26"], ["vizinho", "enemy_28"],
]
const INIMIGOS_INFERNO_4_CAP4 := [
	["vizinho", "enemy_2"], ["cobalt", "enemy_4"], ["rock", "enemy_6"],
	["vizinho", "enemy_8"], ["cobalt", "enemy_10"], ["rock", "enemy_12"],
	["vizinho", "enemy_14"], ["cobalt", "enemy_16"], ["vizinho", "enemy_18"],
]
## A CRIATURA DO CAPÍTULO (2026-12-05): a lista de inimigos de cada capítulo
## vale pra cidade e pros infernos 1 e 2 — ambiente fechado (escola, porão,
## hospital) só tem lekroso. Dois fixos em cada inferno, nestes marcadores, com
## a criatura do capítulo atual (o `CRIATURAS` do `enemy_spawner.gd`); no
## Capítulo 5 as outras quatro entram no rodízio.
const CRIATURA_DO_CAPITULO := {1: "bizentty", 2: "rukist", 3: "barat", 4: "brutoy", 5: "taran"}
const CRIATURA_INFERNO_1 := ["enemy_13", "enemy_31"]
const CRIATURA_INFERNO_2 := ["enemy_20", "enemy_38"]
## CAPÍTULO 5 ("cheios de todos os inimigos comuns"): além das listas fixas,
## um a cada `CAP5_A_CADA` marcadores livres ganha um, girando os tipos.
## (2026-12-07: 3 -> 2, inimigos mais perto um do outro nos infernos 1 e 2)
const CAP5_A_CADA := 2
const CAP5_TIPOS := ["zumbi", "vizinho", "cobalt", "seraph", "rock", "bizentty", "rukist", "barat", "brutoy"]


## Cena -> [itens, lekrosos, inimigos comuns].
static func _do_cenario(caminho: String) -> Array:
	match caminho:
		"res://scenes/stages/inferno/inferno.tscn":
			return [ITENS_INFERNO_1, LEKROSOS_INFERNO_1,
				INIMIGOS_INFERNO_1 + _criatura_do_capitulo(CRIATURA_INFERNO_1)]
		"res://scenes/stages/inferno_2/inferno_2.tscn":
			return [ITENS_INFERNO_2, LEKROSOS_INFERNO_2,
				INIMIGOS_INFERNO_2 + _criatura_do_capitulo(CRIATURA_INFERNO_2)]
		"res://scenes/stages/inferno_3/inferno_3.tscn":
			return [ITENS_INFERNO_3, LEKROSOS_INFERNO_3,
				INIMIGOS_INFERNO_3_CAP4 if Eventos.capitulo_atual() == Eventos.CAPITULO_4 else []]
		"res://scenes/stages/inferno_4/inferno_4.tscn":
			return [ITENS_INFERNO_4, LEKROSOS_INFERNO_4,
				INIMIGOS_INFERNO_4_CAP4 if Eventos.capitulo_atual() == Eventos.CAPITULO_4 else []]
		"res://scenes/stages/cemiterio/cemiterio.tscn":
			return [ITENS_CEMITERIO, [], []]
	return [[], [], []]


## O inferno 4 é escuro e a lanterna entra apagada nele: os itens da subida da
## escada ficavam no breu — o indicador aparecia, o item não (2026-12-06).
## Cada um ganha uma luz fraca e quente em cima, que sai junto quando é pego.
const CENAS_ITENS_ACESOS := ["res://scenes/stages/inferno_4/inferno_4.tscn"]

static func _espalhar_acesos(cena: Node3D, itens: Array) -> void:
	await Municao.espalhar(cena, itens, false, true)
	if not is_instance_valid(cena):
		return
	for it in itens:
		var no := cena.get_node_or_null(String(it[0])) as Node3D
		if no == null or no.get_node_or_null("luz_do_item") != null:
			continue
		var luz := OmniLight3D.new()
		luz.name = "luz_do_item"
		luz.position = Vector3(0.0, 0.7, 0.0)
		luz.omni_range = 2.6
		luz.light_energy = 1.5
		luz.light_color = Color(1.0, 0.82, 0.55)
		luz.shadow_enabled = false
		no.add_child(luz)


static func _criatura_do_capitulo(marcadores: Array) -> Array:
	var nome := String(CRIATURA_DO_CAPITULO.get(Eventos.capitulo_atual(), ""))
	var saida: Array = []
	if nome != "":
		for m in marcadores:
			saida.append([nome, m])
	return saida


static func povoar(cena: Node3D) -> void:
	if cena == null or cena.has_meta("cenario_povoado"):
		return
	cena.set_meta("cenario_povoado", true)
	var tudo := _do_cenario(cena.scene_file_path)
	tudo[0] = _metade_da_pistola(cena, _itens_puxados(tudo[0]))
	if not tudo[0].is_empty():
		if CENAS_ITENS_ACESOS.has(cena.scene_file_path):
			_espalhar_acesos(cena, tudo[0])
		elif CENAS_ITENS_REALCADOS.has(cena.scene_file_path):
			_espalhar_realcados(cena, tudo[0])
		else:
			Municao.espalhar(cena, tudo[0], false, true)
	_fartura_do_capitulo_5(cena)
	_reforco_dos_infernos_3_e_4(cena)
	if not tudo[1].is_empty():
		LekrososPostos.espalhar(cena, tudo[1])
	var usados := {}
	for par in tudo[2]:
		usados[String(par[1])] = true
		_por_inimigo(cena, String(par[0]), String(par[1]))
	if Eventos.capitulo_atual() == Eventos.CAPITULO_5 and not tudo[2].is_empty():
		_encher_do_capitulo_5(cena, usados)
	elif CENAS_DA_FARTURA.has(cena.scene_file_path):
		_encher_do_capitulo(cena, usados)


## Os itens fixos com a posição puxada pra dentro do caminho (`Pontos`).
static func _itens_puxados(itens: Array) -> Array:
	var saida: Array = []
	for it in itens:
		var novo: Array = (it as Array).duplicate()
		if Pontos.ITENS_FIXOS.has(String(novo[0])):
			novo[1] = Pontos.ITENS_FIXOS[String(novo[0])]
		saida.append(novo)
	return saida


## INFERNOS 1 E 2 MAIS CHEIOS (2026-12-07: "inimigos um pouco mais próximos e
## em pouco mais quantidade"): fora do Capítulo 5 (que tem o próprio
## enchimento), um a cada `A_CADA_FORA_DO_CAP5` marcadores livres ganha um
## inimigo do capítulo — os comuns girando, uma criatura a cada três.
const A_CADA_FORA_DO_CAP5 := 3
const COMUNS_DO_CAPITULO := {1: ["zumbi", "vizinho"], 2: ["zumbi", "vizinho"],
	3: ["zumbi", "vizinho", "cobalt"], 4: ["zumbi", "vizinho", "cobalt", "rock"]}
const CRIATURAS_DO_CAPITULO := {1: ["bizentty"], 2: ["bizentty", "rukist"],
	3: ["bizentty", "rukist", "barat"], 4: ["bizentty", "rukist", "barat", "brutoy"]}

static func _encher_do_capitulo(cena: Node3D, usados: Dictionary) -> void:
	var cap := Eventos.capitulo_atual()
	var comuns: Array = COMUNS_DO_CAPITULO.get(cap, [])
	if comuns.is_empty():
		return
	var criaturas: Array = CRIATURAS_DO_CAPITULO.get(cap, [])
	var livres := _marcadores_livres(cena, usados)
	var k := 0
	for i in range(1, livres.size(), A_CADA_FORA_DO_CAP5):
		var tipo: String
		if not criaturas.is_empty() and k % 3 == 2:
			tipo = String(criaturas[floori(k / 3.0) % criaturas.size()])
		else:
			tipo = String(comuns[k % comuns.size()])
		_por_inimigo(cena, tipo, String(livres[i]))
		k += 1


static func _marcadores_livres(cena: Node3D, usados: Dictionary) -> Array:
	var livres: Array = []
	var raiz := cena.get_node_or_null("enemies")
	if raiz == null:
		return livres
	for m in raiz.get_children():
		if m is Marker3D and not usados.has(String(m.name)):
			livres.append(String(m.name))
	livres.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	return livres


## INFERNOS 1 E 2: o item se anuncia de longe sem a "?" do mapa — o PRÓPRIO
## item brilha (contorno dourado respirando, `brilho_proprio` no
## `item_de_balcao.gd`) e um anel sutil respira no chão em volta dele
## (2026-12-07: "mais visíveis, com algo visual não exagerado"; 2026-12-08:
## sem o facho de luz em cima, anel mais sutil, mais luz no item). Tudo
## emissivo e sem luz de verdade: o renderer Mobile só aceita 8 luzes por
## malha, e 50 itens apagariam a lava.
const CENAS_ITENS_REALCADOS := ["res://scenes/stages/inferno/inferno.tscn",
	"res://scenes/stages/inferno_2/inferno_2.tscn"]
const SHADER_REALCE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 cor : source_color = vec4(1.0, 0.78, 0.38, 1.0);
uniform float forca = 0.35;
void fragment() {
	float pulso = 0.72 + 0.28 * sin(mod(TIME, 6.2831853) * 2.4);
	float r = length(UV - vec2(0.5)) * 2.0;
	float a = smoothstep(1.0, 0.88, r) * smoothstep(0.62, 0.86, r);
	ALBEDO = cor.rgb * a * forca * pulso;
}
"""
static var _mat_anel: ShaderMaterial

static func _espalhar_realcados(cena: Node3D, itens: Array) -> void:
	await Municao.espalhar(cena, itens, false, true)
	if not is_instance_valid(cena):
		return
	if _mat_anel == null:
		var sh := Shader.new()
		sh.code = SHADER_REALCE
		_mat_anel = ShaderMaterial.new()
		_mat_anel.shader = sh
	for it in itens:
		var no := cena.get_node_or_null(String(it[0])) as Node3D
		if no == null or no.get_node_or_null("realce_do_item") != null:
			continue
		# a luz é do item: o contorno dourado dele fica aceso de longe
		no.set_meta("brilho_proprio", true)
		var raiz := Node3D.new()
		raiz.name = "realce_do_item"
		no.add_child(raiz)
		var anel := MeshInstance3D.new()
		var p := PlaneMesh.new()
		p.size = Vector2(1.0, 1.0)
		anel.mesh = p
		anel.material_override = _mat_anel
		anel.position = Vector3(0.0, 0.04, 0.0)
		anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(anel)


## A FARTURA DO CAPÍTULO 5 (2026-12-05: "espalhe bem mais itens nos infernos 1
## e 2, muitas balas mesmo, de todas as armas que o player tiver"): dois itens
## em volta de CADA marcador de inimigo, girando entre a munição de toda arma
## que ele tem, com seringa de sangue e de magia no meio. Ids fixos por
## marcador: pegou, não volta.
const CENAS_DA_FARTURA := {
	"res://scenes/stages/inferno/inferno.tscn": "cap5_inf1",
	"res://scenes/stages/inferno_2/inferno_2.tscn": "cap5_inf2",
}
const MUNICAO_DE_CADA_ARMA := [
	["pistol", "municao", 5], ["shotgun", "shotgun_municao", 2],
	["mk3", "mk3_municao", 18], ["granola", "foguete", 1],
]

static func _fartura_do_capitulo_5(cena: Node3D) -> void:
	if Eventos.capitulo_atual() != Eventos.CAPITULO_5 or not CENAS_DA_FARTURA.has(cena.scene_file_path):
		return
	var raiz := cena.get_node_or_null("enemies")
	if raiz == null:
		return
	var tipos: Array = []
	for m in MUNICAO_DE_CADA_ARMA:
		if SaveManager.tem_item(String(m[0])):
			tipos.append([String(m[1]), int(m[2])])
	if tipos.is_empty():
		tipos.append(["municao", 5])
	var prefixo := String(CENAS_DA_FARTURA[cena.scene_file_path])
	# (2026-12-07) os itens saíam em PAR em volta de cada marcador de inimigo
	# — fileiras de caixas. Agora vão nos pontos espalhados do mapa todo.
	var itens: Array = []
	var k := 0
	for p: Vector3 in Pontos.ESPALHADOS.get(cena.scene_file_path, []):
		var tipo: Array
		if k % 7 == 3:
			tipo = ["seringa", 1]
		elif k % 7 == 6:
			tipo = ["seringa_magia", 1]
		else:
			tipo = tipos[k % tipos.size()]
		itens.append(["%s_p%d" % [prefixo, k], p, int(tipo[1]), String(tipo[0])])
		k += 1
	if CENAS_ITENS_REALCADOS.has(cena.scene_file_path):
		_espalhar_realcados(cena, itens)
	else:
		Municao.espalhar(cena, itens, false, true)


## O REFORÇO DOS INFERNOS 3 E 4 (2026-12-07: "não deixe usar o amuleto pra
## levar inimigos pra arena, mas espalhe balas e seringas de sangue pelo
## cenário, pois tem poucas pros inimigos que estão ali"): um item junto de
## CADA marcador de inimigo do caminho, girando entre a munição das armas que
## ele tem (a Granola fica de fora: é rara) e, a cada `REFORCO_SERINGA_A_CADA`,
## uma seringa de sangue. O id leva o capítulo: pegou, não volta naquele
## capítulo, mas a visita do capítulo seguinte acha o caminho abastecido.
const CENAS_DO_REFORCO := {
	"res://scenes/stages/inferno_3/inferno_3.tscn": "reforco_inf3",
	"res://scenes/stages/inferno_4/inferno_4.tscn": "reforco_inf4",
}
const REFORCO_SERINGA_A_CADA := 4

static func _reforco_dos_infernos_3_e_4(cena: Node3D) -> void:
	if not CENAS_DO_REFORCO.has(cena.scene_file_path):
		return
	var raiz := cena.get_node_or_null("enemies")
	if raiz == null:
		return
	var tipos: Array = []
	for m in MUNICAO_DE_CADA_ARMA:
		if String(m[0]) != "granola" and SaveManager.tem_item(String(m[0])):
			tipos.append([String(m[1]), int(m[2])])
	if tipos.is_empty():
		tipos.append(["municao", 5])
	var prefixo := "%s_c%d" % [String(CENAS_DO_REFORCO[cena.scene_file_path]), Eventos.capitulo_atual()]
	# (2026-12-07) nos pontos espalhados do navmesh, não colado em cada marcador
	var itens: Array = []
	var k := 0
	for p: Vector3 in Pontos.ESPALHADOS.get(cena.scene_file_path, []):
		var tipo: Array
		if k % REFORCO_SERINGA_A_CADA == REFORCO_SERINGA_A_CADA - 1:
			tipo = ["seringa", 1]
		else:
			tipo = tipos[k % tipos.size()]
		itens.append(["%s_p%d" % [prefixo, k], p, int(tipo[1]), String(tipo[0])])
		k += 1
	itens = _metade_da_pistola(cena, itens)
	itens = _menos_balas_do_reforco(itens)
	if CENAS_ITENS_ACESOS.has(cena.scene_file_path):
		_espalhar_acesos(cena, itens)
	else:
		Municao.espalhar(cena, itens, false, true)


## MENOS BALAS NOS INFERNOS 3 E 4 (2026-12-09: "diminua a quantidade de packs
## de balas espalhadas no inferno 3, tem muitas; no inferno 4 pode diminuir em
## 60%"): das caixas de munição do reforço ficam 2 a cada 5 (as seringas ficam
## todas). Os ids das que ficam não mudam (o save continua valendo).
const BALAS_QUE_FICAM := [0, 2]

static func _menos_balas_do_reforco(itens: Array) -> Array:
	var saida: Array = []
	var balas := 0
	for it in itens:
		var tipo := String(it[3]) if (it as Array).size() > 3 else "municao"
		if not tipo.begins_with("seringa"):
			var fica := BALAS_QUE_FICAM.has(balas % 5)
			balas += 1
			if not fica:
				continue
		saida.append(it)
	return saida


## INFERNO 3 COM MEIA BALA DE PISTOLA (2026-12-08: "diminua bastante o número
## de balas de pistola que você espalhou lá, pode colocar a metade"): das
## caixas de bala da pistola de uma lista, uma sim, uma não. Os ids das que
## ficam não mudam (o save continua valendo).
const CENAS_MEIA_PISTOLA := ["res://scenes/stages/inferno_3/inferno_3.tscn"]

static func _metade_da_pistola(cena: Node3D, itens: Array) -> Array:
	if not CENAS_MEIA_PISTOLA.has(cena.scene_file_path):
		return itens
	var saida: Array = []
	var pistolas := 0
	for it in itens:
		var tipo := String(it[3]) if (it as Array).size() > 3 else "municao"
		if tipo == "municao":
			pistolas += 1
			if pistolas % 2 == 0:
				continue
		saida.append(it)
	return saida


## Os marcadores que sobraram, um a cada `CAP5_A_CADA`, com os tipos girando.
static func _encher_do_capitulo_5(cena: Node3D, usados: Dictionary) -> void:
	var livres := _marcadores_livres(cena, usados)
	var k := 0
	for i in range(0, livres.size(), CAP5_A_CADA):
		_por_inimigo(cena, String(CAP5_TIPOS[k % CAP5_TIPOS.size()]), String(livres[i]))
		k += 1


static func _por_inimigo(cena: Node3D, tipo: String, marcador: String) -> void:
	var marca := cena.get_node_or_null("enemies/" + marcador) as Node3D
	var caminho := String(CENAS_INIMIGO.get(tipo, ""))
	if marca == null or caminho == "" or not ResourceLoader.exists(caminho):
		push_warning("povoamento: %s em %s nao deu" % [tipo, marcador])
		return
	var raiz := (load(caminho) as PackedScene).instantiate() as Node3D
	raiz.name = "%s_%s" % [tipo, marcador]
	cena.add_child(raiz)
	# o marcador rente ao paredão prendia o inimigo no canto (o Rukist do
	# canto do inferno 1): nasce no ponto puxado pra dentro (`Pontos`)
	var ajuste: Dictionary = Pontos.INIMIGOS.get(cena.scene_file_path, {})
	raiz.global_position = ajuste.get(marcador, marca.global_position)
	raiz.rotation.y = randf() * TAU
	# a cena é um Node3D de embrulho com o CharacterBody3D dentro (é ele que
	# percebe o jogador), ou o próprio corpo
	var corpo: Node = raiz
	if not (raiz is CharacterBody3D):
		var achados := raiz.find_children("*", "CharacterBody3D", true, false)
		corpo = achados[0] if not achados.is_empty() else null
	# O giro fica no CORPO, não na raiz de embrulho (2026-12-05): os inimigos
	# escrevem o próprio giro com ângulos do mundo, e a raiz girada somava o
	# giro dela por cima — o vizinho andava de lado e o zumbi agarrava de costas.
	if corpo and corpo != raiz:
		var g := (corpo as Node3D).global_transform
		raiz.rotation = Vector3.ZERO
		(corpo as Node3D).global_transform = g
	if corpo and "distance_to_aproach" in corpo:
		corpo.distance_to_aproach = minf(float(corpo.distance_to_aproach), PERCEPCAO_MAXIMA)


## Os lekrosos que só valem depois da Drizzi (o cemitério). Uma vez por cena.
static func lekrosos_pos_chefe(cena: Node3D) -> void:
	if cena == null or cena.has_meta("lekrosos_pos_chefe") \
			or not Eventos.feito(Eventos.CAP3_DRIZZI_DERROTADA):
		return
	if cena.scene_file_path != "res://scenes/stages/cemiterio/cemiterio.tscn":
		return
	cena.set_meta("lekrosos_pos_chefe", true)
	LekrososPostos.espalhar(cena, LEKROSOS_CEMITERIO)
