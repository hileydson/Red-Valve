extends Node

## A LUTA DO LEO WEAKY (arena 2, Capítulo 4). Filho da `battlefield_2`.
##
##   1. a praça vazia: o Leo está lá em cima, agachado num dos pousos da
##      ruína (o mais baixo do lado da fachada), parado — quem olhar pode até
##      ver a silhueta. Nenhum inimigo até a intro;
##   2. o Maycow chega perto do adro (`GATILHO` m do meio): a intro
##      (`cutscene_leo_intro.gd`) — a conversa, o salto lá de cima até a
##      grelha, a labareda;
##   3. a luta, com o metalcore (`MUSICA`), até o Leo morrer. Os comuns vêm
##      aos PARES, nunca mais de dois vivos: dois lekrosos, ou um zumbi e um
##      lekroso (pedido de 2026-12-04). A munição de cada arma que o Maycow
##      tem aparece por demanda, como na arena 3;
##   4. o Leo morre: todo comum cai junto, e o `_fim_da_luta` da arena (o
##      golpe final em câmera lenta, a cena do fogo, a igreja).

const LEO := preload("res://scenes/enemies/leo_weak/leo_weak.tscn")
const CutsceneIntro := preload("res://scripts/stages/battlefield/cutscene_leo_intro.gd")
const LekrososPostos := preload("res://scripts/enemies/lekrosos/lekrosos_postos.gd")
const Municao := preload("res://scripts/stages/escola/municao_espalhada.gd")
const TELEPORTE := preload("res://scripts/effects/teleporte_dona_nice.gd")

## A trilha da luta: rock/metalcore instrumental, em laço.
## Trocada em 2026-12-05 ("troque a música da batalha"): "Boss Battle 7" (nene,
## CC0, laço perfeito) — ver assets/sounds/musicas/CREDITOS.txt.
const MUSICA := "res://assets/sounds/musicas/batalha_leo_metal_2.ogg"
const MUSICA_VOLUME := -12.0

## O meio do adro (a grelha sobre a Boca) e o raio que dispara a intro.
const CENTRO := Vector3(0.0, 1.6, 0.0)
const GATILHO := 15.0
## Os pousos das gárgulas que elas usam pra NASCER (`_soltar_gargulas`: 0 e
## o do meio): o Leo fica num dos outros.
const ZUMBI := "res://scenes/enemies/zombie_1.tscn"
const MAX_COMUNS := 2
## Entre um surgir e outro (s), por fase do Leo.
const INTERVALO := [0.0, 9.0, 7.0, 5.0]
const ALCANCE := 200.0
const RAIO_DA_PRACA := 37.0
const LONGE_MIN := 12.0
const LONGE_MAX := 30.0

## Munição por demanda: [arma, bala, tipo do municao_espalhada, quantidade, abaixo de quanto].
const MUNICOES := [
	["pistol", "pistol_ammo", "municao", 5, 10],
	["shotgun", "shotgun_ammo", "shotgun_municao", 2, 4],
	["mk3", "mk3_ammo", "mk3_municao", 18, 18],
	["granola", "granola_ammo", "foguete", 1, 2],
]
const MUNICAO_INTERVALO := 7.0
const MUNICAO_MAX_NO_CHAO := 4

var arena: Node3D
var leo: CharacterBody3D
var poleiro_da_intro := Vector3.ZERO
var _jogador: CharacterBody3D
var _disparou := false
var _lutando := false
var _acabou := false
var _comuns: Array = []
var _prazo_surgir := 12.0
var _prazo_municao := 6.0
var _municao_no_chao: Array = []
var _n_item := 0
var _rng := RandomNumberGenerator.new()


func montar(dono: Node3D) -> void:
	arena = dono
	_rng.randomize()
	# a Boca é dele: o ciclo sorteado para a luta inteira
	arena.set("fogareu_da_cena", true)
	leo = LEO.instantiate() as CharacterBody3D
	leo.name = "leo_weak"
	leo.arena = arena
	leo.centro_da_boca = CENTRO
	var raiz := arena.get_node_or_null("enemies")
	(raiz if raiz else arena).add_child(leo)
	poleiro_da_intro = _poleiro_alto()
	leo.empoleirar(poleiro_da_intro, CENTRO)
	leo.died.connect(_ao_morrer_leo)
	leo.mudou_de_fase.connect(_ao_mudar_de_fase)
	# morreu pra ele: voltou direto pra luta, sem a intro
	if SaveManager.repetindo_luta:
		SaveManager.repetindo_luta = false
		_disparou = true
		_recomecar.call_deferred()


