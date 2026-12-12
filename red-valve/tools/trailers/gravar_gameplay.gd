extends Node

## GRAVADOR DO TRAILER DE GAMEPLAY (ferramenta de produção — não roda no jogo).
##
## O trailer de gameplay do menu é um VÍDEO (assets/videos/trailers/
## trailer_gameplay.ogv). Este roteiro grava a matéria-prima dele: dezenas de
## tomadas curtas de gameplay de verdade (jogador do jogo, inimigos e chefes
## com a IA deles), sem HUD nenhuma, com zoom da própria câmera do jogo no
## inimigo, e marca no log o quadro de começo e fim de cada uma:
##
##     CLIP <nome> <quadro_inicial> <quadro_final>
##
## Quem monta o trailer a partir disso é tools/trailers/editor/montar_gameplay.py
## (cortes no ritmo da música, efeitos de transição, cartelas, áudio).
##
## Rodar (Movie Maker do Godot, 30 fps, 1080p):
##     TRAILER_GRAVAR=1 TRAILER_FPS=30 Godot --path red-valve --windowed \
##         --resolution 1920x1080 --write-movie <saida>.avi --fixed-fps 30 \
##         res://tools/trailers/gravar_gameplay.tscn
##
## Roda pelo diretor dos trailers (scripts/trailers/trailer_diretor.gd): o
## estado do jogo é fotografado e devolvido, nada é gravado no save.

const CIDADE := "res://scenes/stages/stage_1/stage_1.tscn"
const CEMITERIO := "res://scenes/stages/cemiterio/cemiterio.tscn"
const INFERNO_2 := "res://scenes/stages/inferno_2/inferno_2.tscn"
const IGREJA := "res://scenes/stages/igreja/igreja_interior.tscn"
const ARENA_2 := "res://scenes/stages/battlefield/battlefield_2.tscn"

const LEKROSOS: Array[String] = [
	"res://scenes/enemies/lekrosos/lekroso_1.tscn",
	"res://scenes/enemies/lekrosos/lekroso_3.tscn",
	"res://scenes/enemies/lekrosos/lekroso_5.tscn",
	"res://scenes/enemies/lekrosos/lekroso_6.tscn",
	"res://scenes/enemies/lekrosos/lekroso_2.tscn",
	"res://scenes/enemies/lekrosos/lekroso_4.tscn",
	"res://scenes/enemies/lekrosos/lekroso_7.tscn",
]
const CRIATURAS: Array[String] = [
	"res://scenes/enemies/criaturas/rukist.tscn",
	"res://scenes/enemies/criaturas/brutoy.tscn",
	"res://scenes/enemies/criaturas/barat.tscn",
	"res://scenes/enemies/criaturas/taran.tscn",
]
const BIZENTTY := "res://scenes/enemies/criaturas/bizentty.tscn"
const HOSPITAL := "res://scenes/stages/hospital/hospital.tscn"
const INFERNO_1 := "res://scenes/stages/inferno/inferno.tscn"
const INFERNO_3 := "res://scenes/stages/inferno_3/inferno_3.tscn"
## A cena do fogo do fim do Capítulo 4 (o parasita de joelhos na grelha da
## Boca), rodada numa cópia da arena 2 — o mesmo que a arena faz no jogo.
const CutsceneFogo := preload("res://scripts/stages/battlefield/cutscene_fogo_arena_2.gd")

var d = null   # o diretor

# --- piloto ---
var _alvo: Node3D = null
var _alvo_altura: float = 1.2
var _mira_suave: float = 10.0
var _pilotando: bool = false
var _sem_multidao: bool = false
var _relogio_multidao: float = 0.0
## FOV do zoom na câmera do jogador (0 = a do jogo). Escrito depois do
## player a cada quadro (process_priority alto).
var _zoom: float = 0.0
var _clip_nome: String = ""
## Lote de gravação (GRAVAR_LOTE): muda os nomes das tomadas e os inimigos,
## pra um segundo lote somar ao primeiro sem repetir.
var _lote: String = OS.get_environment("GRAVAR_LOTE")
var _var: int = 0
var _clip_ini: int = 0
## Lote c: mira num ponto entre dois ossos do alvo ([osso_a, osso_b, k]).
var _mira_osso: Array = []
## Rolagem da câmera do jogo (graus), escrita depois do player.
var _rolagem: float = 0.0
var _rolar_ativo: bool = false
## As mãos de primeira pessoa são filhas da câmera FP: na chegada pelo portal
## (terceira pessoa) elas ficavam boiando no ar.
var _sem_maos: bool = false
## Na cena do fogo: os inimigos da arena parados e escondidos.
var _calar_inimigos: bool = false


func _ready() -> void:
	process_priority = 5000


