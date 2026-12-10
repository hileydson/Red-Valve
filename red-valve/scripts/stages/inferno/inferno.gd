extends "res://scripts/stages/cenario_aberto.gd"

## O INFERNO — mapa de passagem entre duas cenas.
##
## Modelo de `tools/blender/inferno/gerar_inferno.py`, cena de
## `tools/godot/inferno/gerar_cena_inferno.py`: luz, prop e navmesh mexidos no
## editor somem na próxima regeração. Este script é só comportamento.
##
## Caminho linear de ~1 km do PORTÃO (sul) ao PORTAL (norte), passando por oito
## áreas (os marcadores `areas/area_*` dizem onde cada uma fica — é por eles
## que se monta o conteúdo depois). Por conta própria o lugar:
##
##  - GÊISERES no caminho: a boca acende, fumega e cospe uma coluna de fogo;
##    quem estiver em cima queima;
##  - FOGO SUBINDO do mar de lava ao longe, em volta do jogador, o tempo todo;
##  - SOMBRAS gigantes de pé na lava, balançando e andando devagar;
##  - gárgulas cruzando o céu (a base solta), relâmpago vermelho raro.
##
## As duas pontas são PORTAIS (`portal_vortice.gd`): o vento entra neles, e
## quem chega perto é sugado e viaja (`viagem_portal.gd`, as linhas roxas) pra
## `cena_saida` / `cena_entrada`, chegando no marcador `ponto_saida` /
## `ponto_entrada` de lá. Quem chega AQUI por um portal sai cuspido do vórtice
## que fica junto do marcador de chegada (`spawn_entrada` é o do começo,
## `spawn_saida` o do fim).
##
## O inferno 2 herda daqui: o que muda de um mapa pro outro (onde nasce o fogo
## ao longe, pra onde a sombra olha) está em `_ponto_erupcao` e `_giro_sombra`.
##
## CAPÍTULO 5 (`Eventos.caminho_do_jimmy`): o caminho até o Jimmy é inferno 1
## → inferno 2 → arena 3. O portal do fim de cada um está SELADO até o Maycow
## pagar os iron rusks dele (`portal_selado.gd`, o mesmo do Capítulo 4), e o do
## começo do inferno 1 volta pra red valve da oficina, perguntando antes.
## Cada mapa diz o evento do seu portal em `_evento_do_capitulo_5`. Logo
## depois da chegada no inferno 1, no meio do caminho, um PÚLPITO com a chama
## amarela do Cogblade Fire Cross (`pulpito_do_poder.gd`).

@export_group("Ligações")
## Cena do portal do FIM. Vazio = o portal só gira (e não suga).
@export_file("*.tscn") var cena_saida: String = ""
## Onde se chega na `cena_saida`: o nome do marcador de lá ("" = onde ela nasce).
@export var ponto_saida: String = "spawn_entrada"
## Cena do portal do COMEÇO. Vazio = o portal só gira.
@export_file("*.tscn") var cena_entrada: String = ""
## Onde se chega na `cena_entrada`.
@export var ponto_entrada: String = "spawn_saida"

@export_group("Gêiseres")
@export var geiser_espera_min: float = 7.0
@export var geiser_espera_max: float = 20.0
@export var geiser_aviso: float = 1.3
@export var geiser_jato: float = 2.2
@export var geiser_raio: float = 2.6
@export var geiser_dano: int = 10

@export_group("Fogo ao longe")
@export var erupcao_espera_min: float = 1.6
@export var erupcao_espera_max: float = 5.0
@export var erupcao_dist_min: float = 70.0
@export var erupcao_dist_max: float = 240.0

