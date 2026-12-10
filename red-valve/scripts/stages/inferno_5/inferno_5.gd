extends "res://scripts/stages/cenario_aberto.gd"

## O INFERNO 5 — A CATEDRAL DAS ENTRANHAS (2026-12-07).
##
## Mapa FECHADO de corredores, entrado pela red valve escondida no fundo da
## capela do cemitério. Modelo, cena e dados (`inferno_5_dados.json`) saem de
## `tools/godot/inferno_5/gerar_cena_inferno_5.py` — a planta está desenhada
## lá. Este script é o comportamento:
##
##  - o Maycow é o PARASITA e a regra é a dos infernos 1 e 2
##    (`regras_dos_infernos.gd`: seringa automática, o morto se desfaz e
##    devolve sangue); o que ele mata deixa o que falta (`drops_do_parasita`);
##  - OS TRÊS SELOS (cisterna, fornalha, coro do órgão): chegar na sala FECHA
##    as grades e a sala cospe inimigos em ondas (a emboscada). Limpou, as
##    grades sobem e o selo pode ser rompido (uma cena curta: o selo estoura
##    e o sigilo dele acende no portão — `cutscene_selo.gd`). Os três
##    rompidos, o PORTÃO da nave sobe e o santuário (a saída) abre, com a AURA
##    RUBRA no altar (`aura_rubra.gd`). O que fazer aqui vai numa orientação
##    própria, embaixo do objetivo (`_orientacao`);
##  - inimigos do capítulo nascem por PROXIMIDADE, em salas e corredores; os
##    lekrosos patrulham (id no save, por capítulo);
##  - só AQUI os inimigos são mais lentos e cautelosos e não dão golpe que pula
##    (corredor e teto baixo): `_deixar_cauteloso`. Lekroso e zumbi ficam como
##    são (já são lentos);
##  - o terror do lugar: olhos acesos no fundo do corredor, a luz da sala que
##    cai de repente, sussurro passando por trás, grito longe;
##  - o órgão gótico tocando (`orgao_gotico.ogg`).

const LekrososPostos := preload("res://scripts/enemies/lekrosos/lekrosos_postos.gd")
const Municao := preload("res://scripts/stages/escola/municao_espalhada.gd")
const MortesDoInferno := preload("res://scripts/stages/inferno/mortes_do_inferno.gd")
const DropsDoParasita := preload("res://scripts/stages/inferno/drops_do_parasita.gd")
const Magia := preload("res://scripts/enemies/criaturas/criatura_magias.gd")
const CutsceneSelo := preload("res://scripts/stages/inferno_5/cutscene_selo.gd")
## O mesmo id em `cemiterio.gd` (a dica da capela some depois da primeira vez aqui).
const INFERNO_5_VISITADO := "i5_visitado"

## Os dados da planta (salas, selos, grades, inimigos, itens, olhos).
@export_file("*.json") var dados_json: String = ""

const MUSICA := "res://assets/sounds/musicas/orgao_gotico.ogg"
const VOLUME_MUSICA := -9.0
const SOM_GRADE := "res://assets/sounds/igreja/rajada_bancos.ogg"
const SOM_SELO := "res://assets/sounds/igreja/grito_transformacao.ogg"
const SOM_PORTAO := "res://assets/sounds/cenarios/trovao.ogg"
const SOM_SURGIR := "res://assets/sounds/igreja/gosma_cai.ogg"

const CENAS_INIMIGO := {
	"zumbi": "res://scenes/enemies/zombie_1.tscn",
	"vizinho": "res://scenes/enemies/folded_neighbor.tscn",
	"cobalt": "res://scenes/enemies/the_cobalt_husker.tscn",
	"rock": "res://scenes/enemies/shadow_rock.tscn",
	"seraph": "res://scenes/enemies/shadow_seraph.tscn",
	"bizentty": "res://scenes/enemies/criaturas/bizentty.tscn",
	"rukist": "res://scenes/enemies/criaturas/rukist.tscn",
	"barat": "res://scenes/enemies/criaturas/barat.tscn",
	"brutoy": "res://scenes/enemies/criaturas/brutoy.tscn",
	"taran": "res://scenes/enemies/criaturas/taran.tscn",
}
## Os comuns e as criaturas de cada capítulo (os mesmos do spawner da
## cidade: cada capítulo traz o seu e mantém os de antes).
const COMUNS_DO_CAPITULO := {1: ["zumbi", "vizinho"], 2: ["zumbi", "vizinho"],
	3: ["zumbi", "vizinho", "cobalt"], 4: ["zumbi", "vizinho", "cobalt", "rock"],
	5: ["zumbi", "vizinho", "cobalt", "rock", "seraph"]}
const CRIATURAS_DO_CAPITULO := {1: ["bizentty"], 2: ["bizentty", "rukist"],
	3: ["bizentty", "rukist", "barat"], 4: ["bizentty", "rukist", "barat", "brutoy"],
	5: ["bizentty", "rukist", "barat", "brutoy", "taran"]}
