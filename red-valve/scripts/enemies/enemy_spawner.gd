extends Node3D
class_name EnemySpawner

const ShadowRoads := preload("res://scripts/npcs/shadow_roads.gd")

## Solta inimigos ao redor do jogador enquanto ele anda pela cidade, em
## intervalos aleatorios, e os apaga da memoria quando ele se afasta.
##
## A ideia e a mesma do ShadowCrowd (que povoa a cidade de sombras), com duas
## diferencas de proposito:
##   1. Aqui NAO existe pool. O jogador bate no inimigo, tira vida dele, mata:
##      um inimigo reciclado voltaria com a barra pela metade ou no meio da
##      animacao de morte. Cada um nasce novo e e liberado de vez
##      (`queue_free`) quando fica longe demais.
##   2. Cada tipo tem o proprio relogio, o proprio teto de vivos e, se quiser,
##      o proprio raio de percepcao. Zumbi e encontro comum de rua e aparece
##      bem mais; o Unknown Neighbor tambem, porque ele so funciona se for
##      COMUM (ele se passa por morador, e um morador sozinho no mapa inteiro
##      nao engana ninguem); o Cobalt Husker e a excecao; e o Shadow Seraph e
##      o Shadow Rock sao aparicoes raras, que ainda vagam pela cidade um bom
##      tempo antes de notar alguem. Mexer na frequencia de um nao mexe na do
##      outro — era isso que um sorteio unico com relogio unico nao permitia.
##
## Regras que protegem a ilusao (herdadas do ShadowCrowd):
##   - ninguem nasce dentro do campo de visao, a nao ser bem longe, onde a
##     nevoa da stage_1 disfarca o surgimento;
##   - ninguem some perto do jogador nem na cara dele;
##   - o ponto de spawn sai do navmesh quando ele cobre a area e, quando nao
##     cobre (que e o caso da cidade da stage_1), de raycast no chao fisico,
##     exigindo que o ponto esteja sobre o grid de ruas do ShadowRoads.
##
## Quem liga isto e a `stage_1.gd`, e SO no Capitulo 1: no prologo o mapa tem
## de continuar vazio.

@export_group("Inimigos")
## Teto de inimigos vivos somando todos os tipos MENOS os lekrosos (que tem
## regra propria: `LEK_MINIMO`). No maximo dois na rua de uma vez: e' o
## tamanho de briga que a cidade pede (e cada um ainda carrega luz propria,
## esqueleto animado e barra de vida).
@export var max_active: int = 2
## Sobrescreve o `distance_to_aproach` do inimigo, para que ele perceba o
## jogador a partir do anel onde nasceu. 0 = deixa o valor da cena.
@export var distance_to_aproach: float = 45.0
## Das vagas acima, quantas podem ir pros que passeiam antes de notar o jogador
## (os de `aproximacao` propria: vizinho, Seraph, Rock). Com teto de dois, um
## vizinho e um Rock vagando a 30 m ocupavam as duas e nenhum zumbi nascia: com
## o amuleto no pescoco a cidade parecia vazia.
@export var max_que_passeiam: int = 1

@export_group("Zumbis")
## Vazio = res://scenes/enemies/zombie_1.tscn.
@export var zombie_scene: PackedScene
## Quantos zumbis podem estar vivos ao mesmo tempo.
@export var zombie_max_active: int = 4
## Faixa de espera entre um zumbi e o proximo, sorteada a cada vez.
@export var zombie_min_interval: float = 5.0
@export var zombie_max_interval: float = 12.0

@export_group("Unknown Neighbor")
## Vazio = res://scenes/enemies/folded_neighbor.tscn. 0 ativos = desliga.
@export var vizinho_scene: PackedScene
## Quantos podem estar vivos ao mesmo tempo. Ele e um ENCONTRO COMUM, como o
## zumbi: a cidade e feita de gente, e a graca dele so existe se houver varios
## espalhados — se fosse aparicao rara nunca daria tempo de o jogador aprender
## que nem todo morador na calcada e um morador.
@export var vizinho_max_active: int = 3
## Faixa de espera entre um e o proximo.
@export var vizinho_min_interval: float = 11.0
@export var vizinho_max_interval: float = 26.0
## Distancia em que ELE percebe o jogador. Baixa DE PROPOSITO, e a mais baixa de
## todas: ele tem de ser visto ANDANDO NA RUA, como morador, antes de virar
## ameaca. Um vizinho que atravessa a praca correndo na sua direcao entrega o
## truque na primeira vez; um que so vira quando voce chega perto demais nao
## entrega nunca.
@export var vizinho_aproximacao: float = 14.0

@export_group("The Cobalt Husker")
## Vazio = res://scenes/enemies/the_cobalt_husker.tscn. 0 ativos = desliga.
@export var cobalt_scene: PackedScene
## Quantos Cobalt podem estar vivos ao mesmo tempo.
@export var cobalt_max_active: int = 2
## Faixa de espera entre um Cobalt e o proximo.
@export var cobalt_min_interval: float = 22.0
@export var cobalt_max_interval: float = 60.0

@export_group("The Shadow Seraph")
## Vazio = res://scenes/enemies/shadow_seraph.tscn. 0 ativos = desliga.
@export var seraph_scene: PackedScene
## Quantos Seraph podem estar vivos ao mesmo tempo. Ele e caro (corpo montado
## por codigo, asas, particulas) e e uma aparicao de peso: um basta.
@export var seraph_max_active: int = 1
## Faixa de espera entre um Seraph e o proximo.
@export var seraph_min_interval: float = 70.0
@export var seraph_max_interval: float = 150.0
## Distancia em que ELE percebe o jogador. Fica abaixo do `distance_to_aproach`
## geral de proposito: o Seraph tem de ser visto VAGANDO pela cidade antes de
## sair atras de alguem, senao ninguem ve o bicho andando por ai.
@export var seraph_aproximacao: float = 26.0

@export_group("The Shadow Rock")
## Vazio = res://scenes/enemies/shadow_rock.tscn. 0 ativos = desliga.
@export var rock_scene: PackedScene
## Quantos Shadow Rock podem estar vivos ao mesmo tempo. Como o Seraph, ele e
## caro (corpo montado pedra por pedra, e cada dano cospe mais pedra no chao) e
## e uma aparicao de peso: um basta.
@export var rock_max_active: int = 1
## Faixa de espera entre um Shadow Rock e o proximo.
@export var rock_min_interval: float = 80.0
@export var rock_max_interval: float = 160.0
## Distancia em que ELE percebe o jogador. Baixa pelo mesmo motivo da do
## Seraph, e um pouco mais ainda: ele anda devagar, e o jogador tem de ter
## tempo de VER o bloco de pedra atravessando a rua antes de virar alvo.
@export var rock_aproximacao: float = 24.0

@export_group("Ritmo")
## Espera antes do primeiro inimigo, contada do inicio do capitulo. Da tempo da
## intro do Capitulo 1 sair da tela.
@export var initial_delay: float = 20.0
## De quanto em quanto tempo o sistema reavalia quem entra e quem sai.
@export var tick_interval: float = 0.5
## Tentativas de sorteio de ponto antes de desistir e tentar no proximo tick.
@export var spawn_tries: int = 12

@export_group("Distancias")
## Anel (em metros) onde os inimigos nascem, medido a partir do jogador.
@export var spawn_ring_min: float = 15.0
@export var spawn_ring_max: float = 35.0
## Dentro deste raio nunca se apaga ninguem, visivel ou nao.
@export var keep_distance: float = 60.0
## Alem disso o inimigo e liberado da memoria assim que sair da tela.
@export var despawn_distance: float = 90.0
## Alem disso some mesmo estando na tela (a nevoa ja o engoliu).
@export var hard_despawn_distance: float = 140.0
## Distancia minima entre dois inimigos recem nascidos.
@export var min_spacing: float = 8.0