## A revanche: a cena abre, um respiro, e ele já desce do poleiro lutando.
func _recomecar() -> void:
	await get_tree().create_timer(2.0, false).timeout
	_jogador = get_tree().get_first_node_in_group("player") as CharacterBody3D
	if not is_instance_valid(leo) or leo.dead or _jogador == null:
		return
	_lutando = true
	_ligar_esquema_do_cap5(true)
	_prazo_surgir = 12.0
	SaveManager.reviver_na_luta = CENA_DA_LUTA
	if ResourceLoader.exists(MUSICA):
		GlobalUtils.tocar_musica(MUSICA, MUSICA_VOLUME, 1.2)
	leo.comecar_luta(_jogador)


## Enquanto a luta roda, morrer traz de volta pra ela (ver `game_over.gd` →
## `SaveManager.load_game`, que lê `reviver_na_luta`). Saiu da cena sem
## morrer (o menu), apaga.
const CENA_DA_LUTA := "res://scenes/stages/battlefield/battlefield_2.tscn"

func _exit_tree() -> void:
	GlobalEvents.luta_no_esquema_do_cap5 = false
	if SaveManager.reviver_na_luta == CENA_DA_LUTA and not _morreu_o_maycow():
		SaveManager.reviver_na_luta = ""


func _morreu_o_maycow() -> bool:
	return is_instance_valid(_jogador) and int(_jogador.get("current_health")) <= 0


## O pouso da ruína pra ele esperar: do lado da fachada (o Maycow chega pelo
## +Z olhando pro -Z), o mais baixo, e fora dos dois em que as gárgulas nascem.
func _poleiro_alto() -> Vector3:
	var pousos := arena.get_node_or_null("pousos")
	var melhor := CENTRO + Vector3(0.0, 0.0, -20.0)
	if pousos == null:
		return melhor
	var lista := pousos.get_children().filter(func(n) -> bool: return n is Node3D)
	var passo: int = maxi(1, lista.size() / 2)
	var menor := INF
	for i in lista.size():
		if i == 0 or i == passo:
			continue
		var p: Vector3 = (lista[i] as Node3D).global_position
		if p.z > -8.0:
			continue
		if p.y < menor:
			menor = p.y
			melhor = p
	return melhor


func _physics_process(delta: float) -> void:
	if _acabou or arena == null:
		return
	if not is_instance_valid(_jogador):
		_jogador = get_tree().get_first_node_in_group("player") as CharacterBody3D
		return
	if not _disparou:
		var p := _jogador.global_position
		if Vector2(p.x - CENTRO.x, p.z - CENTRO.z).length() < GATILHO and not GlobalEvents.in_cutscene \
				and _jogador.is_on_floor():
			_disparou = true
			_cutscene()
		return
	if not _lutando:
		return
	_surgir(delta)
	_municao(delta)


# ================================================================ a intro

func _cutscene() -> void:
	_assentar_no_degrau_de_cima()
	var c = CutsceneIntro.new()
	c.name = "cutscene_leo_intro"
	arena.add_child(c)
	await c.rodar(arena, _jogador, leo, CENTRO)
	if not is_instance_valid(leo) or leo.dead:
		return
	_lutando = true
	_ligar_esquema_do_cap5(true)
	_prazo_surgir = 12.0
	SaveManager.reviver_na_luta = CENA_DA_LUTA
	if ResourceLoader.exists(MUSICA):
		GlobalUtils.tocar_musica(MUSICA, MUSICA_VOLUME, 1.2)
	leo.comecar_luta(_jogador)


## (2026-12-09) O pouso vem de um heightmap da serra de blocos do topo da
## ruína e caía no meio de um degrau, com ele agachado no vão. Aqui, com a
## física já montada, ele sobe pro DEGRAU MAIS ALTO perto do pouso: o ponto
## mais alto num raio de 1,8 m cujo chão é plano em volta (raios pra baixo).
const RAIO_DO_DEGRAU := 1.8
const PASSO_DO_DEGRAU := 0.2
const FOLGA_DO_PLANO := 0.3