## Uma criatura a cada tantos inimigos do rodízio.
const CRIATURA_A_CADA := 3
## Quem não muda aqui (já é lento).
const SEM_CAUTELA := ["zumbi", "lekroso"]

## A CAUTELA (só neste mapa): fração da velocidade e multiplicador das
## esperas entre golpes.
const LENTO := 0.6
const CAUTELA := 1.6
## Perto disto (no plano) o inimigo posto nasce; percebe o Maycow a esta
## distância (corredor fechado: sem isso ele vinha da sala do lado).
const NASCE_A := 30.0
const NASCE_PERTO := 10.0
const PERCEBE_A := 22.0

## A emboscada: inimigos por onda, a espera entre ondas e o prazo que abre as
## grades de qualquer jeito (ninguém fica preso por um inimigo enganchado).
const POR_ONDA := 2
const ENTRE_ONDAS := 2.5
const PRAZO_DA_EMBOSCADA := 150.0
const GRADE_DESCE := 0.45
const GRADE_SOBE := 1.6

const COR_SELO := Color(1.0, 0.12, 0.06)
const COR_SELO_ROMPIDO := Color(0.18, 0.16, 0.16)
const MUNICAO_DE_CADA_ARMA := [
	["pistol", "municao", 5], ["shotgun", "shotgun_municao", 2], ["mk3", "mk3_municao", 18],
]

var _dados: Dictionary = {}
var _player: CharacterBody3D
var _capitulo := 3
var _rodizio := 0
var _pendentes: Array = []
var _relogio := 0.0
var _selos := {}
var _emboscadas := {}
var _portao: Node3D
var _portao_aberto := false
var _sigilos_do_portao: Array = []
var _sigilos_nos: Array = []
var _rompidos := 0
var _selo_perto := ""
var _olhos_prazo := 0.0
var _apagao_prazo := 0.0
var _sussurro_prazo := 0.0
var _grito_prazo := 0.0
var _carregando: Array = []
var _cenas_prontas := {}


func _preparar() -> void:
	GlobalEvents.is_maycow_normal = false
	_player = get_node_or_null("Player") as CharacterBody3D
	_capitulo = clampi(Eventos.capitulo_atual(), 1, 5)
	_dados = _ler_dados()
	_precarregar()
	if not _visita_de_cutscene():
		# entrou pela red valve da capela: a dica do cemitério (`cemiterio.gd`) some
		_marcar_visita()
		add_child(_no("mortes_do_inferno", MortesDoInferno.new()))
		add_child(_no("drops_do_parasita", DropsDoParasita.new()))
		_espalhar_itens()
		_por_a_aura()
		_espalhar_lekrosos()
		_montar_inimigos()
	_montar_selos()
	_montar_grades()
	_montar_portao()
	_olhos_prazo = randf_range(14.0, 24.0)
	_apagao_prazo = randf_range(30.0, 50.0)
	_sussurro_prazo = randf_range(18.0, 30.0)
	_grito_prazo = randf_range(40.0, 70.0)
	GlobalUtils.tocar_musica(_musica_do_lugar(), _volume_da_musica(), 3.0, self)
	var ponto := ViagemPortal.pegar_chegada(scene_file_path)
	if ponto != "":
		var porta := get_node_or_null(ponto)
		if porta and porta.has_method("chegar") and _player:
			porta.chegar(_player)
	if not _visita_de_cutscene():
		_orientacao.call_deferred()


## (2026-12-10) Ganchos pros santuários das auras (`santuario.gd`, que herda
## daqui): o que marca a visita, a música e o aviso do portão.
func _marcar_visita() -> void:
	SaveManager.marcar_pickup(INFERNO_5_VISITADO)


func _musica_do_lugar() -> String:
	return MUSICA


func _volume_da_musica() -> float:
	return VOLUME_MUSICA


func _aviso_do_portao() -> String:
	return "AVISO_I5_PORTAO"


## A altura opcional de um ponto dos dados (`"y"` no dicionário ou o terceiro
## número da lista). Os santuários têm andares; o inferno 5 é todo no 0.
static func _altura(d) -> float:
	if d is Dictionary:
		return float(d.get("y", 0.0))
	if d is Array and d.size() > 2:
		return float(d[2])
	return 0.0


func _no(nome: String, no: Node) -> Node:
	no.name = nome
	return no


func _ler_dados() -> Dictionary:
	if dados_json == "" or not FileAccess.file_exists(dados_json):
		push_warning("inferno_5: sem %s" % dados_json)
		return {}
	var texto := FileAccess.get_file_as_string(dados_json)
	var j = JSON.parse_string(texto)
	return j if j is Dictionary else {}


## O .glb das criaturas pesa: carrega em segundo plano já na entrada, senão a
## primeira que nasce trava o jogo meio segundo (ver [[project-raio-sem-engasgo]]).
## UMA POR VEZ, e com a classe base já carregada: pedidas juntas em threads,
## duas criaturas resolviam o `criatura.gd` ao mesmo tempo e o parser do
## GDScript se perdia ("Could not resolve class") — a criatura nascia sem
## script, um corpo parado.
const BASE_DAS_CRIATURAS := "res://scripts/enemies/criaturas/criatura.gd"

