extends Node

## TRAILER 1 — "Every door has two sides" (cinematográfico, sem gameplay).
##
## Conta a premissa sem spoiler: o telefonema da noite, a oficina do Jimmy, a
## Red Valve atrás do armário, a cidade que esconde uma seita, um menino
## sumido e o outro lado acordando. Planos de câmera próprios em cada cenário
## do jogo (nada de câmera de gameplay, HUD escondida), cartelas entre os
## cenários (é debaixo delas que cada cenário carrega) e, no fim, a montagem
## acelerada dos monstros, o silêncio, o logo e "Coming soon on Steam".
##
## A trilha (assets/sounds/trailers/trailer_cinematico.ogg) foi composta para
## esta edição: os segundos dos `ate()` abaixo são os segundos dela.

const CIDADE := "res://scenes/stages/stage_1/stage_1.tscn"
const OFICINA := "res://scenes/stages/prolog/oficina_jimmy.tscn"
const CEMITERIO := "res://scenes/stages/cemiterio/cemiterio.tscn"
const IGREJA := "res://scenes/stages/igreja/igreja_interior.tscn"
const ESCOLA := "res://scenes/stages/escola/escola.tscn"
const HOSPITAL := "res://scenes/stages/hospital/hospital.tscn"
const INFERNO := "res://scenes/stages/inferno/inferno.tscn"

const TRILHA := "res://assets/sounds/trailers/trailer_cinematico.ogg"
const CHUVA := "res://assets/sounds/episodios/prologo/chuva.mp3"
const TROVAO := "res://assets/sounds/episodios/trailer/storms.mp3"
const VALVULA := "res://assets/sounds/episodios/red_valve_noise.mp3"
const PORTAL := "res://assets/sounds/episodios/portal_red_valve.mp3"
const GLITCH := "res://assets/sounds/episodios/trailer/glitch.mp3"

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
	"res://scenes/enemies/shadow_rock.tscn",
	"res://scenes/enemies/lekrosos/lekroso_1.tscn",
	"res://scenes/enemies/dona_nice/boss_dona_nice_fase_2.tscn",
]

const Estudio := preload("res://scripts/trailers/estudio_monstros.gd")

var d = null   # o diretor


func rodar(diretor) -> void:
	d = diretor
	# conferência pelo terminal: TRAILER_TRECHOS=igreja,final roda só esses
	if OS.get_environment("TRAILER_TRECHOS") != "":
		var inicio := {"cidade": 0.0, "oficina": 14.0, "cemiterio": 23.3, "igreja": 33.6, "escola": 44.6,
			"inferno": 53.2, "montagem": 61.0, "final": 69.7}
		var trechos := OS.get_environment("TRAILER_TRECHOS").split(",", false)
		d.marcar(float(inicio.get(trechos[0], 0.0)))
		d.tocar_musica(TRILHA, -2.0, float(inicio.get(trechos[0], 0.0)))
		d.cinema("tempestade", 0.12)
		for t in trechos:
			match t:
				"cidade":
					var c: Node = await d.abrir(CIDADE)
					_noite_na_cidade(c)
					await _cidade()
				"oficina": await _oficina()
				"cemiterio": await _cemiterio()
				"igreja": await _igreja()
				"escola": await _escola_e_hospital()
				"inferno": await _inferno()
				"montagem": await _montagem()
				"final": await _final()
		return
	await _abertura()
	if not d.pulando: await _cidade()
	if not d.pulando: await _oficina()
	if not d.pulando: await _cemiterio()
	if not d.pulando: await _igreja()
	if not d.pulando: await _escola_e_hospital()
	if not d.pulando: await _inferno()
	if not d.pulando: await _montagem()
	if not d.pulando: await _final()


# -----------------------------------------------------------------------------
# PRÉ: telefonema no escuro enquanto a cidade carrega
# -----------------------------------------------------------------------------

func _abertura() -> void:
	d.pre_carregar(CIDADE)
	d.preto(1.0)
	d.ambiente("chuva", CHUVA, -14.0, 2.5)
	await d.esperar(0.8)
	d.legenda("Maycow? ...Sorry to call this late.", 3.2)
	await d.esperar(3.6)
	var cena: Node = await d.abrir(CIDADE)
	_noite_na_cidade(cena)
	d.cinema("tempestade", 0.12)
	d.marcar()
	d.tocar_musica(TRILHA, -2.0)


