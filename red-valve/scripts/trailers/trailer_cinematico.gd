extends Node

## TRAILER 1 — "Every door has two sides" (cinematográfico, sem gameplay).
##
## Conta a premissa sem spoiler: o telefonema da noite, a oficina do Jimmy, a
## Red Valve atrás do armário, a cidade que esconde uma seita, um menino
## sumido e o outro lado acordando. Planos de câmera próprios em cada cenário
## do jogo (HUD escondida), cartelas entre os cenários (é debaixo delas que
## cada cenário carrega) e, no fim, a montagem acelerada dos monstros, o
## silêncio, o logo e "Coming soon on Steam".
##
## Por cima de tudo, a película/VHS do trailer (trailer_filme.gdshader): grão,
## riscos, tremulação, cor escorrendo e, na oficina, o "mal contato" crescendo
## até a porta da Red Valve. Cortes da montagem e da escola entram borrados.
##
## Tudo o que este roteiro põe nos cenários (céu, gárgula, lekrosos, sombra do
## menino, Grizzolito) vai na CÓPIA carregada pelo trailer e some com ela.
##
## A trilha (assets/sounds/trailers/trailer_cinematico.ogg) foi composta para
## esta edição: os segundos das constantes T_* são os segundos dela.

const CIDADE := "res://scenes/stages/stage_1/stage_1.tscn"
const OFICINA := "res://scenes/stages/prolog/oficina_jimmy.tscn"
const CEMITERIO := "res://scenes/stages/cemiterio/cemiterio.tscn"
const IGREJA := "res://scenes/stages/igreja/igreja_interior.tscn"
const ESCOLA := "res://scenes/stages/escola/escola.tscn"
const INFERNO := "res://scenes/stages/inferno/inferno.tscn"

const TRILHA := "res://assets/sounds/trailers/trailer_cinematico.ogg"
const CHUVA := "res://assets/sounds/episodios/prologo/chuva.mp3"
const VALVULA := "res://assets/sounds/episodios/red_valve_noise.mp3"
const PORTAL := "res://assets/sounds/episodios/portal_red_valve.mp3"
const GLITCH := "res://assets/sounds/episodios/trailer/glitch.mp3"
const SOM_COMETA := "res://assets/sounds/episodios/trailer/som_cometa.mp3"

const CEU := "res://shaders/cutscenes/ceu_trailer.gdshader"
const RITUAL := "res://scenes/stages/igreja/cena_dona_nice.tscn"
const JONNY := "res://scenes/npcs/igreja/jonny.tscn"
const JONNY_ANDANDO := "res://assets/3d_model/npc/escola/jonny_escola_clipes.glb"
const GRIZZOLITO := "res://scenes/enemies/grizzolito.tscn"
const GARGULA := "res://scenes/effects/fire_gargoyle.tscn"
## A sombra do pastor atrás da igreja (só o modelo, preto, no clarão do raio).
const PASTOR := "res://assets/3d_model/enemies/the_anti_lopes_boss.glb"
## A Drizzi monstro lá no fundo da alameda do cemitério (só o modelo, na névoa).
const DRIZZI := "res://assets/3d_model/npc/drizzi/drizzi_monstro.glb"
## A plateia do ritual: moradores do pacote da cidade, em pé, pretos.
const MORADORES := "res://assets/3d_model/stages/npc_cidade/ranbom_npc_cidade/"
const FUMACA := "res://shaders/cutscenes/fumaca_trailer.gdshader"
const PLATEIA: Array[String] = [
	"Character_01", "Character_Female_03", "Character_09", "Character_Male_35",
	"Character_Female_08", "Character_13", "Character_29", "Character_Female_12",
]
const LEKROSOS: Array[String] = [
	"res://scenes/enemies/lekrosos/lekroso_1.tscn",
	"res://scenes/enemies/lekrosos/lekroso_2.tscn",
	"res://scenes/enemies/lekrosos/lekroso_3.tscn",
	"res://scenes/enemies/lekrosos/lekroso_5.tscn",
	"res://scenes/enemies/lekrosos/lekroso_6.tscn",
	"res://scenes/enemies/lekrosos/lekroso_7.tscn",
]

## Monstros da montagem final (nenhum chefe do fim, nada da Drizzi).
const MONSTROS: Array[String] = [
	"res://scenes/enemies/lekrosos/lekroso_3.tscn",
	"res://scenes/enemies/criaturas/bizentty.tscn",
	"res://scenes/enemies/lekrosos/lekroso_6.tscn",
	"res://scenes/enemies/criaturas/taran.tscn",
	"res://scenes/enemies/criaturas/brutoy.tscn",
	"res://scenes/enemies/criaturas/rukist.tscn",
	"res://scenes/enemies/lekrosos/lekroso_4.tscn",
	"res://scenes/enemies/criaturas/barat.tscn",
	"res://scenes/enemies/lekrosos/lekroso_1.tscn",
	"res://scenes/enemies/dona_nice/boss_dona_nice_fase_2.tscn",
]
## Quanto dura cada corte da montagem (o último fica).
const MONTAGEM_DURACOES: Array[float] = [0.8, 0.7, 0.62, 0.55, 0.5, 0.45, 0.4, 0.34, 0.3, 1.4]

const Estudio := preload("res://scripts/trailers/estudio_monstros.gd")

# --- a edição (segundos da trilha) -------------------------------------------
const T_IGREJA_FORA := 4.2
const T_OFICINA_FORA := 8.2
const T_OFICINA := 11.0
const T_B1 := 13.2
const T_B2 := 15.8
const T_BRAAM_1 := 17.8
const T_C1 := 20.2
const T_C2 := 23.0
const T_IGREJA := 25.4
const T_D1 := 28.6
const T_D2 := 31.4
const T_ESCOLA := 34.2
const T_E1 := 34.8
const T_E2 := 37.2
const T_E3 := 37.75
const T_E4 := 38.3
const T_BRAAM_2 := 40.9
const T_G1 := 43.6
const T_GARGULA := 45.2
const T_ESTUDIO := 47.4
const T_MONTAGEM := 48.0
const T_LOGO := 55.5
const T_FIM := 66.0

var d = null   # o diretor
var _ceu_mat: ShaderMaterial = null