func _precarregar() -> void:
	load(BASE_DAS_CRIATURAS)
	for tipo in _tipos_do_capitulo():
		var caminho := String(CENAS_INIMIGO.get(tipo, ""))
		if caminho != "" and not _carregando.has(caminho):
			_carregando.append(caminho)


## Um pedido em segundo plano por vez (chamado a cada meio segundo).
var _pedido_atual := ""

func _passo_carga() -> void:
	if _pedido_atual != "":
		var st := ResourceLoader.load_threaded_get_status(_pedido_atual)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_cenas_prontas[_pedido_atual] = ResourceLoader.load_threaded_get(_pedido_atual)
		_pedido_atual = ""
	for caminho in _carregando:
		if not _cenas_prontas.has(caminho):
			if ResourceLoader.has_cached(caminho):
				_cenas_prontas[caminho] = load(caminho)
				continue
			_pedido_atual = caminho
			ResourceLoader.load_threaded_request(caminho)
			return


func _cena(caminho: String) -> PackedScene:
	if _cenas_prontas.has(caminho):
		return _cenas_prontas[caminho]
	var pronta: PackedScene = null
	if caminho == _pedido_atual:
		pronta = ResourceLoader.load_threaded_get(caminho) as PackedScene
		_pedido_atual = ""
	if pronta == null:
		pronta = load(caminho) as PackedScene
	_cenas_prontas[caminho] = pronta
	return pronta


func _tipos_do_capitulo() -> Array:
	return COMUNS_DO_CAPITULO.get(_capitulo, []) + CRIATURAS_DO_CAPITULO.get(_capitulo, [])


## O próximo tipo do rodízio: comuns girando, uma criatura a cada
## `CRIATURA_A_CADA`.
func _proximo_tipo() -> String:
	var comuns: Array = COMUNS_DO_CAPITULO.get(_capitulo, ["zumbi"])
	var criaturas: Array = CRIATURAS_DO_CAPITULO.get(_capitulo, [])
	var k := _rodizio
	_rodizio += 1
	if not criaturas.is_empty() and k % CRIATURA_A_CADA == CRIATURA_A_CADA - 1:
		return String(criaturas[floori(float(k) / CRIATURA_A_CADA) % criaturas.size()])
	return String(comuns[k % comuns.size()])


# ==============================================================================
# ITENS E LEKROSOS
# ==============================================================================

func _espalhar_itens() -> void:
	var armas: Array = []
	for m in MUNICAO_DE_CADA_ARMA:
		if SaveManager.tem_item(String(m[0])):
			armas.append(m)
	if armas.is_empty():
		armas.append(MUNICAO_DE_CADA_ARMA[0])
	var itens: Array = []
	var k := 0
	var n := 0
	for it in _dados.get("itens", []):
		var pos := Vector3(float(it["x"]), 2.0 + _altura(it), float(it["z"]))
		# id por capítulo: pegou, não volta naquele capítulo
		var id := "i5_c%d_item_%d" % [_capitulo, n]
		n += 1
		var tipo := String(it["tipo"])
		if tipo == "municao":
			var a: Array = armas[k % armas.size()]
			k += 1
			itens.append([id, pos, int(a[2]), String(a[1])])
		else:
			itens.append([id, pos, 1, tipo])
	Municao.espalhar(self, itens, false, true)


## A AURA RUBRA (2026-12-08): o prêmio de quem rompeu os três selos. Flutua
## numa bacia na pedra do altar, na frente do coração do santuário (que só se
## alcança com o portão aberto), e libera o último nível de toda habilidade
## (`Habilidades.ultimos_liberados`). Pegar é o ritual dos poderes da cogblade
## (`aura_rubra.gd`). Pegou uma vez, não volta.
const AuraRubra := preload("res://scripts/stages/inferno_5/aura_rubra.gd")
const Habilidades := preload("res://scripts/systems/habilidades.gd")
## Na pedra do altar (63-67 x 24-28, topo a 1 m), do lado de quem entra.
const LUGAR_DA_AURA := Vector3(65.0, 1.0, 27.4)

func _por_a_aura() -> void:
	if Habilidades.ultimos_liberados():
		return
	var aura := AuraRubra.new()
	aura.name = "aura_rubra"
	aura.position = LUGAR_DA_AURA
	add_child(aura)
	aura.absorvida.connect(_orientacao)


func _espalhar_lekrosos() -> void:
	var lista: Array = []
	for lek in _dados.get("lekrosos", []):
		var ronda: Array = []
		for r in lek.get("ronda", []):
			ronda.append(Vector3(float(r[0]), _altura(lek), float(r[1])))
		lista.append(["%s_c%d" % [String(lek["id"]), _capitulo], LekrososPostos.proximo(),
			Vector3(float(lek["x"]), 1.0 + _altura(lek), float(lek["z"])), ronda])
	LekrososPostos.espalhar(self, lista)


# ==============================================================================
# INIMIGOS POR PROXIMIDADE
# ==============================================================================

func _montar_inimigos() -> void:
	for e in _dados.get("inimigos", []):
		_pendentes.append({"tipo": _proximo_tipo(), "pos": Vector3(float(e["x"]), 0.1 + _altura(e), float(e["z"]))})