func _noite_na_cidade(cena: Node) -> void:
	if cena == null:
		return
	d.esconder_jogador()
	var ceu := cena.find_child("Sky3D", true, false)
	if ceu:
		ceu.set("current_time", 23.2)
		# nuvem branca acesa no meio da noite desmancha o clima: céu limpo e
		# escuro, quem acende é o relâmpago
		ceu.set("clouds_enabled", false)
	# os vultos/inimigos da cidade não entram nos planos de cenário
	for nome in ["enemies", "shadow_npcs"]:
		var n := cena.get_node_or_null(nome) as Node3D
		if n:
			n.visible = false


# -----------------------------------------------------------------------------
# CIDADE (0 – 14)
# -----------------------------------------------------------------------------

func _cidade() -> void:
	# A1 — voo sobre a cidade na chuva, para a praça da igreja
	d.plano(Vector3(588, 74, -178), Vector3(668, 0, -300), Vector3(606, 50, -238), Vector3(640, 4, -305), 6.0, 52.0, 46.0)
	d.preto(0.0, 1.6)
	d.legenda("I heard something at the workshop... and Jimmy still isn't answering.", 4.6)
	await d.ate(1.9)
	d.relampago(0.8)
	d.pre_carregar(OFICINA)
	await d.ate(5.6)
	# A2 — a igreja de baixo, relâmpago
	d.plano(Vector3(556, 9.6, -334), Vector3(588, 21, -316), Vector3(560, 9.2, -331), Vector3(588, 26, -315), 4.6, 42.0, 38.0, -3.0, -1.0)
	d.legenda("Could you go take a look?", 2.6)
	await d.ate(7.4)
	d.relampago(1.2)
	await d.ate(10.2)
	# A3 — a oficina do Jimmy, chegando devagar
	d.plano(Vector3(476, 10.4, -126), Vector3(460, 12.5, -142), Vector3(470, 10.6, -132), Vector3(460, 12.0, -143), 4.0, 46.0, 40.0)
	d.carimbo("JIMMY'S WORKSHOP  —  11:52 PM", 3.6)
	await d.ate(14.0)


# -----------------------------------------------------------------------------
# OFICINA E RED VALVE (14 – 23.5)
# -----------------------------------------------------------------------------

func _oficina() -> void:
	d.preto(1.0)
	d.volume_ambiente("chuva", -24.0, 1.0)
	var cena: Node = await d.abrir(OFICINA)
	if cena:
		d.esconder_jogador()
		for no in cena.find_children("*Husker*", "", true, false):
			if no is Node3D:
				(no as Node3D).visible = false
			no.process_mode = Node.PROCESS_MODE_DISABLED
		_revelar_valvula(cena)
	d.clima("interior")
	d.pre_carregar(CEMITERIO)
	await d.ate(14.8)
	d.titulo_ate("ONE NIGHT.", 16.9, 64)
	await d.ate(17.0)
	# B1 — dentro da oficina, indo pro armário
	d.plano(Vector3(3.2, -2.9, 1.6), Vector3(-6.2, -3.5, -6.0), Vector3(0.4, -3.1, -1.4), Vector3(-6.3, -3.4, -6.2), 4.2, 50.0, 44.0)
	d.preto(0.0, 0.5)
	d.atmosfera("poeira")
	await d.ate(18.6)
	d.titulo("ONE DOOR.", 2.2, 64)
	await d.ate(21.2)
	# B2 — a válvula vermelha de perto, o chamado
	d.plano(Vector3(-3.9, -3.2, -3.6), Vector3(-6.4, -3.5, -6.5), Vector3(-5.0, -3.35, -4.95), Vector3(-6.45, -3.45, -6.5), 2.4, 38.0, 30.0)
	d.som(VALVULA, -6.0)
	d.tremer(0.25)
	await d.ate(23.3)
	d.impacto(1.0, Color(1.0, 0.25, 0.15))
	d.som(PORTAL, -2.0)
	d.preto(1.0, 0.08)


# -----------------------------------------------------------------------------
# CEMITÉRIO (23.5 – 33.5)
# -----------------------------------------------------------------------------

