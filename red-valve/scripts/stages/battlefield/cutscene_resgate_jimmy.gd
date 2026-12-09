extends "res://scripts/cutscenes/cutscene_cap1.gd"

## O RESGATE DO JIMMY NA ARENA 3 (Capítulo 5), vencida a luta.
##
## Cortes, como pedido: o Maycow parasita (um dublê de `maycow_lopes.glb` com
## os clipes de `npc/capitulo_5/maycow_parasita_clipes.glb`) atravessa a praça
## até o pilar da jaula; o Jimmy o vê lá de cima, as mãos nas barras,
## respirando fundo, com a música do reencontro entrando; corte seco pros dois
## abraçados na frente da jaula aberta, em câmera lenta (2026-12-07: saiu o
## "tremer de felicidade" dos dois e o arrancar da porta em quadro); e, no
## último corte, os dois vão embora juntos pela ponte por onde ele chegou.
## A tela se apaga neles; quem troca de cena (a oficina) é a arena.
##
## O jogador (primeira pessoa: só as mãos, filhas da câmera dele) some e fica
## parado enquanto a cena roda.

const MODELO_PARASITA := "res://assets/3d_model/player/Maycow Lopes/maycow_lopes.glb"
const CLIPES := "res://assets/3d_model/npc/capitulo_5/maycow_parasita_clipes.glb"
const LACOS := ["abraco", "andar"]
const SOM_PORTA := "res://assets/sounds/capitulo_5/porta_arrancada.ogg"
## O meio da praça (de onde ele vem) e a ponte da volta.
const CENTRO := Vector3(0.0, 0.0, 6.0)
const PONTE_DE := Vector3(0.0, 0.0, 57.0)
## Andando: a velocidade do clipe `cap5/andar` (o Walking do Maycow normal,
## retargetado no parasita — 2026-12-06; o Walking do maycow_lopes.glb era a
## captura de ré tocada ao contrário e ficava esquisito).
const PASSO := 1.3
## O "andar" do Jimmy pisa a 1,68 m/s: no passo do Maycow ele toca mais lento.
const RITMO_JIMMY := PASSO / 1.68
## (2026-12-07) O reencontro: música própria e o abraço em câmera lenta.
const MUSICA_REENCONTRO := "res://assets/sounds/capitulo_5/reencontro.ogg"
const LENTO_DO_ABRACO := 0.5
const RespiracaoOfegante := preload("res://scripts/cutscenes/respiracao_ofegante.gd")

var jaula: Node3D
var maycow: Node3D
var _modelo: Node3D
var _ap: AnimationPlayer


