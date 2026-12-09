extends Node3D

## O porão da escola: o túnel de barro cavado por baixo dela.
##
## Geometria, luz, entulho, colisão e navmesh são gerados por
## `tools/godot/escola/gerar_cena_porao.py` a partir do traçado em
## `tools/godot/escola/porao.py`. Este script cuida só do comportamento.
##
## ==========================================================================
## POR QUE ESTA CENA É TÃO ESCURA
##
## Foi pedido assim: aqui a lanterna deixa de ser conforto e vira ferramenta. A
## `ambient_light_energy` do ambiente é 0,42 contra 1,75 da escola, e as
## lâmpadas do teto são poucas, fracas e a maioria morta — elas MARCAM o
## caminho, não o iluminam. Ver a próxima lâmpada acesa a vinte metros no preto
## é a única orientação que o jogador tem aqui dentro.
##
## Por isso este script faz uma coisa que o da escola não faz: se o jogador
## chega sem a lanterna no inventário, ele avisa. Sem o aviso, quem desceu sem
## ela acha que o jogo quebrou, e não que ele esqueceu alguma coisa.
##
## ==========================================================================
## AS DUAS BOCAS
##
## O túnel liga os dois buracos da escola e anda nos DOIS sentidos:
##
##     boca_entrada  ->  o buraco do DEPÓSITO      (canto sudeste da escola)
##     boca_saida    ->  o buraco do ALMOXARIFADO  (canto sudoeste)
##
## Quem desce pelo depósito nasce na boca de entrada; quem desce de volta pelo
## almoxarifado nasce na de saída. Mão dupla de propósito — ver `buraco.gd`.

const LAYER_CHAO := 2
const ViagemPortal := preload("res://scripts/systems/viagem_portal.gd")
const Municao := preload("res://scripts/stages/escola/municao_espalhada.gd")
const LekrososPostos := preload("res://scripts/enemies/lekrosos/lekrosos_postos.gd")
const CutsceneRedValve := preload("res://scripts/stages/escola/cutscene_red_valve.gd")
const PontoNoMapa := preload("res://scripts/ui/ponto_no_mapa.gd")

## A câmara grande (x0, z0, x1, z1 — o `CAMARA` de `porao.py`, um palmo pra
## dentro): no Capítulo 1, pisar nela pela primeira vez é a cutscene da red
## valve.
const CAMARA := Rect2(26.0, 37.5, 21.0, 15.0)
## As balas do túnel: [id do save, (x, altura do raio, z), balas]. Duas no
## fundo dos becos (quem explora acha) e uma na câmara. Pontos de `porao.py`.
const MUNICAO_PORAO := [
	["porao_municao_1", Vector3(45.0, 2.0, 8.6), 6],
	["porao_municao_2", Vector3(40.0, 2.0, 50.0), 8],
	["porao_municao_3", Vector3(67.5, 2.0, 52.6), 6],
]
## A seringa de sangue do túnel: no fundo do beco 2, ao lado das balas dele.
const SERINGAS_PORAO := [
	["porao_seringa_beco_2", Vector3(66.5, 2.0, 54.0), 1, "seringa"],
]
## Os lekrosos do túnel: [id do save, modelo, (x, altura do raio, z)] — no
## beco de cima, na descida da direita e no corredor de baixo. Os pontos são
## os mais longe da parede de cada trecho (medidos na grade de `porao.py`).
const LEKROSOS_PORAO := [
	["porao_lekroso_beco_1", "lekroso_7", Vector3(49.8, 2.0, 12.7)],
	["porao_lekroso_leste", "lekroso_1", Vector3(76.5, 2.0, 24.0)],
	["porao_lekroso_sul", "lekroso_2", Vector3(42.75, 2.0, 71.0)],
]
## E um na câmara, a uns sete metros da red valve — mas só depois da primeira
## travessia: na primeira vez a câmara está vazia (é a cutscene), e é na VOLTA
## do inferno 4, cuspido pela porta, que ele já está lá esperando.
const LEKROSO_DA_CAMARA := ["porao_lekroso_camara", "lekroso_3", Vector3(31.0, 2.0, 44.0)]
const CENA_ESCOLA := "res://scenes/stages/escola/escola.tscn"
const TEMPO_FADE := 2.0

