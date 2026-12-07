extends Node3D

## JUNTANDO IRON RUSKS NO PORTAL SELADO (2026-12-04).
##
## Chegou no portal do fim sem os iron rusks do selo (`portal_selado.gd`)? Os
## inimigos vêm até ele, UM DE CADA VEZ, no meio do pentagrama em volta do
## portal — trazidos pelo raio roxo (`raio_que_traz.gd`), girando os tipos:
## lekroso, Cobalt Husker, vizinho e Shadow Rock. E a sessão dura até ele ter
## o bastante:
##
##   - Capítulo 4 (Maycow normal): o amuleto VALE aqui enquanto a sessão
##     estiver ligada (`SaveManager.juntando_rusks`) — marca o inimigo, leva pra
##     arena, volta com os rusks. Menos nos infernos 3 e 4 (2026-12-07): lá o
##     amuleto não leva ninguém, e os rusks saem das mortes como no Cap. 5;
##   - Capítulo 5 (parasita): matar já paga os rusks (ver `rusks_ao_morrer`
##     em `inimigo_paga_rusks.gd`).
##
## Quem cria é o `_selar` dos infernos, junto com o selo.

const RaioQueTraz := preload("res://scripts/effects/raio_que_traz.gd")
const LekrososPostos := preload("res://scripts/enemies/lekrosos/lekrosos_postos.gd")

const TIPOS := ["lekroso", "cobalt", "vizinho", "rock"]
const CENAS := {
	"cobalt": "res://scenes/enemies/the_cobalt_husker.tscn",
	"vizinho": "res://scenes/enemies/folded_neighbor.tscn",
	"rock": "res://scenes/enemies/shadow_rock.tscn",
}
## A que distância do portal a sessão liga (além da pergunta do selo).
const ALCANCE := 26.0
## Respiro entre um inimigo e o próximo.
const RESPIRO := 3.0
const LAYER_CHAO := 2

var portal: Node3D
var selo: Node
## Marcador do meio do pentagrama (o `boss/mini_boss` do inferno 4); sem ele,
## um ponto entre o portal e o jogador.
var centro: Node3D

var _ativa := false
var _avisou := false
var _raiz_atual: Node3D
var _corpo_atual: Node3D
var _respiro := 1.5
var _tipo := 0
var _chegando := false
var _relogio := 0.0


func _exit_tree() -> void:
	SaveManager.juntando_rusks = false


func _physics_process(delta: float) -> void:
	_respiro -= delta
	_relogio -= delta
	if _relogio > 0.0:
		return
	_relogio = 0.25
	if not is_instance_valid(selo) or not is_instance_valid(portal):
		_ligar(false)
		queue_free()
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or not player.is_inside_tree() or get_tree().current_scene != owner_cena():
		return
	var custo := int(selo.get("custo"))
	var d := Vector2(player.global_position.x - portal.global_position.x,
		player.global_position.z - portal.global_position.z).length()
	_ligar(SaveManager.iron_rusks < custo and (d < ALCANCE or _vivo()))
	if not _ativa or GlobalEvents.in_cutscene or _chegando:
		return
	if not _avisou:
		_avisou = true
		_avisar()
	if _vivo():
		return
	if _respiro > 0.0:
		return
	_trazer(player)


func owner_cena() -> Node:
	return get_parent()


func _ligar(sim: bool) -> void:
	_ativa = sim
	SaveManager.juntando_rusks = sim and GlobalEvents.is_maycow_normal


func _avisar() -> void:
	var chave := "AVISO_RUSKS_ARENA_PAD" if GlobalEvents.usando_controle else "AVISO_RUSKS_ARENA_KEY"
	if not GlobalEvents.is_maycow_normal or not SaveManager.amuleto_disponivel():
		chave = "AVISO_RUSKS_DERROTAR"
	GlobalUtils.show_center_message("sessao_rusks", tr(chave), 18, 6.0)


## O inimigo da vez ainda está aqui (vivo e na cena — o amuleto o tira dela
## levando pra arena).
func _vivo() -> bool:
	if not is_instance_valid(_corpo_atual) or not _corpo_atual.is_inside_tree():
		return false
	if "dead" in _corpo_atual and bool(_corpo_atual.get("dead")):
		return false
	return owner_cena().is_ancestor_of(_corpo_atual)


func _lugar(player: Node3D) -> Vector3:
	var p := portal.global_position
	if is_instance_valid(centro):
		p = centro.global_position
	else:
		var pro := player.global_position - portal.global_position
		pro.y = 0.0
		if pro.length() > 0.1:
			p += pro.normalized() * 8.0
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 6.0, p + Vector3.DOWN * 20.0, LAYER_CHAO)
	var chao := get_world_3d().direct_space_state.intersect_ray(q)
	if not chao.is_empty():
		p = chao["position"]
	return p


func _trazer(player: Node3D) -> void:
	_chegando = true
	var onde := _lugar(player)
	var tipo: String = TIPOS[_tipo % TIPOS.size()]
	_tipo += 1
	var raio := RaioQueTraz.cair(owner_cena(), onde)
	await raio.tocou
	_chegando = false
	_respiro = RESPIRO
	if not is_inside_tree():
		return
	var caminho: String = LekrososPostos.cena_do_proximo() if tipo == "lekroso" else String(CENAS[tipo])
	if not ResourceLoader.exists(caminho):
		return
	var raiz := (load(caminho) as PackedScene).instantiate() as Node3D
	raiz.name = "rusks_%s_%d" % [tipo, _tipo]
	owner_cena().add_child(raiz)
	raiz.global_position = onde + Vector3.UP * 0.1
	var alvo := Vector3(player.global_position.x, onde.y, player.global_position.z)
	if onde.distance_to(alvo) > 0.5:
		raiz.look_at(alvo, Vector3.UP)
	_raiz_atual = raiz
	_corpo_atual = raiz if raiz is CharacterBody3D else null
	if _corpo_atual == null:
		for c in raiz.get_children():
			if c is CharacterBody3D:
				_corpo_atual = c
				break
	if _corpo_atual:
		# O giro fica no CORPO, não na raiz de embrulho (2026-12-05): os inimigos
		# escrevem o próprio giro com ângulos do mundo, e a raiz girada somava o
		# giro dela por cima — o vizinho andava de lado e o zumbi agarrava de costas.
		if _corpo_atual != raiz:
			var g := _corpo_atual.global_transform
			raiz.rotation = Vector3.ZERO
			_corpo_atual.global_transform = g
		if "distance_to_aproach" in _corpo_atual:
			_corpo_atual.set("distance_to_aproach", 40.0)
		if _corpo_atual.has_method("cacar_ja"):
			_corpo_atual.call("cacar_ja")