func _passo_inimigos() -> void:
	if _player == null or GlobalEvents.in_cutscene:
		return
	var p := _player.global_position
	for i in range(_pendentes.size() - 1, -1, -1):
		var e: Dictionary = _pendentes[i]
		var pos: Vector3 = e["pos"]
		var dist := Vector2(pos.x - p.x, pos.z - p.z).length()
		# nem longe demais, nem na cara dele (nascer colado = agarrão na hora)
		if dist > NASCE_A or dist < NASCE_PERTO:
			continue
		_pendentes.remove_at(i)
		_por_inimigo(String(e["tipo"]), pos, false)
		return


## Põe um inimigo do `tipo` em `onde` (no chão). Devolve o CORPO.
func _por_inimigo(tipo: String, onde: Vector3, cacando: bool) -> Node3D:
	var caminho := String(CENAS_INIMIGO.get(tipo, ""))
	if caminho == "" or not ResourceLoader.exists(caminho):
		return null
	var raiz := _cena(caminho).instantiate() as Node3D
	raiz.name = "i5_%s_%d" % [tipo, _rodizio * 100 + randi() % 100]
	add_child(raiz)
	raiz.global_position = onde
	var corpo: Node3D = raiz
	if not (raiz is CharacterBody3D):
		var achados := raiz.find_children("*", "CharacterBody3D", true, false)
		corpo = achados[0] as Node3D if not achados.is_empty() else null
	if corpo == null:
		return null
	# o giro vai no CORPO, não na raiz de embrulho (ver `povoamento_cenarios`)
	var olhar := randf() * TAU
	if _player:
		var d := _player.global_position - onde
		olhar = atan2(-d.x, -d.z)
	if corpo != raiz:
		raiz.rotation = Vector3.ZERO
	corpo.global_rotation.y = olhar
	if "distance_to_aproach" in corpo:
		corpo.set("distance_to_aproach", 40.0 if cacando else minf(float(corpo.get("distance_to_aproach")), PERCEBE_A))
	if not SEM_CAUTELA.has(tipo):
		_deixar_cauteloso(corpo)
	if cacando and corpo.has_method("cacar_ja"):
		corpo.call("cacar_ja")
	return corpo


## Só neste mapa: mais devagar, mais espera entre um golpe e outro, nada de
## pulo. As criaturas têm o modo pronto (`criatura.modo_cauteloso`); os outros
## mudam pelas propriedades de velocidade e de espera.
func _deixar_cauteloso(corpo: Node) -> void:
	if corpo.has_method("modo_cauteloso"):
		corpo.call("modo_cauteloso", LENTO, CAUTELA)
		return
	for nome in ["SPEED", "walk_speed", "chase_speed", "rush_speed"]:
		if nome in corpo:
			corpo.set(nome, float(corpo.get(nome)) * LENTO)
	for prop in corpo.get_property_list():
		var nome_prop := String(prop["name"])
		if (nome_prop.begins_with("espera_") or nome_prop == "ranged_attack_cooldown") and prop["type"] == TYPE_FLOAT:
			corpo.set(nome_prop, float(corpo.get(nome_prop)) * CAUTELA)
	# os que preferem distância guardam MAIS distância
	if "distancia_ideal" in corpo:
		corpo.set("distancia_ideal", float(corpo.get("distancia_ideal")) + 2.5)


func _vivo(corpo) -> bool:
	if not is_instance_valid(corpo) or not (corpo as Node).is_inside_tree():
		return false
	return not ("dead" in corpo and bool(corpo.get("dead")))


# ==============================================================================
# OS SELOS
# ==============================================================================

func _montar_selos() -> void:
	for s in _dados.get("selos", []):
		var id := String(s["id"])
		var pos := Vector3(float(s["x"]), 1.16 + _altura(s), float(s["z"]))
		var raiz := Node3D.new()
		raiz.name = id
		add_child(raiz)
		raiz.global_position = pos
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = COR_SELO
		mat.emission_enabled = true
		mat.emission = COR_SELO
		mat.emission_energy_multiplier = 3.0
		# o sigilo: um disco aceso e um anel girando por cima
		var disco := MeshInstance3D.new()
		var cil := CylinderMesh.new()
		cil.top_radius = 0.5
		cil.bottom_radius = 0.5
		cil.height = 0.03
		cil.radial_segments = 7
		disco.mesh = cil
		disco.material_override = mat
		raiz.add_child(disco)
		var anel := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 0.55
		tor.outer_radius = 0.64
		anel.mesh = tor
		anel.material_override = mat
		anel.position = Vector3(0, 0.35, 0)
		raiz.add_child(anel)
		var luz := OmniLight3D.new()
		luz.light_color = COR_SELO
		luz.light_energy = 2.2
		luz.omni_range = 6.0
		luz.position = Vector3(0, 0.6, 0)
		raiz.add_child(luz)
		var area := Area3D.new()
		area.collision_layer = 0
		area.monitorable = false
		var forma := CollisionShape3D.new()
		var esfera := SphereShape3D.new()
		esfera.radius = 2.4
		forma.shape = esfera
		area.add_child(forma)
		raiz.add_child(area)
		area.body_entered.connect(func(c: Node3D) -> void:
			if c == _player:
				_selo_perto = id
				_aviso_do_selo())
		area.body_exited.connect(func(c: Node3D) -> void:
			if c == _player and _selo_perto == id:
				_selo_perto = ""
				GlobalUtils.hide_center_message("i5_selo"))
		_selos[id] = {"raiz": raiz, "anel": anel, "mat": mat, "luz": luz, "sala": String(s["sala"]),
			"rompido": false}
	# os três sigilos em cima do portão da nave (acendem um a um)
	var sigilos: Array = _dados.get("sigilos", [[62.6, 6.75, 46.62], [65.0, 6.75, 46.62], [67.4, 6.75, 46.62]])
	for sg in sigilos:
		var q := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.9, 0.9)
		q.mesh = quad
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = COR_SELO_ROMPIDO
		q.material_override = m
		add_child(q)
		q.global_position = Vector3(float(sg[0]), float(sg[1]), float(sg[2]))
		if sg.size() > 3:
			q.rotation.y = float(sg[3])
		_sigilos_do_portao.append(m)
		_sigilos_nos.append(q)