@export_group("Terreno")
## Tolerancia horizontal ao encaixar o ponto sorteado no navmesh.
@export var nav_snap_tolerance: float = 2.5
## Camadas fisicas do chao. Na stage_1 o terreno e os pisos estao na camada 2.
@export_flags_3d_physics var ground_mask: int = 2
## Desnivel maximo aceito entre o jogador e o ponto de spawn. Segura o caso do
## raycast acertar a laje de um predio ou o fundo de um buraco.
@export var max_height_diff: float = 6.0
## Nome do no das ruas da cidade (fonte do grid do ShadowRoads).
@export var road_node_name: String = "Roads"
## Alternativa ao nome: nos de rua marcados neste grupo.
@export var road_group: String = "shadow_road"

@export_group("Camera")
## Impede que inimigos nascam dentro do campo de visao.
@export var avoid_camera: bool = true
## A partir desta distancia aceita-se nascer na tela.
@export var onscreen_ok_beyond: float = 28.0

@export_group("Debug")
@export var debug_log: bool = false

## Sentinela de "nao achei ponto". Evita devolver Variant/null, que o projeto
## trata como erro de parse (INFERRED_DECLARATION).
const NO_SPOT := Vector3(0.0, -99999.0, 0.0)

## Cada item: {raiz: Node3D da cena, corpo: CharacterBody3D dele, tipo: int}.
var _spawned: Array[Dictionary] = []
## Um por tipo de inimigo: {cena, nome, max_ativos, min_intervalo,
## max_intervalo, cooldown}.
var _tipos: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _tick := 0.0
var _player: Node3D = null
var _player_retry := 0.0
var _warned_no_nav := false
var _capitulo := 0

## Quem acha o spawner pra pedir o respiro depois da arena.
const GRUPO := "enemy_spawner"
## O RESPIRO DEPOIS DA BRIGA (2026-12-06: "acaba a batalha e imediatamente
## nascem novos inimigos na frente do Maycow; ele não consegue sair do
## lugar"). Acabou a briga — a volta da arena, ou o último inimigo da rua
## morto —, nenhum tipo do raio nasce antes desta faixa (sorteada, vezes o
## `_ritmo`), a seca recomeça do zero e o lekroso também espera um pouco.
const RESPIRO_POS_BATALHA := Vector2(35.0, 60.0)
const RESPIRO_LEKROSO := Vector2(16.0, 28.0)
## Algum inimigo (fora os lekrosos) morreu desde a última conta: quando o
## último cair, vem o respiro.
var _morreu_alguem := false


func _ready() -> void:
	add_to_group(GRUPO)
	_rng.randomize()
	_monta_tipos()
	if _tipos.is_empty():
		push_error("EnemySpawner: nenhuma cena de inimigo; a cidade fica sem encontros.")
		set_physics_process(false)
		return
	ShadowRoads.setup(get_tree(), road_node_name, road_group)
	_aquecer()


## Monta a lista de tipos. O `initial_delay` entra como primeiro cooldown de
## todo mundo: ninguem nasce enquanto o "CAPITULO 1" ainda esta na tela.
##
## O ELENCO CRESCE COM A HISTORIA (pedido de 2026-12-03): no Capitulo 1 a
## cidade e' so' de lekrosos; o Capitulo 2 traz o vizinho, o 3 o Cobalt, o 4 o
## Shadow Rock e o 5 o Shadow Seraph. O zumbi saiu da rua. Todo intervalo e'
## dividido por FREQUENCIA, com o teto de 2 vivos.
## (2026-12-06: "muito frequente, deixe mais aleatório, porém não muito tempo
## sem aparecer inimigo" — a FREQUENCIA voltou a 1, as faixas de sorteio
## abriram e a seca ficou sorteada; no Capítulo 1 tudo ainda anda `RITMO_CAP1`
## vezes mais devagar, "frenético demais para o início".)
## (2026-12-06, segunda rodada: "30% menos" — FREQUENCIA 0,7. Ela entra no
## `_ritmo`, então vale pra TODO relógio: intervalos, novidade, seca, raio da
## missão do Jonny e o respiro dos lekrosos.)
## (2026-12-07: "ficou pouco, não precisa aumentar muito, mas aumente um
## pouco" — 0,85.)
const FREQUENCIA := 0.85
## (2026-12-08: "aumente levemente a incidência do restante") era 1,4.
const RITMO_CAP1 := 1.25
## Os lekrosos do Capítulo 1 têm relógio próprio (2026-12-08: "os lekrosos
## aumente mesmo"): respiro, segundo, andarilho e ausência correm neste ritmo,
## dois sempre por perto e teto de 4.
const RITMO_LEK_CAP1 := 0.6
const LEK_MINIMO_CAP1 := 2
const LEK_TETO_CAP1 := 4
const LEK_ESPERA_INICIAL_CAP1 := 18.0
## Espera antes do primeiro inimigo no Capítulo 1 (no lugar do `initial_delay`).
const ESPERA_INICIAL_CAP1 := 45.0
## Multiplica os intervalos (1 = normal; o Capítulo 1 usa `RITMO_CAP1`).
var _ritmo := 1.0
## O ritmo dos relógios dos lekrosos (igual ao `_ritmo`, menos no Cap. 1).
var _ritmo_lek := 1.0
var _lek_minimo := 1
var _lek_teto := 3
## Os lekrosos saem de `lekrosos_postos.gd` (todos os que existem, em rodizio).
const LekrososPostos := preload("res://scripts/enemies/lekrosos/lekrosos_postos.gd")

## OS LEKROSOS DA CIDADE TEM REGRA PROPRIA (pedido de 2026-12-04). Eles sao
## lentos (0,6 m/s cacando) e de proposito; nascendo a 15-35 m, o Maycow
## andava a cidade inteira sem encontrar ninguem. Entao:
##   - sempre `LEK_MINIMO` vivo a ate' `LEK_PERTO` m do Maycow (e um segundo
##     de vez em quando), fora do teto dos outros tipos;
##   - nascem PERTO (`LEK_ANEL`) e SEMPRE fora da camera, de preferencia pros
##     lados e um pouco a' frente de pra onde ele anda — da' a impressao de que
##     o lekroso estava ali e ele nao tinha visto — e ja' cacando;
##   - quem fica pra tras (mais de `LEK_PERTO` m, fora da tela) para de seguir
##     e some sem nada na tela; o proximo nasce perto. E' o "teleporte"
##     invisivel;
##   - matou um: `LEK_RESPIRO` s antes de vir o proximo.
## (2026-12-04, segunda rodada: dois sempre perto era lekroso demais. Agora
## um sempre, e o segundo de vez em quando — `LEK_SEGUNDO` s depois.)
const LEK_MINIMO := 1
const LEK_SEGUNDO := Vector2(50.0, 100.0)
const LEK_PERTO := 20.0
const LEK_ANEL := Vector2(9.0, 15.0)
const LEK_TETO := 3
## O LEKROSO ANDARILHO (2026-12-07: "coloque para que apareçam mais lekrosos
## aleatórios pelo mapa, vindo andando de frente de onde Maycow está indo, não
## por raio"). Além do que nasce perto, de vez em quando (faixa sorteada, vezes
## o `_ritmo`) nasce um LÁ NA FRENTE, no rumo em que ele anda, e vem andando
## na direção dele. Nasce fora da tela ou longe o bastante pra névoa esconder
## (a regra de sempre, `onscreen_ok_beyond`), e não some pela regra do
## `LEK_PERTO` enquanto vem chegando: só se ficar bem pra trás.
const LEK_ANDARILHO := Vector2(28.0, 60.0)
const LEK_ANDARILHO_DIST := Vector2(29.0, 42.0)
const LEK_ANDARILHO_SOME := 55.0
const LEK_RESPIRO := Vector2(14.0, 32.0)
## O lekroso que ficou pra tras some e o proximo nao vem na hora: um respiro
## sorteado (antes nascia outro do lado logo em seguida — sempre alguem).
const LEK_AUSENCIA := Vector2(8.0, 26.0)
@export var lekroso_max_active: int = 2
@export var lekroso_min_interval: float = 4.0
@export var lekroso_max_interval: float = 9.0