const LAVA := -14.0
const PortalVortice := preload("res://scripts/effects/portal_vortice.gd")
const PortalSelado := preload("res://scripts/effects/portal_selado.gd")
const SessaoDeRusks := preload("res://scripts/stages/inferno/sessao_de_rusks.gd")
const DropsDoParasita := preload("res://scripts/stages/inferno/drops_do_parasita.gd")
const MortesDoInferno := preload("res://scripts/stages/inferno/mortes_do_inferno.gd")
const RegrasDosInfernos := preload("res://scripts/stages/inferno/regras_dos_infernos.gd")
const PulpitoDoPoder := preload("res://scripts/stages/inferno/pulpito_do_poder.gd")
## Itens, lekrosos e inimigos comuns de cada inferno (os quatro passam aqui).
const Povoamento := preload("res://scripts/stages/povoamento_cenarios.gd")
## O púlpito do Fire Cross: no meio do caminho, uns 12 m depois de onde o
## portal do começo cospe o Maycow (`spawn_entrada`, z 393).
const PULPITO_FIRE_CROSS := Vector3(0.0, 0.3, 381.0)
const CENA_OFICINA := "res://scenes/stages/prolog/oficina_jimmy.tscn"
## O nome da red valve na oficina (`capitulo_5_oficina.gd`): o ponto de chegada.
const RED_VALVE_DA_OFICINA := "red_valve"
const CHEGA_SEMPRE_PELO_PORTAL := ["res://scenes/stages/inferno/inferno.tscn",
	"res://scenes/stages/inferno_2/inferno_2.tscn"]

var _geiseres: Array[Dictionary] = []
var _modelo_erupcao: GPUParticles3D
var _erupcao_prazo: float = 1.0
var _sombras: Array[Dictionary] = []
var _portal_saida: Node3D
var _portal_entrada: Node3D


func _preparar() -> void:
	var raiz := get_node_or_null("geiseres")
	if raiz:
		for g in raiz.get_children():
			if not (g is Node3D):
				continue
			var luz := g.get_node_or_null("luz") as OmniLight3D
			if luz:
				luz.visible = false
			_geiseres.append({
				"no": g, "fase": 0, "prazo": randf_range(2.0, geiser_espera_max),
				"aviso": g.get_node_or_null("aviso"), "jato": g.get_node_or_null("jato"),
				"luz": luz, "som": g.get_node_or_null("som"), "tique": 0.0,
			})
	_modelo_erupcao = get_node_or_null("erupcoes/modelo") as GPUParticles3D
	if _modelo_erupcao:
		_modelo_erupcao.emitting = false
		_modelo_erupcao.visible = false

	var modelo := get_node_or_null("modelo")
	if modelo:
		for no in modelo.find_children("SOMBRA_*", "Node3D", true, false):
			var n3 := no as Node3D
			var a := randf() * TAU
			_sombras.append({
				"no": n3, "base": n3.position, "fase": randf() * TAU,
				"dir": Vector3(cos(a), 0.0, sin(a)), "anda": randf() < 0.55,
				"vel": randf_range(0.4, 1.1), "volta": randf_range(40.0, 110.0), "t": 0.0,
			})
			n3.rotation.y = _giro_sombra(n3.position) + randf_range(-0.5, 0.5)

	_ligacoes_do_capitulo_5()
	_portal_saida = _montar_portal("saida", "spawn_saida", cena_saida, ponto_saida)
	_portal_entrada = _montar_portal("entrada", "spawn_entrada", cena_entrada, ponto_entrada)
	_suavizar_laterais_das_escadas()
	_historia_do_capitulo_5()
	_pulpito_do_capitulo_5()
	if not _visita_de_cutscene():
		Povoamento.povoar(self)
		# Capítulo 5: o que o parasita mata deixa bala/sangue pra trás
		if Eventos.capitulo_atual() == Eventos.CAPITULO_5:
			var drops = DropsDoParasita.new()
			drops.name = "drops_do_parasita"
			add_child(drops)
		# infernos 1 e 2: o morto se desintegra e o sangue dele volta pro Maycow
		if RegrasDosInfernos.CENAS.has(scene_file_path):
			var mortes = MortesDoInferno.new()
			mortes.name = "mortes_do_inferno"
			add_child(mortes)
	_portal_do_santuario()
	var ponto := ViagemPortal.pegar_chegada(scene_file_path)
	if ponto != "":
		_chegar(ponto)
	# (2026-12-07) nos infernos 1 e 2 ele SEMPRE chega pelo vórtice do começo,
	# mesmo sem ter vindo por portal (carregou o save, morreu e voltou, viagem
	# de debug): o corpo queimando e surgindo, como nos infernos 3 e 4
	elif CHEGA_SEMPRE_PELO_PORTAL.has(scene_file_path) and not _visita_de_cutscene():
		_chegar.call_deferred("spawn_entrada")