func rodar(diretor) -> void:
	d = diretor
	d.marcar()
	# na gravação a imagem fica sempre aberta (quem corta é o editor)
	d.preto(0.0)
	var so := OS.get_environment("GRAVAR_SO")
	_var = 3 if _lote != "" else 0
	if _lote == "c":
		# terceiro lote (2026-12-11): membros arrancados, cogblade acertando,
		# finalizações diferentes em lugares diferentes, a Dona Nice de longe
		# e a cena do fogo
		if so == "" or so.contains("rua"): await _cidade_c()
		if not d.pulando and (so == "" or so.contains("inferno") or so.contains("cog")): await _infernos_c()
		if not d.pulando and (so == "" or so.contains("nice")): await _igreja_c()
		if not d.pulando and (so == "" or so.contains("fornalha")): await _fornalha_c()
		return
	if _lote != "":
		# segundo lote: rua, hospital, inferno 1 (criaturas), finalizações e Dona Nice
		if so == "" or so.contains("cidade"): await _cidade()
		if not d.pulando and (so == "" or so.contains("hospital")): await _hospital()
		if not d.pulando and (so == "" or so.contains("inferno1")): await _inferno_1()
		if not d.pulando and (so == "" or so.contains("inferno")): await _inferno()
		if not d.pulando and (so == "" or so.contains("igreja")): await _igreja()
		return
	if so == "" or so.contains("cidade") or so.contains("rua"): await _cidade()
	if not d.pulando and (so == "" or so.contains("cemiterio")): await _cemiterio()
	if not d.pulando and (so == "" or so.contains("inferno")): await _inferno()
	if not d.pulando and (so == "" or so.contains("igreja")): await _igreja()
	if not d.pulando and (so == "" or so.contains("arena")): await _arena()
	if not d.pulando and (so == "" or so.contains("final")): await _final()


func _process(delta: float) -> void:
	if d == null:
		return
	if _sem_multidao:
		_relogio_multidao -= delta
		if _relogio_multidao <= 0.0:
			_relogio_multidao = 0.4
			for grupo in ["shadow_crowd", "shadow_person", "city_npc", "shadow_car"]:
				for n in get_tree().get_nodes_in_group(grupo):
					if n is Node3D and (n as Node3D).visible:
						(n as Node3D).visible = false
						n.process_mode = Node.PROCESS_MODE_DISABLED
	if _pilotando:
		_pilotar(delta)
	if _zoom > 0.0:
		var cam := get_viewport().get_camera_3d()
		if cam:
			cam.fov = _zoom
	if _rolar_ativo:
		var cam := get_viewport().get_camera_3d()
		if cam:
			cam.rotation.z = deg_to_rad(_rolagem)
		if _rolagem == 0.0:
			_rolar_ativo = false
	if _sem_maos:
		var p: Node3D = d.jogador()
		if p:
			for nome in ["hand_with_pistol", "hand_with_magic"]:
				var m = p.get(nome)
				if m is Node3D and is_instance_valid(m):
					(m as Node3D).visible = false
	if _calar_inimigos:
		for e in get_tree().get_nodes_in_group("enemies"):
			if e is Node3D and (e as Node3D).visible:
				(e as Node3D).visible = false
				e.process_mode = Node.PROCESS_MODE_DISABLED


# -----------------------------------------------------------------------------
# MARCAS DE TOMADA
# -----------------------------------------------------------------------------

func _clip(nome: String) -> void:
	_clip_nome = (_lote + "_" + nome) if _lote != "" else nome
	_clip_ini = Engine.get_frames_drawn()


func _corta() -> void:
	if _clip_nome == "":
		return
	print("CLIP %s %d %d" % [_clip_nome, _clip_ini, Engine.get_frames_drawn()])
	_clip_nome = ""


func _limpar(lista: Array) -> void:
	for e in lista:
		if is_instance_valid(e):
			(e as Node).queue_free()
	lista.clear()


# -----------------------------------------------------------------------------
# AJUDANTES (os mesmos do trailer de gameplay em tempo real)
# -----------------------------------------------------------------------------

func _armar(normal: bool, arma: String = "pistol") -> void:
	GlobalEvents.is_maycow_normal = normal
	GlobalEvents.in_cutscene = false
	SaveManager.prolog_finished = true
	# com o amuleto no pescoço os lekrosos aparecem de corpo (sem ele viram sombra)
	SaveManager.amuleto_equipado = true
	# pentes vazios no save = cada arma nasce cheia
	SaveManager.pentes = {}
	for item in [["amuleto", 1], ["pistol", 1], ["pistol_ammo", 150], ["shotgun", 1], ["shotgun_ammo", 60],
			["mk3", 1], ["mk3_ammo", 120], ["seringa_adrenalina", 5], ["seringa_magia", 3], ["cogblade", 1],
			["lanterna", 1]]:
		if not SaveManager.tem_item(item[0]):
			SaveManager.add_item(item[0], item[1])
	if normal:
		SaveManager.cogblade_arma_ativa = false
		SaveManager.equip_item(arma)
	else:
		SaveManager.cogblade_arma_ativa = true
	SaveManager.current_mp = SaveManager.max_mp


func _jogador_pronto() -> Node3D:
	var p: Node3D = d.jogador()
	if p:
		p.set("infinite_health_test", true)
	return p


## Espera o jogador poder jogar (chegadas por portal, tutoriais).
func _esperar_controle(p: Node3D, limite: float = 6.0) -> void:
	var fim: float = d.agora() + limite
	while not d.pulando and d.agora() < fim:
		if is_instance_valid(p) and p.has_method("are_cutscene_inputs_blocked") \
				and not p.call("are_cutscene_inputs_blocked"):
			return
		await d.quadro()


func _esperar_no_chao(p: Node3D, limite: float) -> void:
	var fim: float = d.agora() + limite
	var pisando := 0
	while not d.pulando and d.agora() < fim and pisando < 20:
		if p is CharacterBody3D and (p as CharacterBody3D).is_on_floor():
			pisando += 1
		else:
			pisando = 0
		await d.quadro()


