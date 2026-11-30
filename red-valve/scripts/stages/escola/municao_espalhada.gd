extends RefCounted

## A MUNIÇÃO LARGADA PELA ESCOLA E PELO PORÃO (Capítulo 1).
##
## Pouca de propósito: o Maycow sai da luta com o Grizzolito quase sem bala, e o
## que ele acha pelas salas e pelo túnel é o bastante pra se virar, não pra
## sobrar. Cada caixa é um item de cenário comum (`item_de_balcao.gd`, o mesmo
## das balas do hospital e da casa da Dona Nice): seleciona, pega, e o id dela
## vai pro save — pega uma vez, some pra sempre.
##
## O lugar é dado no chão (x, z) e a altura sai de um raio: a caixa pousa no
## que estiver ali — tampo de mesa, banco ou o próprio chão.
##
## As seringas de sangue (adrenalina) usam o mesmo caminho: o quarto campo da
## entrada diz o que é ("municao", se faltar, ou "seringa").
##
## O raio NÃO enxerga a `colisao_mobilia` da escola: são caixas grossas de
## 1,6 m em volta da mesa da professora, da mesa de leitura, das mesas do
## refeitório e das ilhas do laboratório (pra ninguém subir nelas), e o tampo
## de verdade fica bem abaixo — o item ficava flutuando no ar. Pra pôr em cima
## de um desses móveis, a entrada dá a altura do TAMPO (y abaixo de 1,5 m):
## aí não tem raio, o item vai exatamente ali.
##
## O hospital usa o mesmo caminho com `alturas_exatas`: lá o 2º andar começa
## em 4,2 m e a regra do 1,5 m não serve — toda entrada já traz a altura certa
## (piso ou tampo) e nenhuma usa raio.

const SCRIPT_ITEM := preload("res://scripts/stages/hospital/item_de_balcao.gd")
const MODELO := "res://assets/3d_model/player/the_negotiator_V1/cartridge/scene.gltf"
const TIPOS := {
	"municao": {"item": "pistol_ammo", "modelo": MODELO, "altura": 0.036, "escala": 1.0,
		"prompt": "PROMPT_TAKE_AMMO", "texto": "PICKUP_AMMO"},
	"seringa": {"item": "seringa_adrenalina", "altura": 0.0, "escala": 1.3,
		"modelo": "res://assets/3d_model/objects/seringa_adrenalina/seringa_adrenalina.glb",
		"prompt": "PROMPT_TAKE_SYRINGE", "texto": "PICKUP_SERINGA"},
}


## Daqui pra cima o y da entrada é de onde o raio desce; abaixo, é o tampo.
const ALTURA_DO_RAIO := 1.5


## `itens`: [[id, Vector3 (x, altura de onde o raio desce — ou do tampo —, z),
## quantidade, (tipo)], ...]
static func espalhar(cena: Node3D, itens: Array, alturas_exatas: bool = false) -> void:
	await cena.get_tree().physics_frame
	await cena.get_tree().physics_frame
	if not is_instance_valid(cena) or not cena.is_inside_tree():
		return
	var espaco := cena.get_world_3d().direct_space_state
	var fora: Array[RID] = []
	var caixas := cena.get_node_or_null("colisao_mobilia") as CollisionObject3D
	if caixas:
		fora.append(caixas.get_rid())
	for it in itens:
		var id: String = it[0]
		if SaveManager.pickup_ja_pego(id):
			continue
		var p: Vector3 = it[1]
		var chao := p
		if p.y >= ALTURA_DO_RAIO and not alturas_exatas:
			var consulta := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 6.0, 2, fora)
			var batida := espaco.intersect_ray(consulta)
			chao = batida.position if batida else Vector3(p.x, 0.0, p.z)
		_criar(cena, id, chao, int(it[2]), String(it[3]) if it.size() > 3 else "municao")


static func _criar(cena: Node3D, id: String, pos: Vector3, quantidade: int,
		tipo: String = "municao") -> void:
	var t: Dictionary = TIPOS.get(tipo, TIPOS["municao"])
	var no := Node3D.new()
	no.name = id
	no.set_meta("id", id)
	no.set_meta("item", t["item"])
	no.set_meta("quantidade", quantidade)
	no.set_meta("prompt", t["prompt"])
	no.set_meta("texto", t["texto"])
	no.set_meta("repetido", "PICKUP_AMMO_AGAIN")
	no.set_script(SCRIPT_ITEM)
	var modelo := (load(String(t["modelo"])) as PackedScene).instantiate() as Node3D
	modelo.name = "modelo"
	modelo.position.y = float(t["altura"])
	modelo.scale = Vector3.ONE * float(t["escala"])
	no.add_child(modelo)
	var area := Area3D.new()
	area.name = "area"
	area.collision_layer = 0
	area.monitorable = false
	area.position.y = 0.25
	var forma := CollisionShape3D.new()
	forma.name = "forma"
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(2.6, 2.4, 2.6)
	forma.shape = caixa
	area.add_child(forma)
	no.add_child(area)
	no.position = pos
	no.rotation.y = randf() * TAU
	cena.add_child(no)