func _monta_tipos() -> void:
	var cap := Eventos.capitulo_atual()
	_ritmo = (RITMO_CAP1 if cap == Eventos.CAPITULO_1 else 1.0) / FREQUENCIA
	_ritmo_lek = RITMO_LEK_CAP1 / FREQUENCIA if cap == Eventos.CAPITULO_1 else _ritmo
	_lek_minimo = LEK_MINIMO_CAP1 if cap == Eventos.CAPITULO_1 else LEK_MINIMO
	_lek_teto = LEK_TETO_CAP1 if cap == Eventos.CAPITULO_1 else LEK_TETO
	if cap == Eventos.CAPITULO_1:
		initial_delay = maxf(initial_delay, ESPERA_INICIAL_CAP1)
	_registra_tipo("lekroso", null, LekrososPostos.PASTA + "lekroso_1.tscn",
		lekroso_max_active, lekroso_min_interval, lekroso_max_interval)
	if not _tipos.is_empty():
		# um lekroso diferente a cada vez: todos os modelos em rodizio, comecando
		# num sorteado — o proximo nunca repete o anterior
		var cenas: Array = []
		for m in LekrososPostos.modelos():
			var pc := load(LekrososPostos.PASTA + String(m) + ".tscn") as PackedScene
			if pc: cenas.append(pc)
		_tipos[0]["cenas"] = cenas
		_tipos[0]["indice"] = _rng.randi() % maxi(cenas.size(), 1)
		if cap == Eventos.CAPITULO_1:
			_tipos[0]["cooldown"] = minf(float(_tipos[0]["cooldown"]), LEK_ESPERA_INICIAL_CAP1)
	if cap >= Eventos.CAPITULO_2:
		_registra_tipo("vizinho", vizinho_scene, "res://scenes/enemies/folded_neighbor.tscn",
			vizinho_max_active, vizinho_min_interval, vizinho_max_interval, vizinho_aproximacao)
		# o zumbi volta pra rua a partir do Capítulo 2 (2026-12-05); nasce como
		# o lekroso, fora da câmera — não vem no raio
		_registra_tipo("zumbi", zombie_scene, "res://scenes/enemies/zombie_1.tscn",
			mini(zombie_max_active, ZUMBI_MAX), zombie_min_interval * 2.0, zombie_max_interval * 2.0)
	if cap >= Eventos.CAPITULO_3:
		_registra_tipo("cobalt", cobalt_scene, "res://scenes/enemies/the_cobalt_husker.tscn",
			cobalt_max_active, cobalt_min_interval, cobalt_max_interval)
	if cap >= Eventos.CAPITULO_4:
		_registra_tipo("rock", rock_scene, "res://scenes/enemies/shadow_rock.tscn",
			rock_max_active, rock_min_interval, rock_max_interval, rock_aproximacao)
	if cap >= Eventos.CAPITULO_5:
		_registra_tipo("seraph", seraph_scene, "res://scenes/enemies/shadow_seraph.tscn",
			seraph_max_active, seraph_min_interval, seraph_max_interval, seraph_aproximacao)
	# AS CRIATURAS (2026-12-05): cada capítulo traz a sua, e ela continua
	# nos seguintes, como os outros tipos. Uma de cada viva por vez.
	for cri in CRIATURAS:
		if cap >= int(cri[1]):
			_registra_tipo(String(cri[0]), null, "res://scenes/enemies/criaturas/%s.tscn" % String(cri[0]),
				1, CRIATURA_INTERVALO.x, CRIATURA_INTERVALO.y, 26.0)
	# A NOVIDADE DO CAPITULO (2026-12-04: "nao senti os inimigos novos, so'
	# lekroso"): o tipo que o capitulo trouxe vem primeiro, com intervalo curto
	# e sem disputar a vaga de "quem passeia". Os outros tipos dividem as vagas
	# por quem tem menos vivos (ver `_physics_process`).
	var novo: String = {Eventos.CAPITULO_2: "vizinho", Eventos.CAPITULO_3: "cobalt",
		Eventos.CAPITULO_4: "rock", Eventos.CAPITULO_5: "seraph"}.get(cap, "")
	# a criatura do capítulo também é novidade
	var nova_criatura := ""
	for cri in CRIATURAS:
		if int(cri[1]) == cap:
			nova_criatura = String(cri[0])
	for tipo in _tipos:
		if tipo["nome"] == novo or tipo["nome"] == nova_criatura:
			tipo["novidade"] = true
			tipo["min_intervalo"] = NOVIDADE_INTERVALO.x * _ritmo
			tipo["max_intervalo"] = NOVIDADE_INTERVALO.y * _ritmo
			tipo["cooldown"] = minf(float(tipo["cooldown"]), initial_delay * 0.5)
			# e nota o Maycow de mais longe (o vizinho, 14 m, passava por morador
			# e ninguem chegava a ver que era inimigo)
			if float(tipo["aproximacao"]) > 0.0:
				tipo["aproximacao"] = maxf(float(tipo["aproximacao"]), 24.0)
	_capitulo = cap
	_pelo_raio()
	_missao_do_jonny()


## [criatura, capítulo em que ela chega] (`scripts/enemies/criaturas/`).
## (Os números são os `Eventos.CAPITULO_*`: autoload não entra em constante.)
const CRIATURAS := [
	["bizentty", 1], ["rukist", 2], ["barat", 3], ["brutoy", 4], ["taran", 5],
]
const CRIATURA_INTERVALO := Vector2(55.0, 110.0)
## A novidade do capítulo (era 7-14 s: frequente demais).
const NOVIDADE_INTERVALO := Vector2(18.0, 42.0)


## OS DIFERENTES CHEGAM NO RAIO (2026-12-05): na rua, todo inimigo que não é
## lekroso nem zumbi vem num raio forte que cai numa posição sorteada À FRENTE
## do Maycow; a poeira sobe e, quando baixa, ele está lá, já caçando. Cada
## capítulo só traz os dele (o `_monta_tipos` já respeita isso).
const ZUMBI_MAX := 2
const SEM_RAIO := ["lekroso", "zumbi"]
## Sem nenhum "diferente" vivo por perto, quanto tempo até o próximo ser
## forçado: na cidade, e levando o Jonny (mais curto).
## (2026-12-06: a seca da cidade é sorteada nesta faixa a cada vez — era 24 s
## fixos; com o Jonny continua curta.)
## (2026-12-07: "os inimigos dos raios poderiam ser mais frequentes" — a seca
## caiu de 38-75 s pra 24-48 s.)
const SECA_FAIXA := Vector2(24.0, 48.0)
const SECA_MAX_MISSAO := 11.0
const PERTO_DA_SECA := 35.0
var _seca := 0.0
var _seca_limite := -1.0
## UM DO RAIO POR VEZ (2026-12-07: "não mais de um por vez; um por vez com
## raio e eventualmente 2"). Fora da missão do Jonny, só `_raio_teto` dos que
## vêm no raio vivos ao mesmo tempo: normalmente 1. Quando um cai do céu, com
## `RAIO_CHANCE_PAR` de chance o teto vai a 2 e um segundo raio vem logo
## depois (`RAIO_PAR_ESPERA`); assim que o segundo cai o teto volta a 1 (e
## nenhum outro vem enquanto os dois estiverem por aí).
const RAIO_CHANCE_PAR := 0.25
const RAIO_PAR_ESPERA := Vector2(4.0, 9.0)
var _raio_teto := 1
## MAIS RAIO (2026-12-09: "aumente a incidência dos inimigos dos raios na
## cidade: no Capítulo 1 em 20%, do 2 em diante em 40%"): os intervalos dos
## que vêm no raio e a seca são divididos por isto.
const RAIO_MAIS_CAP1 := 1.2
const RAIO_MAIS_DEPOIS := 1.4
var _raio_mais := 1.0

