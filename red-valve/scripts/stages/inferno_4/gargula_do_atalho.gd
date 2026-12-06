extends "res://scripts/stages/inferno_4/gargula_do_limite.gd"

## A GÁRGULA DO ATALHO (Capítulo 4, inferno 4 — 2026-12-04).
##
## Ele já andou esse morro inteiro no Capítulo 1. Vindo da red valve da escola
## depois da Drizzi, uma gárgula o pega logo no começo do mapa, voa por cima
## de tudo e o LARGA no chão um pouco antes do portal do fim (o selado, dos
## iron rusks) — nada de dano: é carona, não ataque.
##
## Mesma câmera, mãos e gárgula da do limite (`gargula_do_limite.gd`); só o
## destino muda: em vez de arremessar dentro do portal do começo, desce e o
## solta `ANTES_DO_PORTAL` metros antes do portal do fim, no caminho.

const ANTES_DO_PORTAL := 22.0
const ALTURA_DA_SOLTURA := 3.2
const DUR_DESCIDA := 1.6

## O portal do fim (pra onde ele vai) e o do começo (de onde ele vem: dá o
## sentido do caminho).
var portal_fim: Node3D
var portal_comeco: Node3D


func carregar(jogador: CharacterBody3D, comeco: Node3D, fim: Node3D) -> void:
	portal_comeco = comeco
	portal_fim = fim
	levar(jogador, fim)


## O chão do caminho, ANTES_DO_PORTAL metros antes do portal do fim (do lado
## de quem vem do começo), encaixado no navmesh.
func _chao_de_soltura() -> Vector3:
	var rumo := portal_comeco.global_position - portal_fim.global_position
	rumo.y = 0.0
	rumo = rumo.normalized() if rumo.length() > 0.1 else Vector3.BACK
	var p := portal_fim.global_position + rumo * ANTES_DO_PORTAL
	var mapa := player.get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(mapa) > 0:
		p = NavigationServer3D.map_get_closest_point(mapa, p)
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 30.0, p + Vector3.DOWN * 30.0, 2)
	var chao := player.get_world_3d().direct_space_state.intersect_ray(q)
	if not chao.is_empty():
		p = chao["position"]
	return p