## Depois de quanto tempo no escuro o aviso da lanterna aparece. Não é na hora:
## o jogador acabou de trocar de cena e a tela ainda está clareando do fade.
const ESPERA_AVISO := 2.6

@onready var fade: ColorRect = $fade

var _lampadas: Array[Dictionary] = []
var _saindo: bool = false


const CENA_ITEM_OBTIDO := "res://scenes/ui/item_obtido.tscn"
const ITEM_LANTERNA := "lanterna"
const MODELO_LANTERNA := "res://assets/3d_model/player/lanterna/lanterna.glb"
## A selecao da lanterna (realce, prompt e sons), a mesma de todo item de
## cenario. Ver `item_selecionavel.gd`.
const ItemSelecionavel := preload("res://scripts/stages/hospital/item_selecionavel.gd")
const Capitulo1Escola := preload("res://scripts/stages/escola/capitulo_1_escola.gd")
## A subida pro almoxarifado (o ponto "boca_saida" do mapa do porão).
const SAIDA_DO_CALABOUCO := Vector3(78.0, 0.0, 74.0)


func _ready() -> void:
	GlobalEvents.in_cutscene = false
	GlobalEvents.is_maycow_normal = not Eventos.maycow_amaldicoado()  # Cap. 5: amuleto quebrado = parasita
	GlobalEvents.set_minimum_nevoa()

	_conferir_colisao()
	_preparar_lampadas()
	_posicionar_jogador()
	_chegar_por_portal()

	SaveManager.save_game()
	if Eventos.objetivo_atual() == "OBJ_CAP3_RED_VALVE_ESCOLA":
		GlobalUtils.mostrar_objetivo(tr("OBJ_ESC_PORTAL_CALABOUCO"))
	else:
		GlobalUtils.mostrar_objetivo(tr("OBJ_POR_ATRAVESSAR"))
	_preparar_lanterna()
	_avisar_da_lanterna()
	_preparar_red_valve()
	_falar_que_e_fraco()
	_vacuo_da_subida()
	Municao.espalhar(self, MUNICAO_PORAO + SERINGAS_PORAO)
	var lekrosos := LEKROSOS_PORAO.duplicate()
	if Eventos.feito(Eventos.CAP1_RED_VALVE):
		lekrosos.append(LEKROSO_DA_CAMARA)
	LekrososPostos.espalhar(self, lekrosos)
	# Capítulo 1, preso na escola: a saída do calabouço é o que ele procura.
	if Eventos.escola_presa():
		Capitulo1Escola.marcar_interrogacao(self, SAIDA_DO_CALABOUCO)
		# desceu: a "?" do buraco, lá na escola, já cumpriu o papel
		SaveManager.marcar_tutorial(Capitulo1Escola.MARCA_DESCEU_CALABOUCO)


## A red valve da câmara. A primeira travessia do Capítulo 1 é a cutscene
## (a porta fica muda até ela); daí em diante, e fora do prólogo, ela pergunta
## antes de abrir.
var _red_valve: Node3D = null
var _cutscene_armada := false

func _preparar_red_valve() -> void:
	_red_valve = get_node_or_null("red_valve") as Node3D
	if _red_valve == null:
		return
	# marcada no mapa como a saída da escola (2026-12-05) — menos no Capítulo 1
	# depois da travessia (2026-12-09): a gárgula o devolve por ela ao
	# calabouço, e o caminho agora é a saída dele, não a red valve
	if not (Eventos.capitulo_atual() == Eventos.CAPITULO_1 and Eventos.feito(Eventos.CAP1_RED_VALVE)):
		PontoNoMapa.marcar_red_valve(_red_valve)
	if Eventos.pode(Eventos.CAP1_RED_VALVE):
		_red_valve.set("bloqueada", true)
		_cutscene_armada = true
	elif Eventos.capitulo_atual() >= Eventos.CAPITULO_1:
		_red_valve.set("com_prompt", true)


