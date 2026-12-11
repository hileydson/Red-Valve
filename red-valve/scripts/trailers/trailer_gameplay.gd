extends Node

## TRAILER 2 — gameplay.
##
## Gameplay de verdade: o jogador do jogo, a câmera e a HUD do jogo, os
## inimigos e chefes com a IA deles. Quem aperta os botões é este roteiro
## (entradas simuladas pelo diretor) e quem mira é o "piloto" daqui, que gira
## o corpo e a câmera para o alvo a cada quadro. O Maycow fica com vida
## infinita de teste (`infinite_health_test`, propriedade da instância) para a
## tomada nunca acabar em game over. Todo o estado mexido (eventos, itens,
## Maycow normal/parasita, fase dos chefes) volta ao que era no fim — quem
## cuida é o diretor (trailer_diretor.gd).
##
## Ordem: rua da cidade à noite (lanterna, pistola, caçadeira) → cemitério na
## névoa → travessia → o parasita no inferno (cogblade e finalizações em
## sequência) → dois chefes (Dona Nice na igreja, Leo Weaky na arena 2) →
## logo e "Coming soon on Steam". A trilha (trailer_gameplay.ogg) é a
## "Heavy Boss Battle 1" do jogo (CC0) com abertura, cortes e final compostos
## para esta edição: os segundos dos `ate()` são os dela.

const CIDADE := "res://scenes/stages/stage_1/stage_1.tscn"
const CEMITERIO := "res://scenes/stages/cemiterio/cemiterio.tscn"
const INFERNO_2 := "res://scenes/stages/inferno_2/inferno_2.tscn"
const IGREJA := "res://scenes/stages/igreja/igreja_interior.tscn"
const ARENA_2 := "res://scenes/stages/battlefield/battlefield_2.tscn"

const TRILHA := "res://assets/sounds/trailers/trailer_gameplay.ogg"
const CHUVA := "res://assets/sounds/episodios/prologo/chuva.mp3"

const LEKROSOS: Array[String] = [
	"res://scenes/enemies/lekrosos/lekroso_1.tscn",
	"res://scenes/enemies/lekrosos/lekroso_3.tscn",
	"res://scenes/enemies/lekrosos/lekroso_5.tscn",
	"res://scenes/enemies/lekrosos/lekroso_6.tscn",
	"res://scenes/enemies/lekrosos/lekroso_2.tscn",
	"res://scenes/enemies/lekrosos/lekroso_4.tscn",
	"res://scenes/enemies/lekrosos/lekroso_7.tscn",
]
const CRIATURA_CEMITERIO := "res://scenes/enemies/criaturas/bizentty.tscn"
const CRIATURA_INFERNO := "res://scenes/enemies/criaturas/rukist.tscn"

var d = null   # o diretor

# --- piloto ---
var _alvo: Node3D = null
var _alvo_altura: float = 1.2
var _mira_suave: float = 10.0
var _pilotando: bool = false


func rodar(diretor) -> void:
	d = diretor
	var desde := OS.get_environment("TRAILER_DESDE")
	if desde != "":
		# conferência pelo terminal: TRAILER_DESDE=cemiterio,inferno roda só esses
		var inicio := {"cidade": 0.0, "cemiterio": 20.9, "inferno": 29.4, "igreja": 52.0, "arena": 64.5, "final": 75.5}
		var trechos := desde.split(",", false)
		d.marcar(float(inicio.get(trechos[0], 0.0)))
		d.tocar_musica(TRILHA, 0.0, float(inicio.get(trechos[0], 0.0)))
		for t in trechos:
			match t:
				"cidade": await _cidade(true)
				"cemiterio": await _cemiterio()
				"inferno": await _inferno()
				"igreja": await _igreja()
				"arena": await _arena()
				"final": await _final()
		return
	await _cidade(false)
	# pulou (B/Esc): o diretor já está saindo; nenhum trecho começa depois disso
	if not d.pulando: await _cemiterio()
	if not d.pulando: await _inferno()
	if not d.pulando: await _igreja()
	if not d.pulando: await _arena()
	if not d.pulando: await _final()