func rodar(diretor) -> void:
	d = diretor
	# conferência pelo terminal: TRAILER_TRECHOS=igreja,final roda só esses
	if OS.get_environment("TRAILER_TRECHOS") != "":
		var inicio := {"cidade": 0.0, "oficina": T_OFICINA, "cemiterio": T_BRAAM_1, "igreja": T_IGREJA,
			"escola": T_ESCOLA, "inferno": T_BRAAM_2, "montagem": T_ESTUDIO, "final": T_LOGO - 1.2}
		var trechos := OS.get_environment("TRAILER_TRECHOS").split(",", false)
		d.marcar(float(inicio.get(trechos[0], 0.0)))
		d.cinema("tempestade", 0.12)
		_filme_base()
		d.tocar_musica(TRILHA, -2.0, float(inicio.get(trechos[0], 0.0)))
		for t in trechos:
			match t:
				"cidade":
					var c: Node = await d.abrir(CIDADE)
					_noite_na_cidade(c)
					await _cidade()
				"oficina": await _oficina()
				"cemiterio": await _cemiterio()
				"igreja": await _igreja()
				"escola": await _escola()
				"inferno": await _inferno()
				"montagem": await _montagem()
				"final": await _final()
		return
	await _abertura()
	if not d.pulando: await _cidade()
	if not d.pulando: await _oficina()
	if not d.pulando: await _cemiterio()
	if not d.pulando: await _igreja()
	if not d.pulando: await _escola()
	if not d.pulando: await _inferno()
	if not d.pulando: await _montagem()
	if not d.pulando: await _final()


## A película de sempre do trailer (os trechos mexem por cima e devolvem).
func _filme_base() -> void:
	# película presente mas sem roubar nitidez (pedido de 2026-12-11)
	d.filme("grain", 0.055)
	d.filme("scratch", 0.3)
	d.filme("flicker", 0.025)
	d.filme("vignette", 0.36)
	d.filme("sepia", 0.05)
	d.filme("aberration", 0.0012)
	d.filme("smear", 0.12)
	d.mal_contato(0.0)
	d.filme("velho", 0.0)
	_clarear(1.0)


## Os planos da noite (cidade, oficina, igreja) ficavam no breu debaixo dos dois
## filtros: o gama da película levanta as sombras, a exposição e a vinheta do
## clima aliviam (pedido de 2026-12-11). Vale até o próximo `clima`.
func _clarear(gama: float, exposicao: float = 1.0, vinheta: float = -1.0) -> void:
	d.filme("gama", gama)
	d.filme("vignette", 0.36)
	if gama <= 1.0:
		return
	d.ajustar_filtro("exposicao", exposicao)
	d.ajustar_filtro("contrast", 1.05)
	if vinheta >= 0.0:
		d.ajustar_filtro("vignette_amount", vinheta)


# -----------------------------------------------------------------------------
# PRÉ: telefonema no escuro enquanto a cidade carrega
# -----------------------------------------------------------------------------

func _abertura() -> void:
	# a cidade já vem carregando desde o clique no menu (menu_trailers.gd)
	d.pre_carregar(CIDADE)
	d.pre_carregar(PASTOR)
	d.preto(1.0)
	d.ambiente("chuva", CHUVA, -14.0, 2.0)
	await d.esperar(0.5)
	d.legenda("Maycow? ...Sorry to call this late.", 2.8)
	# a frase some sozinha em 2,8 s; a cidade entra logo depois dela (o que
	# sobra de espera é a montagem do cenário, no preto)
	await d.esperar(2.85)
	var cena: Node = await d.abrir(CIDADE)
	_noite_na_cidade(cena)
	d.cinema("tempestade", 0.12)
	_filme_base()
	d.marcar()
	d.tocar_musica(TRILHA, -2.0)


func _noite_na_cidade(cena: Node) -> void:
	if cena == null:
		return
	d.esconder_jogador()
	var ceu := cena.find_child("Sky3D", true, false)
	if ceu:
		ceu.set("current_time", 23.2)
		# as nuvens do Sky3D acendem brancas de noite: quem faz o céu dos planos
		# de baixo é a cúpula do trailer
		ceu.set("clouds_enabled", false)
	# os vultos/inimigos da cidade não entram nos planos de cenário
	for nome in ["enemies", "shadow_npcs"]:
		var n := cena.get_node_or_null(nome) as Node3D
		if n:
			n.visible = false
	_cupula_de_ceu(cena)
	_sombra_do_pastor(cena)


## Esfera enorme com o céu de tempestade (nuvens correndo, relâmpago por dentro).
func _cupula_de_ceu(cena: Node) -> void:
	var esfera := MeshInstance3D.new()
	esfera.name = "CeuDoTrailer"
	var malha := SphereMesh.new()
	malha.radius = 900.0
	malha.height = 1800.0
	malha.radial_segments = 48
	malha.rings = 24
	esfera.mesh = malha
	_ceu_mat = ShaderMaterial.new()
	_ceu_mat.shader = load(CEU)
	esfera.material_override = _ceu_mat
	esfera.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	esfera.extra_cull_margin = 2000.0
	cena.add_child(esfera)
	esfera.global_position = Vector3(560, 0, -260)


## Relâmpago no céu da cúpula (dois estalos) e na lente.
func _raio(forca: float, onde: Vector2 = Vector2(0.2, 0.1)) -> void:
	d.relampago(forca)
	if _ceu_mat == null:
		return
	_ceu_mat.set_shader_parameter("clarao_onde", onde)
	var tw := create_tween()
	tw.tween_method(func(v: float): if _ceu_mat: _ceu_mat.set_shader_parameter("clarao", v), 0.0, 1.0 * forca, 0.04)
	tw.tween_method(func(v: float): if _ceu_mat: _ceu_mat.set_shader_parameter("clarao", v), 1.0 * forca, 0.15, 0.12)
	tw.tween_method(func(v: float): if _ceu_mat: _ceu_mat.set_shader_parameter("clarao", v), 0.15, 0.8 * forca, 0.05)
	tw.tween_method(func(v: float): if _ceu_mat: _ceu_mat.set_shader_parameter("clarao", v), 0.8 * forca, 0.0, 0.6)


# -----------------------------------------------------------------------------
# CIDADE (0 – 11)
# -----------------------------------------------------------------------------

func _cidade() -> void:
	_clarear(1.12, 1.05)
	# A1 — voo sobre a cidade na chuva, para a praça da igreja
	d.plano(Vector3(588, 74, -178), Vector3(668, 0, -300), Vector3(604, 54, -230), Vector3(642, 4, -305), T_IGREJA_FORA, 52.0, 46.0)
	d.preto(0.0, 0.55)
	d.legenda("I heard something at the workshop... Jimmy isn't answering.", 3.8)
	await d.ate(1.4)
	_raio(0.7, Vector2(0.4, -0.3))
	d.pre_carregar(OFICINA)
	await d.ate(T_IGREJA_FORA)
	# A2 — a igreja de baixo, contra o céu de tempestade
	d.corte_borrado(0.35, 0.18)
	d.plano(Vector3(550, 8.6, -320.5), Vector3(588, 23, -317), Vector3(555, 8.2, -321.2), Vector3(588, 28, -316.5),
		T_OFICINA_FORA - T_IGREJA_FORA, 42.0, 35.0, -4.0, -1.5)
	d.legenda("Could you go take a look?", 2.4)
	await d.ate(T_IGREJA_FORA + 0.8)
	_raio(1.1, Vector2(0.15, 0.05))
	_pastor_no_clarao(0.55)
	await d.ate(T_IGREJA_FORA + 2.6)
	_raio(1.4, Vector2(-0.2, 0.0))
	_pastor_no_clarao(0.85)
	await d.ate(T_OFICINA_FORA)
	# A3 — a oficina do Jimmy, chegando
	d.corte_borrado(0.3, 0.16)
	d.plano(Vector3(476, 10.4, -126), Vector3(460, 12.5, -142), Vector3(471, 10.6, -131), Vector3(460, 12.0, -143),
		T_OFICINA - T_OFICINA_FORA, 46.0, 40.0)
	d.carimbo("JIMMY'S WORKSHOP  —  11:52 PM", 2.7)
	await d.ate(T_OFICINA)