func _roteiro() -> void:
	_entrar_em_cena()
	GlobalUtils.esconder_objetivo()
	filtro = FiltroCinema.criar(self, "inferno", -1)
	filtro.ajustar("calor", 0.1)
	filtro.mao = 1.2
	filtro.entrar(0.6)

	var alt_olho := _altura_do_olho()
	var olho := player.global_position + Vector3.UP * alt_olho
	var frente := _frente_do_jogador()
	frente.y = 0.0
	frente = frente.normalized() if frente.length_squared() > 0.001 else Vector3.FORWARD
	var lado := -frente
	var ponto_pega := olho + Vector3.UP * 0.9
	var chao_alvo := _chao_de_soltura()

	var fp := load(CENA_FP).instantiate() as Node3D
	get_tree().current_scene.add_child(fp)
	var cam_jogo := get_viewport().get_camera_3d()
	var partida := cam_jogo.global_position if is_instance_valid(cam_jogo) \
			else olho + Vector3.UP * 2.0 - frente * 3.0
	fp.plantar(partida, olho + frente * 6.0)
	fp.lente(FOV_TROCA)
	fp.borrar(BORRAO_TROCA)
	fp.assumir_camera()
	fp.tocar(&"idle")
	fp.lente_padrao(DURACAO_MERGULHO)
	fp.borrar(0.0, DURACAO_MERGULHO * 1.25)

	var g0 := ponto_pega + lado * DIST_ENTRADA + Vector3.UP * ALT_ENTRADA
	var gargula := _nascer_gargula(g0, ponto_pega)
	_subir_asas(DUR_CHEGADA)

	# --- 1) ela chega por trás e de cima ---
	var g1 := g0 - lado * 10.0 - Vector3.UP * 2.0
	var g2 := ponto_pega + lado * 7.0 + Vector3.UP * 5.0
	var defendeu := false
	await _fase(DUR_CHEGADA, func(k: float) -> void:
		if not is_instance_valid(fp) or not is_instance_valid(gargula):
			return
		var pos_g := _bezier(g0, g1, g2, ponto_pega, k)
		gargula.voo_dirigido_ir(pos_g, lerpf(0.6, 1.0, k))
		var entrada: float = clampf(k * DUR_CHEGADA / DURACAO_MERGULHO, 0.0, 1.0)
		entrada = Tween.interpolate_value(0.0, 1.0, entrada, 1.0, Tween.TRANS_CUBIC, Tween.EASE_OUT)
		var mira: Vector3 = (olho + frente * 6.0).lerp(pos_g, smoothstep(0.15, 0.6, k))
		fp.plantar(partida.lerp(olho, entrada), mira)
		if not defendeu and k > 0.6:
			defendeu = true
			_resmungar(1.0, -2.0)
			fp.tocar(&"defesa", 1.0, 0.16)
			GlobalUtils.vibrate_controller(null, 0.5, 0.5, 0.25))
	if not _vale_continuar(fp):
		_desistir(fp, gargula)
		return

	# --- 2) agarrou ---
	if is_instance_valid(gargula):
		gargula.voo_dirigido_frear()
	fp.tocar(&"agarrado")
	# pendurado nas garras: a câmera balança até ela soltar (2026-12-06)
	fp.carregado = 1.0
	_sons_do_agarrao()
	fp.tremer(0.030, 0.6)
	if is_instance_valid(filtro):
		filtro.impacto(1.0, Color(1.0, 0.55, 0.22), true)
		filtro.mao = 2.4
	fp.piscar(Color(1.0, 0.62, 0.25), 0.42, 0.02, 0.35)
	GlobalUtils.vibrate_controller(null, 1.0, 1.0, 0.5)
	await _fase(DUR_AGARRAO, func(k: float) -> void:
		if not is_instance_valid(fp) or not is_instance_valid(gargula):
			return
		var pos_g: Vector3 = ponto_pega + Vector3.UP * lerpf(0.0, 1.2, k)
		gargula.voo_dirigido_ir(pos_g, 1.0)
		fp.plantar(pos_g - Vector3.UP * PENDURADO - lado * (ARRASTADO * k),
				pos_g + Vector3.UP * 0.9, lerpf(0.14, -0.10, k)))
	if not _vale_continuar(fp):
		_desistir(fp, gargula)
		return

	# --- 3) o voo por cima do morro, até em cima do ponto de soltura ---
	var soltura := chao_alvo + Vector3.UP * (ALTURA_DA_SOLTURA + PENDURADO)
	var s0 := ponto_pega + Vector3.UP * 1.2
	var cruzeiro := maxf(s0.y, soltura.y) + ALT_CRUZEIRO
	var s1 := s0.lerp(soltura, 0.25)
	s1.y = cruzeiro
	var s2 := s0.lerp(soltura, 0.8)
	s2.y = cruzeiro
	var dur_voo := clampf(s0.distance_to(soltura) / VELOCIDADE, DUR_VOO_MIN, DUR_VOO_MAX)
	_resmungos_ate(DUR_AGARRAO + dur_voo)
	var anterior := s0
	var portal_pos := portal_fim.global_position
	if is_instance_valid(filtro):
		filtro.ajustar("borrao_radial", 0.18, 1.5)
	await _fase(dur_voo, func(k: float) -> void:
		if not is_instance_valid(fp) or not is_instance_valid(gargula):
			return
		var suave: float = Tween.interpolate_value(0.0, 1.0, k, 1.0, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
		var pos_g := _bezier(s0, s1, s2, soltura, suave)
		var rumo := pos_g - anterior
		rumo.y = 0.0
		rumo = rumo.normalized() if rumo.length_squared() > 0.0000001 else -lado
		anterior = pos_g
		gargula.voo_dirigido_ir(pos_g, lerpf(1.0, 0.75, suave))
		var olho_voo := pos_g - Vector3.UP * PENDURADO - rumo * ARRASTADO
		var adiante := olho_voo + rumo * 30.0 - Vector3.UP * 12.0
		var alvo: Vector3 = (pos_g + Vector3.UP * 0.9).lerp(adiante, smoothstep(0.05, 0.25, k))
		# no fim ele já olha o portal do fim: é pra lá que vai
		alvo = alvo.lerp(portal_pos, smoothstep(0.55, 0.9, k))
		fp.plantar(olho_voo, alvo, sin(k * TAU * 1.6) * 0.10))
	if not _vale_continuar(fp):
		_desistir(fp, gargula)
		return

	# --- 4) desce e solta, perto do chão: ele cai de pé ---
	var rumo_fim := portal_pos - chao_alvo
	rumo_fim.y = 0.0
	rumo_fim = rumo_fim.normalized() if rumo_fim.length() > 0.1 else -lado
	_fugir(gargula, soltura, rumo_fim)
	_sons_da_soltura()
	fp.carregado = 0.0
	fp.tocar(&"queda")
	var de := fp.global_position
	var caido := chao_alvo + Vector3.UP * (_altura_do_corpo + alt_olho)
	await _fase(0.55, func(k: float) -> void:
		if not is_instance_valid(fp):
			return
		var desce: float = k * k
		fp.plantar(de.lerp(caido, desce), caido + rumo_fim * 8.0, 0.0)
		fp.borrar(lerpf(0.0, 0.5, desce)))
	if not _vale_continuar(fp):
		_desistir(fp, gargula)
		return
	fp.tocar(&"chao")
	_sons_do_chao()
	fp.tremer(0.05, 0.35)
	fp.borrar(0.0, 0.4)
	GlobalUtils.vibrate_controller(null, 0.7, 0.7, 0.35)
	_plantar_jogador(chao_alvo)
	if is_instance_valid(player):
		player.look_at(Vector3(portal_pos.x, player.global_position.y, portal_pos.z), Vector3.UP)
	await _esperar(0.5)
	if is_instance_valid(fp):
		fp.tocar(&"idle")
	_sair(fp, gargula, chao_alvo)
	if is_instance_valid(filtro):
		filtro.sair()