# ==============================================================================
# O CAPÍTULO 5
# ==============================================================================
## O evento que paga o portal do FIM deste mapa no Capítulo 5, ou "" se o mapa
## não faz parte do caminho até o Jimmy (o inferno 3 e o 4).
func _evento_do_capitulo_5() -> String:
	return Eventos.CAP5_PORTAL_INFERNO_1


## O objetivo deste mapa no caminho até o Jimmy.
func _objetivo_do_capitulo_5() -> String:
	return "OBJ_CAP5_INFERNO_1"


## O portal do começo do inferno 1 volta pra red valve da oficina. Roda antes
## de os portais serem montados (eles leem `cena_entrada`).
func _ligacoes_do_capitulo_5() -> void:
	if _evento_do_capitulo_5() != Eventos.CAP5_PORTAL_INFERNO_1 or not Eventos.caminho_do_jimmy():
		return
	cena_entrada = CENA_OFICINA
	ponto_entrada = RED_VALVE_DA_OFICINA


## O portal do fim selado até pagar, e o que fazer agora.
func _historia_do_capitulo_5() -> void:
	var evento := _evento_do_capitulo_5()
	if evento == "" or not Eventos.caminho_do_jimmy():
		return
	# a volta pra oficina só leva quem quer (não suga quem passou perto)
	if evento == Eventos.CAP5_PORTAL_INFERNO_1 and _portal_entrada:
		_portal_entrada.com_prompt = true
	if _portal_saida and Eventos.portal_do_capitulo_5_selado(evento):
		_selar(_portal_saida, evento)
	GlobalUtils.mostrar_objetivo(tr(_objetivo_do_capitulo_5()), 40.0)


## O púlpito da chama amarela (o Fire Cross), só no inferno 1 e enquanto ela
## não foi pega.
func _pulpito_do_capitulo_5() -> void:
	if _evento_do_capitulo_5() != Eventos.CAP5_PORTAL_INFERNO_1 \
			or not Eventos.pode(Eventos.CAP5_PODER_FIRE_CROSS):
		return
	var p = PulpitoDoPoder.new()
	p.name = "pulpito_fire_cross"
	p.evento = Eventos.CAP5_PODER_FIRE_CROSS
	p.poder = Eventos.PODER_FIRE_CROSS
	p.cor = PulpitoDoPoder.AuraDoAmuleto.AMARELO
	p.cor_miolo = PulpitoDoPoder.AuraDoAmuleto.DOURADO
	p.prompt = "PROMPT_TOCAR_CHAMA_AMARELA"
	add_child(p)
	p.global_position = PULPITO_FIRE_CROSS


## Põe o selo de iron rusks no portal (`portal_selado.gd`).
func _selar(portal: Node3D, evento: String) -> void:
	var selo = PortalSelado.new()
	selo.name = "selo"
	selo.evento = evento
	portal.add_child(selo)
	if not selo.is_queued_for_deletion():
		# sem os rusks, os inimigos vêm até o pentagrama um a um (`sessao_de_rusks.gd`)
		var sessao = SessaoDeRusks.new()
		sessao.name = "sessao_de_rusks"
		sessao.portal = portal
		sessao.selo = selo
		sessao.centro = get_node_or_null("boss/mini_boss") as Node3D
		add_child(sessao)


## Para onde a SOMBRA em `p` olha. Aqui, pro caminho (o centro do mapa é x=0).
func _giro_sombra(p: Vector3) -> float:
	return atan2(-p.x, 0.0)


## Onde nasce o próximo fogo ao longe; Vector3.INF = nenhum desta vez. Aqui,
## no mar de lava em volta da câmera.
func _ponto_erupcao(cam: Camera3D) -> Vector3:
	var a := randf() * TAU
	var r := randf_range(erupcao_dist_min, erupcao_dist_max)
	var p := cam.global_position + Vector3(cos(a) * r, 0.0, sin(a) * r)
	p.y = LAVA
	return p


func _passo(delta: float) -> void:
	_passo_geiseres(delta)
	_passo_erupcoes(delta)
	_passo_sombras(delta)