func _aviso_do_selo() -> void:
	if _selo_perto == "" or not _selos.has(_selo_perto):
		return
	var s: Dictionary = _selos[_selo_perto]
	if s["rompido"]:
		return
	var emb: Dictionary = _emboscadas.get(String(s["sala"]), {})
	if not emb.is_empty() and int(emb["estado"]) != 2:
		return
	GlobalUtils.show_center_message("i5_selo", tr("PROMPT_I5_ROMPER_SELO"), 16)


func _romper(id: String) -> void:
	var s: Dictionary = _selos[id]
	if s["rompido"]:
		return
	s["rompido"] = true
	_rompidos += 1
	GlobalUtils.hide_center_message("i5_selo")
	var ultimo := _rompidos >= _selos.size()
	var k := _rompidos - 1
	# a cena do selo rompendo (o selo estoura, o sigilo do portão acende; no
	# último o portão sobe no mesmo plano)
	var cs = CutsceneSelo.new()
	cs.name = "cutscene_selo"
	cs.selo = s["raiz"]
	cs.anel = s["anel"]
	cs.mat_selo = s["mat"]
	cs.luz_selo = s["luz"]
	cs.cor = COR_SELO
	cs.cor_apagada = COR_SELO_ROMPIDO
	if k < _sigilos_do_portao.size():
		cs.mat_sigilo = _sigilos_do_portao[k]
		cs.sigilo = _sigilos_nos[k]
	var centro: Array = _dados.get("centro_sigilos", [65.0, 6.75, 46.62])
	cs.centro_dos_sigilos = Vector3(float(centro[0]), float(centro[1]), float(centro[2]))
	cs.ultimo = ultimo
	cs.abrir_portao = _abrir_portao
	var antes := GlobalUtils.objetivo_texto()
	add_child(cs)
	cs.rodar(self, _player)
	await cs.terminou
	if not is_inside_tree():
		return
	# a cena escondeu a orientação de cima: ela volta como estava
	if antes != "":
		GlobalUtils.mostrar_objetivo(antes)
	if ultimo:
		GlobalUtils.show_center_message("i5_aviso", tr(_aviso_do_portao()), 18, 5.0)
	else:
		GlobalUtils.show_center_message("i5_aviso", tr("AVISO_I5_SELO_ROMPIDO") % [_rompidos, _selos.size()], 18, 4.0)
	_orientacao()


## A ORIENTAÇÃO DO LUGAR, embaixo do objetivo (`GlobalUtils.mostrar_orientacao_local`):
## os selos que faltam, um por linha (o rompido riscado), e a dica de como;
## com o portão aberto, a aura do santuário; com ela no amuleto, a saída. Sai
## junto com o mapa (`_exit_tree`) e o objetivo de antes continua lá.
func _orientacao() -> void:
	if not is_inside_tree():
		return
	var linhas: Array[String] = []
	if not _portao_aberto:
		linhas.append("[b]%s[/b]" % (tr("ORI_I5_SELOS") % [_rompidos, maxi(_selos.size(), 3)]))
		for id in _selos:
			var s: Dictionary = _selos[id]
			var nome := tr("ORI_I5_SELO_" + String(s["sala"]).to_upper())
			if s["rompido"]:
				linhas.append("[color=#7a716b]   [s]%s[/s][/color]" % nome)
			else:
				linhas.append("   • %s" % nome)
		linhas.append("[color=#b9aea5][i]%s[/i][/color]" % tr("ORI_I5_DICA_SELOS"))
	elif not Habilidades.ultimos_liberados():
		linhas.append("[b]%s[/b]" % tr("ORI_I5_AURA"))
		linhas.append("[color=#b9aea5][i]%s[/i][/color]" % tr("ORI_I5_DICA_AURA"))
	else:
		linhas.append("[b]%s[/b]" % tr("ORI_I5_SAIR"))
	GlobalUtils.mostrar_orientacao_local("\n".join(linhas))