# -----------------------------------------------------------------------------
# OFICINA E RED VALVE: o sinal vai caindo até a porta (11 – 17.8)
# -----------------------------------------------------------------------------

func _oficina() -> void:
	d.preto(1.0)
	d.volume_ambiente("chuva", -24.0, 1.0)
	d.pre_carregar(DRIZZI)
	await d.esperar_preto()
	var cena: Node = await d.abrir(OFICINA)
	if cena:
		d.esconder_jogador()
		for no in cena.find_children("*Husker*", "", true, false):
			if no is Node3D:
				(no as Node3D).visible = false
			no.process_mode = Node.PROCESS_MODE_DISABLED
		_revelar_valvula(cena)
	d.clima("interior")
	_clarear(1.06, 1.02)
	d.pre_carregar(CEMITERIO)
	d.titulo_ate("ONE NIGHT.", T_B1 - 0.1, 64)
	# o mal contato já começa forte e só piora
	d.mal_contato(0.28)
	await d.ate(T_B1)
	# B1 — dentro da oficina, indo pro armário
	d.plano(Vector3(3.2, -2.9, 1.6), Vector3(-6.2, -3.5, -6.0), Vector3(0.2, -3.1, -1.6), Vector3(-6.3, -3.4, -6.2),
		T_B2 - T_B1, 50.0, 43.0)
	d.preto(0.0, 0.25)
	d.atmosfera("poeira")
	d.mal_contato(0.55, T_B2 - T_B1)
	await d.ate(T_B1 + 1.0)
	d.titulo_ate("ONE DOOR.", T_B2 - 0.1, 64)
	await d.ate(T_B2)
	# B2 — a válvula vermelha de perto, o chamado; a imagem quase cai
	d.som(GLITCH, -8.0)
	d.plano(Vector3(-3.9, -3.2, -3.6), Vector3(-6.4, -3.5, -6.5), Vector3(-5.0, -3.35, -4.95), Vector3(-6.45, -3.45, -6.5),
		T_BRAAM_1 - T_B2, 38.0, 29.0)
	d.som(VALVULA, -6.0)
	d.tremer(0.3)
	d.mal_contato(0.92, T_BRAAM_1 - T_B2)
	await d.ate(T_BRAAM_1)
	d.impacto(1.0, Color(1.0, 0.25, 0.15))
	d.som(PORTAL, -2.0)
	d.preto(1.0, 0.05)
	d.mal_contato(0.0, 0.3)


# -----------------------------------------------------------------------------
# CEMITÉRIO (17.8 – 25.4)
# -----------------------------------------------------------------------------

func _cemiterio() -> void:
	await d.esperar_preto()
	var cena: Node = await d.abrir(CEMITERIO)
	if cena:
		d.esconder_jogador()
	for m in PLATEIA:
		d.pre_carregar(MORADORES + m + ".fbx")
	d.clima("cemiterio")
	_clarear(1.0)
	d.volume_ambiente("chuva", -30.0, 2.0)
	d.pre_carregar(IGREJA)
	d.titulo_ate("SOME DOORS SHOULD STAY SHUT.", T_C1 - 0.1, 54)
	await d.ate(T_C1)
	var base := _base(cena, Vector3(0, 1, 55))
	if cena:
		_drizzi_no_fundo(cena, base)
	# C1 — pela alameda na névoa
	d.plano(base + Vector3(-1.4, 0.6, -6), base + Vector3(0, 1.2, -40), base + Vector3(-0.7, 0.5, -15), base + Vector3(0.3, 1.4, -48),
		T_C2 - T_C1, 48.0, 43.0)
	d.preto(0.0, 0.4)
	d.atmosfera("cinzas")
	await d.ate(T_C2)
	# C2 — o portão, de baixo
	d.corte_borrado(0.3, 0.16)
	d.plano(base + Vector3(1.4, 0.35, 1.5), base + Vector3(0, 3.0, 10), base + Vector3(0.7, 0.45, 3.2), base + Vector3(0, 3.4, 10),
		T_IGREJA - T_C2, 42.0, 39.0, 6.0, 4.0)
	d.titulo_ate("THE DEAD HERE DON'T SLEEP.", T_IGREJA - 0.2, 46, Color(0.9, 0.9, 0.9), 0.78)
	await d.ate(T_IGREJA)
	d.preto(1.0, 0.15)


# -----------------------------------------------------------------------------
# IGREJA (25.4 – 34.2): o altar e a sombra do menino
# -----------------------------------------------------------------------------

func _igreja() -> void:
	# o ritual (atores, faca) é do Capítulo 2: a igreja abre vazia, pela meta
	# `sem_evento` que a própria igreja oferece pros harness de foto
	await d.esperar_preto()
	var cena: Node = await d.abrir(IGREJA, false, true, func(c: Node): c.set_meta("sem_evento", true))
	if cena:
		d.esconder_jogador()
		_cenario_do_ritual(cena)
	d.clima("interior")
	_clarear(1.08, 1.04)
	d.pre_carregar(ESCOLA)
	d.titulo_ate("A CHILD IS MISSING.", T_D1 - 0.1, 60)
	await d.ate(T_D1)
	# D1 — a nave, da porta pro altar
	d.plano(Vector3(0.0, 1.8, 7.0), Vector3(0, 2.2, 40), Vector3(0.0, 1.6, 13.0), Vector3(0, 1.6, 40), T_D2 - T_D1, 50.0, 44.0)
	d.preto(0.0, 0.35)
	d.atmosfera("poeira")
	var sombra: Node3D = null
	if cena:
		sombra = _sombra_do_menino(cena)
	await d.ate(T_D2)
	# D2 — rente ao chão, inclinada, junto ao pentagrama: a sombra de um menino
	# passa pelo chão, de mão dada com alguém que não aparece
	d.corte_borrado(0.3, 0.16)
	# (a Dona Nice em silhueta fica na frente da porta clara lá no fundo)
	d.plano(Vector3(-0.3, 0.3, 24.6), Vector3(0.1, 0.75, 18.6), Vector3(-0.5, 0.34, 23.8), Vector3(0.05, 0.8, 18.4),
		T_ESCOLA - T_D2, 50.0, 45.0, 9.0, 12.0)
	if sombra:
		_andar_sombra(sombra, T_ESCOLA - T_D2)
	d.titulo_ate("AND THE CHURCH HAS NEW BELIEVERS.", T_ESCOLA - 0.2, 44, Color(0.9, 0.9, 0.9), 0.80)
	await d.ate(T_ESCOLA)
	d.preto(1.0, 0.12)