func rodar(dono: Node3D, jogador: CharacterBody3D) -> void:
	# a arena de noite, a cinza do abismo no ar
	travar(dono, jogador, 50.0, "arena")
	await escurecer(1.0, 0.01)
	if filtro:
		filtro.mao = 1.6
		filtro.atmosfera(cam, "cinzas", 50)
		# a arena à noite é quase preta: o PS1 come o escuro, a lente levanta
		filtro.ajustar("exposicao", 1.22)
		filtro.ajustar("haze", 0.11)
	# a arena é de noite: uma luz presa à câmera acende o que ela olha (spot,
	# que conta à parte das omni da arena)
	var luz := SpotLight3D.new()
	luz.light_color = Color(0.95, 0.85, 0.8)
	luz.light_energy = 3.2
	luz.spot_range = 22.0
	luz.spot_angle = 30.0
	cam.add_child(luz)
	luz.position = Vector3(0.35, 0.25, 0.0)
	# as mãos de primeira pessoa são filhas da câmera dele: o jogador inteiro some
	if is_instance_valid(player):
		player.visible = false
		player.process_mode = Node.PROCESS_MODE_DISABLED
	_montar_maycow()
	var jimmy: Node3D = jaula.jimmy
	var porta_dir := jaula.global_basis.z
	porta_dir.y = 0.0
	porta_dir = porta_dir.normalized()
	var base := Vector3(jaula.global_position.x, 0.0, jaula.global_position.z)
	base.y = _chao(base + porta_dir * 8.0)

	# --- 1. ele atravessa a praça até o pilar, olhando pra jaula lá em cima
	var p1 := base + porta_dir * 8.0
	var p0 := base + (CENTRO - base).normalized() * 22.0
	p0.y = _chao(p0)
	p1.y = _chao(p1)
	_por(maycow, p0, p1)
	_tocar(&"cap5/andar", 0.0)
	var dur1 := p0.distance_to(p1) / PASSO
	var olhar_jaula := jaula.global_position + Vector3.UP * 1.6
	foco(9.0, 14.0, 0.04)
	escurecer(0.0, 1.4)
	await fase(minf(dur1, 5.5), func(k: float) -> void:
		maycow.global_position = p0.lerp(p1, k * minf(1.0, 5.5 / dur1))
		var atras := maycow.global_position - (p1 - p0).normalized() * 3.2 + Vector3.UP * 1.1
		plantar(atras, maycow.global_position.lerp(olhar_jaula, 0.35 + 0.4 * k)))
	if not vale():
		return

	# --- 2. o Jimmy, lá em cima, vê quem vem (2026-12-07: nada de tremer de
	# felicidade): as mãos paradas nas barras, olhando, respirando fundo, e a
	# música do reencontro entrando. Tudo devagar.
	jaula.parar()
	jimmy.tocar(&"jaula_sacudir", 0.6, 0.0)
	jimmy.anim.seek(0.0, true)
	var folego := _respiracao_do_jimmy(jimmy)
	GlobalUtils.tocar_musica(MUSICA_REENCONTRO, -9.0, 3.0)
	var rosto: Vector3 = jimmy.cabeca()
	# o rosto dele nítido, o abismo no desfoque atrás
	foco(5.3, 6.0, 0.06)
	if filtro:
		filtro.mao = 0.45
		filtro.ajustar("luz_tint", Color(1.0, 0.9, 0.78), 4.0)
		filtro.ajustar("vignette_amount", 0.55, 4.0)
	# (2026-12-09) Os tempos pedidos: ele lá em cima ~5 s; um zoom (mais
	# perto, sem colar) e mais ~4 s; ele na cela ~2 s; e corte direto pros
	# dois indo embora (o abraço saiu).
	var lado_j := jaula.global_basis.x
	var longe := rosto + porta_dir * 5.2 + Vector3.DOWN * 1.1 + lado_j * 0.8
	await plano(longe, rosto, longe - lado_j * 0.5 + porta_dir * -0.3, rosto, 5.0)
	if not vale():
		return
	var perto := rosto + porta_dir * 2.4 + Vector3.DOWN * 0.3 + lado_j * 0.25
	foco(2.5, 3.0, 0.06)
	await plano(cam.global_position, rosto, perto, rosto, 1.3)
	if not vale():
		return
	await plano(perto, rosto, perto - lado_j * 0.12 + porta_dir * -0.15, rosto, 4.0)
	if not vale():
		return
	# ele na cela: a jaula inteira no alto do pilar, de lado
	var centro_jaula := jaula.global_position + Vector3.UP * 1.2
	var cela := centro_jaula + porta_dir * 6.5 + lado_j * 3.5 + Vector3.DOWN * 1.6
	foco(cela.distance_to(centro_jaula), 6.0, 0.04)
	await plano(cela, centro_jaula, cela + lado_j * -0.4, centro_jaula, 2.0)
	if not vale():
		return
	if is_instance_valid(folego):
		folego.forca = 0.0
	if is_instance_valid(jaula.porta):
		jaula.porta.queue_free()

	# --- 5. os dois vão embora juntos, pela ponte por onde ele chegou
	# lambda copia variável local: a flag vai num Dictionary
	var feito := {"apagando": false}
	await escurecer(1.0, 0.4)
	var ida := Vector3(0.0, 0.0, 1.0)
	var m0 := PONTE_DE + Vector3(-0.55, 0.0, 0.0)
	var j0 := PONTE_DE + Vector3(0.55, 0.0, 0.0)
	m0.y = _chao(m0)
	j0.y = _chao(j0)
	jimmy.get_parent().remove_child(jimmy)
	cena.add_child(jimmy)
	jimmy.global_position = j0
	jimmy.global_rotation.y = atan2(ida.x, ida.z)
	jimmy.tocar(&"andar", 0.0, RITMO_JIMMY)
	maycow.global_position = m0
	maycow.global_rotation.y = atan2(ida.x, ida.z)
	_tocar(&"cap5/andar", 0.0)
	foco(0.0)
	if filtro:
		filtro.mao = 1.4
	escurecer(0.0, 0.8)
	await fase(9.0, func(k: float) -> void:
		var anda := ida * (PASSO * 9.0 * k)
		maycow.global_position = m0 + anda
		jimmy.global_position = j0 + anda
		var meio_ponte := (maycow.global_position + jimmy.global_position) * 0.5
		plantar(meio_ponte - ida * (4.5 + 1.5 * k) + Vector3.UP * (1.9 + 0.8 * k), meio_ponte + Vector3.UP * 1.1 + ida * 3.0)
		# (2026-12-09) o fade bem lento, desde o começo da caminhada
		if k > 0.15 and not feito["apagando"]:
			feito["apagando"] = true
			escurecer(1.0, 7.0))
	await escurecer(1.0, 0.3)
	GlobalUtils.parar_musica(2.0)
	# a tela já está no preto: quem troca de cena é a arena
	if is_instance_valid(filtro):
		filtro.desligar()