func _pelo_raio() -> void:
	_raio_mais = RAIO_MAIS_CAP1 if _capitulo <= Eventos.CAPITULO_1 else RAIO_MAIS_DEPOIS
	for tipo in _tipos:
		if String(tipo["nome"]) in SEM_RAIO:
			continue
		tipo["raio"] = true
		tipo["min_intervalo"] = float(tipo["min_intervalo"]) / _raio_mais
		tipo["max_intervalo"] = float(tipo["max_intervalo"]) / _raio_mais
		# o raio é o aviso: ele já sai caçando
		tipo["aproximacao"] = maxf(float(tipo["aproximacao"]), 45.0)
	# os do raio mais os zumbis
	max_active = maxi(max_active, 3)


## A MISSAO DO JONNY (2026-12-04): do fim da Dona Nice ate' o Jonny ficar na
## maca, o caminho ate' o hospital e' atormentado. O Cobalt Husker e o Shadow
## Rock (que nem sao do Capitulo 2) chegam num RAIO que cai na frente de pra
## onde o Maycow anda (`raio_que_traz.gd`), ja' cacando. Os dois sao a
## novidade dessa hora: vem primeiro e nao disputam a vaga de quem passeia.
const RAIO_INTERVALO := Vector2(9.0, 16.0)
const RAIO_DISTANCIA := Vector2(10.0, 20.0)
const RaioQueTraz := preload("res://scripts/effects/raio_que_traz.gd")
var _missao := false

func _missao_do_jonny() -> void:
	_missao = Eventos.hospital_claro()
	if not _missao:
		return
	var tem := {}
	for tipo in _tipos:
		tem[tipo["nome"]] = tipo
	if not tem.has("cobalt"):
		_registra_tipo("cobalt", cobalt_scene, "res://scenes/enemies/the_cobalt_husker.tscn",
			1, RAIO_INTERVALO.x, RAIO_INTERVALO.y)
	if not tem.has("rock"):
		_registra_tipo("rock", rock_scene, "res://scenes/enemies/shadow_rock.tscn",
			1, RAIO_INTERVALO.x, RAIO_INTERVALO.y)
	var primeiro := true
	for tipo in _tipos:
		if tipo["nome"] != "cobalt" and tipo["nome"] != "rock":
			continue
		tipo["raio"] = true
		tipo["novidade"] = true
		tipo["max_ativos"] = 1
		tipo["min_intervalo"] = RAIO_INTERVALO.x / FREQUENCIA / _raio_mais
		tipo["max_intervalo"] = RAIO_INTERVALO.y / FREQUENCIA / _raio_mais
		# ja' cacando: o raio e' o aviso
		tipo["aproximacao"] = 60.0
		# o primeiro logo depois de sair, o outro um pouco depois
		tipo["cooldown"] = 6.0 if primeiro else 14.0
		primeiro = false
	# os dois do raio, mais os vizinhos do capitulo (com 3, dois vizinhos e o
	# Rock lotavam a rua e o Cobalt nunca vinha)
	max_active = maxi(max_active, 4)


## A SECA: muito tempo sem nenhum inimigo "diferente" vivo por perto, o
## próximo do raio vem já (a novidade do capítulo primeiro, senão o que tem
## menos vivos). Levando o Jonny, a seca é curta.
func _passo_da_seca(ppos: Vector3, passo: float) -> void:
	for reg in _spawned:
		if String(reg.get("tipo", "")) in SEM_RAIO:
			continue
		var corpo = reg["corpo"]
		if is_instance_valid(corpo) and not ("dead" in corpo and corpo.dead) \
				and ppos.distance_to(corpo.global_position) < PERTO_DA_SECA:
			_seca = 0.0
			return
	_seca += passo
	if _seca_limite < 0.0:
		_seca_limite = _rng.randf_range(SECA_FAIXA.x, SECA_FAIXA.y) * _ritmo / _raio_mais
	if _seca < (SECA_MAX_MISSAO / FREQUENCIA / _raio_mais if _missao else _seca_limite):
		return
	var melhor: Dictionary = {}
	for tipo in _tipos:
		if not tipo.get("raio", false):
			continue
		if melhor.is_empty() or (tipo.get("novidade", false) and not melhor.get("novidade", false)) \
				or _vivos_do_tipo(tipo) < _vivos_do_tipo(melhor):
			melhor = tipo
	if not melhor.is_empty():
		melhor["cooldown"] = 0.0
		_seca = 0.0
		_seca_limite = -1.0


## Um ponto de rua na frente de pra onde ele anda (ou de pra onde a camera
## olha, parado), sorteado — o raio tem de ser VISTO caindo.
func _ponto_a_frente(ppos: Vector3, cam: Camera3D) -> Vector3:
	var frente := Vector3.ZERO
	if _player is CharacterBody3D:
		frente = (_player as CharacterBody3D).velocity
	frente.y = 0.0
	if frente.length() < 0.6 and cam != null:
		frente = -cam.global_basis.z
		frente.y = 0.0
	if frente.length() < 0.01:
		frente = Vector3.FORWARD
	frente = frente.normalized()
	var map := get_world_3d().navigation_map
	var tem_nav := NavigationServer3D.map_get_iteration_id(map) > 0 \
		and not NavigationServer3D.map_get_regions(map).is_empty()
	# na frente primeiro; sem rua ali (o adro da igreja, um beco), abrindo
	# o leque pros lados — nunca pelas costas
	# primeiro um ângulo sorteado na frente; sem rua ali, o leque pros lados
	var angulos: Array = [_rng.randf_range(-30.0, 30.0), _rng.randf_range(-30.0, 30.0),
		45.0, -45.0, 75.0, -75.0, 110.0, -110.0]
	for graus in angulos:
		var dir := frente.rotated(Vector3.UP, deg_to_rad(float(graus)))
		var de_lado := dir.cross(Vector3.UP)
		for _i in 4:
			var cand := ppos + dir * _rng.randf_range(RAIO_DISTANCIA.x, RAIO_DISTANCIA.y) \
				+ de_lado * _rng.randf_range(-3.0, 3.0)
			var pos := _encaixa_no_chao(cand, map, tem_nav)
			if pos == NO_SPOT or absf(pos.y - ppos.y) > max_height_diff:
				continue
			if ShadowRoads.has_map() and not ShadowRoads.is_road(pos):
				continue
			if _perto_demais_de_outro(pos):
				continue
			return pos
	return NO_SPOT


## Quantos dos que vêm no raio estão vivos (os que ainda estão caindo contam:
## o raio já foi chamado).
func _vivos_do_raio() -> int:
	var n := _raios_caindo
	for tipo in _tipos:
		if tipo.get("raio", false):
			n += _vivos_do_tipo(tipo)
	return n


## Um raio acabou de ser chamado e era o único: às vezes vem um par.
func _sorteia_o_par(escolhido: Dictionary) -> void:
	if _missao or _vivos_do_raio() > 0 or _rng.randf() >= RAIO_CHANCE_PAR:
		return
	_raio_teto = 2
	_raio_par_prazo = RAIO_PAR_PRAZO
	# o segundo: a novidade, senão qualquer outro do raio (pode ser o mesmo
	# tipo se ele aceitar dois vivos)
	var outro: Dictionary = {}
	for tipo in _tipos:
		if not tipo.get("raio", false):
			continue
		var cabe := tipo != escolhido or int(tipo["max_ativos"]) > 1
		if cabe and (outro.is_empty() or (tipo.get("novidade", false) and not outro.get("novidade", false))):
			outro = tipo
	if outro.is_empty():
		_raio_par_prazo = 0.0
		return
	outro["cooldown"] = minf(float(outro["cooldown"]), _rng.randf_range(RAIO_PAR_ESPERA.x, RAIO_PAR_ESPERA.y))