func _assentar_no_degrau_de_cima() -> void:
	if not is_instance_valid(leo) or arena == null:
		return
	var espaco := arena.get_world_3d().direct_space_state
	var excluir: Array[RID] = [leo.get_rid()]
	if is_instance_valid(_jogador):
		excluir.append(_jogador.get_rid())
	var base := leo.global_position
	var altura := func(x: float, z: float) -> float:
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, base.y + 3.0, z), Vector3(x, base.y - 4.0, z))
		q.exclude = excluir
		var r := espaco.intersect_ray(q)
		if r.is_empty() or (r["normal"] as Vector3).y < 0.8:
			return NAN
		return float((r["position"] as Vector3).y)
	var melhor := Vector3.INF
	var n := int(RAIO_DO_DEGRAU / PASSO_DO_DEGRAU)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var x := base.x + i * PASSO_DO_DEGRAU
			var z := base.z + j * PASSO_DO_DEGRAU
			if Vector2(x - base.x, z - base.z).length() > RAIO_DO_DEGRAU:
				continue
			var y: float = altura.call(x, z)
			if is_nan(y) or (melhor != Vector3.INF and y < melhor.y - 0.02):
				continue
			var plano := true
			for d in [Vector2(FOLGA_DO_PLANO, 0), Vector2(-FOLGA_DO_PLANO, 0),
					Vector2(0, FOLGA_DO_PLANO), Vector2(0, -FOLGA_DO_PLANO)]:
				var yv: float = altura.call(x + d.x, z + d.y)
				if is_nan(yv) or absf(yv - y) > 0.06:
					plano = false
					break
			if not plano:
				continue
			var p := Vector3(x, y, z)
			# mesma altura: fica com o mais perto do pouso original
			if melhor == Vector3.INF or y > melhor.y + 0.02 \
					or Vector2(x - base.x, z - base.z).length() < Vector2(melhor.x - base.x, melhor.z - base.z).length():
				melhor = p
	if melhor == Vector3.INF:
		return
	poleiro_da_intro = melhor
	leo.empoleirar(melhor, CENTRO)


# ================================================================ os comuns

func _ao_mudar_de_fase(_fase: int) -> void:
	# o par que faltar vem já
	_prazo_surgir = minf(_prazo_surgir, 1.5)


## Aos PARES: nunca mais de dois vivos, e a dupla é sempre dois lekrosos ou
## um zumbi e um lekroso — quem sobra de um par decide o que vem: sobrou o
## zumbi, vem lekroso; sobrou um lekroso, vem lekroso ou zumbi.
func _surgir(delta: float) -> void:
	_prazo_surgir -= delta
	_comuns = _comuns.filter(func(c) -> bool: return is_instance_valid(c) and not c.get("dead"))
	if _prazo_surgir > 0.0 or _comuns.size() >= MAX_COMUNS:
		return
	var fase := int(leo.get("fase")) if is_instance_valid(leo) else 1
	_prazo_surgir = INTERVALO[clampi(fase, 1, 3)] * _rng.randf_range(0.85, 1.25)
	var tem_zumbi := false
	for c in _comuns:
		if bool(c.get_meta("zumbi", false)):
			tem_zumbi = true
	var faltam := MAX_COMUNS - _comuns.size()
	if _comuns.is_empty():
		# um par novo: metade das vezes dois lekrosos, metade zumbi + lekroso
		if _rng.randf() < 0.5:
			_surgir_um(false)
			_surgir_um(false)
		else:
			_surgir_um(true)
			_surgir_um(false)
	elif faltam > 0:
		_surgir_um(not tem_zumbi and _rng.randf() < 0.5)


func _surgir_um(zumbi: bool) -> void:
	if _comuns.size() >= MAX_COMUNS or not is_instance_valid(_jogador):
		return
	var onde := _lugar_na_praca()
	if onde == Vector3.INF:
		return
	var cena := ZUMBI if zumbi else LekrososPostos.cena_do_proximo()
	var casca := (load(cena) as PackedScene).instantiate() as Node3D
	var raiz := arena.get_node_or_null("enemies")
	(raiz if raiz else arena).add_child(casca)
	casca.global_position = onde + Vector3.UP * 0.3
	var para := _jogador.global_position - onde
	casca.rotation.y = atan2(-para.x, -para.z) if casca is CharacterBody3D else atan2(para.x, para.z)
	TELEPORTE.criar(arena, onde, 1.0, true)
	var corpo := _corpo_do_inimigo(casca)
	if corpo == null:
		return
	if not corpo.is_in_group("enemies"):
		corpo.add_to_group("enemies")
	for p in ["distance_to_aproach", "activation_distance", "distancia_perseguir", "distancia_desistir",
			"distancia_coleira"]:
		if p in corpo:
			corpo.set(p, ALCANCE)
	if "permite_agarrao" in corpo:
		corpo.set("permite_agarrao", false)
	corpo.set_meta("zumbi", zumbi)
	_comuns.append(corpo)