func _entrou_na_camara() -> void:
	_cutscene_armada = false
	var c = CutsceneRedValve.new()
	c.name = "cutscene_red_valve"
	c.porta = _red_valve
	add_child(c)
	c.rodar(self, _jogador() as CharacterBody3D)


func _conferir_colisao() -> void:
	var fora := 0
	for corpo in find_children("*", "StaticBody3D", true, false):
		if corpo.collision_layer != LAYER_CHAO:
			corpo.collision_layer = LAYER_CHAO
			corpo.collision_mask = 0
			fora += 1
	if fora > 0:
		push_warning("porao: %d corpo(s) estático(s) estavam fora da layer %d"
			% [fora, LAYER_CHAO])


# ==============================================================================
# A LANTERNA NO COMEÇO DO CALABOUÇO
# ==============================================================================
## Ela morou no chão da igreja e na mesa da sala 103 da escola; agora fica
## acesa no chão do túnel, logo depois da boca de entrada, com o facho
## apontado pra boca — quem cai no calabouço dá com ela. O lugar sai de
## `tools/godot/escola/porao.py` (`lanterna()`), que também põe a interrogação
## no mapa.
##
## Evento de uma vez só: quem já pegou não a encontra de novo. A checagem é no
## inventário salvo, e não numa flag à parte — assim um save antigo que já tenha
## a lanterna (pega ainda na igreja ou na escola) também chega sem ela no chão.
func _preparar_lanterna() -> void:
	var conjunto := get_node_or_null("lanterna_no_chao")
	if conjunto == null:
		return
	if SaveManager.tem_item(ITEM_LANTERNA):
		conjunto.queue_free()
		return
	var selecao := ItemSelecionavel.new()
	conjunto.add_child(selecao)
	# a mira mede pelo MODELO: o conjunto fica na origem da cena (os filhos
	# levam a posicao de mundo), e medir por ele fazia a lanterna so' ser
	# escolhida quando a camera, por acaso, olhava pra origem (2026-12-03)
	var alvo := conjunto.get_node_or_null("modelo") as Node3D
	selecao.configurar(alvo if alvo else conjunto, conjunto.get_node_or_null("area") as Area3D,
		"PROMPT_TAKE_FLASHLIGHT")
	selecao.pegar.connect(_pegar_lanterna)


func _pegar_lanterna() -> void:
	SaveManager.add_item(ITEM_LANTERNA, 1)
	SaveManager.save_game()

	var conjunto := get_node_or_null("lanterna_no_chao")
	if conjunto:
		conjunto.queue_free()

	# Espera o prompt sumir ANTES de abrir a tela. `hide_center_message` apaga
	# com um tween de meio segundo, e tween não anda com a árvore pausada — sem
	# esta pausa o "Pegar a lanterna?" ficava congelado atrás do modelo 3D até
	# o jogador fechar a tela.
	await get_tree().create_timer(0.55).timeout

	# A mensagem muda com o dispositivo em uso: quem está no controle procura
	# L3, quem está no teclado procura Y.
	var chave := "PICKUP_FLASHLIGHT_L3" if GlobalEvents.usando_controle \
		else "PICKUP_FLASHLIGHT_KEY"
	var tela: CanvasLayer = load(CENA_ITEM_OBTIDO).instantiate()
	tela.model_path = MODELO_LANTERNA
	tela.texto = tr(chave)
	get_tree().root.add_child(tela)
	await tela.fechado

	# Sai daqui já acesa: ele acabou de ver uma lanterna acesa no chão,
	# e ficar no escuro logo depois de pegá-la seria o contrário do que a cena
	# mostrou.
	var jogador := _jogador()
	if jogador and jogador.has_method("acender_lanterna_agora"):
		jogador.acender_lanterna_agora()