func _trocar_arma(p: Node3D, arma: String) -> void:
	SaveManager.equip_item(arma)
	if p and p.has_method("update_equipment_visuals"):
		p.call("update_equipment_visuals")
	if p and p.has_method("update_ammo_ui"):
		p.call("update_ammo_ui")


# -----------------------------------------------------------------------------
# PILOTO: mira no alvo girando o corpo (yaw) e a câmera do jogador (pitch)
# -----------------------------------------------------------------------------

func mirar(alvo: Node3D, altura: float = 1.2, suave: float = 10.0) -> void:
	_alvo = alvo
	_alvo_altura = altura
	_mira_suave = suave
	_pilotando = alvo != null


func _camera_do_jogador(p: Node3D) -> Camera3D:
	var atual := get_viewport().get_camera_3d()
	if atual and atual.name != "CameraDoTrailer":
		return atual
	if GlobalEvents.is_maycow_normal:
		return p.get("camera_third_person") as Camera3D
	return p.get("camera") as Camera3D


func _pilotar(delta: float) -> void:
	var p: Node3D = d.jogador()
	if p == null or not is_instance_valid(_alvo):
		return
	var cam := _camera_do_jogador(p)
	var mira: Vector3 = _alvo.global_position + Vector3(0, _alvo_altura, 0)
	if not _mira_osso.is_empty():
		mira = _ponto_do_osso(_alvo, String(_mira_osso[0]), String(_mira_osso[1]), float(_mira_osso[2]))
	var origem: Vector3 = cam.global_position if cam else p.global_position
	var dir := mira - origem
	var yaw := atan2(-dir.x, -dir.z)
	var k := clampf(delta * _mira_suave, 0.0, 1.0)
	p.rotation.y = lerp_angle(p.rotation.y, yaw, k)
	if cam:
		var plano := Vector2(dir.x, dir.z).length()
		var pitch := atan2(dir.y, plano)
		cam.rotation.x = lerp_angle(cam.rotation.x, pitch, k)


var _esqueletos: Dictionary = {}

## Um ponto entre dois ossos do alvo (o braço, a coxa): onde o tiro tem de
## entrar pra arrancar a peça.
func _ponto_do_osso(e: Node3D, a: String, b: String, k: float) -> Vector3:
	var sk: Skeleton3D = _esqueletos.get(e.get_instance_id(), null)
	if sk == null or not is_instance_valid(sk):
		sk = e.find_child("Skeleton3D", true, false) as Skeleton3D
		_esqueletos[e.get_instance_id()] = sk
	if sk == null:
		return e.global_position + Vector3(0, 1.2, 0)
	var ia := sk.find_bone(a)
	var ib := sk.find_bone(b)
	if ia < 0:
		return e.global_position + Vector3(0, 1.2, 0)
	var pa := sk.global_transform * sk.get_bone_global_pose(ia).origin
	var pb := pa if ib < 0 else sk.global_transform * sk.get_bone_global_pose(ib).origin
	return pa.lerp(pb, k)


func _rolar(graus: float) -> void:
	_rolagem = graus
	_rolar_ativo = true


func _inimigo(caminho: String, perto_de: Vector3, frente: Vector3, dist: float, lado: float = 0.0) -> Node3D:
	var ps := load(caminho) as PackedScene
	if ps == null:
		return null
	var e := ps.instantiate() as Node3D
	get_tree().current_scene.add_child(e)
	var f := Vector3(frente.x, 0, frente.z).normalized()
	var l := f.cross(Vector3.UP)
	var pos := perto_de + f * dist + l * lado
	e.global_position = _no_chao(pos + Vector3(0, 3.0, 0), perto_de.y)
	e.look_at(Vector3(perto_de.x, e.global_position.y, perto_de.z), Vector3.UP, true)
	return e


## Primeiro chão embaixo de `pos` (raio pra baixo); sem chão, a altura dada.
func _no_chao(pos: Vector3, y_padrao: float) -> Vector3:
	var mundo := get_viewport().get_world_3d()
	if mundo:
		var q := PhysicsRayQueryParameters3D.create(pos, pos + Vector3(0, -12, 0))
		q.collision_mask = 0xFFFFFFFF
		var r := mundo.direct_space_state.intersect_ray(q)
		if not r.is_empty():
			var col = r["collider"]
			if not (col is CharacterBody3D):
				return (r["position"] as Vector3) + Vector3(0, 0.05, 0)
	return Vector3(pos.x, y_padrao, pos.z)


func _frente(p: Node3D, giro: float = 0.0) -> Vector3:
	var f := -p.global_basis.z
	f.y = 0.0
	return f.normalized().rotated(Vector3.UP, deg_to_rad(giro))


func _quase_morto(e: Node3D) -> void:
	if is_instance_valid(e) and "current_health" in e and "max_health" in e:
		e.set("current_health", int(float(e.get("max_health")) * 0.08) + 1)