var _sem_multidao: bool = false
var _relogio_multidao: float = 0.0


func _process(delta: float) -> void:
	if d == null:
		return
	# a multidão de sombras/moradores da cidade passa na frente da câmera do
	# ombro: na rua do trailer ela não sai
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


# -----------------------------------------------------------------------------
# PREPARO DO ESTADO (tudo volta no fim pelo diretor)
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
	var origem: Vector3 = cam.global_position if cam else p.global_position
	var dir := mira - origem
	var yaw := atan2(-dir.x, -dir.z)
	var k := clampf(delta * _mira_suave, 0.0, 1.0)
	p.rotation.y = lerp_angle(p.rotation.y, yaw, k)
	if cam:
		var plano := Vector2(dir.x, dir.z).length()
		var pitch := atan2(dir.y, plano)
		cam.rotation.x = lerp_angle(cam.rotation.x, pitch, k)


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


# -----------------------------------------------------------------------------
# 1. A RUA À NOITE (cold open + pistola + caçadeira)  0 – 21
# -----------------------------------------------------------------------------

func _cidade(direto: bool) -> void:
	_armar(true, "pistol")
	d.pre_carregar(CIDADE)
	d.preto(1.0)
	d.ambiente("chuva", CHUVA, -12.0, 2.0)
	if not direto:
		await d.esperar(0.6)
		d.carimbo("RED VALVE  —  GAMEPLAY", 3.0)
	var cena: Node = await d.abrir(CIDADE, true)
	if cena == null:
		return
	var ceu := cena.find_child("Sky3D", true, false)
	if ceu:
		ceu.set("current_time", 23.0)
		ceu.set("clouds_enabled", false)
	# as sombras da multidão atravessam a câmera do ombro: fora deste plano
	var sombras := cena.get_node_or_null("shadow_npcs") as Node3D
	if sombras:
		sombras.visible = false
		sombras.process_mode = Node.PROCESS_MODE_DISABLED
	_sem_multidao = true
	# o spawner da cidade larga vizinhos/criaturas surgindo em chamas no meio da
	# tomada: aqui só entram os lekrosos coreografados
	for no in cena.find_children("*", "", true, false):
		var scr: Script = no.get_script()
		if scr and scr.resource_path.ends_with("enemy_spawner.gd"):
			no.process_mode = Node.PROCESS_MODE_DISABLED
	var p := _jogador_pronto()
	d.pre_carregar(CEMITERIO)
	await _esperar_controle(p, 3.0)
	d.marcar()
	d.tocar_musica(TRILHA, 0.0)
	d.preto(0.0, 1.2)
	# andando com a lanterna
	await d.apertar("ui_lanterna")
	d.segurar("ui_mover_cima")
	await d.ate(4.2)
	var base := p.global_position
	var e1 := _inimigo(LEKROSOS[0], base, _frente(p), 9.0, 0.6)
	await d.ate(6.0)
	d.soltar("ui_mover_cima")
	d.segurar("ui_hold_first_person_view")
	mirar(e1, 1.3, 9.0)
	await d.ate(9.95)
	# o primeiro tiro é a entrada da música
	await d.apertar("ui_shoot")
	await d.esperar(0.45)
	await _atirar(e1, 2, 0.45)
	d.titulo("SURVIVE THE NIGHT", 2.2, 70, Color(0.95, 0.92, 0.9), 0.5, 18)
	await d.ate(12.6)
	base = p.global_position
	var e2 := _inimigo(LEKROSOS[1], base, _frente(p, 35.0), 6.5)
	var e3 := _inimigo(LEKROSOS[2], base, _frente(p, -30.0), 7.5)
	await d.esperar(0.3)
	await _atirar(e2, 3, 0.42)
	await _atirar(e3, 3, 0.42)
	# a caçadeira
	await d.ate(16.6)
	_trocar_arma(p, "shotgun")
	base = p.global_position
	var e4 := _inimigo(LEKROSOS[3], base, _frente(p, 10.0), 4.5)
	var e5 := _inimigo(LEKROSOS[4], base, _frente(p, -25.0), 5.5)
	await d.esperar(0.6)
	await _atirar(e4, 2, 0.75)
	await _atirar(e5, 2, 0.75)
	await d.ate(21.0)
	mirar(null)
	d.soltar("ui_hold_first_person_view")
	d.preto(1.0, 0.08)