func _cemiterio() -> void:
	var cena: Node = await d.abrir(CEMITERIO)
	if cena:
		d.esconder_jogador()
	d.clima("cemiterio")
	d.volume_ambiente("chuva", -30.0, 2.0)
	d.pre_carregar(IGREJA)
	await d.ate(23.9)
	d.titulo_ate("SOME DOORS SHOULD STAY SHUT.", 26.7, 54)
	await d.ate(26.8)
	var base := _base(cena, Vector3(0, 1, 55))
	# C1 — pela alameda na névoa
	d.plano(base + Vector3(-1.4, 0.6, -6), base + Vector3(0, 1.2, -40), base + Vector3(-0.8, 0.5, -14), base + Vector3(0.3, 1.4, -48), 4.0, 48.0, 44.0)
	d.preto(0.0, 0.8)
	d.atmosfera("cinzas")
	await d.ate(30.8)
	# C2 — o portão, de baixo
	d.plano(base + Vector3(1.4, 0.35, 1.5), base + Vector3(0, 3.0, 10), base + Vector3(0.8, 0.45, 3.0), base + Vector3(0, 3.4, 10), 2.8, 42.0, 40.0, 6.0, 4.0)
	d.titulo_ate("THE DEAD HERE DON'T SLEEP.", 33.4, 46, Color(0.9, 0.9, 0.9), 0.78)
	await d.ate(33.6)
	d.preto(1.0, 0.25)


# -----------------------------------------------------------------------------
# IGREJA (33.5 – 44.5)
# -----------------------------------------------------------------------------

func _igreja() -> void:
	await d.ate(33.9)
	# o ritual (atores, faca) é do Capítulo 2: a igreja abre vazia, pela meta
	# `sem_evento` que a própria igreja oferece pros harness de foto
	var cena: Node = await d.abrir(IGREJA, false, true, func(c: Node): c.set_meta("sem_evento", true))
	if cena:
		d.esconder_jogador()
		_cenario_do_ritual(cena)
	d.clima("interior")
	d.pre_carregar(ESCOLA)
	await d.ate(35.2)
	d.titulo_ate("A CHILD IS MISSING.", 37.9, 60)
	await d.ate(38.0)
	# D1 — a nave, da porta pro altar
	d.plano(Vector3(0.0, 1.8, 7.0), Vector3(0, 2.2, 40), Vector3(0.0, 1.6, 12.5), Vector3(0, 1.6, 40), 3.8, 50.0, 44.0)
	d.preto(0.0, 0.5)
	d.atmosfera("poeira")
	await d.ate(41.8)
	# D2 — rente ao chão, inclinada, junto ao pentagrama
	d.plano(Vector3(2.8, 0.35, 25.0), Vector3(0, 0.3, 19), Vector3(2.2, 0.45, 23.4), Vector3(-0.2, 0.5, 18.6), 2.8, 40.0, 36.0, 9.0, 12.0)
	d.titulo_ate("AND THE CHURCH HAS NEW BELIEVERS.", 44.4, 44, Color(0.9, 0.9, 0.9), 0.80)
	await d.ate(44.6)
	d.preto(1.0, 0.2)


# -----------------------------------------------------------------------------
# ESCOLA E HOSPITAL (44.5 – 53)
# -----------------------------------------------------------------------------

func _escola_e_hospital() -> void:
	var cena: Node = await d.abrir(ESCOLA)
	if cena:
		d.esconder_jogador()
	d.clima("escola_escura")
	if d.filtro:
		d.filtro.ajustar("exposicao", 1.35, 0.0)
	d.pre_carregar(HOSPITAL)
	var base := _base(cena, Vector3(3.4, 1, 33))
	await d.ate(45.4)
	# E1 — a quadra na chuva, descendo
	d.plano(base + Vector3(20, 13, 18), base + Vector3(0, 0, 0), base + Vector3(13, 5.5, 11), base + Vector3(-3, 1.2, -5), 3.8, 50.0, 46.0)
	d.preto(0.0, 0.4)
	await d.ate(49.2)
	d.preto(1.0, 0.1)
	if d.filtro:
		d.filtro.ajustar("exposicao", 1.0, 0.0)
	cena = await d.abrir(HOSPITAL)
	if cena:
		d.esconder_jogador()
	d.pre_carregar(INFERNO)
	base = _base(cena, Vector3(6, 1, 34.2))
	await d.ate(50.0)
	# F1 — o corredor do hospital, a luz falhando
	d.plano(base + Vector3(0, 0.65, 0), base + Vector3(0, 0.6, -20), base + Vector3(0, 0.6, -4.5), base + Vector3(0, 0.5, -20), 3.2, 52.0, 48.0)
	d.preto(0.0, 0.2)
	_piscar_luz(3.0, 2.2)
	await d.ate(53.2)
	d.impacto(0.6, Color(0.7, 0.1, 0.08))
	d.som(GLITCH, -6.0)
	d.preto(1.0, 0.06)