## O Jonny da igreja com o andar de mão dada da escola, invisível: só a sombra
## dele aparece (uma luz atrás dele joga a sombra comprida no chão da nave).
func _sombra_do_menino(cena: Node) -> Node3D:
	var ps := load(JONNY) as PackedScene
	if ps == null:
		return null
	var ator := ps.instantiate() as Node3D
	ator.set("clipe_inicial", &"")
	cena.add_child(ator)
	ator.visible = true
	for som in ator.find_children("*", "AudioStreamPlayer3D", true, false):
		som.queue_free()
	var fonte := (load(JONNY_ANDANDO) as PackedScene).instantiate()
	var ap := fonte.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var anim := ator.get_node_or_null("anim") as AnimationPlayer
	if ap and anim:
		var lib := AnimationLibrary.new()
		for nome in ap.get_animation_list():
			# cópia: o laço vale só aqui, o clipe do jogo fica como está
			var a := ap.get_animation(nome).duplicate() as Animation
			a.loop_mode = Animation.LOOP_LINEAR
			lib.add_animation(nome, a)
		anim.add_animation_library(&"trailer", lib)
		anim.play(&"trailer/andar_de_mao")
	fonte.free()
	for g in ator.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	# fora do quadro, atrás da câmera, andando de um lado pro outro
	ator.global_position = Vector3(-3.5, 0.0, 26.5)
	ator.rotation.y = -PI * 0.5
	var luz := SpotLight3D.new()
	luz.name = "LuzDaSombra"
	luz.light_color = Color(1.0, 0.72, 0.45)
	luz.light_energy = 28.0
	luz.spot_range = 26.0
	luz.spot_angle = 26.0
	luz.shadow_enabled = true
	luz.shadow_blur = 0.4
	cena.add_child(luz)
	luz.global_position = Vector3(0.0, 1.55, 31.0)
	luz.look_at(Vector3(0.0, 0.0, 20.5))
	ator.set_meta("luz", luz)
	return ator


func _andar_sombra(ator: Node3D, dur: float) -> void:
	if not is_instance_valid(ator):
		return
	ator.global_position = Vector3(-3.0, 0.0, 27.0)
	var tw := ator.create_tween()
	tw.tween_property(ator, "global_position", Vector3(2.6, 0.0, 27.0), dur)


# -----------------------------------------------------------------------------
# ESCOLA (34.2 – 40.9): a quadra, o Grizzolito lá no fundo, o rosto, o corredor
# -----------------------------------------------------------------------------

func _escola() -> void:
	await d.esperar_preto()
	var cena: Node = await d.abrir(ESCOLA)
	if cena:
		d.esconder_jogador()
	d.clima("escola_escura")
	_clarear(1.0)
	if d.filtro:
		d.filtro.ajustar("exposicao", 1.3, 0.0)
	d.pre_carregar(INFERNO)
	var onde := Vector3(15.5, 0.0, 25.5)
	var camera_quadra := Vector3(36.5, 1.3, 44.5)
	var griz: Node3D = null
	if cena:
		griz = _grizzolito_no_fundo(cena, onde, camera_quadra)
		_luzes_de_rosto_prontas(griz)
	await d.ate(T_E1)
	# E1 — a quadra de outro ângulo, teleobjetiva rente ao chão: lá no fundo,
	# alguém vem andando devagar no escuro
	d.plano(camera_quadra, onde + Vector3(0, 1.2, 0), camera_quadra + Vector3(-1.6, -0.05, -1.4), onde + Vector3(0, 1.3, 0),
		T_E2 - T_E1, 24.0, 20.0)
	d.preto(0.0, 0.3)
	if d.filtro:
		d.filtro.ajustar("exposicao", 1.7, 0.0)
	var ap := _animacao_do_grizzolito(griz)
	if ap and ap.has_animation(&"andar"):
		ap.play(&"andar", 0.2, 0.7)
	if is_instance_valid(griz):
		var para := (camera_quadra - onde)
		para.y = 0.0
		griz.create_tween().tween_property(griz, "global_position", onde + para.normalized() * 1.8, T_E2 - T_E1)
	await d.ate(T_E2)
	# E2 / E3 — dois cortes secos no rosto dele, luz baixa e vermelha por baixo
	# o "parado" dele é com as mãos na cabeça: nos closes ele segue andando, devagar
	if ap and ap.has_animation(&"andar"):
		ap.play(&"andar", 0.05, 0.35)
	if d.filtro:
		d.filtro.ajustar("exposicao", 1.0, 0.0)
		d.filtro.ajustar("saturation", 0.55, 0.0)
	var rosto := _cabeca(griz) if is_instance_valid(griz) else onde + Vector3(0, 1.6, 0)
	var para_cam := camera_quadra - rosto
	para_cam.y = 0.0
	para_cam = para_cam.normalized()
	var lado := para_cam.cross(Vector3.UP)
	if is_instance_valid(griz):
		_luz_de_rosto(griz, rosto, para_cam)
	d.corte_borrado(0.6, 0.1, Vector2(0.6, 0.0))
	d.impacto(0.6, Color(0.85, 0.9, 1.0))
	d.plano(rosto + para_cam * 1.5 + lado * 0.35 + Vector3(0, -0.12, 0), rosto, rosto + para_cam * 1.25 + lado * 0.3 + Vector3(0, -0.1, 0),
		rosto + Vector3(0, 0.02, 0), T_E3 - T_E2, 34.0, 31.0, -8.0, -6.0)
	await d.ate(T_E3)
	d.corte_borrado(0.6, 0.1, Vector2(-0.6, 0.0))
	d.impacto(0.8, Color(1.0, 0.85, 0.8))
	var olhos := rosto + Vector3(0, 0.12, 0)
	d.plano(olhos + para_cam * 0.95 - lado * 0.25 + Vector3(0, -0.04, 0), olhos,
		olhos + para_cam * 0.8 - lado * 0.2 + Vector3(0, -0.03, 0), olhos, T_E4 - T_E3, 30.0, 26.0, 10.0, 12.0)
	await d.ate(T_E4)
	# E4 — o corredor sul, a grade e a luz vermelha (o clima da escola de volta)
	d.clima("escola_escura")
	if d.filtro:
		d.filtro.ajustar("exposicao", 1.4, 0.0)
	d.corte_borrado(0.6, 0.16)
	d.plano(Vector3(68.5, 1.65, 54.5), Vector3(50.0, 1.4, 54.5), Vector3(63.5, 1.55, 54.5), Vector3(50.0, 1.35, 54.5),
		T_BRAAM_2 - T_E4, 50.0, 44.0)
	_piscar_luz(T_BRAAM_2 - T_E4, 1.4)
	await d.ate(T_BRAAM_2)
	d.impacto(0.8, Color(0.7, 0.1, 0.08))
	d.som(GLITCH, -6.0)
	d.preto(1.0, 0.05)
	if d.filtro:
		d.filtro.ajustar("exposicao", 1.0, 0.0)