## Capítulo 1: a gárgula do inferno 4 o jogou no portal do começo e ele foi
## cuspido aqui, pela red valve. Depois que o portal termina de cuspir, ele fala.
func _falar_que_e_fraco() -> void:
	if not GlobalEvents.aviso_fraco_no_porao:
		return
	GlobalEvents.aviso_fraco_no_porao = false
	await get_tree().create_timer(3.2).timeout
	if not is_instance_valid(self):
		return
	GlobalUtils.show_center_message("porao_fraco", tr("CAP1_FALA_FRACO_PORTAL"), 20, 6.0)
	await get_tree().create_timer(6.0).timeout
	if is_instance_valid(self) and Eventos.objetivo_atual() != "":
		var chave := Eventos.objetivo_atual()
		if chave == "OBJ_CAP3_RED_VALVE_ESCOLA":
			chave = "OBJ_ESC_PORTAL_CALABOUCO"
		GlobalUtils.mostrar_objetivo(tr(chave), 45.0)


## Por qual das duas bocas o jogador entrou. O marcador mora na cena gerada, e
## não em constante aqui: mexer no traçado move a boca, e uma coordenada
## escrita neste arquivo ficaria mentindo até alguém nascer dentro da terra.
func _posicionar_jogador() -> void:
	var destino := String(GlobalEvents.porao_chegada)
	GlobalEvents.porao_chegada = ""
	if destino.is_empty():
		return
	var marcador := get_node_or_null("chegada_" + destino) as Node3D
	var jogador := _jogador()
	if marcador == null or jogador == null:
		return
	jogador.global_position = marcador.global_position
	jogador.global_rotation.y = marcador.global_rotation.y


## Quem volta do inferno pela porta red valve da câmara grande (o ponto de
## chegada é o nome do nó dela) sai cuspido por ela.
func _chegar_por_portal() -> void:
	var ponto := ViagemPortal.pegar_chegada(scene_file_path)
	if ponto.is_empty():
		return
	var porta := get_node_or_null(ponto)
	var jogador := _jogador() as CharacterBody3D
	if porta and porta.has_method("chegar") and jogador:
		porta.chegar(jogador)


func _jogador() -> Node3D:
	var no := get_node_or_null("Player") as Node3D
	if no == null:
		no = get_tree().get_first_node_in_group("player") as Node3D
	return no


## O aviso da lanterna. Só aparece se ele realmente não tiver o item: quem já
## a pegou na igreja não precisa de tutorial nenhum.
func _avisar_da_lanterna() -> void:
	if SaveManager.tem_item("lanterna"):
		return
	await get_tree().create_timer(ESPERA_AVISO).timeout
	if is_instance_valid(self):
		GlobalUtils.show_center_message(
			"porao_lanterna", tr("AVISO_POR_SEM_LANTERNA"), 18, 5.0)


func _preparar_lampadas() -> void:
	for luz in find_children("*", "Light3D", true, false):
		if not luz.has_meta("piscar"):
			continue
		_lampadas.append({
			"luz": luz,
			"tipo": String(luz.get_meta("piscar")),
			"base": (luz as Light3D).light_energy,
			"proximo": randf() * 0.5,
		})


## Chamada pelas duas bocas (`buraco.gd`).
##
## `papel` é "boca_entrada" ou "boca_saida"; daí sai por qual buraco da escola
## o jogador reaparece. O nome do destino é o do CÔMODO, e não o do buraco: é
## assim que `escola.gd` procura o marcador dele.
func usar_buraco(papel: String) -> void:
	if _saindo:
		return
	_saindo = true
	GlobalEvents.escola_chegada = ("deposito" if papel == "boca_entrada"
		else "almoxarifado")
	GlobalEvents.in_cutscene = true
	GlobalUtils.esconder_objetivo()
	fade.fade_out()
	await get_tree().create_timer(TEMPO_FADE).timeout
	LoadingScreen.load_scene(CENA_ESCOLA)