# -----------------------------------------------------------------------------
# 2. CEMITÉRIO NA NÉVOA (criatura, desvio, caçadeira)  21 – 29.5
# -----------------------------------------------------------------------------

func _cemiterio() -> void:
	_sem_multidao = false
	_armar(true, "shotgun")
	var cena: Node = await d.abrir(CEMITERIO, true)
	if cena == null:
		return
	var p := _jogador_pronto()
	d.pre_carregar(INFERNO_2)
	await _esperar_controle(p, 2.0)
	await d.apertar("ui_lanterna")
	var base := p.global_position
	var c := _inimigo(CRIATURA_CEMITERIO, base, _frente(p), 7.0)
	d.segurar("ui_hold_first_person_view")
	mirar(c, 0.9, 10.0)
	await d.ate(21.8)
	d.preto(0.0, 0.15)
	await _atirar(c, 2, 0.8, 0.9)
	# desvio pro lado e mais chumbo
	d.soltar("ui_hold_first_person_view")
	d.segurar("ui_mover_esquerda")
	await d.apertar("ui_dash")
	await d.esperar(0.45)
	d.soltar("ui_mover_esquerda")
	d.segurar("ui_hold_first_person_view")
	await d.esperar(0.3)
	await _atirar(c, 3, 0.8, 0.9)
	await d.ate(29.3)
	mirar(null)
	d.soltar("ui_hold_first_person_view")
	d.preto(1.0, 0.06)


# -----------------------------------------------------------------------------
# 3. O OUTRO LADO: parasita, cogblade, finalizações em sequência  29.5 – 52
# -----------------------------------------------------------------------------

func _inferno() -> void:
	d.parar_ambiente("chuva", 0.5)
	_armar(false)
	await d.ate(29.6)
	d.titulo("CROSS OVER", 1.8, 84, Color(1.0, 0.88, 0.84), 0.5, 22)
	var cena: Node = await d.abrir(INFERNO_2, true, false)
	if cena == null:
		return
	var p := _jogador_pronto()
	d.pre_carregar(IGREJA)
	await d.ate(31.4)
	# a chegada pelo portal (o corpo surge queimando) é a primeira imagem
	d.preto(0.0, 0.2)
	await _esperar_controle(p, 5.0)
	# golpes de cogblade numa criatura
	var base := p.global_position
	var cr := _inimigo(CRIATURA_INFERNO, base, _frente(p), 3.2)
	mirar(cr, 1.0, 12.0)
	await d.esperar(0.4)
	for i in 4:
		await d.apertar("ui_shoot")
		await d.esperar(0.5)
	d.titulo("TEAR THEM APART", 2.0, 70, Color(1.0, 0.9, 0.86), 0.5, 18)
	# três finalizações seguidas
	var i := 0
	while i < 3 and not d.pulando:
		base = p.global_position
		var e := _inimigo(LEKROSOS[2 + i], base, _frente(p, [0.0, 20.0, -20.0][i]), 2.3)
		if e == null:
			break
		mirar(e, 1.0, 14.0)
		await d.esperar(0.45)
		_quase_morto(e)
		await d.esperar(0.2)
		mirar(null)
		await d.apertar("ui_finalizar")
		await d.esperar(3.0)
		i += 1
	if is_instance_valid(cr):
		cr.queue_free()
	# e mais lâmina até a cartela
	base = p.global_position
	var bruto := _inimigo("res://scenes/enemies/criaturas/brutoy.tscn", base, _frente(p, 15.0), 3.0)
	if bruto:
		mirar(bruto, 1.0, 12.0)
		await d.esperar(0.3)
		while not d.pulando and d.agora() < 51.4:
			await d.apertar("ui_shoot")
			await d.esperar(0.48)
	mirar(null)
	await d.ate(52.0)
	d.preto(1.0, 0.06)