## O Grizzolito (forma humana) no fundo da quadra, olhando pra câmera. A IA não
## roda (o roteiro toca os clipes dele) e uma luz fria o recorta do escuro.
func _grizzolito_no_fundo(cena: Node, onde: Vector3, olha_para: Vector3) -> Node3D:
	var ps := load(GRIZZOLITO) as PackedScene
	if ps == null:
		return null
	var g := ps.instantiate() as Node3D
	cena.add_child(g)
	g.global_position = onde
	_congelar_ia.call_deferred(g, onde, olha_para)
	var luz := SpotLight3D.new()
	luz.light_color = Color(0.62, 0.7, 1.0)
	luz.light_energy = 14.0
	luz.spot_range = 16.0
	luz.spot_angle = 26.0
	luz.shadow_enabled = true
	cena.add_child(luz)
	luz.global_position = onde + Vector3(0.8, 6.5, -2.0)
	luz.look_at(onde + Vector3(0, 1.0, 1.0))
	g.set_meta("luz_cima", luz)
	return g


func _animacao_do_grizzolito(g: Node3D) -> AnimationPlayer:
	if not is_instance_valid(g):
		return null
	return g.get_node_or_null("forma_humano/AnimationPlayer") as AnimationPlayer


## Close no rosto: tira a luz de cima e acende uma vermelha por baixo, de frente.
## As duas luzes do close nascem no começo da escola, quase apagadas e já perto
## dele: luz nova entrando no meio do plano fazia o quadro engasgar no corte.
func _luzes_de_rosto_prontas(g: Node3D) -> void:
	if g == null:
		return
	var baixo := OmniLight3D.new()
	baixo.light_color = Color(1.0, 0.18, 0.1)
	baixo.light_energy = 0.001
	baixo.omni_range = 2.2
	g.get_parent().add_child(baixo)
	baixo.global_position = g.global_position + Vector3(0, 1.0, 0)
	var recorte := OmniLight3D.new()
	recorte.light_color = Color(0.55, 0.65, 1.0)
	recorte.light_energy = 0.001
	recorte.omni_range = 2.0
	g.get_parent().add_child(recorte)
	recorte.global_position = g.global_position + Vector3(0, 2.0, 0)
	g.set_meta("luzes_rosto", [baixo, recorte])


func _luz_de_rosto(g: Node3D, rosto: Vector3, para_cam: Vector3) -> void:
	var cima: Light3D = g.get_meta("luz_cima") as Light3D if g.has_meta("luz_cima") else null
	if cima:
		cima.light_energy = 2.0
	if not g.has_meta("luzes_rosto"):
		_luzes_de_rosto_prontas(g)
	var luzes: Array = g.get_meta("luzes_rosto")
	var baixo := luzes[0] as OmniLight3D
	var recorte := luzes[1] as OmniLight3D
	baixo.light_energy = 2.2
	baixo.global_position = rosto + para_cam * 0.55 + Vector3(0, -0.75, 0)
	recorte.light_energy = 1.4
	recorte.global_position = rosto - para_cam * 0.6 + Vector3(0.4, 0.5, 0)


func _congelar_ia(e: Node3D, onde: Vector3, olha_para: Vector3) -> void:
	for i in 3:
		await d.quadro()
	if not is_instance_valid(e):
		return
	e.set_physics_process(false)
	e.set_process(false)
	e.global_position = onde
	var dir := olha_para - onde
	# os inimigos do jogo olham pro +Z
	e.rotation = Vector3(0, atan2(dir.x, dir.z), 0)


# -----------------------------------------------------------------------------
# INFERNO (40.9 – 47.4): lekrosos vagando e a gárgula passando por cima
# -----------------------------------------------------------------------------

func _inferno() -> void:
	# o inferno trava ~1 s montando: a trava tem de cair no preto, não no
	# último quadro do corredor da escola
	await d.esperar_preto()
	var cena: Node = await d.abrir(INFERNO)
	if cena:
		d.esconder_jogador()
	d.clima("inferno")
	d.parar_ambiente("chuva", 2.0)
	var base := _base(cena, Vector3.ZERO)
	if cena:
		_lekrosos_vagando(cena, base)
	d.titulo_ate("THE OTHER SIDE IS AWAKE.", T_G1 - 0.1, 56, Color(1.0, 0.86, 0.80))
	await d.ate(T_G1)
	# G1 — do chão, subindo devagar: os caminhos com os lekrosos e o céu vermelho
	d.plano(base + Vector3(3.0, 0.9, 3.0), base + Vector3(1.0, 1.6, -22), base + Vector3(1.0, 4.2, 6.0), base + Vector3(0, 3.0, -40),
		T_ESTUDIO - T_G1, 50.0, 56.0)
	d.preto(0.0, 0.3)
	d.atmosfera("brasas")
	if cena:
		_gargula_rasante(cena, base)
	await d.ate(T_ESTUDIO)
	d.preto(1.0, 0.1)


## Lekrosos andando torto pelos caminhos lá na frente: cada um com uma ronda
## de dois pontos (a perambulação do próprio lekroso), longe do Maycow
## escondido pra nenhum vir caçar.
func _lekrosos_vagando(cena: Node, base: Vector3) -> void:
	var pontos := [
		[Vector3(-5, 0, -13), Vector3(3, 0, -17)], [Vector3(7, 0, -20), Vector3(-1, 0, -26)],
		[Vector3(-9, 0, -24), Vector3(-3, 0, -31)], [Vector3(10, 0, -30), Vector3(4, 0, -38)],
		[Vector3(-2, 0, -40), Vector3(-10, 0, -35)], [Vector3(2, 0, -15), Vector3(8, 0, -24)],
	]
	for i in mini(pontos.size(), LEKROSOS.size()):
		var ps := load(LEKROSOS[i]) as PackedScene
		if ps == null:
			continue
		var e := ps.instantiate() as Node3D
		var a: Vector3 = _no_chao(base + (pontos[i][0] as Vector3), base.y)
		var b: Vector3 = _no_chao(base + (pontos[i][1] as Vector3), base.y)
		if "ronda" in e:
			e.set("ronda", [a, b])
		cena.add_child(e)
		e.global_position = a