func _exit_tree() -> void:
	# saiu do mapa: volta só a orientação de antes
	GlobalUtils.esconder_orientacao_local()


# ==============================================================================
# GRADES, EMBOSCADA E O PORTÃO
# ==============================================================================

## Barras de ferro atravessando o vão: `eixo` "x" = a grade corre em X no
## plano z = `coord`; "z" = corre em Z no plano x = `coord`.
func _grade(nome: String, eixo: String, coord: float, a0: float, a1: float, alto: float) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = nome
	add_child(raiz)
	var meio := (a0 + a1) * 0.5
	var largura := a1 - a0
	raiz.global_position = Vector3(meio, 0.0, coord) if eixo == "x" else Vector3(coord, 0.0, meio)
	if eixo == "z":
		raiz.rotation.y = PI * 0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.14, 0.11)
	mat.metallic = 0.7
	mat.roughness = 0.6
	var n := int(largura / 0.32)
	for k in range(n + 1):
		var barra := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = Vector3(0.07, alto, 0.07)
		barra.mesh = caixa
		barra.material_override = mat
		barra.position = Vector3(-largura * 0.5 + k * largura / n, alto * 0.5, 0.0)
		raiz.add_child(barra)
	for y in [0.6, alto * 0.5, alto - 0.4]:
		var trave := MeshInstance3D.new()
		var cx := BoxMesh.new()
		cx.size = Vector3(largura, 0.1, 0.1)
		trave.mesh = cx
		trave.material_override = mat
		trave.position = Vector3(0, y, 0)
		raiz.add_child(trave)
	# pontas de lança embaixo (é por elas que a grade "cai")
	var corpo := StaticBody3D.new()
	corpo.name = "colisao"
	corpo.collision_layer = LAYER_CHAO
	corpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	forma.name = "forma"
	var bx := BoxShape3D.new()
	bx.size = Vector3(largura, alto, 0.4)
	forma.shape = bx
	forma.position = Vector3(0, alto * 0.5, 0)
	corpo.add_child(forma)
	raiz.add_child(corpo)
	raiz.set_meta("alto", alto)
	return raiz


func _subir(grade: Node3D, aberta: bool, tempo: float) -> void:
	var alto := float(grade.get_meta("alto", 4.0))
	var forma := grade.get_node_or_null("colisao/forma") as CollisionShape3D
	var y := float(grade.get_meta("base", 0.0)) + (alto + 0.2 if aberta else 0.0)
	if forma:
		forma.set_deferred("disabled", aberta)
	var t := create_tween()
	t.tween_property(grade, "global_position:y", y, tempo).set_trans(
		Tween.TRANS_QUAD if aberta else Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT if not aberta else Tween.EASE_IN_OUT)


func _montar_grades() -> void:
	var grades: Dictionary = _dados.get("grades", {})
	var salas: Dictionary = _dados.get("salas", {})
	for sala in grades:
		var lista: Array = []
		var k := 0
		for g in grades[sala]:
			var alto := 5.0
			var gr := _grade("grade_%s_%d" % [sala, k], String(g[0]), float(g[1]), float(g[2]), float(g[3]), alto)
			var base := float(g[4]) if g.size() > 4 else 0.0
			gr.set_meta("base", base)
			gr.global_position.y = base + alto + 0.2
			(gr.get_node("colisao/forma") as CollisionShape3D).disabled = true
			lista.append(gr)
			k += 1
		_emboscadas[sala] = {"estado": 0, "grades": lista, "sala": salas.get(sala, {}), "vivos": [],
			"ondas": int(_dados.get("emboscada_ondas", {}).get(sala, 2)), "pontos": _dados.get("emboscada_pontos", {}).get(sala, []),
			"relogio": 0.0, "espera": 0.0}


func _montar_portao() -> void:
	var p: Array = _dados.get("portao", ["x", 45.0, 62.0, 68.0])
	_portao = _grade("portao", String(p[0]), float(p[1]), float(p[2]), float(p[3]), 6.0)
	if p.size() > 4:
		_portao.set_meta("base", float(p[4]))
		_portao.global_position.y = float(p[4])


func _abrir_portao() -> void:
	_portao_aberto = true
	_som_em(SOM_PORTAO, _portao.global_position + Vector3.UP * 3.0, 0.6)
	GlobalUtils.shake_camera(0.6, 1.4)
	_subir(_portao, true, 4.0)


func _na_sala(sala: Dictionary, p: Vector3, margem: float) -> bool:
	if sala.is_empty():
		return false
	if sala.has("y0") and (p.y < float(sala["y0"]) - 1.0 or p.y > float(sala["y1"]) + 1.0):
		return false
	return p.x > float(sala["x0"]) + margem and p.x < float(sala["x1"]) - margem \
		and p.z > float(sala["z0"]) + margem and p.z < float(sala["z1"]) - margem