# -----------------------------------------------------------------------------
# INFERNO (53 – 61)
# -----------------------------------------------------------------------------

func _inferno() -> void:
	var cena: Node = await d.abrir(INFERNO)
	if cena:
		d.esconder_jogador()
	d.clima("inferno")
	d.parar_ambiente("chuva", 2.0)
	await d.ate(54.0)
	d.titulo_ate("THE OTHER SIDE IS AWAKE.", 57.4, 56, Color(1.0, 0.86, 0.80))
	await d.ate(57.0)
	var base := _base(cena, Vector3.ZERO)
	# G1 — do chão pro céu vermelho
	d.plano(base + Vector3(3.5, 0.7, 2.0), base + Vector3(1.5, 1.8, -20), base + Vector3(1.0, 7.5, 8.0), base + Vector3(0, 14, -40), 4.0, 50.0, 58.0)
	d.preto(0.0, 0.6)
	d.atmosfera("brasas")
	await d.ate(61.0)
	d.preto(1.0, 0.15)


# -----------------------------------------------------------------------------
# MONTAGEM DOS MONSTROS (61 – 70)
# -----------------------------------------------------------------------------

func _montagem() -> void:
	var estudio: Node3D = Estudio.new()
	estudio.montar(MONSTROS)
	if await d.abrir_no(estudio) == null:
		return
	d.clima("arena")
	await estudio.preparar()
	# cada vez mais curto, cada vez mais perto; o último fica
	var durs: Array[float] = [1.05, 0.9, 0.8, 0.7, 0.62, 0.55, 0.48, 0.42, 0.36, 0.3, 1.5]
	var t := 62.0
	for i in estudio.postos.size():
		var lado := -1.0 if i % 2 == 0 else 1.0
		var ultimo: bool = i == estudio.postos.size() - 1
		var perto := 0.75 if (i % 3 == 1 or ultimo) else 1.25
		var a: Array = estudio.enquadrar(i, lado, perto * 1.15)
		var b: Array = estudio.enquadrar(i, lado * 0.6, perto * 0.92)
		var dur: float = durs[mini(i, durs.size() - 1)]
		await d.ate(t)
		d.plano(a[0], a[1], b[0], b[1], dur, 40.0, 36.0, lado * 5.0, lado * 2.0)
		d.preto(0.0)
		d.clarao(Color(1, 0.88, 0.84), 0.75, 0.16)
		d.impacto(0.5 + i * 0.05, Color(1.0, 0.3, 0.2))
		t += dur
	await d.ate(t)
	d.preto(1.0)


# -----------------------------------------------------------------------------
# FINAL: silêncio, logo, Steam
# -----------------------------------------------------------------------------

func _final() -> void:
	d.limpar_textos()
	await d.ate(71.2)
	d.cartela_final(3.6, "EVERY DOOR HAS TWO SIDES.")
	await d.ate(82.0)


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
		var apagada := randf() < 0.35
		if d.filtro:
			d.filtro.ajustar("exposicao", acesa * 0.15 if apagada else acesa, 0.0)
		await d.esperar(randf_range(0.04, 0.22))
	if d.filtro:
		d.filtro.ajustar("exposicao", 1.0, 0.1)


## O pentagrama, as velas e o sangue do ritual moram na cena da Dona Nice: ela
## entra parada (ninguém chama `tocar`) e sem os atores.
func _cenario_do_ritual(cena: Node) -> void:
	var ps := load("res://scenes/stages/igreja/cena_dona_nice.tscn") as PackedScene
	if ps == null:
		return
	var ritual := ps.instantiate()
	cena.add_child(ritual)
	await d.quadro()
	var atores := ritual.get_node_or_null("atores")
	if atores:
		for a in atores.get_children():
			if a is Node3D:
				(a as Node3D).visible = false
	for som in ritual.find_children("*", "AudioStreamPlayer", true, false):
		(som as AudioStreamPlayer).stop()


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