## A gárgula de fogo vem de trás da câmera, passa rasante por cima dela e
## segue quadro adentro até ficar bem longe, sem sair do quadro (voo
## teleguiado, o mesmo do resgate) — a câmera tranca na passagem.
func _gargula_rasante(cena: Node, base: Vector3) -> void:
	await d.ate(T_GARGULA - 0.35)
	var ps := load(GARGULA) as PackedScene
	if ps == null or d.pulando:
		return
	var g := ps.instantiate() as Node3D
	g.set("body_scale", 3.0)
	cena.add_child(g)
	# vem de TRÁS da câmera, raspa por cima dela e segue reto quadro adentro,
	# rápida e baixa sobre os caminhos, deixando o rastro de fogo, até ficar
	# bem pequena lá longe — sem sair do quadro (pedido de 2026-12-12). Da
	# passagem até o corte, o motion blur vai tomando a imagem inteira.
	var cam0: Vector3 = d.cam.global_position if d.cam else base + Vector3(2, 2, 4)
	var atras := cam0 + Vector3(-1.6, 2.4, 9.0)
	var rente := cam0 + Vector3(0.3, 0.5, -22.0)
	var longe := cam0 + Vector3(-1.0, 31.0, -135.0)
	if g.has_method("voo_dirigido_iniciar"):
		g.call("voo_dirigido_iniciar", atras, cam0 + Vector3(0, 0, -30))
	d.som(SOM_COMETA, -1.0, 0.55)
	var dur: float = maxf(T_ESTUDIO - d.agora() - 0.02, 1.0)
	var t0: float = d.agora()
	var tremeu := false
	var sobre := cam0
	while not d.pulando and is_instance_valid(g):
		var k := clampf((d.agora() - t0) / dur, 0.0, 1.0)
		var cam_pos: Vector3 = d.cam.global_position if d.cam else cam0
		var p: Vector3
		if k < 0.1:
			# atrás -> um metro acima da câmera (ainda fora do quadro)
			sobre = cam_pos + Vector3(0.4, 1.05, -0.8)
			p = atras.lerp(sobre, k / 0.1)
		else:
			# reto pra frente: rápido no começo, encolhendo na distância
			var a := (k - 0.1) / 0.9
			var u := 1.0 - pow(1.0 - a, 1.7)
			p = sobre.lerp(rente, u).lerp(rente.lerp(longe, u), u)
		if g.has_method("voo_dirigido_ir"):
			g.call("voo_dirigido_ir", p, 1.0)
		_borrar_gargula(p)
		if not tremeu and k >= 0.08:
			tremeu = true
			d.tremer(0.9)
			# o borrão na imagem toda, crescendo até a troca de cena
			var resto: float = maxf(T_ESTUDIO - d.agora(), 0.5)
			d.corte_borrado(0.3, 0.05)
			d.filme("borrao", 1.0, resto)
			d.ajustar_filtro("borrao_radial", 0.9, resto)
		if k >= 1.0:
			break
		await d.quadro()
	d.borrao_no_ponto(0.0)
	if is_instance_valid(g):
		g.queue_free()


var _garg_tela_antes := Vector2(-1, -1)

## Motion blur SÓ na gárgula (pedido de 2026-12-11): onde ela está na tela,
## do tamanho dela, arrastado na direção em que ela anda na tela.
func _borrar_gargula(onde: Vector3) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null or c.is_position_behind(onde):
		d.borrao_no_ponto(0.0)
		_garg_tela_antes = Vector2(-1, -1)
		return
	var tam := get_viewport().get_visible_rect().size
	var tela := c.unproject_position(onde) / tam
	var lado := c.unproject_position(onde + c.global_basis.x * 4.5) / tam
	var raio := clampf((lado - tela).length(), 0.06, 0.9)
	var anda := Vector2.ZERO if _garg_tela_antes.x < 0.0 else tela - _garg_tela_antes
	_garg_tela_antes = tela
	if anda.length() > 0.2:
		anda = anda.normalized() * 0.2
	d.borrao_no_ponto(1.0, tela, raio, anda * 2.2 + anda.normalized() * 0.02)


# -----------------------------------------------------------------------------
# MONTAGEM DOS MONSTROS (47.4 – 54.3)
# -----------------------------------------------------------------------------

func _montagem() -> void:
	var estudio: Node3D = Estudio.new()
	estudio.montar(MONSTROS)
	await d.esperar_preto()
	# o borrão crescente da gárgula acaba no corte
	d.ajustar_filtro("borrao_radial", 0.0)
	d.filme("borrao", 0.0)
	if await d.abrir_no(estudio) == null:
		return
	d.clima("arena")
	await estudio.preparar()
	var t := T_MONTAGEM
	var total: int = estudio.postos.size()
	for i in total:
		var lado := -1.0 if i % 2 == 0 else 1.0
		var ultimo: bool = i == total - 1
		# quase todos no rosto; o último recua um pouco pra ver o tamanho
		var perto := 1.25 if ultimo else (0.75 if i % 3 != 2 else 1.0)
		var a: Array = estudio.enquadrar(i, lado, perto * 1.12)
		var b: Array = estudio.enquadrar(i, lado * 0.6, perto * 0.9)
		var dur: float = MONTAGEM_DURACOES[mini(i, MONTAGEM_DURACOES.size() - 1)]
		await d.ate(t)
		d.plano(a[0], a[1], b[0], b[1], dur, 40.0, 35.0, lado * 5.0, lado * 2.0)
		d.preto(0.0)
		d.corte_borrado(0.5, minf(dur * 0.22, 0.1), Vector2(lado * 0.6, 0.1))
		d.clarao(Color(1, 0.88, 0.84), 0.3, 0.1)
		d.impacto(0.5 + i * 0.05, Color(1.0, 0.3, 0.2))
		_glitch_da_montagem(float(i) / float(maxi(total - 1, 1)), dur)
		t += dur
	await d.ate(t)
	d.preto(1.0)
	# a cartela final entra limpa
	d.filme("velho", 0.0)
	d.mal_contato(0.0)
	_filme_base()


## A película dos monstros vai se desfazendo de um a um (pedido de 2026-12-11):
## filme velho (riscos, manchas, quadro dançando, blocos escorregando) e o sinal
## falhando, crescendo até o último; cada corte dá um tranco a mais que assenta.
func _glitch_da_montagem(k: float, dur: float) -> void:
	var velho := lerpf(0.15, 1.0, k)
	var sinal := lerpf(0.04, 0.42, k * k)
	d.filme("grain", lerpf(0.07, 0.16, k))
	d.filme("scratch", lerpf(0.5, 1.0, k))
	d.filme("flicker", lerpf(0.04, 0.12, k))
	d.filme("sepia", lerpf(0.08, 0.3, k))
	d.filme("vignette", lerpf(0.36, 0.5, k))
	# o tranco do corte: entra mais forte e cai pro patamar do plano
	d.filme("velho", minf(velho + 0.25, 1.0))
	d.filme("velho", velho, minf(dur * 0.5, 0.25))
	d.mal_contato(minf(sinal + 0.3, 0.75))
	d.mal_contato(sinal, minf(dur * 0.4, 0.2))


# -----------------------------------------------------------------------------
# FINAL: silêncio, logo, Steam
# -----------------------------------------------------------------------------

func _final() -> void:
	d.limpar_textos()
	await d.ate(T_LOGO)
	d.cartela_final(3.4, "EVERY DOOR HAS TWO SIDES.")
	await d.ate(T_FIM)