func _process(delta: float) -> void:
	if _cutscene_armada and not GlobalEvents.in_cutscene:
		var j := _jogador()
		if j and CAMARA.has_point(Vector2(j.global_position.x, j.global_position.z)):
			_entrou_na_camara()
	for lamp in _lampadas:
		var luz: Light3D = lamp["luz"]
		if not is_instance_valid(luz):
			continue
		lamp["proximo"] -= delta
		if lamp["proximo"] > 0.0:
			continue
		if lamp["tipo"] == "nervoso":
			# A lâmpada pelada no fio balança, e o reator dela está indo. O
			# tremor aqui é mais largo que o da escola de propósito: é o que
			# se vê de longe, e é ele que faz o jogador reparar que ainda tem
			# uma acesa lá na frente.
			luz.light_energy = lamp["base"] * randf_range(0.55, 1.25)
			lamp["proximo"] = randf_range(0.06, 0.30)
		else:
			var acesa := randf() < 0.11
			luz.light_energy = lamp["base"] * (randf_range(0.8, 1.7) if acesa else 0.0)
			lamp["proximo"] = randf_range(0.05, 0.3) if acesa else randf_range(0.9, 4.2)


# ==============================================================================
# O VÁCUO DA SUBIDA
# ==============================================================================
## A escada da saída (pro almoxarifado da escola) batia num teto de terra
## (2026-12-06: "faça em cima, na ponta da escada, um vácuo escuro, simulando
## uma subida"). O nicho dela (1 x 2 m, além da boca de saída, teto a 2,6 m)
## ganha o teto preto de bordas macias e o alto das três paredes apagando pro
## preto: a escada some lá em cima, como quem sobe por um poço. Feito aqui, e
## não no gerador da cena, pra sobreviver à próxima geração do porão.
const VACUO_X := Vector2(79.0, 80.0)
const VACUO_Z := Vector2(73.0, 75.0)
const VACUO_TETO := 2.6
## Onde as paredes começam a apagar (o preto cheio fica no teto).
const VACUO_DESDE := 1.25

func _vacuo_da_subida() -> void:
	var raiz := Node3D.new()
	raiz.name = "vacuo_da_subida"
	add_child(raiz)
	var cx := (VACUO_X.x + VACUO_X.y) * 0.5
	var cz := (VACUO_Z.x + VACUO_Z.y) * 0.5
	var largura_x := VACUO_X.y - VACUO_X.x
	var largura_z := VACUO_Z.y - VACUO_Z.x
	var altura := VACUO_TETO - VACUO_DESDE
	var meio_y := (VACUO_TETO + VACUO_DESDE) * 0.5
	var folga := 0.012
	# o teto: preto cheio, bordas macias
	var teto := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(largura_x + 0.2, largura_z + 0.2)
	plano.material = _material_do_vacuo(true)
	teto.mesh = plano
	teto.position = Vector3(cx, VACUO_TETO - folga, cz)
	raiz.add_child(teto)
	# as paredes: do fundo (x = VACUO_X.y) e as duas do lado, apagando pra cima
	var paredes := [
		[Vector3(VACUO_X.y - folga, meio_y, cz), largura_z, PI * 0.5],
		[Vector3(cx, meio_y, VACUO_Z.x + folga), largura_x, 0.0],
		[Vector3(cx, meio_y, VACUO_Z.y - folga), largura_x, 0.0],
	]
	for pa in paredes:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(float(pa[1]), altura)
		q.material = _material_do_vacuo(false)
		mi.mesh = q
		mi.position = pa[0]
		mi.rotation.y = float(pa[2])
		raiz.add_child(mi)


## Preto sem luz (a lanterna não revela o fundo do poço). `teto` = mancha de
## bordas macias; senão, degradê transparente embaixo e preto em cima.
func _material_do_vacuo(teto: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.0, 0.0, 0.0, 1.0)
	var g := Gradient.new()
	var tex := GradientTexture2D.new()
	tex.width = 64
	tex.height = 64
	if teto:
		g.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		tex.fill = GradientTexture2D.FILL_SQUARE
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
	else:
		g.offsets = PackedFloat32Array([0.0, 0.8, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1)])
		# a UV do quad cresce pra baixo: do pé (v = 1) pro alto (v = 0)
		tex.fill_from = Vector2(0.5, 1.0)
		tex.fill_to = Vector2(0.5, 0.0)
	tex.gradient = g
	m.albedo_texture = tex
	return m