# ==============================================================================
# GÊISERES
# ==============================================================================
func _passo_geiseres(delta: float) -> void:
	for g in _geiseres:
		g["prazo"] = float(g["prazo"]) - delta
		match int(g["fase"]):
			0:
				if g["prazo"] <= 0.0:
					g["fase"] = 1
					g["prazo"] = geiser_aviso
					if g["aviso"]:
						g["aviso"].emitting = true
					if g["luz"]:
						g["luz"].visible = true
						g["luz"].light_energy = 1.0
			1:
				if g["luz"]:
					var t := 1.0 - clampf(float(g["prazo"]) / geiser_aviso, 0.0, 1.0)
					g["luz"].light_energy = 1.0 + 3.0 * t * t
				if g["prazo"] <= 0.0:
					g["fase"] = 2
					g["prazo"] = geiser_jato
					g["tique"] = 0.0
					if g["jato"]:
						g["jato"].emitting = true
					if g["som"]:
						g["som"].pitch_scale = randf_range(0.85, 1.1)
						g["som"].play()
			2:
				if g["luz"]:
					g["luz"].light_energy = 7.0 + randf_range(-1.5, 1.5)
				g["tique"] = float(g["tique"]) - delta
				if g["tique"] <= 0.0:
					g["tique"] = 0.5
					_queimar(g["no"] as Node3D)
				if g["prazo"] <= 0.0:
					g["fase"] = 0
					g["prazo"] = randf_range(geiser_espera_min, geiser_espera_max)
					if g["aviso"]:
						g["aviso"].emitting = false
					if g["jato"]:
						g["jato"].emitting = false
					if g["luz"]:
						g["luz"].visible = false


func _queimar(geiser: Node3D) -> void:
	var p := geiser.global_position
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player and player.has_method("take_damage"):
		var d := Vector2(player.global_position.x - p.x, player.global_position.z - p.z).length()
		if d < geiser_raio and player.global_position.y < p.y + 8.0:
			player.take_damage(geiser_dano)
	for inimigo in get_tree().get_nodes_in_group("enemies"):
		if inimigo is Node3D and inimigo.has_method("take_damage"):
			var q := (inimigo as Node3D).global_position
			if Vector2(q.x - p.x, q.z - p.z).length() < geiser_raio:
				inimigo.take_damage(geiser_dano)


# ==============================================================================
# FOGO SUBINDO DO MAR DE LAVA
# ==============================================================================
func _passo_erupcoes(delta: float) -> void:
	if _modelo_erupcao == null:
		return
	_erupcao_prazo -= delta
	if _erupcao_prazo > 0.0:
		return
	_erupcao_prazo = randf_range(erupcao_espera_min, erupcao_espera_max)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := _ponto_erupcao(cam)
	if p == Vector3.INF:
		return
	var e := _modelo_erupcao.duplicate() as GPUParticles3D
	add_child(e)
	e.global_position = p
	e.scale = Vector3.ONE * randf_range(0.7, 1.6)
	e.visible = true
	e.restart()
	e.emitting = true
	get_tree().create_timer(e.lifetime + 1.0).timeout.connect(e.queue_free)


# ==============================================================================
# SOMBRAS
# ==============================================================================
func _passo_sombras(delta: float) -> void:
	for s in _sombras:
		var no: Node3D = s["no"]
		if not is_instance_valid(no):
			continue
		var f: float = float(s["fase"]) + _tempo * 0.35
		# balança como coisa que respira (e bem devagar, que é grande)
		no.rotation.z = sin(f) * 0.035
		no.rotation.x = sin(f * 0.7 + 1.3) * 0.02
		if s["anda"]:
			s["t"] = float(s["t"]) + delta
			if s["t"] > s["volta"]:
				s["t"] = 0.0
				s["dir"] = -(s["dir"] as Vector3)
			no.position += (s["dir"] as Vector3) * float(s["vel"]) * delta
			# passo: sobe e desce um pouco a cada passada
			no.position.y = (s["base"] as Vector3).y + absf(sin(_tempo * 0.6 + float(s["fase"]))) * 1.2