# -----------------------------------------------------------------------------
# utilitários
# -----------------------------------------------------------------------------

## Ponto de referência do cenário: onde o jogador nasceu (ou o padrão).
func _base(cena: Node, padrao: Vector3) -> Vector3:
	if cena:
		var p := cena.find_child("Player", true, false) as Node3D
		if p:
			return p.global_position
	return padrao


## Primeiro chão embaixo de `pos` (raio de cima pra baixo).
func _no_chao(pos: Vector3, y_padrao: float) -> Vector3:
	var mundo := get_viewport().get_world_3d()
	if mundo:
		var de := pos + Vector3(0, 20, 0)
		var q := PhysicsRayQueryParameters3D.create(de, de + Vector3(0, -45, 0))
		var r := mundo.direct_space_state.intersect_ray(q)
		if not r.is_empty() and not (r["collider"] is CharacterBody3D):
			return (r["position"] as Vector3) + Vector3(0, 0.05, 0)
	return Vector3(pos.x, y_padrao, pos.z)


## Cabeça de um personagem, pelos ossos (a AABB de malha com esqueleto mente).
func _cabeca(no: Node3D) -> Vector3:
	var esq := no.find_children("*", "Skeleton3D", true, false)
	for e in esq:
		var s := e as Skeleton3D
		var melhor := -1
		for b in s.get_bone_count():
			var nome := s.get_bone_name(b).to_lower()
			if nome.contains("head") or nome.contains("cabeca"):
				melhor = b
				break
		if melhor < 0:
			var maior_y := -INF
			for b in s.get_bone_count():
				var y := (s.global_transform * s.get_bone_global_pose(b).origin).y
				if y > maior_y:
					maior_y = y
					melhor = b
		if melhor >= 0:
			return s.global_transform * s.get_bone_global_pose(melhor).origin
	return no.global_position + Vector3(0, 1.6, 0)


func _piscar_luz(dur: float, acesa: float = 1.0) -> void:
	var fim: float = d.agora() + dur
	while not d.pulando and d.agora() < fim:
		var apagada := randf() < 0.3
		if d.filtro:
			d.filtro.ajustar("exposicao", acesa * 0.2 if apagada else acesa, 0.0)
		await d.esperar(randf_range(0.04, 0.2))
	if d.filtro:
		d.filtro.ajustar("exposicao", 1.0, 0.1)


## O pentagrama, as velas e o sangue do ritual moram na cena da Dona Nice: ela
## entra parada (ninguém chama `tocar`) e sem os atores.
func _cenario_do_ritual(cena: Node) -> void:
	var ps := load(RITUAL) as PackedScene
	if ps == null:
		return
	var ritual := ps.instantiate()
	cena.add_child(ritual)
	await d.quadro()
	# o ritual em silhueta (pedido de 2026-12-11): a Dona Nice em pé com a
	# faca, o Jonny caído no meio da igreja e a plateia em volta, todos pretos
	# sem luz nenhuma — o modelo, não a sombra animada da cidade
	var atores := ritual.get_node_or_null("atores")
	if atores:
		for a in atores.get_children():
			if a is Node3D and not (String(a.name) in ["DonaNice", "Jonny"]):
				(a as Node3D).visible = false
		var nice := atores.get_node_or_null("DonaNice") as Node3D
		if nice:
			var anim := nice.get_node_or_null("anim") as AnimationPlayer
			if anim and anim.has_animation(&"olhando_parada"):
				anim.play(&"olhando_parada", 0.0)
			_silhueta(nice)
		var jonny := atores.get_node_or_null("Jonny") as Node3D
		if jonny:
			_silhueta(jonny)
	for som in ritual.find_children("*", "AudioStreamPlayer", true, false):
		(som as AudioStreamPlayer).stop()
	for som in ritual.find_children("*", "AudioStreamPlayer3D", true, false):
		(som as AudioStreamPlayer3D).stop()
	_plateia_do_ritual(ritual)


## Moradores do pacote da cidade em roda do ritual, parados olhando pro meio
## (a pose em pé do HumanoidPoser, escrita uma vez só), pretos.
func _plateia_do_ritual(ritual: Node) -> void:
	var meio := Vector3(0.0, 0.0, 19.3)
	# a roda fecha ATRÁS do ritual (visto da porta): os braços pra cima
	# recortam contra o altar e os vitrais acesos
	var lugares: Array[Vector3] = [
		Vector3(-2.5, 0, 19.4), Vector3(-2.1, 0, 21.0), Vector3(-1.2, 0, 22.2), Vector3(1.2, 0, 22.3),
		Vector3(2.1, 0, 21.1), Vector3(2.5, 0, 19.6), Vector3(-2.7, 0, 17.4), Vector3(2.7, 0, 17.6),
	]
	for i in mini(lugares.size(), PLATEIA.size()):
		var ps := load(MORADORES + PLATEIA[i] + ".fbx") as PackedScene
		if ps == null:
			continue
		var pessoa := ps.instantiate() as Node3D
		if pessoa == null:
			continue
		var ap := pessoa.find_child("AnimationPlayer", true, false)
		if ap:
			ap.free()
		ritual.add_child(pessoa)
		var onde: Vector3 = lugares[i]
		pessoa.position = onde
		var para := meio - onde
		pessoa.rotation.y = atan2(para.x, para.z)
		var sk := pessoa.find_child("Skeleton3D", true, false) as Skeleton3D
		if sk:
			var poser := HumanoidPoser.new()
			if poser.setup(sk, 0.0):
				_louvando(poser, i)
		_silhueta(pessoa)
	# um brilho quente atrás da roda, no altar: os braços pra cima (pretos)
	# recortam contra ele. Não é luz: o interior da igreja já esgota as 8
	# luzes por malha do renderer mobile (as velas) e uma a mais some.
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var brilho := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(10.0, 6.0)
	brilho.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_texture = tex
	mat.albedo_color = Color(1.0, 0.5, 0.26, 0.5)
	brilho.material_override = mat
	brilho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ritual.add_child(brilho)
	brilho.position = meio + Vector3(0.0, 2.2, 5.6)


## Louvando: braços esticados pra cima e abertos, cabeça pra trás olhando o
## alto (cada um um pouco diferente). Sinais do HumanoidPoser (corpo pro +Z):
## X negativo no ombro levanta o braço pra frente/cima, Y abre pro lado.
func _louvando(poser: HumanoidPoser, i: int) -> void:
	poser.repouso()
	var alto := -2.55 - 0.12 * float(i % 3)
	var abre := 0.35 + 0.1 * float(i % 2)
	poser.junta("shoulder_l", Vector3(alto, abre, -poser._ajuste_braco_l))
	poser.junta("shoulder_r", Vector3(alto + 0.08, -abre, poser._ajuste_braco_r))
	poser.junta("elbow_l", Vector3(-0.12, 0.0, 0.0))
	poser.junta("elbow_r", Vector3(-0.1, 0.0, 0.0))
	poser.junta("spine", Vector3(-0.14, 0.0, 0.0))
	poser.junta("neck", Vector3(-0.5, 0.0, 0.0))


