extends "res://scripts/cutscenes/cutscene_cap1.gd"

## A PRIMEIRA TRAVESSIA DA RED VALVE DO PORÃO (Capítulo 1).
##
## O Maycow entra na câmara grande e a porta o chama: ele ANDA até ela em
## terceira pessoa (o andar de verdade do player, com a animação e os passos —
## 2026-12-05: antes a câmera entrava nos olhos dele de cara e ele "deslizava"
## até a porta, mudo), e só perto dela a câmera entra nos olhos (primeira
## pessoa, com as mãos — `player_cutscene_fp.tscn`) pros últimos passos. A
## porta abre num tranco, o vento puxa, a câmera é engolida pelo redemoinho e
## a VIAGEM de portal leva ao começo do inferno 4 (as linhas roxas de
## `viagem_portal.gd` — a mesma transição de toda travessia).
##
## Daí em diante a porta só abre por prompt (ver `porao.gd`).

const CENA_FP := "res://scenes/player/cutscene_fp/player_cutscene_fp.tscn"
const ViagemPortal := preload("res://scripts/systems/viagem_portal.gd")
## Os últimos passos, já em primeira pessoa.
const DUR_ANDAR := 1.6
## Onde a caminhada de terceira pessoa termina: tanto além da `_frente_da_porta`.
const RESTO_EM_FP := 1.3
## A caminhada de terceira pessoa não passa disto: entrando longe na câmara,
## a cena começa no preto com ele já mais perto.
const MAX_ANDAR := 8.0

var porta: Node3D
## O evento que a travessia conclui (vazio = a do porão, `CAP1_RED_VALVE`). A
## red valve da oficina, no Capítulo 5, usa a mesma cena.
var evento: String = ""
var _fp: Node3D


func rodar(dono: Node3D, jogador: CharacterBody3D) -> void:
	# o acabamento de cinema: o frio do porão (Capítulo 1) ou a lâmpada da
	# oficina (Capítulo 5)
	travar(dono, jogador, 70.0, "escola_escura" if evento == "" else "interior")
	if filtro:
		filtro.mao = 1.6
	await _andar_ate_a_porta()
	if not vale():
		encerrar()
		return
	var olho := _olho()
	var frente := _frente_da_porta()
	_fp = (load(CENA_FP) as PackedScene).instantiate() as Node3D
	cena.add_child(_fp)
	_fp.plantar(olho, porta.global_position + Vector3.UP * 1.4)
	_fp.assumir_camera()
	_fp.tocar(&"idle")
	esconder_modelo(true)
	await esperar(0.25)
	if not vale():
		encerrar()
		return
	# os últimos passos até a porta, balançando como passo (e soando)
	var alvo_olhar := porta.global_position + Vector3.UP * 1.3
	var de := olho
	var ate := frente + Vector3.UP * (olho.y - player.global_position.y)
	var pisadas := {}
	await fase(DUR_ANDAR, func(k: float) -> void:
		var e := suave(k)
		var p := de.lerp(ate, e) + Vector3.UP * sin(k * TAU * 2.0) * 0.03
		_fp.mirar(p, alvo_olhar, 6.0, 5.0, sin(k * TAU * 1.0) * 0.012)
		var n := int(k * 4.0)
		if n < 4 and not pisadas.has(n):
			pisadas[n] = true
			_pisar(n))
	if not vale():
		encerrar()
		return
	await porta.abrir_sem_sugar()
	_fp.tremer(0.02, 1.6)
	if filtro:
		# a porta escancara: o vermelho estoura na lente e o ar fica em brasa
		impacto(0.9, Color(1.0, 0.3, 0.2), true)
		filtro.ajustar("halation", 0.8, 0.8)
		filtro.atmosfera(get_viewport().get_camera_3d(), "brasas", 60)
	_fp.tocar(&"defesa", 1.0, 0.2)
	# o vórtice puxa a câmera pra dentro
	var centro: Vector3 = porta.centro_do_vortice()
	var p0 := _fp.global_position
	Eventos.concluir(evento if evento != "" else Eventos.CAP1_RED_VALVE)
	ViagemPortal.viajar(get_tree(), porta.cena_destino, porta.ponto_destino)
	if filtro:
		# engolido: o quadro estica pro centro e a lente se desfaz
		filtro.mao = 2.4
		filtro.tremer(0.5, 0.2)
		filtro.ajustar("borrao_radial", 0.85, 1.6)
		filtro.ajustar("aberration", 0.014, 1.6)
	await fase(1.6, func(k: float) -> void:
		var e := k * k
		_fp.mirar(p0.lerp(centro, e * 0.85), centro, 10.0, 8.0, e * 0.5)
		_fp.lente(75.0 + e * 40.0))
	# a cena troca por baixo da viagem; se não trocou (sem destino), devolve
	encerrar()