var _raios_caindo := 0
## Quanto tempo o teto de 2 espera pelo segundo raio do par; vencido sem ele
## (lotado, sem rua na frente), o teto volta a 1.
const RAIO_PAR_PRAZO := 20.0
var _raio_par_prazo := 0.0

## O raio cai; no clarao o inimigo ja' esta' la'.
func _chega_no_raio(tipo: Dictionary, pos: Vector3) -> void:
	# é o segundo do par: daqui em diante o teto volta a 1 (nenhum outro do
	# raio até esses dois saírem)
	if _raio_teto > 1 and _vivos_do_raio() > 0:
		_raio_teto = 1
		_raio_par_prazo = 0.0
	_raios_caindo += 1
	var raio := RaioQueTraz.cair(self, pos)
	await raio.tocou
	_raios_caindo = maxi(_raios_caindo - 1, 0)
	if not is_instance_valid(_player) or GlobalEvents.in_cutscene:
		return
	_nasce(tipo, pos, _player.global_position)
	# o inimigo vivo segura o modelo no cache; a reserva daqui pode sair
	_modelos.erase(String(tipo.get("modelo", "")))


## O RAIO NAO PODE ENGASGAR (2026-12-05: "um pequeno travamento no momento do
## raio"). Medido: o raio em si custa ~50 ms SO' na primeira vez (materiais
## novos); o que travava era o nascimento — cada criatura carrega o .glb dela
## (scan de 13 MB, ~400 ms) na hora em que nasce, e o vizinho gerava as
## texturas de ruido do fogo a cada nascimento (~140 ms; agora geradas uma vez,
## ver `parasite_fire.gd`). Entao:
##   - na entrada da cena (atras da tela de carregamento) o raio e o fogo do
##     vizinho sao aquecidos uma vez;
##   - o modelo de cada criatura e' carregado EM SEGUNDO PLANO quando o relogio
##     dela esta' perto de bater, e o raio so' cai com o modelo pronto.
const ANTECEDENCIA_DO_MODELO := 10.0
const ParasiteFire := preload("res://scenes/effects/parasite_fire.gd")
## caminho do modelo -> PackedScene carregado (segura o cache ate' nascer)
var _modelos: Dictionary = {}

func _aquecer() -> void:
	var tem_raio := false
	for tipo in _tipos:
		if not tipo.get("raio", false):
			continue
		tem_raio = true
		# o modelo que a criatura carrega no `_ready` (o `_cfg` dela). A cena
		# nasce fora da arvore so' pra perguntar: sem `_ready`, sem efeito.
		var amostra := (tipo["cena"] as PackedScene).instantiate()
		if amostra and amostra.has_method("_cfg"):
			var cfg: Dictionary = amostra.call("_cfg")
			tipo["modelo"] = String(cfg.get("modelo", ""))
		if amostra:
			amostra.free()
		if tipo["nome"] == "vizinho":
			ParasiteFire.aquecer_texturas()
	if not tem_raio:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var cam := get_viewport().get_camera_3d()
	if cam and is_inside_tree():
		RaioQueTraz.aquecer(self, cam.global_position - cam.global_basis.z * 3.0)


## Dentro do contorno da floresta (`capitulo_3_cidade.dentro`)? La' so'
## nasce lekroso.
func _na_floresta(p: Vector3) -> bool:
	var cena := get_tree().current_scene
	var cap3 := cena.get_node_or_null("capitulo_3_cidade") if cena else null
	return cap3 != null and cap3.has_method("dentro") and bool(cap3.call("dentro", p))


## true = o modelo do tipo ja' esta' na memoria (ou o tipo nao tem). Senao pede
## o carregamento em segundo plano e devolve false.
func _modelo_pronto(tipo: Dictionary) -> bool:
	var caminho := String(tipo.get("modelo", ""))
	if caminho == "" or _modelos.has(caminho):
		return true
	if ResourceLoader.has_cached(caminho):
		_modelos[caminho] = load(caminho)
		return true
	match ResourceLoader.load_threaded_get_status(caminho):
		ResourceLoader.THREAD_LOAD_LOADED:
			_modelos[caminho] = ResourceLoader.load_threaded_get(caminho)
			return true
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		ResourceLoader.THREAD_LOAD_FAILED:
			# deu errado em segundo plano: nasce carregando na hora, como antes
			return true
		_:
			ResourceLoader.load_threaded_request(caminho)
			return false


## `aproximacao` > 0 sobrescreve, so pra este tipo, o `distance_to_aproach`
## geral. Serve pra quem nao deve sair correndo atras do jogador do outro lado
## da rua (o Shadow Seraph, que tem de ser visto vagando primeiro).
func _registra_tipo(nome: String, cena: PackedScene, caminho_padrao: String,
		max_ativos: int, min_intervalo: float, max_intervalo: float,
		aproximacao: float = 0.0) -> void:
	if max_ativos <= 0:
		return
	var pack := cena
	if pack == null:
		pack = load(caminho_padrao) as PackedScene
	if pack == null:
		push_warning("EnemySpawner: cena de '%s' nao encontrada." % nome)
		return
	_tipos.append({
		"cena": pack,
		"nome": nome,
		"max_ativos": max_ativos,
		"min_intervalo": min_intervalo * _ritmo,
		"max_intervalo": max_intervalo * _ritmo,
		"aproximacao": aproximacao,
		"cooldown": initial_delay,
	})


# ------------------------------------------------------------------- loop