# ==============================================================================
# PONTAS
# ==============================================================================
## O portal da área `area_nome`, no vórtice mais perto dela, olhando pro
## marcador `spawn_nome` (é de lá que se chega e é pra lá que se é cuspido).
func _montar_portal(area_nome: String, spawn_nome: String, cena: String, ponto: String) -> Node3D:
	var area := get_node_or_null(area_nome) as Area3D
	if area == null:
		return null
	var vortice: MeshInstance3D = null
	var melhor := INF
	for no in get_children():
		var m := no as MeshInstance3D
		# o poço do inferno 2 é o fundo do funil (PlaneMesh), não um portal
		if m == null or not ("redemoinho" in String(m.name)) or not (m.mesh is QuadMesh):
			continue
		var d := m.global_position.distance_to(area.global_position)
		if d < melhor:
			melhor = d
			vortice = m
	# a área fica no vórtice; um longe é o da outra ponta
	if vortice == null or melhor > 40.0:
		return null
	var tam := (vortice.mesh as QuadMesh).size
	var spawn := get_node_or_null(spawn_nome) as Node3D
	var frente := (spawn.global_position - vortice.global_position) if spawn else vortice.global_basis.z
	var portal := PortalVortice.new()
	portal.name = "portal_" + area_nome
	add_child(portal)
	portal.montar(vortice, maxf(tam.x, tam.y) * 0.5, frente, cena, ponto)
	area.body_entered.connect(func(corpo: Node3D) -> void:
		if _eh_player(corpo):
			portal.tentar_sugar(corpo))
	return portal


## Chegou por portal: põe o jogador no marcador e, se ele for o de um dos dois
## portais daqui, o portal o cospe pra fora.
func _chegar(ponto: String) -> void:
	var marcador := get_node_or_null(ponto) as Node3D
	var player := get_node_or_null("Player") as CharacterBody3D
	if marcador == null or player == null:
		return
	player.global_transform = Transform3D(marcador.global_basis, marcador.global_position + Vector3.UP)
	# voltou de um santuário: o portal pequeno o cospe
	var dono := marcador.get_parent()
	if dono and dono.has_method("chegar"):
		dono.chegar(player)
		return
	var portal = null
	if ponto == "spawn_entrada":
		portal = _portal_entrada
	elif ponto == "spawn_saida":
		portal = _portal_saida
	if portal:
		portal.ejetar(player, marcador)


## O PORTAL PEQUENO DO SANTUÁRIO (2026-12-10): no meio dos infernos 1, 3 e 4,
## na beira do caminho, o portal pequeno que leva ao santuário da aura daquele
## inferno (`scripts/stages/santuarios/`). Ponto no chão medido no navmesh de
## cada um; o portal olha pro meio do caminho.
const PortalPequeno := preload("res://scripts/stages/santuarios/portal_pequeno.gd")
const AurasDasArmas := preload("res://scripts/systems/auras_das_armas.gd")
const SANTUARIOS := {
	"res://scenes/stages/inferno/inferno.tscn": {"cena": "res://scenes/stages/santuarios/forja_afogada.tscn",
		"aura": "fogo", "pos": Vector3(-10.0, -0.04, 70.2), "frente": Vector3(1, 0, 0)},
	"res://scenes/stages/inferno_3/inferno_3.tscn": {"cena": "res://scenes/stages/santuarios/torre_do_raio.tscn",
		"aura": "luz", "pos": Vector3(-6.5, 4.34, -30.0), "frente": Vector3(1, 0, 0)},
	"res://scenes/stages/inferno_4/inferno_4.tscn": {"cena": "res://scenes/stages/santuarios/poco_gelado.tscn",
		"aura": "gelo", "pos": Vector3(13.0, 21.15, 4.37), "frente": Vector3(1, 0, 0)},
}

func _portal_do_santuario() -> void:
	var d: Dictionary = SANTUARIOS.get(scene_file_path, {})
	if d.is_empty() or _visita_de_cutscene():
		return
	var p = PortalPequeno.new()
	p.name = "portal_santuario"
	p.destino = String(d["cena"])
	p.ponto_destino = "portal_chegada"
	p.cor = AurasDasArmas.cor(String(d["aura"]))
	p.frente = d["frente"]
	p.position = d["pos"]
	add_child(p)


func _eh_player(corpo: Node3D) -> bool:
	return corpo.is_in_group("player") or corpo.name.to_lower() == "player"



