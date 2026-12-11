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
##
## Os cenários abertos (infernos, cemitério) usam `raio_sempre`: o chão de lá
## sobe e desce dezenas de metros (o inferno 1 tem trecho abaixo de zero), e a
## regra do 1,5 m também não serve — toda entrada desce por raio, de uns 2 m
## acima do navmesh.
##
## Além da bala da pistola e da seringa de sangue, os mesmos tipos de item que
## o balcão do hospital tinha: o par de cartuchos da caçadeira, a caixa de 18
## balas da MK3, o foguete da Granola, a seringa de magia e as duas armas (deitadas, como no balcão). A
## `forma` é o transform do modelo, escrito como no .tscn (por LINHAS).

const SCRIPT_ITEM := preload("res://scripts/stages/hospital/item_de_balcao.gd")
const MODELO := "res://assets/3d_model/player/the_negotiator_V1/cartridge/scene.gltf"
const TIPOS := {
	"municao": {"item": "pistol_ammo", "modelo": MODELO, "altura": 0.036, "escala": 1.0,
		"prompt": "PROMPT_TAKE_AMMO", "texto": "PICKUP_AMMO"},
	"seringa": {"item": "seringa_adrenalina", "altura": 0.0, "escala": 1.3,
		"modelo": "res://assets/3d_model/objects/seringa_adrenalina/seringa_adrenalina.glb",
		"prompt": "PROMPT_TAKE_SYRINGE", "texto": "PICKUP_SERINGA"},
	"seringa_magia": {"item": "seringa_magia", "altura": 0.0, "escala": 1.3,
		"modelo": "res://assets/3d_model/objects/seringa_magia/seringa_magia.glb",
		"prompt": "PROMPT_TAKE_SYRINGE", "texto": "PICKUP_SERINGA_MAGIA"},
	"shotgun_municao": {"item": "shotgun_ammo", "altura": 0.011, "escala": 1.0,
		"modelo": "res://assets/3d_model/player/the_negotiator_V3/cartridge/the_negotiator_V3_bullet_x2.glb",
		"prompt": "PROMPT_TAKE_SHOTGUN_AMMO", "texto": "PICKUP_SHOTGUN_AMMO",
		"repetido": "PICKUP_SHOTGUN_AMMO_AGAIN"},
	"mk3_municao": {"item": "mk3_ammo", "altura": 0.03, "escala": 0.0626,
		"modelo": "res://assets/3d_model/player/the_negotiator_V2/cartridge/the_negotiator_V2_bullet.glb",
		"prompt": "PROMPT_TAKE_MK3_AMMO", "texto": "PICKUP_MK3_AMMO"},
	"foguete": {"item": "granola_ammo", "altura": 0.035, "escala": 0.25,
		"modelo": "res://assets/3d_model/player/the_negotiator_V4/cartridge/the_negotiator_V4_bullet.glb",
		"prompt": "PROMPT_TAKE_GRANOLA_AMMO", "texto": "PICKUP_GRANOLA_AMMO"},
	"shotgun": {"item": "shotgun", "repetido": "",
		"modelo": "res://assets/3d_model/player/the_negotiator_V3/the_negotiator_V3.glb",
		"forma": "Transform3D(0.07279, 0.51791, 0, 0, 0, 0.523, 0.51791, -0.07279, 0, 0, 0.063, 0)",
		"prompt": "PROMPT_TAKE_SHOTGUN", "texto": "PICKUP_SHOTGUN"},
	"granola": {"item": "granola", "repetido": "",
		"modelo": "res://assets/3d_model/player/the_negotiator_V4/the_negotiator_V4.glb",
		"forma": "Transform3D(0.04181, 0.39781, 0, 0, 0, 0.4, 0.39781, -0.04181, 0, 0, 0.054, 0)",
		"prompt": "PROMPT_TAKE_GRANOLA", "texto": "PICKUP_GRANOLA"},
}


## Daqui pra cima o y da entrada é de onde o raio desce; abaixo, é o tampo.
const ALTURA_DO_RAIO := 1.5


## `itens`: [[id, Vector3 (x, altura de onde o raio desce — ou do tampo —, z),
## quantidade, (tipo)], ...]
static func espalhar(cena: Node3D, itens: Array, alturas_exatas: bool = false,
		raio_sempre: bool = false) -> void:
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
		if raio_sempre or (p.y >= ALTURA_DO_RAIO and not alturas_exatas):
			# Nos cenários abertos (`raio_sempre`) a colisão gerada do .glb fica
			# na camada 1: só com a 2 o raio atravessava a escada e o item
			# caía 2 m, pra dentro do degrau — invisível, mas pegável
			# (2026-12-06, a subida do inferno 4).
			var consulta := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 6.0,
				3 if raio_sempre else 2, fora)
			var batida := espaco.intersect_ray(consulta)
			if batida:
				chao = batida.position
			else:
				# sem chão embaixo: no cenário aberto, o navmesh (2 m abaixo)
				chao = Vector3(p.x, p.y - 2.0 if raio_sempre else 0.0, p.z)
		_criar(cena, id, chao, int(it[2]), String(it[3]) if it.size() > 3 else "municao")


## O pacote de bala da pistola e' SEMPRE do mesmo tamanho (pedido de
## 2026-12-03: havia caixa de 6, 8 e 12 espalhada). Era 5; desde 2026-12-10 e' 3.
const PACOTE_PISTOLA := 3

static func _criar(cena: Node3D, id: String, pos: Vector3, quantidade: int,
		tipo: String = "municao") -> void:
	var t: Dictionary = TIPOS.get(tipo, TIPOS["municao"])
	if String(t["item"]) == "pistol_ammo":
		quantidade = PACOTE_PISTOLA
	var no := Node3D.new()
	no.name = id
	no.set_meta("id", id)
	no.set_meta("item", t["item"])
	no.set_meta("quantidade", quantidade)
	no.set_meta("prompt", t["prompt"])
	no.set_meta("texto", t["texto"])
	no.set_meta("repetido", String(t.get("repetido", "PICKUP_AMMO_AGAIN")))
	no.set_script(SCRIPT_ITEM)
	var modelo := (load(String(t["modelo"])) as PackedScene).instantiate() as Node3D
	modelo.name = "modelo"
	if t.has("forma"):
		modelo.transform = str_to_var(String(t["forma"]))
	else:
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