func _physics_process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = tick_interval

	if not is_instance_valid(_player):
		_player_retry -= tick_interval
		if _player_retry <= 0.0:
			_player = _acha_player()
			_player_retry = 1.0
		if not is_instance_valid(_player):
			return

	var cam := get_viewport().get_camera_3d()
	var ppos := _player.global_position

	_limpa_e_recolhe(ppos, cam)
	_raio_par_prazo = maxf(_raio_par_prazo - tick_interval, 0.0)
	if _raio_teto > 1 and _raio_par_prazo <= 0.0:
		_raio_teto = 1
	if _morreu_alguem and _vivos(true) == 0:
		_morreu_alguem = false
		respiro_pos_batalha()

	# Durante cutscene o relogio nem anda: um zumbi brotando no meio de um
	# dialogo estraga a cena, e o jogador nao tem como reagir.
	if GlobalEvents.in_cutscene:
		return

	# Cada tipo anda com o proprio relogio. So um nascimento por tick, mesmo
	# que dois relogios batam junto: dois inimigos brotando no mesmo instante
	# denunciam o sistema.
	_passo_da_seca(ppos, tick_interval)
	var total := _vivos(true)
	# Com o Jonny no colo o caminho ate' o hospital tem de pesar: os relogios
	# andam mais rapido (mais encontros), o teto de vivos continua o mesmo.
	var passo := tick_interval * (1.3 if _player.get("carregando_jonny") == true else 1.0)
	# os prontos disputam a vaga: a novidade do capitulo primeiro, depois quem
	# tem menos vivos — a cidade mistura os tipos em vez de repetir o mesmo
	var prontos: Array = []
	for tipo in _tipos:
		if tipo["nome"] == "lekroso":
			if _passo_dos_lekrosos(tipo, ppos, cam, passo):
				return
			continue
		tipo["cooldown"] = float(tipo["cooldown"]) - passo
		# na floresta so' lekroso (2026-12-05)
		if _na_floresta(ppos):
			tipo["cooldown"] = maxf(float(tipo["cooldown"]), 2.0)
			continue
		# o modelo começa a carregar antes de o relogio bater
		if float(tipo["cooldown"]) <= ANTECEDENCIA_DO_MODELO and tipo.get("raio", false):
			_modelo_pronto(tipo)
		if float(tipo["cooldown"]) > 0.0:
			continue
		if tipo.get("raio", false) and not _missao and _vivos_do_raio() >= _raio_teto:
			tipo["cooldown"] = 2.0
			continue
		if total >= max_active or _vivos_do_tipo(tipo) >= int(tipo["max_ativos"]) \
				or (_passeia(tipo) and not tipo.get("novidade", false)
					and _vivos_que_passeiam() >= max_que_passeiam):
			# Lotado: espera um pouco e olha de novo, sem gastar o intervalo cheio.
			tipo["cooldown"] = 2.0
			continue
		prontos.append(tipo)
	if prontos.is_empty():
		return
	prontos.sort_custom(func(a, b) -> bool:
		var na := 0 if a.get("novidade", false) else 1
		var nb := 0 if b.get("novidade", false) else 1
		if na != nb:
			return na < nb
		return _vivos_do_tipo(a) < _vivos_do_tipo(b))
	var escolhido: Dictionary = prontos[0]
	if escolhido.get("raio", false):
		if not _modelo_pronto(escolhido):
			# ainda carregando em segundo plano: o raio espera
			escolhido["cooldown"] = 0.5
			return
		var lugar := _ponto_a_frente(ppos, cam)
		if lugar != NO_SPOT and _na_floresta(lugar):
			lugar = NO_SPOT
		if lugar == NO_SPOT:
			escolhido["cooldown"] = 1.0
			return
		escolhido["cooldown"] = _rng.randf_range(float(escolhido["min_intervalo"]), float(escolhido["max_intervalo"]))
		_sorteia_o_par(escolhido)
		_chega_no_raio(escolhido, lugar)
		return
	var pos := _sorteia_ponto(ppos, cam)
	if pos != NO_SPOT and _na_floresta(pos):
		pos = NO_SPOT
	if pos == NO_SPOT:
		# Nao achou lugar bom agora (jogador num beco, tudo na tela): tenta
		# de novo logo.
		escolhido["cooldown"] = 1.0
		return
	_nasce(escolhido, pos, ppos)
	escolhido["cooldown"] = _rng.randf_range(float(escolhido["min_intervalo"]), float(escolhido["max_intervalo"]))


## Apaga da memoria quem ficou para tras e esquece quem saiu daqui (o amuleto
## leva os inimigos selecionados para a arena, tirando-os desta arvore).
func _limpa_e_recolhe(ppos: Vector3, cam: Camera3D) -> void:
	for i in range(_spawned.size() - 1, -1, -1):
		var reg: Dictionary = _spawned[i]
		# Sem tipo: um destes pode ja ter sido liberado (o corpo se apaga sozinho
		# depois da animacao de morte), e a atribuicao tipada estoura antes do
		# `is_instance_valid`.
		var raiz = reg["raiz"]
		var corpo = reg["corpo"]

		# O corpo morto se libera sozinho depois da animacao; sobra a raiz vazia.
		# O amuleto tambem reparenta o corpo para a arena.
		#
		# O LEKROSO NAO TEM CASCA: a raiz da cena E' o corpo. Perguntar so' "o
		# corpo ainda e' filho da raiz?" dava sempre nao, e todo lekroso da
		# cidade era apagado meio segundo depois de nascer (era por isso que o
		# Capitulo 1 parecia vazio). Sem casca, "saiu" e' nao ser mais filho do
		# spawner — e ai' nao se apaga nada (ou morreu, ou foi pra arena).
		var saiu: bool = not is_instance_valid(corpo)
		if not saiu:
			saiu = corpo.get_parent() != (self if corpo == raiz else raiz)
		if saiu:
			if is_instance_valid(raiz) and raiz != corpo:
				raiz.queue_free()
			_spawned.remove_at(i)
			continue

		if not is_instance_valid(raiz):
			_spawned.remove_at(i)
			continue

		# Quem esta morrendo fica: cortar a animacao de morte no meio, ainda por
		# cima logo depois do jogador matar o bicho, e pior que manter o corpo.
		if "dead" in corpo and corpo.dead:
			if reg.get("tipo") != "lekroso" and not reg.get("morte_contada", false):
				reg["morte_contada"] = true
				_morreu_alguem = true
			continue

		var d := ppos.distance_to(corpo.global_position)
		# o lekroso que ficou pra tras para de seguir e some (o proximo nasce
		# perto): longe e fora da tela, nunca no meio de um agarrao
		# o andarilho vem de longe: só vira lekroso comum quando chega perto, e
		# até lá só some se ficar bem pra trás
		if reg.get("andarilho", false) and d <= LEK_PERTO:
			reg["andarilho"] = false
		var longe_do_lek := LEK_ANDARILHO_SOME if reg.get("andarilho", false) else LEK_PERTO
		if reg.get("tipo") == "lekroso" and d > longe_do_lek and _fora_da_tela(cam, corpo.global_position) \
				and not GlobalEvents.agarrao_rodando:
			if debug_log:
				print("EnemySpawner: lekroso ficou pra tras (", int(d), " m), some.")
			# o proximo espera um respiro sorteado em vez de nascer na hora
			for t in _tipos:
				if t["nome"] == "lekroso":
					t["cooldown"] = maxf(float(t["cooldown"]), _rng.randf_range(LEK_AUSENCIA.x, LEK_AUSENCIA.y) * _ritmo_lek)
			_libera(raiz, corpo)
			_spawned.remove_at(i)
			continue
		if d <= keep_distance:
			continue
		if d > hard_despawn_distance or (d > despawn_distance and _fora_da_tela(cam, corpo.global_position)):
			if debug_log:
				print("EnemySpawner: liberando ", raiz.name, " a ", int(d), " m.")
			_libera(raiz, corpo)
			_spawned.remove_at(i)


## Tira o inimigo da memoria sem nada na tela. Some pelas costas do jogador, a
## dezenas de metros: nao pode virar barra de vida de chefe no topo da tela nem
## pagar iron rusks — para ele, aquele zumbi nunca existiu.
##
## Os parametros vao sem tipo de proposito: `clear_all` pode chegar aqui com um
## no ja liberado, e atribuir isso a uma variavel tipada estoura em tempo de
## execucao antes mesmo do `is_instance_valid`.
func _libera(raiz, corpo) -> void:
	if is_instance_valid(corpo) and corpo.has_method("remover_em_silencio"):
		corpo.remover_em_silencio()
	if is_instance_valid(raiz):
		raiz.queue_free()


## Quantos deste tipo contam para o teto dele.
func _vivos_do_tipo(tipo: Dictionary) -> int:
	var n := 0
	for reg in _spawned:
		if reg.get("tipo") != tipo["nome"]:
			continue
		var corpo = reg["corpo"]
		if is_instance_valid(corpo) and not ("dead" in corpo and corpo.dead):
			n += 1
	return n


## O tipo vaga pela cidade antes de notar o jogador (tem raio de percepcao
## proprio, menor que o geral)?
func _passeia(tipo: Dictionary) -> bool:
	return float(tipo.get("aproximacao", 0.0)) > 0.0


func _vivos_que_passeiam() -> int:
	var n := 0
	for tipo in _tipos:
		if _passeia(tipo):
			n += _vivos_do_tipo(tipo)
	return n


## Quantos contam para o teto. Os que ja morreram nao seguram a vaga do
## proximo: senao o mapa ficaria parado por 20 s depois de cada briga.
func _vivos(sem_lekrosos: bool = false) -> int:
	var n := 0
	for reg in _spawned:
		if sem_lekrosos and reg.get("tipo") == "lekroso":
			continue
		var corpo = reg["corpo"]
		if is_instance_valid(corpo) and not ("dead" in corpo and corpo.dead):
			n += 1
	return n