## Atira `vezes` com a arma na mão, mirando (segurando a mira) no alvo.
func _atirar(alvo: Node3D, vezes: int, intervalo: float, altura: float = 1.25) -> void:
	mirar(alvo, altura, 14.0)
	for i in vezes:
		if d.pulando or not is_instance_valid(alvo):
			break
		await d.apertar("ui_shoot")
		await d.esperar(intervalo)
		# pente vazio: recarrega, como o jogador faria
		var arma := "shotgun" if SaveManager.is_equipped("shotgun") else "pistol"
		if int(SaveManager.pentes.get(arma, 1)) <= 0:
			await d.apertar("ui_reload")
			await d.esperar(1.1 if arma == "shotgun" else 0.9)


## O corte do trailer tira o cenário da árvore no meio da luta. As corrotinas
## de ataque dos chefes (salto do Leo, cuspe da Dona Nice) testam `dead` e
## `is_inside_tree()`, mas algumas ainda chamam `get_tree()` depois de sair da
## árvore e dão erro. Marcar ESTA cópia do chefe como fora de luta no quadro do
## corte faz o golpe em curso terminar sem pousar/cuspir. O script do chefe
## não muda; a instância é liberada logo em seguida junto com o cenário.
func _tirar_de_cena(chefe: Node) -> void:
	if is_instance_valid(chefe) and "dead" in chefe:
		chefe.set("dead", true)


func _achar_chefe(cena: Node, nome: String) -> Node3D:
	var fim: float = d.agora() + 3.0
	while not d.pulando and d.agora() < fim:
		var achado := cena.find_child("*" + nome + "*", true, false) as Node3D
		if achado == null:
			for e in get_tree().get_nodes_in_group("enemies"):
				if String(e.name).to_lower().contains(nome) or (e.get_script() and String(e.get_script().resource_path).contains(nome)):
					achado = e as Node3D
					break
		if achado:
			return achado
		await d.quadro()
	return null




# -----------------------------------------------------------------------------
# TOMADAS
# -----------------------------------------------------------------------------

## Uma tomada de tiro: o inimigo já está na mira (pré-rolagem fora do corte),
## a câmera fecha no rosto/peito dele e o corte pega só os disparos acertando.
func _tomada_de_tiro(nome: String, e: Node3D, altura: float, zoom: float, tiros: int, intervalo: float,
		depois: float = 0.4) -> void:
	if not is_instance_valid(e):
		return
	mirar(e, altura, 16.0)
	await d.esperar(0.9)
	_zoom = zoom
	await d.esperar(0.12)
	_clip(nome)
	for i in tiros:
		if d.pulando or not is_instance_valid(e):
			break
		await d.apertar("ui_shoot")
		await d.esperar(intervalo)
	await d.esperar(depois)
	_corta()
	_zoom = 0.0
	# pente vazio: recarrega fora do corte
	var arma := "shotgun" if SaveManager.is_equipped("shotgun") else "pistol"
	if int(SaveManager.pentes.get(arma, 1)) <= 1:
		await d.apertar("ui_reload")
		await d.esperar(1.3)


func _cidade() -> void:
	_armar(true, "pistol")
	var cena: Node = await d.abrir(CIDADE, true)
	if cena == null:
		return
	var ceu := cena.find_child("Sky3D", true, false)
	if ceu:
		ceu.set("current_time", 23.0)
		ceu.set("clouds_enabled", false)
	var sombras := cena.get_node_or_null("shadow_npcs") as Node3D
	if sombras:
		sombras.visible = false
		sombras.process_mode = Node.PROCESS_MODE_DISABLED
	_sem_multidao = true
	for no in cena.find_children("*", "", true, false):
		var scr: Script = no.get_script()
		if scr and scr.resource_path.ends_with("enemy_spawner.gd"):
			no.process_mode = Node.PROCESS_MODE_DISABLED
	var p := _jogador_pronto()
	await _esperar_controle(p, 4.0)
	# o Maycow nasce um pouco acima do chão e cai: a tomada só começa com ele
	# já pisando e assentado (pedido de 2026-12-11)
	await _esperar_no_chao(p, 4.0)
	await d.apertar("ui_lanterna")
	await d.esperar(0.6)
	# andando na rua com a lanterna (uma tomada de clima, sem mira)
	_clip("rua_andando")
	d.segurar("ui_mover_cima")
	await d.esperar(3.2)
	d.soltar("ui_mover_cima")
	_corta()
	# GRAVAR_SO=rua: só a tomada de abertura (regravação dela)
	if OS.get_environment("GRAVAR_SO").contains("rua") and not OS.get_environment("GRAVAR_SO").contains("cidade"):
		_sem_multidao = false
		return
	d.segurar("ui_hold_first_person_view")
	var vivos: Array = []
	# pistola: cabeça, peito, de lado; o último morre
	var zooms: Array[float] = [13.0, 17.0, 11.0, 15.0, 12.0, 16.0]
	var alturas: Array[float] = [1.5, 1.2, 1.45, 1.1, 1.5, 1.25]
	for i in 6:
		var base := p.global_position
		var e := _inimigo(LEKROSOS[(i + _var) % LEKROSOS.size()], base, _frente(p, [0.0, 18.0, -15.0, 8.0, -22.0, 12.0][i]), 7.5 - _var * 0.7)
		vivos.append(e)
		if i >= 4:
			_quase_morto(e)
		await _tomada_de_tiro("pistola_%d" % i, e, alturas[i], zooms[i], 2, 0.42, 0.6 if i >= 4 else 0.35)
		_limpar(vivos)
	# caçadeira, de perto
	_trocar_arma(p, "shotgun")
	await d.esperar(0.8)
	for i in 4:
		var base := p.global_position
		var e := _inimigo(LEKROSOS[(i + 2 + _var) % LEKROSOS.size()], base, _frente(p, [5.0, -12.0, 15.0, -5.0][i]), 4.6)
		vivos.append(e)
		if i % 2 == 1:
			_quase_morto(e)
		await _tomada_de_tiro("cacadeira_%d" % i, e, 1.25, [20.0, 15.0, 22.0, 17.0][i], 1, 0.3, 0.8)
		_limpar(vivos)
	d.soltar("ui_hold_first_person_view")
	mirar(null)
	_sem_multidao = false