func _passo_emboscadas(delta: float) -> void:
	if _player == null:
		return
	var p := _player.global_position
	for nome in _emboscadas:
		var e: Dictionary = _emboscadas[nome]
		match int(e["estado"]):
			0:
				if _na_sala(e["sala"], p, 2.5) and not GlobalEvents.in_cutscene:
					_comecar_emboscada(nome)
			1:
				e["relogio"] = float(e["relogio"]) + delta
				var vivos: Array = (e["vivos"] as Array).filter(func(c) -> bool: return _vivo(c))
				e["vivos"] = vivos
				if float(e["relogio"]) > PRAZO_DA_EMBOSCADA:
					_fim_da_emboscada(nome)
				elif vivos.is_empty():
					if int(e["ondas"]) <= 0:
						_fim_da_emboscada(nome)
					else:
						e["espera"] = float(e["espera"]) - delta
						if float(e["espera"]) <= 0.0:
							_onda(nome)


func _comecar_emboscada(nome: String) -> void:
	var e: Dictionary = _emboscadas[nome]
	e["estado"] = 1
	e["relogio"] = 0.0
	e["espera"] = 1.2
	for g in e["grades"]:
		_subir(g, false, GRADE_DESCE)
		_som_em(SOM_GRADE, (g as Node3D).global_position + Vector3.UP * 2.0, 0.8)
	GlobalUtils.shake_camera(0.3, 0.4)
	GlobalUtils.show_center_message("i5_aviso", tr("AVISO_I5_EMBOSCADA"), 18, 3.5)


## Uma onda: `POR_ONDA` inimigos surgem de poças de sangue nos pontos mais
## longe do Maycow.
func _onda(nome: String) -> void:
	var e: Dictionary = _emboscadas[nome]
	e["ondas"] = int(e["ondas"]) - 1
	e["espera"] = ENTRE_ONDAS
	var pontos: Array = (e["pontos"] as Array).duplicate()
	var p := _player.global_position
	pontos.sort_custom(func(a, b) -> bool:
		return Vector2(float(a[0]) - p.x, float(a[1]) - p.z).length() > Vector2(float(b[0]) - p.x, float(b[1]) - p.z).length())
	var quantos := POR_ONDA + (1 if _capitulo >= 5 and int(e["ondas"]) == 0 else 0)
	for k in range(mini(quantos, pontos.size())):
		var onde := Vector3(float(pontos[k][0]), 0.05 + _altura(pontos[k]), float(pontos[k][1]))
		_surgir(nome, onde)


func _surgir(nome: String, onde: Vector3) -> void:
	var e: Dictionary = _emboscadas[nome]
	# reserva a vaga já, senão a onda seguinte sai antes deste nascer
	var marcador := Node3D.new()
	marcador.name = "surgindo"
	add_child(marcador)
	(e["vivos"] as Array).append(marcador)
	Magia.poca(self, onde, Color(0.5, 0.0, 0.02), 1.6, 1.8)
	Magia.nevoa(self, onde + Vector3.UP * 0.8, Color(0.45, 0.02, 0.02, 0.9), 1.4)
	_som_em(SOM_SURGIR, onde, 0.8)
	await get_tree().create_timer(0.9, false).timeout
	if not is_inside_tree():
		return
	var corpo := _por_inimigo(_proximo_tipo(), onde, true)
	(e["vivos"] as Array).erase(marcador)
	marcador.queue_free()
	if corpo:
		(e["vivos"] as Array).append(corpo)


func _fim_da_emboscada(nome: String) -> void:
	var e: Dictionary = _emboscadas[nome]
	e["estado"] = 2
	for g in e["grades"]:
		_subir(g, true, GRADE_SOBE)
	GlobalUtils.show_center_message("i5_aviso", tr("AVISO_I5_EMBOSCADA_FIM"), 18, 4.0)
	_aviso_do_selo()


# ==============================================================================
# O LUGAR
# ==============================================================================

func _passo(delta: float) -> void:
	_relogio -= delta
	if _relogio <= 0.0:
		_relogio = 0.5
		_passo_carga()
		_passo_inimigos()
	_passo_emboscadas(delta)
	if _selo_perto != "" and not GlobalEvents.in_cutscene and not get_tree().paused \
			and Input.is_action_just_pressed("ui_accept"):
		var s: Dictionary = _selos.get(_selo_perto, {})
		var emb: Dictionary = _emboscadas.get(String(s.get("sala", "")), {})
		if not s.is_empty() and not s["rompido"] and (emb.is_empty() or int(emb["estado"]) == 2):
			_romper(_selo_perto)
	for id in _selos:
		var s: Dictionary = _selos[id]
		if not s["rompido"]:
			(s["anel"] as Node3D).rotate_y(delta * 0.8)
	_passo_terror(delta)


func _passo_terror(delta: float) -> void:
	if _player == null or GlobalEvents.in_cutscene:
		return
	_olhos_prazo -= delta
	if _olhos_prazo <= 0.0:
		_olhos_prazo = randf_range(18.0, 34.0)
		_olhos()
	_apagao_prazo -= delta
	if _apagao_prazo <= 0.0:
		_apagao_prazo = randf_range(45.0, 85.0)
		_apagao()
	_sussurro_prazo -= delta
	if _sussurro_prazo <= 0.0:
		_sussurro_prazo = randf_range(24.0, 48.0)
		_sussurrar()
	_grito_prazo -= delta
	if _grito_prazo <= 0.0:
		_grito_prazo = randf_range(55.0, 110.0)
		_gritar()