# ----------------------------------------------------------- nascimento

func _nasce(tipo: Dictionary, pos: Vector3, ppos: Vector3) -> void:
	var cena: PackedScene = tipo["cena"]
	if tipo.has("cenas") and not (tipo["cenas"] as Array).is_empty():
		var cenas: Array = tipo["cenas"]
		cena = cenas[int(tipo["indice"]) % cenas.size()]
		tipo["indice"] = int(tipo["indice"]) + 1
	var raiz := cena.instantiate() as Node3D
	if raiz == null:
		return
	add_child(raiz)
	raiz.global_position = pos
	# De cara olhando para o jogador, senao o primeiro giro dele parece um
	# despertar em camera lenta.
	var alvo := Vector3(ppos.x, pos.y, ppos.z)
	if pos.distance_to(alvo) > 0.5:
		raiz.look_at(alvo, Vector3.UP)

	var corpo := _acha_corpo(raiz)
	if corpo == null:
		raiz.queue_free()
		return
	# O giro fica no CORPO, não na raiz de embrulho (2026-12-05): os inimigos
	# escrevem o próprio giro com ângulos do mundo, e a raiz girada somava o
	# giro dela por cima — o vizinho andava de lado e o zumbi agarrava de costas.
	if corpo != raiz:
		var g := corpo.global_transform
		raiz.rotation = Vector3.ZERO
		corpo.global_transform = g
	var aprox := float(tipo.get("aproximacao", 0.0))
	if aprox <= 0.0:
		aprox = distance_to_aproach
	if aprox > 0.0 and "distance_to_aproach" in corpo:
		corpo.distance_to_aproach = aprox

	_spawned.append({"raiz": raiz, "corpo": corpo, "tipo": tipo["nome"]})
	if debug_log:
		print("EnemySpawner: ", tipo["nome"], " nasceu a ", int(ppos.distance_to(pos)), " m.")


## Os lekrosos da cidade (ver `LEK_MINIMO`). true = nasceu um neste tick (o
## resto espera: um nascimento por tick).
func _passo_dos_lekrosos(tipo: Dictionary, ppos: Vector3, cam: Camera3D, passo: float) -> bool:
	tipo["cooldown"] = float(tipo["cooldown"]) - passo
	var perto := 0
	var vivos := 0
	for reg in _spawned:
		if reg.get("tipo") != "lekroso":
			continue
		var corpo = reg["corpo"]
		if not is_instance_valid(corpo):
			continue
		if "dead" in corpo and corpo.dead:
			# matou um: o proximo espera um respiro (uma vez por morte)
			if not reg.get("morte_vista", false):
				reg["morte_vista"] = true
				tipo["cooldown"] = maxf(float(tipo["cooldown"]), _rng.randf_range(LEK_RESPIRO.x, LEK_RESPIRO.y) * _ritmo_lek)
			continue
		vivos += 1
		if ppos.distance_to(corpo.global_position) <= LEK_PERTO:
			perto += 1
	tipo["segundo"] = float(tipo.get("segundo", _rng.randf_range(LEK_SEGUNDO.x, LEK_SEGUNDO.y) * _ritmo_lek)) - passo
	var quer := _lek_minimo
	# do Capitulo 2 em diante o segundo lekroso da' lugar aos outros tipos
	if perto >= _lek_minimo and float(tipo["segundo"]) <= 0.0 and _capitulo < Eventos.CAPITULO_2:
		quer = _lek_minimo + 1
	if _passo_do_andarilho(tipo, ppos, cam, passo, vivos):
		return true
	if perto >= quer or vivos >= _lek_teto or float(tipo["cooldown"]) > 0.0:
		return false
	if quer > _lek_minimo:
		tipo["segundo"] = _rng.randf_range(LEK_SEGUNDO.x, LEK_SEGUNDO.y) * _ritmo_lek
	var pos := _ponto_do_lekroso(ppos, cam)
	if pos == NO_SPOT:
		tipo["cooldown"] = 0.5
		return false
	_nasce(tipo, pos, ppos)
	# ja' cacando: estava ali o tempo todo, o Maycow e' que nao tinha visto
	var reg: Dictionary = _spawned[_spawned.size() - 1]
	var corpo = reg["corpo"]
	if is_instance_valid(corpo) and corpo.has_method("cacar_ja"):
		corpo.cacar_ja()
	tipo["cooldown"] = _rng.randf_range(1.2, 2.4)
	return true


## O andarilho (ver `LEK_ANDARILHO`): true = nasceu um neste tick.
func _passo_do_andarilho(tipo: Dictionary, ppos: Vector3, cam: Camera3D, passo: float, vivos: int) -> bool:
	if not tipo.has("andarilho"):
		tipo["andarilho"] = maxf(float(tipo["cooldown"]), _rng.randf_range(LEK_ANDARILHO.x, LEK_ANDARILHO.y) * _ritmo_lek)
	tipo["andarilho"] = float(tipo["andarilho"]) - passo
	if float(tipo["andarilho"]) > 0.0 or vivos >= _lek_teto:
		return false
	for reg in _spawned:
		if reg.get("andarilho", false):
			return false
	var pos := _ponto_do_andarilho(ppos, cam)
	if pos == NO_SPOT:
		tipo["andarilho"] = 1.0
		return false
	_nasce(tipo, pos, ppos)
	var reg: Dictionary = _spawned[_spawned.size() - 1]
	reg["andarilho"] = true
	var corpo = reg["corpo"]
	# vem andando na direção dele (o nascer já o virou de frente pro Maycow):
	# de tão longe, o "desisto" (21 m) e a coleira (24 m) do lekroso o fariam
	# largar o Maycow no primeiro passo
	if is_instance_valid(corpo):
		if "distancia_desistir" in corpo:
			corpo.distancia_desistir = maxf(float(corpo.distancia_desistir), LEK_ANDARILHO_SOME)
		if "distancia_coleira" in corpo:
			corpo.distancia_coleira = maxf(float(corpo.distancia_coleira), LEK_ANDARILHO_SOME + 10.0)
		if corpo.has_method("cacar_ja"):
			corpo.cacar_ja()
	tipo["andarilho"] = _rng.randf_range(LEK_ANDARILHO.x, LEK_ANDARILHO.y) * _ritmo_lek
	return true


## Lá na frente, no rumo em que ele anda (parado, pra onde a câmera olha),
## num leque de ±35°: na rua, no nível dele, longe dos outros e fora da tela
## ou além de `onscreen_ok_beyond`.
func _ponto_do_andarilho(ppos: Vector3, cam: Camera3D) -> Vector3:
	var frente := Vector3.ZERO
	if _player is CharacterBody3D:
		frente = (_player as CharacterBody3D).velocity
	frente.y = 0.0
	if frente.length() < 0.6 and cam != null:
		frente = -cam.global_basis.z
		frente.y = 0.0
	frente = frente.normalized() if frente.length() > 0.01 else Vector3.FORWARD
	var map := get_world_3d().navigation_map
	var tem_nav := NavigationServer3D.map_get_iteration_id(map) > 0 \
		and not NavigationServer3D.map_get_regions(map).is_empty()
	for _i in spawn_tries:
		var dir := frente.rotated(Vector3.UP, deg_to_rad(_rng.randf_range(-35.0, 35.0)))
		var cand := ppos + dir * _rng.randf_range(LEK_ANDARILHO_DIST.x, LEK_ANDARILHO_DIST.y)
		var pos := _encaixa_no_chao(cand, map, tem_nav)
		if pos == NO_SPOT or absf(pos.y - ppos.y) > max_height_diff:
			continue
		if ShadowRoads.has_map() and not ShadowRoads.is_road(pos):
			continue
		if ppos.distance_to(pos) < onscreen_ok_beyond and not _fora_da_tela(cam, pos):
			continue
		if _perto_demais_de_outro(pos):
			continue
		return pos
	return NO_SPOT