func _cemiterio() -> void:
	_armar(true, "shotgun")
	var cena: Node = await d.abrir(CEMITERIO, true)
	if cena == null:
		return
	var p := _jogador_pronto()
	await _esperar_controle(p, 3.0)
	await d.apertar("ui_lanterna")
	var base := p.global_position
	var c := _inimigo(BIZENTTY, base, _frente(p), 7.0)
	d.segurar("ui_hold_first_person_view")
	for i in 3:
		await _tomada_de_tiro("bizentty_%d" % i, c, 0.9, [16.0, 12.0, 20.0][i], 1, 0.3, 0.7)
	# sem mira: a criatura vem pra cima
	d.soltar("ui_hold_first_person_view")
	mirar(c, 0.9, 6.0)
	_clip("bizentty_ataque")
	await d.esperar(3.0)
	_corta()
	mirar(null)


func _inferno() -> void:
	_armar(false)
	_clip("chegada_portal")
	var cena: Node = await d.abrir(INFERNO_2, true)
	if cena == null:
		return
	var p := _jogador_pronto()
	await _esperar_controle(p, 5.0)
	_corta()
	var vivos: Array = []
	# cogblade em criaturas, de perto (a câmera do jogo em primeira pessoa)
	for i in (3 if _lote == "" else 0):
		var base := p.global_position
		var cr := _inimigo(CRIATURAS[i], base, _frente(p, [0.0, 15.0, -15.0][i]), 3.0)
		vivos.append(cr)
		mirar(cr, 1.0, 14.0)
		await d.esperar(0.7)
		_zoom = 58.0
		_clip("cogblade_%d" % i)
		for k in 3:
			await d.apertar("ui_shoot")
			await d.esperar(0.42)
		await d.esperar(0.25)
		_corta()
		_zoom = 0.0
		_limpar(vivos)
	# finalizações
	for i in 4:
		var base := p.global_position
		var e := _inimigo(LEKROSOS[(i + 1 + _var) % LEKROSOS.size()], base, _frente(p, [0.0, 20.0, -20.0, 10.0][i]), 2.3)
		if e == null:
			continue
		mirar(e, 1.0, 14.0)
		await d.esperar(0.45)
		_quase_morto(e)
		await d.esperar(0.2)
		mirar(null)
		_clip("finalizacao_%d" % i)
		await d.apertar("ui_finalizar")
		await d.esperar(3.0)
		_corta()
		await d.esperar(0.5)


## Hospital escuro, lanterna e pistola nos lekrosos do corredor.
func _hospital() -> void:
	_armar(true, "pistol")
	var cena: Node = await d.abrir(HOSPITAL, true)
	if cena == null:
		return
	var p := _jogador_pronto()
	await _esperar_controle(p, 3.0)
	await d.apertar("ui_lanterna")
	d.segurar("ui_hold_first_person_view")
	var vivos: Array = []
	for i in 4:
		var base := p.global_position
		var e := _inimigo(LEKROSOS[(i + 4) % LEKROSOS.size()], base, _frente(p, [0.0, 10.0, -8.0, 4.0][i]), 6.0)
		vivos.append(e)
		if i >= 2:
			_quase_morto(e)
		await _tomada_de_tiro("hospital_%d" % i, e, [1.5, 1.3, 1.45, 1.2][i], [14.0, 18.0, 12.0, 16.0][i], 2, 0.4, 0.5)
		_limpar(vivos)
	d.soltar("ui_hold_first_person_view")
	mirar(null)


## Inferno 1: o parasita com a pistola nas criaturas, zoom no rosto delas.
func _inferno_1() -> void:
	_armar(false)
	var cena: Node = await d.abrir(INFERNO_1, true)
	if cena == null:
		return
	var p := _jogador_pronto()
	await _esperar_controle(p, 5.0)
	SaveManager.cogblade_arma_ativa = false
	_trocar_arma(p, "pistol")
	await d.esperar(1.0)
	var vivos: Array = []
	var bichos: Array[String] = [CRIATURAS[3], BIZENTTY, CRIATURAS[0], CRIATURAS[2]]
	for i in 4:
		var base := p.global_position
		var e := _inimigo(bichos[i], base, _frente(p, [0.0, 12.0, -12.0, 6.0][i]), 7.0)
		vivos.append(e)
		await _tomada_de_tiro("inferno1_%d" % i, e, [1.6, 0.9, 1.4, 1.1][i], [16.0, 14.0, 18.0, 15.0][i], 3, 0.36, 0.4)
		_limpar(vivos)
	mirar(null)
	SaveManager.cogblade_arma_ativa = true