## Um par de olhos vermelhos acende no fundo de um corredor, a 14-34 m, pisca
## e some.
func _olhos() -> void:
	var p := _player.global_position
	var opcoes: Array = []
	for o in _dados.get("olhos", []):
		var d := Vector2(float(o[0]) - p.x, float(o[1]) - p.z).length()
		if d > 14.0 and d < 34.0:
			opcoes.append(o)
	if opcoes.is_empty():
		return
	var o: Array = opcoes[randi() % opcoes.size()]
	var raiz := Node3D.new()
	add_child(raiz)
	raiz.global_position = Vector3(float(o[0]), randf_range(1.5, 2.1) + _altura(o), float(o[1]))
	raiz.look_at(Vector3(p.x, raiz.global_position.y, p.z), Vector3.UP)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.1, 0.05, 0.0)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.1, 0.05)
	mat.emission_energy_multiplier = 0.0
	for x in [-0.09, 0.09]:
		var olho := MeshInstance3D.new()
		var esf := SphereMesh.new()
		esf.radius = 0.035
		esf.height = 0.05
		olho.mesh = esf
		olho.material_override = mat
		olho.position = Vector3(x, 0.0, 0.0)
		raiz.add_child(olho)
	var t := create_tween()
	t.tween_method(_brilho_olhos.bind(mat), 0.0, 1.0, 0.8)
	t.tween_interval(randf_range(0.7, 1.4))
	t.tween_method(_brilho_olhos.bind(mat), 1.0, 0.0, 0.07)
	t.tween_method(_brilho_olhos.bind(mat), 0.0, 1.0, 0.09)
	t.tween_interval(randf_range(0.5, 1.4))
	t.tween_method(_brilho_olhos.bind(mat), 1.0, 0.0, 0.6)
	t.tween_callback(raiz.queue_free)


func _brilho_olhos(v: float, mat: StandardMaterial3D) -> void:
	mat.albedo_color.a = v
	mat.emission_energy_multiplier = 6.0 * v


## A luz da sala em que ele está cai — tudo de uma vez — e volta.
func _apagao() -> void:
	var sala := _sala_do_player()
	if sala == "":
		return
	var nomes: Array = _dados.get("luzes_por_sala", {}).get(sala, [])
	var luzes: Array = []
	for n in nomes:
		var l := get_node_or_null("luzes/" + String(n)) as Light3D
		if l and l.visible:
			luzes.append(l)
	if luzes.is_empty():
		return
	# dois tremores e o escuro
	for k in 2:
		for l in luzes:
			(l as Light3D).visible = false
		await get_tree().create_timer(randf_range(0.05, 0.12), false).timeout
		for l in luzes:
			if is_instance_valid(l):
				(l as Light3D).visible = true
		await get_tree().create_timer(randf_range(0.08, 0.2), false).timeout
	for l in luzes:
		if is_instance_valid(l):
			(l as Light3D).visible = false
	if randf() < 0.6:
		_sussurrar()
	await get_tree().create_timer(randf_range(1.6, 3.2), false).timeout
	for l in luzes:
		if is_instance_valid(l):
			(l as Light3D).visible = true


func _sala_do_player() -> String:
	var p := _player.global_position
	var salas: Dictionary = _dados.get("salas", {})
	for nome in salas:
		if _na_sala(salas[nome], p, 0.0):
			return String(nome)
	return ""


func _sussurrar() -> void:
	var s := get_node_or_null("sons/sussurro") as AudioStreamPlayer3D
	if s == null or s.stream == null:
		return
	var a := randf() * TAU
	var p := _player.global_position
	s.global_position = p + Vector3(cos(a) * 6.0, 1.6, sin(a) * 6.0)
	s.pitch_scale = randf_range(0.78, 0.92)
	s.play()
	var b := a + randf_range(1.6, 2.6) * (1.0 if randf() < 0.5 else -1.0)
	create_tween().tween_property(s, "global_position", p + Vector3(cos(b) * 6.0, 1.6, sin(b) * 6.0), 5.0)


func _gritar() -> void:
	var s := get_node_or_null("sons/grito") as AudioStreamPlayer3D
	if s == null or s.stream == null:
		return
	var a := randf() * TAU
	s.global_position = _player.global_position + Vector3(cos(a) * 40.0, 2.0, sin(a) * 40.0)
	s.pitch_scale = randf_range(0.55, 0.75)
	s.play()


func _som_em(caminho: String, onde: Vector3, tom: float = 1.0) -> void:
	if not ResourceLoader.exists(caminho):
		return
	var s := AudioStreamPlayer3D.new()
	s.stream = load(caminho)
	s.pitch_scale = tom
	s.unit_size = 8.0
	s.max_distance = 60.0
	add_child(s)
	s.global_position = onde
	s.play()
	s.finished.connect(s.queue_free)