## Um ponto PERTO e fora da camera pro lekroso: pros lados e um pouco a'
## frente de pra onde a camera olha (o Maycow anda pra la' e passa por ele);
## sem lugar ali, atras. Mesmas regras do resto: chao, rua, nivel, espaco.
func _ponto_do_lekroso(ppos: Vector3, cam: Camera3D) -> Vector3:
	var frente := Vector3.FORWARD
	if cam:
		frente = -cam.global_basis.z
	frente.y = 0.0
	frente = frente.normalized() if frente.length() > 0.01 else Vector3.FORWARD
	var map := get_world_3d().navigation_map
	var tem_nav := NavigationServer3D.map_get_iteration_id(map) > 0 \
		and not NavigationServer3D.map_get_regions(map).is_empty()
	for faixa in [Vector2(50.0, 115.0), Vector2(115.0, 180.0)]:
		for _i in spawn_tries:
			var lado := 1.0 if _rng.randf() < 0.5 else -1.0
			var ang := deg_to_rad(_rng.randf_range(faixa.x, faixa.y)) * lado
			var dist := _rng.randf_range(LEK_ANEL.x, LEK_ANEL.y)
			var cand := ppos + frente.rotated(Vector3.UP, ang) * dist
			var pos := _encaixa_no_chao(cand, map, tem_nav)
			if pos == NO_SPOT or absf(pos.y - ppos.y) > max_height_diff:
				continue
			if ShadowRoads.has_map() and not ShadowRoads.is_road(pos):
				continue
			if not _fora_da_tela(cam, pos):
				continue
			if _perto_demais_de_outro(pos):
				continue
			return pos
	return NO_SPOT


## As cenas de inimigo sao um Node3D de embrulho com o CharacterBody3D "enemy"
## dentro; e o corpo que anda, leva dano e entra no grupo "enemies".
func _acha_corpo(raiz: Node3D) -> Node3D:
	if raiz is CharacterBody3D:
		return raiz
	for c in raiz.get_children():
		if c is CharacterBody3D:
			return c as CharacterBody3D
	return null


## Sorteia um ponto no anel ao redor do jogador que esteja no chao, na rua,
## longe dos outros inimigos e fora do campo de visao. NO_SPOT se nao achar
## nada bom neste tick — melhor esperar do que fazer um zumbi brotar na frente
## da camera.
func _sorteia_ponto(ppos: Vector3, cam: Camera3D) -> Vector3:
	var map := get_world_3d().navigation_map
	var tem_nav := NavigationServer3D.map_get_iteration_id(map) > 0 \
		and not NavigationServer3D.map_get_regions(map).is_empty()

	for _i in spawn_tries:
		var ang := _rng.randf() * TAU
		var dist := _rng.randf_range(spawn_ring_min, spawn_ring_max)
		var cand := ppos + Vector3(cos(ang) * dist, 0.0, sin(ang) * dist)

		var pos := _encaixa_no_chao(cand, map, tem_nav)
		if pos == NO_SPOT:
			continue
		# telhado, laje ou fundo de buraco: longe demais do nivel do jogador
		if absf(pos.y - ppos.y) > max_height_diff:
			continue
		# na rua: dentro de um predio o inimigo nasceria preso na parede
		if ShadowRoads.has_map() and not ShadowRoads.is_road(pos):
			continue

		var real_d := ppos.distance_to(pos)
		if real_d < spawn_ring_min or real_d > spawn_ring_max:
			continue
		if avoid_camera and real_d < onscreen_ok_beyond and not _fora_da_tela(cam, pos):
			continue
		if _perto_demais_de_outro(pos):
			continue
		return pos
	return NO_SPOT


## Encaixa o candidato no chao. Prefere o navmesh, onde o ponto e andavel por
## construcao. Na stage_1 o navmesh nao cobre a cidade (fica a ~200 m de onde
## se joga), entao o normal e cair no raycast contra a camada 2.
func _encaixa_no_chao(cand: Vector3, map: RID, tem_nav: bool) -> Vector3:
	if tem_nav:
		var snapped := NavigationServer3D.map_get_closest_point(map, cand)
		if Vector2(snapped.x - cand.x, snapped.z - cand.z).length() <= nav_snap_tolerance:
			return snapped
		if not _warned_no_nav:
			_warned_no_nav = true
			push_warning("EnemySpawner: navmesh nao cobre esta area; usando o chao fisico.")
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(cand + Vector3.UP * 40.0, cand + Vector3.DOWN * 40.0, ground_mask)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return NO_SPOT

	# O raio vem de 40 m acima e para no PRIMEIRO corpo — e telhado tambem e
	# chao fisico. Sem esta conferencia contra a altura do asfalto, inimigo
	# nascia em cima das casas.
	var p: Vector3 = hit["position"]
	if not ShadowRoads.esta_no_nivel_da_rua(p):
		return NO_SPOT
	return p


func _perto_demais_de_outro(pos: Vector3) -> bool:
	for reg in _spawned:
		var corpo = reg["corpo"]
		if is_instance_valid(corpo) and corpo.global_position.distance_to(pos) < min_spacing:
			return true
	return false


## Fora do campo de visao. Mede na altura do peito: um ponto no chao pode cair
## logo abaixo da borda da tela enquanto o corpo ainda aparece.
func _fora_da_tela(cam: Camera3D, pos: Vector3) -> bool:
	if cam == null:
		return true
	return not cam.is_position_in_frustum(pos + Vector3.UP * 1.0)


func _acha_player() -> Node3D:
	var p := get_tree().get_first_node_in_group("player")
	if p is Node3D:
		return p as Node3D
	var scene := get_tree().current_scene
	if scene != null:
		var byname := scene.find_child("player", true, false)
		if byname is Node3D:
			return byname as Node3D
	return null


# ------------------------------------------------------------------ api

## Quantos inimigos deste spawner estao vivos agora.
func active_count() -> int:
	return _vivos()


## A briga acabou (ver `RESPIRO_POS_BATALHA`). Chamado sozinho quando o
## ultimo inimigo da rua morre e, pelo grupo, na volta da arena
## (`player_amulet.play_return_from_arena_effect`).
func respiro_pos_batalha() -> void:
	var espera := _rng.randf_range(RESPIRO_POS_BATALHA.x, RESPIRO_POS_BATALHA.y) * _ritmo
	for tipo in _tipos:
		if tipo["nome"] == "lekroso":
			tipo["cooldown"] = maxf(float(tipo["cooldown"]), _rng.randf_range(RESPIRO_LEKROSO.x, RESPIRO_LEKROSO.y) * _ritmo_lek)
			tipo["andarilho"] = maxf(float(tipo.get("andarilho", 0.0)), float(tipo["cooldown"]) + 6.0)
		else:
			tipo["cooldown"] = maxf(float(tipo["cooldown"]), espera * _rng.randf_range(1.0, 1.25))
	# a seca não força o próximo raio antes do fim do respiro, mas vence logo
	# depois dele (2026-12-07: "os do raio poderiam ser mais frequentes" — antes
	# ela só começava a contar no fim do respiro e o próximo demorava o dobro)
	_seca_limite = _rng.randf_range(SECA_FAIXA.x, SECA_FAIXA.y) * _ritmo
	_seca = _seca_limite - espera * 1.15
	if debug_log:
		print("EnemySpawner: respiro pos-batalha de ", int(espera), " s.")


## Apaga todos os que ainda estao aqui e segura os proximos por `pausa`
## segundos. Util antes de uma cutscene.
func clear_all(pausa := 0.0) -> void:
	for reg in _spawned:
		_libera(reg["raiz"], reg["corpo"])
	_spawned.clear()
	for tipo in _tipos:
		tipo["cooldown"] = maxf(float(tipo["cooldown"]), pausa)