func _igreja() -> void:
	_armar(true, "shotgun")
	Eventos.forcar(Eventos.CAP2_DONA_NICE_DERROTADA, false)
	Eventos.forcar(Eventos.CAP2_IGREJA_DESTRANCADA, true)
	SaveManager.evento_dona_nice = 2
	var cena: Node = await d.abrir(IGREJA, true)
	if cena == null:
		return
	var p := _jogador_pronto()
	var chefe: Node3D = await _achar_chefe(cena, "boss")
	await d.esperar(0.8)
	if chefe:
		d.segurar("ui_hold_first_person_view")
		for i in 4:
			await _tomada_de_tiro("nice_%d" % i, chefe, [2.6, 3.4, 2.2, 3.0][i], [22.0, 16.0, 26.0, 18.0][i], 1, 0.3, 0.9)
		d.soltar("ui_hold_first_person_view")
		mirar(chefe, 2.6, 6.0)
		_clip("nice_ataque")
		await d.esperar(4.0)
		_corta()
		mirar(null)
		_tirar_de_cena(chefe)


func _arena() -> void:
	_armar(false)
	Eventos.forcar(Eventos.CAP4_ARENA_2, false)
	Eventos.forcar(Eventos.CAP4_PORTAL_INFERNO_3, true)
	SaveManager.repetindo_luta = true
	var cena: Node = await d.abrir(ARENA_2, true)
	if cena == null:
		return
	var p := _jogador_pronto()
	await _esperar_controle(p, 3.0)
	var leo: Node3D = await _achar_chefe(cena, "leo_weak")
	await d.esperar(2.2)
	if leo:
		for i in 3:
			await _tomada_de_tiro("leo_%d" % i, leo, 1.5, [18.0, 13.0, 22.0][i], 3, 0.36, 0.3)
		mirar(leo, 1.4, 6.0)
		_clip("leo_ataque")
		d.segurar("ui_mover_cima")
		await d.esperar(1.0)
		d.soltar("ui_mover_cima")
		await d.esperar(2.5)
		_corta()
		mirar(null)
		_tirar_de_cena(leo)


func _final() -> void:
	d.preto(1.0, 0.0)
	await d.esperar(0.5)
	_clip("cartela_final")
	d.cartela_final(3.4, "SURVIVE THE NIGHT. CROSS THE VALVE.")
	await d.esperar(10.5)
	_corta()


# -----------------------------------------------------------------------------
# LOTE C (2026-12-11)
# -----------------------------------------------------------------------------

## Tiro que arranca a peça: a mira vai no osso, o lekroso desmembra sempre.
## `lento` = o tiro vira câmera lenta (o braço estourando) e depois volta.
func _tomada_de_membro(nome: String, e: Node3D, ossos: Array, zoom: float, rolar: float, tiros: int,
		intervalo: float, depois: float, lento: bool = false, zona: String = "") -> void:
	if not is_instance_valid(e):
		return
	e.set("chance_desmembrar", 1.0)
	_mira_osso = ossos
	mirar(e, 0.0, 16.0)
	await d.esperar(0.95)
	_zoom = zoom
	_rolar(rolar)
	await d.esperar(0.12)
	_clip(nome)
	var arrancou := false
	for i in tiros:
		if d.pulando or not is_instance_valid(e):
			break
		# cada tiro repete até pegar (o tiro sai de verdade, do jogador)
		var vida0 := int(e.get("current_health"))
		for tentativa in 6:
			await d.apertar("ui_shoot")
			if not is_instance_valid(e) or int(e.get("current_health")) < vida0:
				break
			await d.esperar(0.3)
		# a peça sai no quadro do tiro: o braço colado no corpo fazia o
		# chumbo pegar o peito. É a rotina do próprio lekroso, nesta cópia.
		if zona != "" and not arrancou and is_instance_valid(e) and e.has_method("_arrancar"):
			arrancou = bool(e.call("_arrancar", zona))
		if lento and i == tiros - 1:
			# o braço estourando em câmera lenta, e o tempo volta
			Engine.time_scale = 0.12
			await d.esperar(2.0)
			Engine.time_scale = 0.4
			await d.esperar(0.25)
			Engine.time_scale = 1.0
		await d.esperar(intervalo)
	await d.esperar(depois)
	_corta()
	_zoom = 0.0
	_rolar(0.0)
	_mira_osso = []
	var arma := "shotgun" if SaveManager.is_equipped("shotgun") else "pistol"
	if int(SaveManager.pentes.get(arma, 1)) <= 1:
		await d.apertar("ui_reload")
		await d.esperar(1.3)


