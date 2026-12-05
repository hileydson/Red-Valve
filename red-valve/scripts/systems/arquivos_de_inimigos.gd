extends Node

## OS ARQUIVOS DOS INIMIGOS: a primeira vez que o Maycow ENXERGA um tipo de
## inimigo (comum ou chefe), ganha um arquivo novo na aba ARQUIVOS, com nome,
## foto e descrição (`ArquivosDados`, entradas com "imagem").
##
## Fica pendurado no GlobalUtils e olha a cada `INTERVALO` s o grupo
## "enemies": está vivo, perto (`ALCANCE`), dentro da câmera atual e sem parede
## no meio? Então foi visto. Os disfarçados só contam quando se revelam — o
## Vizinho Desconhecido na calçada é um morador até abrir a primeira forma, e o
## Grizzolito é o homem até virar o hospedeiro.
##
## NÃO grava o save na hora (o `desbloquear_arquivo` grava): ver um inimigo é
## quase sempre no meio de uma perseguição, e um save ali vira ponto de volta
## no pior lugar. O arquivo entra na memória e vai junto no próximo save do
## jogo; se o Maycow morrer antes, ele ganha de novo na próxima vez que vir.

const INTERVALO := 0.4
const ALCANCE := 22.0

## Tipo do inimigo -> id do arquivo (`ArquivosDados`).
const ARQUIVO_DO_TIPO := {
	"lekroso": "inimigo_lekroso",
	"zumbi": "inimigo_zumbi",
	"cobalt": "inimigo_cobalt_husker",
	"vizinho": "inimigo_vizinho",
	"seraph": "inimigo_shadow_seraph",
	"rock": "inimigo_shadow_rock",
	"bizentty": "inimigo_bizentty",
	"rukist": "inimigo_rukist",
	"barat": "inimigo_barat",
	"brutoy": "inimigo_brutoy",
	"taran": "inimigo_taran",
	"dona_nice": "chefe_dona_nice",
	"grizzolito": "chefe_grizzolito",
	"drizzi": "chefe_drizzi",
	"pastor": "chefe_pastor",
	"leo": "chefe_leo",
}

var _relogio := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _process(delta: float) -> void:
	_relogio += delta
	if _relogio < INTERVALO:
		return
	_relogio = 0.0
	var arvore := get_tree()
	if arvore == null or arvore.current_scene == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for corpo in arvore.get_nodes_in_group("enemies"):
		if not (corpo is CharacterBody3D) or not corpo.is_inside_tree():
			continue
		var tipo := tipo_do_inimigo(corpo)
		if tipo == "":
			continue
		var id: String = ARQUIVO_DO_TIPO[tipo]
		if SaveManager.tem_arquivo(id):
			continue
		if _visto(corpo, tipo, cam):
			_ganhou(id)


## Que inimigo é este corpo, pelo script (ou, nos da `enemy.gd`, pela cena).
static func tipo_do_inimigo(corpo: Node) -> String:
	var sc := corpo.get_script() as Script
	var caminho := sc.resource_path if sc else ""
	if caminho.contains("lekroso"):
		return "lekroso"
	# as criaturas (scripts/enemies/criaturas/<nome>.gd)
	if caminho.contains("/criaturas/"):
		var nome := caminho.get_file().get_basename()
		if ARQUIVO_DO_TIPO.has(nome):
			return nome
	if caminho.contains("grizzolito"):
		return "grizzolito"
	if caminho.contains("drizzi_monstro"):
		return "drizzi"
	if caminho.contains("/pastor/"):
		return "pastor"
	if caminho.contains("/leo_weak/"):
		return "leo"
	if caminho.contains("boss_dona_nice"):
		return "dona_nice"
	if caminho.ends_with("folded_neighbor.gd"):
		return "vizinho"
	if caminho.ends_with("shadow_seraph.gd"):
		return "seraph"
	if caminho.ends_with("shadow_rock.gd"):
		return "rock"
	if caminho.ends_with("enemy.gd") or caminho.ends_with("zombie.gd") \
			or caminho.ends_with("thecobalthusker.gd"):
		# a casca da cena (Zombie / TheCobaltHusker) é o pai do corpo
		var cena := corpo.scene_file_path
		var pai := corpo.get_parent()
		if pai:
			cena += " " + pai.scene_file_path
		if cena.contains("cobalt"):
			return "cobalt"
		if cena.contains("zombie"):
			return "zumbi"
	return ""


func _visto(corpo: CharacterBody3D, tipo: String, cam: Camera3D) -> bool:
	if corpo.get("dead") == true:
		return false
	# no meio de uma cutscene (o Pastor no trono) ainda não conta: o aviso de
	# arquivo novo apareceria por cima dela
	if corpo.get("cutscene_mode") == true:
		return false
	# disfarçados: só depois de se revelar
	if tipo == "vizinho" and int(corpo.get("forma")) == 0:
		return false
	if tipo == "grizzolito" and int(corpo.get("forma")) == 0:
		return false
	var alvo := corpo.global_position + Vector3.UP * 1.0
	if cam.global_position.distance_to(alvo) > ALCANCE:
		return false
	if not cam.is_position_in_frustum(alvo):
		return false
	# parede no meio? (o próprio inimigo e o jogador não contam)
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, alvo)
	var fora: Array[RID] = [corpo.get_rid()]
	var jogador := get_tree().get_first_node_in_group("player")
	if jogador is CollisionObject3D:
		fora.append((jogador as CollisionObject3D).get_rid())
	q.exclude = fora
	var r := corpo.get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		return true
	var bateu = r.get("collider")
	return bateu is Node and (corpo.is_ancestor_of(bateu) or bateu == corpo)


func _ganhou(id: String) -> void:
	if SaveManager.tem_arquivo(id):
		return
	SaveManager.arquivos_desbloqueados.append(id)
	GlobalUtils.show_new_file_message(id)