## A caminhada em terceira pessoa: o próprio player anda (auto walk — a
## animação e os passos são os dele), virado pra porta, com a câmera de lado e
## atrás, baixa, acompanhando.
func _andar_ate_a_porta() -> void:
	var fim := _frente_da_porta() + _frente_porta() * RESTO_EM_FP
	var pe := player.global_position
	var rumo := Vector3(fim.x - pe.x, 0.0, fim.z - pe.z)
	var dist := rumo.length()
	if dist < 0.4:
		return
	rumo /= dist
	if dist > MAX_ANDAR:
		# longe demais: começa no preto com ele já a MAX_ANDAR da porta
		_tela.modulate.a = 1.0
		player.velocity = Vector3.ZERO
		player.global_position = Vector3(fim.x, pe.y, fim.z) - rumo * MAX_ANDAR
		dist = MAX_ANDAR
		escurecer(0.0, 0.8)
	var lado := rumo.cross(Vector3.UP).normalized()
	player.global_rotation.y = atan2(-rumo.x, -rumo.z)
	var vel := maxf(float(player.get("WALK_SPEED")) * 0.45, 0.5)
	var dur := dist / vel
	plantar(_cabeca() - rumo * 3.2 + lado * 1.3 + Vector3.UP * 0.3, _cabeca() + rumo * 4.0)
	player.cutscene_set_auto_walk(true)
	await fase(dur, func(k: float) -> void:
		player.global_rotation.y = atan2(-rumo.x, -rumo.z)
		var cab := _cabeca()
		var e := suave(k)
		# de trás, um pouco de lado, e chegando perto do ombro no fim
		var p := cab - rumo * lerpf(3.2, 2.2, e) + lado * lerpf(1.3, 0.7, e) + Vector3.UP * 0.3
		plantar(cam.global_position.lerp(p, 0.12) if k > 0.0 else p,
			cab.lerp(porta.global_position + Vector3.UP * 1.3, 0.6))
		var falta := Vector2(fim.x - player.global_position.x, fim.z - player.global_position.z)
		if falta.length() < 0.25 or falta.dot(Vector2(rumo.x, rumo.z)) < 0.0:
			player.cutscene_set_auto_walk(false))
	player.cutscene_set_auto_walk(false)
	player.velocity = Vector3.ZERO
	await esperar(0.35)


## Um passo dos últimos, já em primeira pessoa (o player está parado e não
## soa sozinho). O mesmo som e a mesma alternância de pé do andar dele.
func _pisar(n: int) -> void:
	var passos = player.get("passos")
	if not (passos is AudioStreamPlayer3D):
		return
	var som := passos as AudioStreamPlayer3D
	som.pitch_scale = randf_range(0.65, 0.75) - (0.08 if n % 2 == 1 else 0.0)
	som.volume_db = -14.0 - (4.0 if n % 2 == 1 else 0.0)
	som.play()


func _cabeca() -> Vector3:
	var modelo = player.get("modelo_visual")
	if is_instance_valid(modelo):
		return (modelo as Node3D).global_position + Vector3.UP * 1.55
	return player.global_position + Vector3.UP * 0.7


func _frente_porta() -> Vector3:
	var z := porta.global_basis.z
	return Vector3(z.x, 0.0, z.z).normalized()


func _olho() -> Vector3:
	var marcador = player.get("camera_first_person_marker")
	if is_instance_valid(marcador):
		return (marcador as Node3D).global_position
	return player.global_position + Vector3.UP * 0.6


## No chão, um metro e meio na frente da porta, na altura do jogador.
func _frente_da_porta() -> Vector3:
	var f := porta.global_position + porta.global_basis.z * 1.5
	return Vector3(f.x, player.global_position.y, f.z)


func encerrar(fade_in: float = 1.2) -> void:
	if is_instance_valid(_fp):
		_fp.queue_free()
	super.encerrar(fade_in)