func _cidade_c() -> void:
	_armar(true, "shotgun")
	var cena: Node = await d.abrir(CIDADE, true)
	if cena == null:
		return
	var ceu := cena.find_child("Sky3D", true, false)
	if ceu:
		ceu.set("current_time", 23.0)
		ceu.set("clouds_enabled", false)
	var sombras := cena.get_node_or_null("shadow_npcs") as Node3D
	if sombras:
		sombras.visible = false
		sombras.process_mode = Node.PROCESS_MODE_DISABLED
	_sem_multidao = true
	for no in cena.find_children("*", "", true, false):
		var scr: Script = no.get_script()
		if scr and scr.resource_path.ends_with("enemy_spawner.gd"):
			no.process_mode = Node.PROCESS_MODE_DISABLED
	var p := _jogador_pronto()
	await _esperar_controle(p, 4.0)
	await _esperar_no_chao(p, 4.0)
	await d.apertar("ui_lanterna")
	d.segurar("ui_hold_first_person_view")
	await d.esperar(0.6)
	var vivos: Array = []
	# [lekroso, arma, giro, dist, lado, ossos, zoom, rolagem, tiros, lento, zona]
	var tomadas := [
		[LEKROSOS[1], "shotgun", 6.0, 4.6, 0.0, ["upper_arm.L", "forearm.L", 0.25], 24.0, 7.0, 1, false, "braco_l"],
		[LEKROSOS[3], "pistol", -14.0, 6.5, 1.5, ["thigh.R", "shin.R", 0.3], 13.0, -5.0, 2, false, "coxa_r"],
		[LEKROSOS[4], "shotgun", 18.0, 4.6, -1.2, ["upper_arm.R", "forearm.R", 0.5], 17.0, 0.0, 1, false, "braco_r"],
		[LEKROSOS[6], "pistol", -4.0, 6.0, 0.0, ["upper_arm.L", "forearm.L", 0.2], 11.0, -8.0, 1, true, "braco_l"],
	]
	for i in tomadas.size():
		var t: Array = tomadas[i]
		if not SaveManager.is_equipped(String(t[1])):
			_trocar_arma(p, String(t[1]))
			await d.esperar(1.6)
		var e := _inimigo(String(t[0]), p.global_position, _frente(p, float(t[2])), float(t[3]), float(t[4]))
		vivos.append(e)
		await _tomada_de_membro("lek_%d" % i, e, t[5], float(t[6]), float(t[7]), int(t[8]), 0.4, 0.7, bool(t[9]), String(t[10]))
		if is_instance_valid(e):
			print("MEMBRO lek_%d vida=%s" % [i, str(e.get("current_health"))])
		_limpar(vivos)
	d.soltar("ui_hold_first_person_view")
	mirar(null)
	_sem_multidao = false


func _finalizador(p: Node) -> Node:
	for n in p.find_children("*", "", true, false):
		var scr: Script = n.get_script()
		if scr and scr.resource_path.ends_with("player_finalizacao.gd"):
			return n
	return null


## Uma finalização forçada (`idx` = qual das 8), num lekroso diferente.
func _tomada_de_finalizacao(nome: String, caminho: String, idx: int, giro: float) -> void:
	var p: Node3D = d.jogador()
	var fin := _finalizador(p)
	if p == null or fin == null:
		return
	var e := _inimigo(caminho, p.global_position, _frente(p, giro), 2.2)
	if e == null:
		return
	mirar(e, 1.0, 14.0)
	await d.esperar(0.5)
	_quase_morto(e)
	var limite: float = d.agora() + 2.0
	while not d.pulando and d.agora() < limite and fin.get("_alvo") != e:
		await d.quadro()
	mirar(null)
	var foi := false
	for tentativa in 4:
		if d.pulando or not is_instance_valid(e):
			break
		fin.call("forcar_proxima", idx)
		_clip(nome)
		await d.apertar("ui_finalizar")
		await d.quadro()
		if fin.call("em_finalizacao"):
			foi = true
			break
		await d.esperar(0.25)
	var fim: float = d.agora() + 4.5
	while foi and not d.pulando and d.agora() < fim and fin.call("em_finalizacao"):
		await d.quadro()
	await d.esperar(0.3)
	_corta()
	print("FINALIZACAO %s idx=%d foi=%s" % [nome, idx, str(foi)])
	if is_instance_valid(e):
		e.queue_free()
	await d.esperar(0.4)


## Anda um pouco noutra direção: a próxima tomada noutro canto do mapa.
func _outro_canto(p: Node3D, giro: float, seg: float) -> void:
	if p == null:
		return
	p.rotation.y += deg_to_rad(giro)
	d.segurar("ui_mover_cima")
	await d.esperar(seg)
	d.soltar("ui_mover_cima")
	await d.esperar(0.5)