func _lugar_na_praca() -> Vector3:
	var espaco := arena.get_world_3d().direct_space_state
	for tentativa in 24:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(12.0, RAIO_DA_PRACA)
		var p := Vector3(cos(a) * r, 0.0, sin(a) * r)
		var d := Vector2(p.x - _jogador.global_position.x, p.z - _jogador.global_position.z).length()
		if d < LONGE_MIN or d > LONGE_MAX:
			continue
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 10.0, p + Vector3.DOWN * 6.0, 3)
		var c := espaco.intersect_ray(q)
		if c and absf((c["position"] as Vector3).y) < 1.0:
			return c["position"]
	return Vector3.INF


func _corpo_do_inimigo(no: Node) -> Node:
	if "dead" in no and no.has_signal("died"):
		return no
	for filho in no.get_children():
		var c := _corpo_do_inimigo(filho)
		if c:
			return c
	return null


# ================================================================ a munição

## Como no Capítulo 5 (2026-12-05): sem estamina, cada inimigo deixa bala,
## sangue ou magia, e os iron rusks contam na hora.
const DropsDoParasita := preload("res://scripts/stages/inferno/drops_do_parasita.gd")

func _ligar_esquema_do_cap5(sim: bool) -> void:
	GlobalEvents.luta_no_esquema_do_cap5 = sim
	var drops := arena.get_node_or_null("drops_do_parasita") if is_instance_valid(arena) else null
	if sim and drops == null and is_instance_valid(arena):
		drops = DropsDoParasita.new()
		drops.name = "drops_do_parasita"
		arena.add_child(drops)
	elif not sim and drops != null:
		drops.queue_free()


func _municao(delta: float) -> void:
	_prazo_municao -= delta
	if _prazo_municao > 0.0:
		return
	_prazo_municao = MUNICAO_INTERVALO
	_municao_no_chao = _municao_no_chao.filter(func(n) -> bool: return is_instance_valid(n))
	for m in MUNICOES:
		if _municao_no_chao.size() >= MUNICAO_MAX_NO_CHAO:
			return
		if not SaveManager.tem_item(String(m[0])):
			continue
		if SaveManager.get_item_amount(String(m[1])) >= int(m[4]):
			continue
		var ja := false
		for n in _municao_no_chao:
			if String(n.get_meta("item", "")) == String(m[1]):
				ja = true
		if ja:
			continue
		var onde := _lugar_da_municao()
		if onde == Vector3.INF:
			continue
		_n_item += 1
		var id := "arena2_leo_%s_%d_%d" % [String(m[2]), _n_item, Time.get_ticks_msec()]
		Municao._criar(arena, id, onde, int(m[3]), String(m[2]))
		var no := arena.get_node_or_null(NodePath(id))
		if no:
			no.set_meta("item", String(m[1]))
			_municao_no_chao.append(no)
			var luz := OmniLight3D.new()
			luz.light_color = Color(1.0, 0.85, 0.4)
			luz.light_energy = 1.2
			luz.omni_range = 2.0
			luz.position.y = 0.4
			no.add_child(luz)


func _lugar_da_municao() -> Vector3:
	var espaco := arena.get_world_3d().direct_space_state
	for tentativa in 20:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(5.0, 14.0)
		var p := _jogador.global_position + Vector3(cos(a) * r, 0.0, sin(a) * r)
		if Vector2(p.x, p.z).length() > RAIO_DA_PRACA or Vector2(p.x, p.z).length() < 6.0:
			continue
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 10.0, p + Vector3.DOWN * 8.0, 3)
		var c := espaco.intersect_ray(q)
		if c and absf((c["position"] as Vector3).y) < 1.0:
			return c["position"]
	return Vector3.INF


# ================================================================ o fim

func _ao_morrer_leo() -> void:
	if _acabou:
		return
	_acabou = true
	_lutando = false
	_ligar_esquema_do_cap5(false)
	SaveManager.reviver_na_luta = ""
	GlobalUtils.parar_musica(3.0)
	for c in _comuns:
		if is_instance_valid(c) and not c.get("dead") and c.has_method("die"):
			c.die()
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != leo and is_instance_valid(e) and e.get("dead") == false and e.has_method("die"):
			e.die()
	var hud := get_tree().root.get_node_or_null("GlobalEnemyHealthUI")
	if hud and hud.has_method("hide_if_showing"):
		hud.hide_if_showing(leo)
	await get_tree().create_timer(2.0, false).timeout
	var barra := get_tree().root.get_node_or_null("GlobalEnemyHealthUI")
	if barra:
		barra.queue_free()
	if is_instance_valid(arena) and arena.has_method("_fim_da_luta"):
		arena.set("_luta_acabou", true)
		arena._fim_da_luta()