# -----------------------------------------------------------------------------
# 4. CHEFES: Dona Nice (igreja, fase 2) e Leo Weaky (arena 2)  52 – 76
# -----------------------------------------------------------------------------

func _igreja() -> void:
	_armar(true, "shotgun")
	Eventos.forcar(Eventos.CAP2_DONA_NICE_DERROTADA, false)
	Eventos.forcar(Eventos.CAP2_IGREJA_DESTRANCADA, true)
	SaveManager.evento_dona_nice = 2
	await d.ate(52.2)
	d.titulo("FACE THE CULT", 1.9, 84, Color(1.0, 0.86, 0.82), 0.5, 22)
	var cena: Node = await d.abrir(IGREJA, true, false)
	if cena == null:
		return
	var p := _jogador_pronto()
	d.pre_carregar(ARENA_2)
	await d.esperar(0.6)
	var chefe: Node3D = await _achar_chefe(cena, "boss")
	await d.ate(54.6)
	d.preto(0.0, 0.15)
	if chefe:
		d.segurar("ui_hold_first_person_view")
		await _atirar(chefe, 3, 0.8, 2.4)
		# plano de fora: a criatura vindo
		d.soltar("ui_hold_first_person_view")
		mirar(null)
		d.camera_externa(true)
		var c := chefe.global_position
		var j := p.global_position
		var meio := (c + j) * 0.5
		var lado := (c - j).cross(Vector3.UP).normalized()
		d.plano(meio + lado * 5.0 + Vector3(0, 1.0, 0), c + Vector3(0, 2.4, 0),
			meio + lado * 4.2 + Vector3(0, 0.7, 0), c + Vector3(0, 2.6, 0), 2.2, 46.0, 40.0, 0.0, 4.0)
		await d.esperar(2.2)
		d.camera_externa(false)
		d.segurar("ui_hold_first_person_view")
		await _atirar(chefe, 3, 0.8, 2.4)
	await d.ate(64.6)
	mirar(null)
	d.soltar("ui_hold_first_person_view")
	d.preto(1.0, 0.06)
	_tirar_de_cena(chefe)


func _arena() -> void:
	_armar(false)
	Eventos.forcar(Eventos.CAP4_ARENA_2, false)
	Eventos.forcar(Eventos.CAP4_PORTAL_INFERNO_3, true)
	# a revanche: a cena abre e o Leo já desce lutando, sem a intro
	SaveManager.repetindo_luta = true
	var cena: Node = await d.abrir(ARENA_2, true)
	if cena == null:
		return
	var p := _jogador_pronto()
	await d.ate(65.3)
	d.preto(0.0, 0.15)
	await _esperar_controle(p, 3.0)
	var leo: Node3D = await _achar_chefe(cena, "leo_weak")
	if leo:
		mirar(leo, 1.4, 6.0)
		d.segurar("ui_mover_cima")
		await d.esperar(1.2)
		d.soltar("ui_mover_cima")
		await d.apertar("ui_dash")
		await d.esperar(0.6)
		for k in 5:
			await d.apertar("ui_shoot")
			await d.esperar(0.45)
	await d.ate(75.4)
	mirar(null)
	d.preto(1.0, 0.04)
	_tirar_de_cena(leo)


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
# FINAL
# -----------------------------------------------------------------------------

func _final() -> void:
	d.limpar_textos()
	await d.ate(76.4)
	d.cartela_final(3.4, "SURVIVE THE NIGHT. CROSS THE VALVE.")
	await d.ate(87.0)