var _mat_sombra: StandardMaterial3D = null


## Preto chapado, sem luz e sem névoa: o recorte do corpo e nada mais.
## `opacidade` < 1 = sombra translúcida (o pastor no céu).
func _silhueta(no: Node, opacidade: float = 1.0) -> void:
	var mat := _mat_sombra
	if opacidade < 1.0:
		mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0, 0, 0, opacidade)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		mat.disable_fog = true
		# a cúpula do céu também é desenhada sem gravar profundidade: sem
		# prioridade ela pinta por cima da sombra
		mat.render_priority = 10
	elif _mat_sombra == null:
		_mat_sombra = StandardMaterial3D.new()
		_mat_sombra.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_sombra.albedo_color = Color.BLACK
		_mat_sombra.disable_fog = true
		mat = _mat_sombra
	for g in no.find_children("*", "GeometryInstance3D", true, false):
		if g is GPUParticles3D or g is CPUParticles3D:
			(g as Node3D).visible = false
			continue
		var gi := g as GeometryInstance3D
		gi.material_override = mat
		gi.material_overlay = null
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Caixa (global) de todas as malhas de um modelo já na árvore.
func _caixa_global(no: Node3D) -> AABB:
	var caixa := AABB()
	var primeira := true
	for m in no.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var c := mi.global_transform * mi.get_aabb()
		caixa = c if primeira else caixa.merge(c)
		primeira = false
	return caixa


## O pastor, gigante, em pé atrás da igreja e de frente pra câmera do plano de
## baixo. Preto contra o céu: só aparece no clarão do raio.
var _pastor: Node3D = null

func _sombra_do_pastor(cena: Node) -> void:
	var ps := load(PASTOR) as PackedScene
	if ps == null:
		return
	_pastor = ps.instantiate() as Node3D
	cena.add_child(_pastor)
	var anim := _pastor.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim:
		for nome in anim.get_animation_list():
			if String(nome).contains("Spear_Walk"):
				anim.play(nome, 0.0, 0.5)
				break
	# meio transparente: o céu do raio aparece através dele
	_silhueta(_pastor, 0.55)
	# o .glb olha pro +Z; a câmera do plano está a -X dele
	_pastor.rotation.y = -PI * 0.5
	var chao := _no_chao(Vector3(650.0, 30.0, -312.0), 6.0)
	_pastor.global_position = chao + Vector3(0, -2.0, 0)
	# tamanho pelos OSSOS (a caixa de malha com esqueleto mente: dava 80x
	# menor do que o corpo desenhado): a cabeça a ~60 m do chão
	var cabeca := _cabeca(_pastor).y - _pastor.global_position.y
	if cabeca > 0.01:
		_pastor.scale = Vector3.ONE * (60.0 / cabeca)
	# a caixa de culling também é a da malha: sem margem ele some da tela
	for m in _pastor.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).extra_cull_margin = 16384.0
	_pastor.visible = false


func _pastor_no_clarao(dur: float) -> void:
	if _pastor == null or not is_instance_valid(_pastor):
		return
	_pastor.visible = true
	var tw := create_tween()
	tw.tween_interval(dur)
	tw.tween_callback(func(): if is_instance_valid(_pastor): _pastor.visible = false)


## A Drizzi monstro grande lá no fim da alameda, flutuando dentro da névoa do
## próprio cemitério (dá pra ver, mas não direito). Só o modelo: nada de IA.
func _drizzi_no_fundo(cena: Node, base: Vector3) -> void:
	var ps := load(DRIZZI) as PackedScene
	if ps == null:
		return
	var dz := ps.instantiate() as Node3D
	cena.add_child(dz)
	var caixa := _caixa_global(dz)
	if caixa.size.y > 0.01:
		dz.scale = Vector3.ONE * (6.5 / caixa.size.y)
	var anim := dz.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim and anim.has_animation(&"flutuar"):
		anim.get_animation(&"flutuar").loop_mode = Animation.LOOP_LINEAR
		anim.play(&"flutuar", 0.0, 0.6)
	for m in dz.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).extra_cull_margin = 4.0
	# frente = +Z, que é de onde a câmera vem
	var chao := _no_chao(base + Vector3(0.3, 10.0, -50.0), base.y)
	dz.global_position = chao
	dz.global_position.y += chao.y + 0.6 - _caixa_global(dz).position.y
	_fumaca_em_volta(cena, chao)


## Anéis de fumaça girando em volta dela, cada um numa altura, raio e
## velocidade (o último gira ao contrário).
func _fumaca_em_volta(cena: Node, chao: Vector3) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load(FUMACA)
	var aneis := [[0.8, 3.6, 7.0, 1.0], [2.6, 4.4, 9.0, -1.0], [4.6, 3.4, 6.0, 1.0], [6.4, 2.6, 5.0, -1.0]]
	for a in aneis:
		var pivo := Node3D.new()
		cena.add_child(pivo)
		pivo.global_position = chao + Vector3(0, float(a[0]), 0)
		var n := 7
		for k in n:
			var bola := MeshInstance3D.new()
			var q := QuadMesh.new()
			var tam := randf_range(2.6, 4.2)
			q.size = Vector2(tam, tam)
			bola.mesh = q
			bola.material_override = mat
			bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bola.set_instance_shader_parameter("semente", randf() * 50.0)
			pivo.add_child(bola)
			var ang := TAU * float(k) / float(n) + randf() * 0.4
			bola.position = Vector3(cos(ang), randf_range(-0.4, 0.4), sin(ang)) * Vector3(float(a[1]), 1.0, float(a[1]))
		var tw := pivo.create_tween().set_loops()
		tw.tween_property(pivo, "rotation:y", TAU * float(a[3]), float(a[2])).as_relative()


## A Red Valve atrás do armário: o armário dá um passo pro lado e a válvula
## ganha a luz vermelha que ela tem quando chama (só nesta cópia do cenário).
func _revelar_valvula(cena: Node) -> void:
	var armario := cena.get_node_or_null("portal/armario") as Node3D
	var valvula := cena.get_node_or_null("portal/portal_red_valve") as Node3D
	if armario:
		armario.position.x += 1.9
	if valvula:
		valvula.visible = true
		var luz := OmniLight3D.new()
		luz.light_color = Color(1.0, 0.12, 0.06)
		luz.light_energy = 3.5
		luz.omni_range = 4.5
		cena.add_child(luz)
		luz.global_position = valvula.global_position + Vector3(0.4, 1.3, 1.1)
		var tw := luz.create_tween().set_loops()
		tw.tween_property(luz, "light_energy", 1.2, 0.9).set_trans(Tween.TRANS_SINE)
		tw.tween_property(luz, "light_energy", 3.8, 0.9).set_trans(Tween.TRANS_SINE)