func _infernos_c() -> void:
	# --- inferno 2: a chegada pelo portal (sem as mãos FP boiando) ...
	_armar(false)
	_sem_maos = true
	_clip("chegada_portal")
	var cena: Node = await d.abrir(INFERNO_2, true)
	if cena == null:
		_sem_maos = false
		return
	var p := _jogador_pronto()
	await _esperar_controle(p, 5.0)
	_corta()
	_sem_maos = false
	await d.esperar(0.6)
	# ... a cogblade acertando de verdade (perto, re-mirando a cada golpe)
	var alvos := [[LEKROSOS[2], 1.7], [LEKROSOS[0], 1.6], [LEKROSOS[5], 1.7]]
	var vivos: Array = []
	for i in alvos.size():
		var e := _inimigo(String(alvos[i][0]), p.global_position, _frente(p, [0.0, 12.0, -12.0][i]), float(alvos[i][1]))
		if e == null:
			continue
		e.set("chance_desmembrar", 1.0)
		vivos.append(e)
		mirar(e, 1.0, 16.0)
		await d.esperar(0.6)
		var vida0 := int(e.get("current_health"))
		_zoom = 56.0
		_rolar([4.0, -6.0, 0.0][i])
		_clip("cogblade_%d" % i)
		for k in 3:
			if not is_instance_valid(e):
				break
			mirar(e, 1.0, 22.0)
			await d.apertar("ui_shoot")
			await d.esperar(0.45)
		await d.esperar(0.3)
		_corta()
		_zoom = 0.0
		_rolar(0.0)
		if is_instance_valid(e):
			print("COGBLADE cogblade_%d vida %d -> %s" % [i, vida0, str(e.get("current_health"))])
		_limpar(vivos)
		await d.esperar(0.3)
	# GRAVAR_SO=cog: só a chegada e a cogblade (regravação delas)
	if OS.get_environment("GRAVAR_SO").contains("cog"):
		return
	# ... e duas finalizações em dois cantos do inferno 2
	await _tomada_de_finalizacao("fin_0", LEKROSOS[0], 0, 0.0)
	await _outro_canto(p, 120.0, 2.2)
	await _tomada_de_finalizacao("fin_1", LEKROSOS[4], 2, 10.0)
	# --- inferno 1: mais duas
	cena = await d.abrir(INFERNO_1, true)
	if cena == null:
		return
	p = _jogador_pronto()
	await _esperar_controle(p, 5.0)
	await d.esperar(0.5)
	await _tomada_de_finalizacao("fin_2", LEKROSOS[2], 4, -10.0)
	await _outro_canto(p, -100.0, 2.4)
	await _tomada_de_finalizacao("fin_3", LEKROSOS[5], 6, 0.0)
	# --- inferno 3 (a cidade escura): mais duas
	cena = await d.abrir(INFERNO_3, true)
	if cena == null:
		return
	p = _jogador_pronto()
	await _esperar_controle(p, 5.0)
	await d.esperar(0.5)
	await _tomada_de_finalizacao("fin_4", LEKROSOS[3], 1, 0.0)
	await _outro_canto(p, 150.0, 2.0)
	await _tomada_de_finalizacao("fin_5", LEKROSOS[6], 5, 8.0)


## A Dona Nice transformada: tiros de primeira pessoa e depois o mesmo tiroteio
## visto de longe, de trás dela (uma segunda câmera num SubViewport por cima da
## tela: o tiro só sai com a câmera do jogador ativa).
func _igreja_c() -> void:
	_armar(true, "shotgun")
	Eventos.forcar(Eventos.CAP2_DONA_NICE_DERROTADA, false)
	Eventos.forcar(Eventos.CAP2_IGREJA_DESTRANCADA, true)
	SaveManager.evento_dona_nice = 2
	var cena: Node = await d.abrir(IGREJA, true)
	if cena == null:
		return
	var p := _jogador_pronto()
	var chefe: Node3D = await _achar_chefe(cena, "boss")
	await d.esperar(0.8)
	if chefe == null:
		return
	d.segurar("ui_hold_first_person_view")
	for i in 2:
		await _tomada_de_tiro("nice_%d" % i, chefe, [2.8, 2.4][i], [20.0, 28.0][i], 2, 0.75, 0.5)
	# de longe, por trás dela
	mirar(chefe, 2.6, 14.0)
	await d.esperar(0.6)
	var camada := CanvasLayer.new()
	camada.layer = 50
	add_child(camada)
	var caixa := SubViewportContainer.new()
	caixa.stretch = true
	caixa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camada.add_child(caixa)
	var vp := SubViewport.new()
	vp.size = get_viewport().get_visible_rect().size
	caixa.add_child(vp)
	var longe := Camera3D.new()
	longe.fov = 30.0
	vp.add_child(longe)
	longe.current = true
	_clip("nice_longe")
	var t0: float = d.agora()
	var proximo_tiro := t0 + 0.4
	while not d.pulando and d.agora() - t0 < 3.4 and is_instance_valid(chefe):
		var de := chefe.global_position
		var para := p.global_position
		var atras := (de - para)
		atras.y = 0.0
		atras = atras.normalized()
		var lado := atras.cross(Vector3.UP)
		var k: float = (d.agora() - t0) / 3.4
		longe.global_position = de + atras * (4.6 - k * 0.8) + lado * 2.2 + Vector3(0, 2.4, 0)
		longe.look_at(para + Vector3(0, 1.3, 0), Vector3.UP)
		if d.agora() >= proximo_tiro:
			proximo_tiro += 0.85
			await d.apertar("ui_shoot")
		else:
			await d.quadro()
	_corta()
	camada.queue_free()
	d.soltar("ui_hold_first_person_view")
	mirar(null)
	_tirar_de_cena(chefe)


## A cena do fogo do fim do Capítulo 4, na cópia da arena 2: a luta fica
## congelada e escondida (sem chefe morrendo: a vitória da arena gravaria o
## save e trocaria de cena) e a cena do fogo roda inteira.
func _fornalha_c() -> void:
	_armar(false)
	Eventos.forcar(Eventos.CAP4_ARENA_2, false)
	Eventos.forcar(Eventos.CAP4_PORTAL_INFERNO_3, true)
	SaveManager.repetindo_luta = true
	var cena: Node = await d.abrir(ARENA_2, true)
	if cena == null:
		return
	var p := _jogador_pronto()
	await _esperar_controle(p, 3.0)
	_calar_inimigos = true
	await d.esperar(0.8)
	var cs = CutsceneFogo.new()
	cs.name = "cutscene_fogo_arena_2"
	cena.add_child(cs)
	_clip("fornalha")
	await cs.rodar(cena, p)
	_corta()
	_calar_inimigos = false