# ==============================================================================
# AS LATERAIS DAS ESCADAS DOS ANÉIS (2026-12-05: "fiquei agarrado numa parede
# invisível... desci a escada pelos lados"). A escada desenhada embaixo dos
# anéis de portal tem colisão de RAMPA (16 m de largura, até 26 m do anel), e
# a lateral dela fica até ~0,9 m acima do chão ao lado. O Maycow não pula:
# quem desce pelo lado não volta pra escada. Aqui, em cada lateral, uma rampa
# rasa (só colisão) do topo da rampa até o chão a LARGURA_DA_LATERAL m.
# ==============================================================================
const LARGURA_DA_LATERAL := 2.6
## [nome da área do anel, sentido em z da escada] por cena (os anéis de
## `_anel`/`anel_portal` dos geradores dos infernos 1 e 2).
const ESCADAS_DOS_ANEIS := {
	"res://scenes/stages/inferno/inferno.tscn": [["saida", 1.0], ["entrada", -1.0]],
	"res://scenes/stages/inferno_2/inferno_2.tscn": [["entrada", -1.0]],
}

func _suavizar_laterais_das_escadas() -> void:
	var lista: Array = ESCADAS_DOS_ANEIS.get(scene_file_path, [])
	if lista.is_empty():
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var esp := get_world_3d().direct_space_state
	var corpo := StaticBody3D.new()
	corpo.name = "laterais_das_escadas"
	corpo.collision_layer = 2
	corpo.collision_mask = 0
	var n := 0
	for item in lista:
		var area := get_node_or_null(String(item[0])) as Node3D
		if area == null:
			continue
		var c := area.global_position
		var f := float(item[1])
		for s: float in [-1.0, 1.0]:
			# Um PRISMA de faces planas por lateral: cunhas emendadas deixavam
			# quina na emenda, e uma superfície que seguisse o terreno dobrava
			# onde ele varia — a cápsula travava nas dobras. A tampa cobre a
			# QUINA da rampa (+3 cm, 1,3 m pra dentro: a quina contava como
			# chão e prendia o passo) e o plano desce sempre a mesma QUEDA (o
			# maior degrau medido); onde o degrau é menor ele fica enterrado.
			var z0: float = c.z + 8.0 * f
			var z1: float = c.z + 26.0 * f
			var h0: float = _altura_do_chao(esp, Vector3(c.x + s * 7.5, c.y + 20.0, z0))
			var h1: float = _altura_do_chao(esp, Vector3(c.x + s * 7.5, c.y + 20.0, z1))
			if is_nan(h0) or is_nan(h1):
				continue
			var queda := 0.0
			for dz in range(8, 28, 2):
				var z: float = c.z + float(dz) * f
				var h: float = lerpf(h0, h1, (float(dz) - 8.0) / 18.0)
				var g: float = _altura_do_chao(esp, Vector3(c.x + s * (8.3 + LARGURA_DA_LATERAL), c.y + 20.0, z))
				if not is_nan(g):
					queda = maxf(queda, h - g)
			if queda < 0.12:
				continue
			var xi: float = c.x + s * 7.0
			var xa: float = c.x + s * 8.3
			var xb: float = c.x + s * (8.3 + LARGURA_DA_LATERAL)
			var pts := PackedVector3Array()
			for par in [[z0, h0], [z1, h1]]:
				var z: float = par[0]
				var h: float = par[1]
				pts.append(Vector3(xi, h + 0.03, z))
				# a descida arredondada (parábola): de uma vez, a dobra entre a
				# tampa e o plano também prendia
				for k in 5:
					var t: float = float(k) / 4.0
					pts.append(Vector3(lerpf(xa, xb, t), h + 0.03 - (queda + 0.05) * t * t, z))
				pts.append(Vector3(xi, h - queda - 1.0, z))
				pts.append(Vector3(xb, h - queda - 1.0, z))
			var forma := ConvexPolygonShape3D.new()
			forma.points = pts
			var cs := CollisionShape3D.new()
			cs.shape = forma
			corpo.add_child(cs)
			n += 1
	if n > 0:
		add_child(corpo)
		corpo.global_transform = Transform3D.IDENTITY


func _altura_do_chao(esp: PhysicsDirectSpaceState3D, de: Vector3) -> float:
	var h := esp.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + Vector3.DOWN * 60.0, 2))
	return float(h["position"].y) if not h.is_empty() else NAN