# ==============================================================================
# O DUBLÊ
# ==============================================================================

func _montar_maycow() -> void:
	maycow = Node3D.new()
	maycow.name = "maycow_parasita_resgate"
	cena.add_child(maycow)
	_modelo = (load(MODELO_PARASITA) as PackedScene).instantiate() as Node3D
	maycow.add_child(_modelo)
	_ap = _modelo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _ap == null:
		return
	for nome in LACOS:
		if _ap.has_animation(nome):
			_ap.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
	var fonte := (load(CLIPES) as PackedScene).instantiate()
	var origem := fonte.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if origem:
		var lib := AnimationLibrary.new()
		for nome in origem.get_animation_list():
			var a := (origem.get_animation(nome) as Animation).duplicate() as Animation
			if String(nome) in LACOS:
				a.loop_mode = Animation.LOOP_LINEAR
			lib.add_animation(nome, a)
		_ap.add_animation_library(&"cap5", lib)
	fonte.free()


func _tocar(clipe: StringName, mistura: float, velocidade: float = 1.0) -> void:
	if _ap == null or not _ap.has_animation(clipe):
		push_warning("resgate: sem o clipe %s" % clipe)
		return
	_ap.play(clipe, mistura, velocidade)


## O fôlego fundo do Jimmy nas grades (a pose parada, só o peito e os ombros).
func _respiracao_do_jimmy(jimmy: Node3D) -> SkeletonModifier3D:
	var sk: Skeleton3D = jimmy.esqueleto()
	if sk == null:
		return null
	var r := RespiracaoOfegante.new()
	r.name = "respiracao_funda"
	r.peito_ossos = ["spine", "chest", "upper_chest"]
	r.cabeca_ossos = ["neck", "head"]
	r.ombros = ["shoulder.L", "shoulder.R"]
	r.frequencia = 0.24
	r.calma = 0.22
	sk.add_child(r)
	r.preparar(jimmy.global_basis.x, jimmy.global_basis.z)
	create_tween().tween_property(r, "forca", 1.5, 1.5).set_trans(Tween.TRANS_SINE)
	return r


## Põe o dublê em `p` olhando pra `alvo` (o .glb olha pro +Z).
func _por(ator: Node3D, p: Vector3, alvo: Vector3) -> void:
	ator.global_position = p
	var d := alvo - p
	ator.global_rotation.y = atan2(d.x, d.z)


func _chao(p: Vector3) -> float:
	var de := Vector3(p.x, 40.0, p.z)
	var q := PhysicsRayQueryParameters3D.create(de, de + Vector3.DOWN * 80.0, 2)
	var h := cena.get_world_3d().direct_space_state.intersect_ray(q)
	return (h.position as Vector3).y if not h.is_empty() else 0.0
