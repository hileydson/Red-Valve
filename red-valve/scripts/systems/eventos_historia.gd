extends Node

## OS EVENTOS DA HISTÓRIA — o que já aconteceu, e o que depende do quê.
##
## Autoload `Eventos`. Todo acontecimento que muda o que o jogo deixa fazer
## (um lugar que abre, uma cutscene que já passou, um chefe que morreu) mora no
## CATALOGO abaixo, com o capítulo dele e a lista do que precisa ter acontecido
## ANTES. Um evento só se conclui com as dependências cumpridas: é isso que
## impede, por exemplo, a escola de virar a versão escura sem o Maycow ter
## falado com ninguém lá dentro — e é o que um ajuste futuro tem de respeitar.
##
##     Eventos.feito(Eventos.CAP1_DIARIO_JIMMY)
##     Eventos.concluir(Eventos.CAP1_DIARIO_JIMMY)     # grava o save
##     Eventos.local_aberto("escola")
##     tr(Eventos.objetivo_atual())
##
## ==========================================================================
## ONDE O ESTADO MORA
##
## Os eventos novos ficam em `SaveManager.eventos_concluidos` (uma lista de
## ids, gravada no save). Os que já existiam antes deste controle continuam nas
## variáveis de sempre — `prolog_finished`, `tutorial_amuleto_visto`,
## `igreja_destrancada`... — e aqui são só LIDOS e ESCRITOS por elas (ver
## `_legado_ler`/`_legado_escrever`). Assim nenhum save antigo perde nada e
## nenhum script antigo precisa mudar para continuar funcionando.
##
## ==========================================================================
## A ABA "DEBUG EVENTOS"
##
## O debug usa `forcar(id, valor)`, e não `concluir`: ligar um evento liga
## antes tudo o que ele exige; desligar desliga junto tudo o que dependia dele.
## O save fica sempre coerente — nunca existe "escola escura" sem "falou do
## Jonny", nem "falou do Jonny" sem "leu o diário".
##
## ==========================================================================
## OS PODERES DA COGBLADE
##
## O círculo que abre segurando o botão da cogblade só mostra os poderes já
## LIBERADOS (`SaveManager.poderes_cogblade`); o jogo começa sem nenhum e o
## círculo abre vazio. Cada poder é liberado por um momento da história —
## `CAP1_AURA_AMULETO` (a aura no altar do inferno 4) libera o arremesso,
## `CAP3_PODER_CUT` (a chama vermelha no púlpito do cemitério) libera o corte,
## `CAP4_PODER_SLAIN` (a chama branca no começo do inferno 3) o mergulho e
## `CAP5_PODER_FIRE_CROSS` (a chama amarela no começo do inferno 1) o X de fogo
## — e o debug liga e desliga cada um com `forcar_poder`.

signal mudou(id: String, feito: bool)
signal poder_mudou(id: String, liberado: bool)

const PROLOGO := 0
const CAPITULO_1 := 1
const CAPITULO_2 := 2
const CAPITULO_3 := 3
const CAPITULO_4 := 4
const CAPITULO_5 := 5

# --- Prólogo (estado nas variáveis antigas) ---------------------------------
const PROLOGO_TELEFONE := "prologo_telefone"
const PROLOGO_INTRO_CIDADE := "prologo_intro_cidade"
const PROLOGO_ARENA_INTRO := "prologo_arena_intro"
const PROLOGO_CONCLUIDO := "prologo_concluido"

# --- Capítulo 1 — O Amuleto ---------------------------------------------------
const CAP1_TUTORIAL_AMULETO := "cap1_tutorial_amuleto"
## Leu o diário em cima da mesa da casa do Jimmy. Abre a escola.
const CAP1_DIARIO_JIMMY := "cap1_diario_jimmy"
## Entrou na escola (versão clara, 18 h) e viu a cutscene dos adultos.
const CAP1_ESCOLA_ADULTOS := "cap1_escola_adultos"
## Falou com a professora da sala 107: a Dona Nice já levou o Jonny.
const CAP1_FALOU_DO_JONNY := "cap1_falou_do_jonny"
## A cutscene da quadra: o raio da Dona Nice transforma a escola na versão
## escura e o Grizzolito aparece.
const CAP1_ESCOLA_TRANSFORMADA := "cap1_escola_transformada"
## O Grizzolito morreu (na arena, na terceira forma).
const CAP1_GRIZZOLITO_DERROTADO := "cap1_grizzolito_derrotado"
## O portão da rua se fechou na cara dele; o mapa da escola zerou.
const CAP1_ESCOLA_PRESA := "cap1_escola_presa"
## A primeira travessia da red valve do porão (automática) até o inferno 4.
const CAP1_RED_VALVE := "cap1_red_valve"
## Pegou a aura do amuleto no altar do começo do inferno 4: o amuleto ganha a
## aura roxa e a cogblade, o primeiro poder (o arremesso).
const CAP1_AURA_AMULETO := "cap1_aura_amuleto"
## Viu a cutscene do mirante no topo do inferno 4 (a vista do grande inferno e
## a gárgula voando sobre a cratera). Só passa uma vez.
const CAP1_INFERNO_4_MIRANTE := "cap1_inferno_4_mirante"
## Chegou no fim do inferno 4 e o portal não o quis: ainda é fraco demais.
const CAP1_INFERNO_4_LIMITE := "cap1_inferno_4_limite"
## Destrancou por dentro o portão do pátio (estado em
## `GlobalEvents.escola_portao_destrancado`).
const CAP1_PORTAO_PATIO := "cap1_portao_patio"
## Saiu da escola: começa o Capítulo 2.
const CAP1_CONCLUIDO := "cap1_concluido"

# --- Capítulo 2 — Dona Nice ---------------------------------------------------
## A cutscene da praça: o Maycow vê a Dona Nice entrando na igreja de mão dada
## com o Jonny. Só passa uma vez; daí em diante a casa dela abre.
const CAP2_NICE_ENTRA_IGREJA := "cap2_nice_entra_igreja"
## Leu a carta em cima da laje do cômodo do ritual, na casa dela.
const CAP2_CARTA_NICE := "cap2_carta_nice"
## Usou a chave reserva na porta da igreja (estado em
## `SaveManager.igreja_destrancada`).
const CAP2_IGREJA_DESTRANCADA := "cap2_igreja_destrancada"
## A Dona Nice morreu na igreja (estado em `SaveManager.evento_dona_nice` >= 3).
## Abre o hospital.
const CAP2_DONA_NICE_DERROTADA := "cap2_dona_nice_derrotada"
## O Jonny ficou na maca da cirurgia do hospital (claro); o hospital vira o
## escuro (estado em `SaveManager.evento_dona_nice` == 6).
const CAP2_JONNY_NA_MACA := "cap2_jonny_na_maca"
## A Drizzi Wisny falou com o Maycow (a cutscene do fundo preto).
const CAP2_DRIZZI := "cap2_drizzi"
## Saiu do hospital escuro: começa o Capítulo 3.
const CAP2_CONCLUIDO := "cap2_concluido"

# --- Capítulo 3 — O Cemitério -------------------------------------------------
## Chegou no `floresta_local` (a beira da mata a leste da cidade) e viu a cena
## dele andando no meio das árvores. Daí em diante a floresta o prende: só sai
## pelo `cemiterio_local`.
const CAP3_FLORESTA := "cap3_floresta"
## Atravessou a floresta e chegou no cemitério.
const CAP3_CEMITERIO := "cap3_cemiterio"
## A cena da capela: a Drizzi acusa o Maycow, come terra e volta do chão como
## monstro. Começa a luta.
const CAP3_DRIZZI_ENCONTRO := "cap3_drizzi_encontro"
## A Drizzi monstro caiu (15% do sangue), voltou a ser gente e ouviu a verdade
## sobre a Dona Nice nos braços do Maycow. Ela se desfaz no ar.
const CAP3_DRIZZI_DERROTADA := "cap3_drizzi_derrotada"
## Pegou a chama vermelha do púlpito do pentagrama: o Cogblade Cut.
const CAP3_PODER_CUT := "cap3_poder_cut"
## Saiu do cemitério pelo portão: começa o Capítulo 4.
const CAP3_CONCLUIDO := "cap3_concluido"

# --- Capítulo 4 — Além da Vida ------------------------------------------------
## Pagou os iron rusks do portal do fim do inferno 4: ele passa a levar ao
## começo do inferno 3 (e o do começo do 3 volta pra ele).
const CAP4_PORTAL_INFERNO_4 := "cap4_portal_inferno_4"
## Pagou os iron rusks do portal do fim do inferno 3: ele passa a levar à
## arena 2.
const CAP4_PORTAL_INFERNO_3 := "cap4_portal_inferno_3"
## Venceu a luta da arena 2 (o lugar do chefe que ainda não existe) e viu o
## Maycow queimar com o amuleto na mão. O save já aponta pra igreja.
const CAP4_ARENA_2 := "cap4_arena_2"
## Pegou a chama branca do púlpito do começo do inferno 3: o Cogblade Slain.
## Fica no caminho, mas não segura a história (dá pra passar sem pegar).
const CAP4_PODER_SLAIN := "cap4_poder_slain"
## Acordou no pentagrama da igreja (os flashes da Dona Nice): começa o
## Capítulo 5.
const CAP4_CONCLUIDO := "cap4_concluido"

# --- Capítulo 5 — O Pastor ----------------------------------------------------
## Saiu da igreja depois de acordar nela. Até aqui ele não corre, a estamina
## não volta e o jogo não dá orientação nenhuma.
const CAP5_SAIU_IGREJA := "cap5_saiu_igreja"
## Do lado de fora da igreja, na chuva: o Maycow quebra o amuleto no chão e o
## braço esquerdo pega fogo (`cutscene_amuleto_quebrado.gd`). Daqui até levar o
## Jimmy ao hospital ele é o Maycow parasita (`maycow_amaldicoado`).
const CAP5_AMALDICOADO := "cap5_amaldicoado"
## A primeira travessia da red valve da oficina (a cena em primeira pessoa,
## a mesma da escola) até o começo do inferno 1.
const CAP5_RED_VALVE_OFICINA := "cap5_red_valve_oficina"
## Pegou a chama amarela do púlpito do começo do inferno 1: o Cogblade Fire
## Cross. Também não segura a história.
const CAP5_PODER_FIRE_CROSS := "cap5_poder_fire_cross"
## Pagou os iron rusks do portal do fim do inferno 1: ele passa a levar ao
## inferno 2.
const CAP5_PORTAL_INFERNO_1 := "cap5_portal_inferno_1"
## Pagou os iron rusks do portal do fim do inferno 2: ele passa a levar à
## arena 3.
const CAP5_PORTAL_INFERNO_2 := "cap5_portal_inferno_2"
## Venceu a luta da arena 3 (o lugar do Pastor, que ainda não existe) e tirou
## o Jimmy da jaula. O save já aponta pra oficina.
const CAP5_JIMMY_RESGATADO := "cap5_jimmy_resgatado"
## Na oficina, o Maycow contou tudo ao Jimmy (os flashes da história). Daí em
## diante é levar o Jimmy até o Jonny, no hospital.
const CAP5_CONVERSA_OFICINA := "cap5_conversa_oficina"
## Abriu a porta da cirurgia com o Jimmy: o reencontro com o Jonny e os
## créditos. Fim do jogo.
const CAP5_FIM := "cap5_fim"

## Quantos iron rusks cada portal selado (Capítulos 4 e 5) pede.
const CUSTO_PORTAL := 60

## A ordem da lista é a ordem da história (e a do debug).
## `rotulo` é a chave do CSV mostrada no debug.
const CATALOGO := [
	{"id": PROLOGO_TELEFONE, "cap": PROLOGO, "rotulo": "DEBUG_EVENT_PHONE_ANSWERED",
		"depende": []},
	{"id": PROLOGO_INTRO_CIDADE, "cap": PROLOGO, "rotulo": "DEBUG_EVENT_STAGE1_INTRO",
		"depende": [PROLOGO_TELEFONE]},
	{"id": PROLOGO_ARENA_INTRO, "cap": PROLOGO, "rotulo": "DEBUG_EVENT_BATTLEFIELD1_INTRO",
		"depende": [PROLOGO_INTRO_CIDADE]},
	{"id": PROLOGO_CONCLUIDO, "cap": PROLOGO, "rotulo": "DEBUG_EVENT_PROLOG_FINISHED",
		"depende": [PROLOGO_ARENA_INTRO]},

	{"id": CAP1_TUTORIAL_AMULETO, "cap": CAPITULO_1, "rotulo": "DEBUG_EVENT_AMULETO_TUTORIAL",
		"depende": [PROLOGO_CONCLUIDO]},
	{"id": CAP1_DIARIO_JIMMY, "cap": CAPITULO_1, "rotulo": "DEBUG_EVT_CAP1_DIARIO",
		"depende": [PROLOGO_CONCLUIDO]},
	{"id": CAP1_ESCOLA_ADULTOS, "cap": CAPITULO_1, "rotulo": "DEBUG_EVT_CAP1_ADULTOS",
		"depende": [CAP1_DIARIO_JIMMY]},
	{"id": CAP1_FALOU_DO_JONNY, "cap": CAPITULO_1, "rotulo": "DEBUG_EVT_CAP1_FALOU_JONNY",
		"depende": [CAP1_ESCOLA_ADULTOS]},
	{"id": CAP1_ESCOLA_TRANSFORMADA, "cap": CAPITULO_1, "rotulo": "DEBUG_EVT_CAP1_TRANSFORMADA",
		"depende": [CAP1_FALOU_DO_JONNY]},
	{"id": CAP1_GRIZZOLITO_DERROTADO, "cap": CAPITULO_1, "rotulo": "DEBUG_EVT_CAP1_GRIZZOLITO",
		"depende": [CAP1_ESCOLA_TRANSFORMADA]},
	{"id": CAP1_ESCOLA_PRESA, "cap": CAPITULO_1, "rotulo": "DEBUG_EVT_CAP1_PRESA",
		"depende": [CAP1_GRIZZOLITO_DERROTADO]},
	{"id": CAP1_RED_VALVE, "cap": CAPITULO_1, "rotulo": "DEBUG_EVT_CAP1_RED_VALVE",
		"depende": [CAP1_ESCOLA_PRESA]},
	{"id": CAP1_AURA_AMULETO, "cap": CAPITULO_1, "rotulo": "DEBUG_EVT_CAP1_AURA_AMULETO",
		"depende": [CAP1_RED_VALVE]},
	{"id": CAP1_INFERNO_4_MIRANTE, "cap": CAPITULO_1, "rotulo": "DEBUG_EVT_CAP1_MIRANTE",
		"depende": [CAP1_RED_VALVE]},
	{"id": CAP1_INFERNO_4_LIMITE, "cap": CAPITULO_1, "rotulo": "DEBUG_EVT_CAP1_INFERNO_4",
		"depende": [CAP1_RED_VALVE]},
	{"id": CAP1_PORTAO_PATIO, "cap": CAPITULO_1, "rotulo": "DEBUG_EVENT_ESCOLA_PORTAO",
		"depende": [CAP1_RED_VALVE]},
	{"id": CAP1_CONCLUIDO, "cap": CAPITULO_1, "rotulo": "DEBUG_EVT_CAP1_CONCLUIDO",
		"depende": [CAP1_PORTAO_PATIO]},

	{"id": CAP2_NICE_ENTRA_IGREJA, "cap": CAPITULO_2, "rotulo": "DEBUG_EVT_CAP2_NICE_IGREJA",
		"depende": [CAP1_CONCLUIDO]},
	{"id": CAP2_CARTA_NICE, "cap": CAPITULO_2, "rotulo": "DEBUG_EVT_CAP2_CARTA",
		"depende": [CAP2_NICE_ENTRA_IGREJA]},
	{"id": CAP2_IGREJA_DESTRANCADA, "cap": CAPITULO_2, "rotulo": "DEBUG_EVENT_IGREJA_DESTRANCADA",
		"depende": [CAP2_NICE_ENTRA_IGREJA]},
	{"id": CAP2_DONA_NICE_DERROTADA, "cap": CAPITULO_2, "rotulo": "DEBUG_EVT_CAP2_NICE_MORTA",
		"depende": [CAP2_IGREJA_DESTRANCADA]},
	{"id": CAP2_JONNY_NA_MACA, "cap": CAPITULO_2, "rotulo": "DEBUG_EVT_CAP2_MACA",
		"depende": [CAP2_DONA_NICE_DERROTADA]},
	{"id": CAP2_DRIZZI, "cap": CAPITULO_2, "rotulo": "DEBUG_EVT_CAP2_DRIZZI",
		"depende": [CAP2_JONNY_NA_MACA]},
	{"id": CAP2_CONCLUIDO, "cap": CAPITULO_2, "rotulo": "DEBUG_EVT_CAP2_CONCLUIDO",
		"depende": [CAP2_DRIZZI]},

	{"id": CAP3_FLORESTA, "cap": CAPITULO_3, "rotulo": "DEBUG_EVT_CAP3_FLORESTA",
		"depende": [CAP2_CONCLUIDO]},
	{"id": CAP3_CEMITERIO, "cap": CAPITULO_3, "rotulo": "DEBUG_EVT_CAP3_CEMITERIO",
		"depende": [CAP3_FLORESTA]},
	{"id": CAP3_DRIZZI_ENCONTRO, "cap": CAPITULO_3, "rotulo": "DEBUG_EVT_CAP3_ENCONTRO",
		"depende": [CAP3_CEMITERIO]},
	{"id": CAP3_DRIZZI_DERROTADA, "cap": CAPITULO_3, "rotulo": "DEBUG_EVT_CAP3_DRIZZI",
		"depende": [CAP3_DRIZZI_ENCONTRO]},
	{"id": CAP3_PODER_CUT, "cap": CAPITULO_3, "rotulo": "DEBUG_EVT_CAP3_PODER_CUT",
		"depende": [CAP3_DRIZZI_DERROTADA]},
	{"id": CAP3_CONCLUIDO, "cap": CAPITULO_3, "rotulo": "DEBUG_EVT_CAP3_CONCLUIDO",
		"depende": [CAP3_PODER_CUT]},

	{"id": CAP4_PORTAL_INFERNO_4, "cap": CAPITULO_4, "rotulo": "DEBUG_EVT_CAP4_PORTAL_INF4",
		"depende": [CAP3_CONCLUIDO]},
	{"id": CAP4_PORTAL_INFERNO_3, "cap": CAPITULO_4, "rotulo": "DEBUG_EVT_CAP4_PORTAL_INF3",
		"depende": [CAP4_PORTAL_INFERNO_4]},
	{"id": CAP4_PODER_SLAIN, "cap": CAPITULO_4, "rotulo": "DEBUG_EVT_CAP4_PODER_SLAIN",
		"depende": [CAP4_PORTAL_INFERNO_4]},
	{"id": CAP4_ARENA_2, "cap": CAPITULO_4, "rotulo": "DEBUG_EVT_CAP4_ARENA_2",
		"depende": [CAP4_PORTAL_INFERNO_3]},
	{"id": CAP4_CONCLUIDO, "cap": CAPITULO_4, "rotulo": "DEBUG_EVT_CAP4_CONCLUIDO",
		"depende": [CAP4_ARENA_2]},

	{"id": CAP5_SAIU_IGREJA, "cap": CAPITULO_5, "rotulo": "DEBUG_EVT_CAP5_SAIU_IGREJA",
		"depende": [CAP4_CONCLUIDO]},
	{"id": CAP5_AMALDICOADO, "cap": CAPITULO_5, "rotulo": "DEBUG_EVT_CAP5_AMALDICOADO",
		"depende": [CAP5_SAIU_IGREJA]},
	{"id": CAP5_RED_VALVE_OFICINA, "cap": CAPITULO_5, "rotulo": "DEBUG_EVT_CAP5_RED_VALVE",
		"depende": [CAP5_SAIU_IGREJA]},
	{"id": CAP5_PODER_FIRE_CROSS, "cap": CAPITULO_5, "rotulo": "DEBUG_EVT_CAP5_PODER_FIRE_CROSS",
		"depende": [CAP5_RED_VALVE_OFICINA]},
	{"id": CAP5_PORTAL_INFERNO_1, "cap": CAPITULO_5, "rotulo": "DEBUG_EVT_CAP5_PORTAL_INF1",
		"depende": [CAP5_RED_VALVE_OFICINA]},
	{"id": CAP5_PORTAL_INFERNO_2, "cap": CAPITULO_5, "rotulo": "DEBUG_EVT_CAP5_PORTAL_INF2",
		"depende": [CAP5_PORTAL_INFERNO_1]},
	{"id": CAP5_JIMMY_RESGATADO, "cap": CAPITULO_5, "rotulo": "DEBUG_EVT_CAP5_JIMMY",
		"depende": [CAP5_PORTAL_INFERNO_2]},
	{"id": CAP5_CONVERSA_OFICINA, "cap": CAPITULO_5, "rotulo": "DEBUG_EVT_CAP5_CONVERSA",
		"depende": [CAP5_JIMMY_RESGATADO]},
	{"id": CAP5_FIM, "cap": CAPITULO_5, "rotulo": "DEBUG_EVT_CAP5_FIM",
		"depende": [CAP5_CONVERSA_OFICINA]},
]

## Os poderes da cogblade, na ordem do círculo (o primeiro fica no topo).
## `rotulo` é o nome do poder no CSV (o mesmo nas duas línguas).
const PODER_THROWN := "thrown"
const PODER_SLAIN := "slain"
const PODER_CUT := "cut"
const PODER_FIRE_CROSS := "fire_cross"
const PODERES_COGBLADE := [
	{"id": PODER_THROWN, "rotulo": "COGBLADE_PODER_THROWN"},
	{"id": PODER_SLAIN, "rotulo": "COGBLADE_PODER_SLAIN"},
	{"id": PODER_CUT, "rotulo": "COGBLADE_PODER_CUT"},
	{"id": PODER_FIRE_CROSS, "rotulo": "COGBLADE_PODER_FIRE_CROSS"},
]
## O evento que libera cada poder (os que ainda não têm momento na história
## ficam de fora até ganhar um).
const EVENTO_DO_PODER := {
	PODER_THROWN: CAP1_AURA_AMULETO,
	PODER_SLAIN: CAP4_PODER_SLAIN,
	PODER_CUT: CAP3_PODER_CUT,
	PODER_FIRE_CROSS: CAP5_PODER_FIRE_CROSS,
}

## Rótulo de cada capítulo no debug.
const TITULOS_CAPITULO := {
	PROLOGO: "TXT_PROLOGUE",
	CAPITULO_1: "TXT_CHAPTER_1",
	CAPITULO_2: "TXT_CHAPTER_2",
	CAPITULO_3: "TXT_CHAPTER_3",
	CAPITULO_4: "TXT_CHAPTER_4",
	CAPITULO_5: "TXT_CHAPTER_5",
}

## Os lugares da cidade com porta. O que cada um precisa para abrir está em
## `local_aberto`; o aviso de trancado, em `aviso_local_fechado`.
const LOCAIS := ["casa_maycow", "casa_jimmy", "escola", "igreja", "hospital", "casa_nice", "oficina"]


# ==============================================================================
# CONSULTA
# ==============================================================================

func feito(id: String) -> bool:
	var legado = _legado_ler(id)
	if legado != null:
		return bool(legado)
	return SaveManager.eventos_concluidos.has(id)


## Pode acontecer agora? (ainda não aconteceu e tudo o que ele exige, sim)
func pode(id: String) -> bool:
	if feito(id):
		return false
	for dep in dependencias(id):
		if not feito(dep):
			return false
	return true


func dependencias(id: String) -> Array:
	var e := _evento(id)
	return e.get("depende", []) if not e.is_empty() else []


func do_capitulo(cap: int) -> Array:
	var out: Array = []
	for e in CATALOGO:
		if int(e["cap"]) == cap:
			out.append(String(e["id"]))
	return out


func rotulo(id: String) -> String:
	return String(_evento(id).get("rotulo", id))


## 0 prólogo, 1 Capítulo 1, 2 Capítulo 2...
func capitulo_atual() -> int:
	if not (feito(PROLOGO_CONCLUIDO) or GlobalEvents.entering_chapter_1):
		return PROLOGO
	if not feito(CAP1_CONCLUIDO):
		return CAPITULO_1
	if not feito(CAP2_CONCLUIDO):
		return CAPITULO_2
	if not feito(CAP3_CONCLUIDO):
		return CAPITULO_3
	if not feito(CAP4_CONCLUIDO):
		return CAPITULO_4
	return CAPITULO_5


# ==============================================================================
# MUDANÇA
# ==============================================================================

## O jogo concluindo um evento. Recusa (e avisa no log) se faltar alguma
## dependência — é o que segura a ordem da história no lugar.
func concluir(id: String, gravar: bool = true) -> bool:
	if _evento(id).is_empty():
		push_warning("Eventos: evento desconhecido '%s'" % id)
		return false
	if feito(id):
		return false
	for dep in dependencias(id):
		if not feito(dep):
			push_warning("Eventos: '%s' exige '%s' antes" % [id, dep])
			return false
	_escrever(id, true)
	if gravar:
		SaveManager.save_game()
	return true


## Só pro debug: liga levando junto as dependências, ou desliga levando junto
## quem dependia dele. Grava no fim.
func forcar(id: String, valor: bool) -> void:
	if valor:
		_ligar_com_dependencias(id)
	else:
		_desligar_com_dependentes(id)
	SaveManager.save_game("", false)


func _ligar_com_dependencias(id: String) -> void:
	for dep in dependencias(id):
		_ligar_com_dependencias(dep)
	if not feito(id):
		_escrever(id, true)


func _desligar_com_dependentes(id: String) -> void:
	for e in CATALOGO:
		if (e["depende"] as Array).has(id):
			_desligar_com_dependentes(String(e["id"]))
	if feito(id):
		_escrever(id, false)


func _escrever(id: String, valor: bool) -> void:
	if not _legado_escrever(id, valor):
		if valor:
			if not SaveManager.eventos_concluidos.has(id):
				SaveManager.eventos_concluidos.append(id)
		else:
			SaveManager.eventos_concluidos.erase(id)
	# o poder que este evento libera vai e volta junto com ele
	for poder in EVENTO_DO_PODER:
		if EVENTO_DO_PODER[poder] == id:
			_escrever_poder(poder, valor)
	mudou.emit(id, valor)


func _evento(id: String) -> Dictionary:
	for e in CATALOGO:
		if e["id"] == id:
			return e
	return {}


# ==============================================================================
# OS PODERES DA COGBLADE
# ==============================================================================

func poder_liberado(id: String) -> bool:
	return SaveManager.poderes_cogblade.has(id)


## Os ids liberados, na ordem do círculo.
func poderes_liberados() -> Array:
	var out: Array = []
	for p in PODERES_COGBLADE:
		if poder_liberado(String(p["id"])):
			out.append(String(p["id"]))
	return out


func rotulo_poder(id: String) -> String:
	for p in PODERES_COGBLADE:
		if p["id"] == id:
			return String(p["rotulo"])
	return id


## Só pro debug: liga ou desliga um poder e grava. (O jogo libera os poderes
## pelos eventos de `EVENTO_DO_PODER`.)
func forcar_poder(id: String, valor: bool) -> void:
	_escrever_poder(id, valor)
	SaveManager.save_game("", false)


func _escrever_poder(id: String, valor: bool) -> void:
	if valor and not SaveManager.poderes_cogblade.has(id):
		SaveManager.poderes_cogblade.append(id)
	elif not valor:
		SaveManager.poderes_cogblade.erase(id)
	poder_mudou.emit(id, valor)


## O amuleto já tem a aura roxa (a do altar do inferno 4)?
func amuleto_com_aura() -> bool:
	return feito(CAP1_AURA_AMULETO)


# ==============================================================================
# OS EVENTOS QUE JÁ EXISTIAM (estado nas variáveis de antes)
# ==============================================================================

## null = o evento é novo e mora em `eventos_concluidos`.
func _legado_ler(id: String) -> Variant:
	match id:
		PROLOGO_TELEFONE:
			return SaveManager.tem_arquivo("telefonema_dona_nice")
		PROLOGO_INTRO_CIDADE:
			return SaveManager.stage_1_intro_played
		PROLOGO_ARENA_INTRO:
			return SaveManager.battlefield_1_intro_played
		PROLOGO_CONCLUIDO:
			return SaveManager.prolog_finished
		CAP1_TUTORIAL_AMULETO:
			return SaveManager.tutorial_amuleto_visto
		CAP1_PORTAO_PATIO:
			return GlobalEvents.escola_portao_destrancado
		CAP2_NICE_ENTRA_IGREJA:
			# save de antes desta cena com a igreja já aberta (ou a luta já
			# começada) não volta pra praça: pra ele, ela já entrou
			return SaveManager.eventos_concluidos.has(id) or SaveManager.igreja_aberta()
		CAP2_IGREJA_DESTRANCADA:
			return SaveManager.igreja_destrancada
		CAP2_DONA_NICE_DERROTADA:
			return SaveManager.evento_dona_nice >= 3
		CAP2_JONNY_NA_MACA:
			return SaveManager.evento_dona_nice == 6
	return null


func _legado_escrever(id: String, valor: bool) -> bool:
	match id:
		PROLOGO_TELEFONE:
			if valor:
				if not SaveManager.arquivos_desbloqueados.has("telefonema_dona_nice"):
					SaveManager.arquivos_desbloqueados.append("telefonema_dona_nice")
			else:
				SaveManager.arquivos_desbloqueados.erase("telefonema_dona_nice")
		PROLOGO_INTRO_CIDADE:
			SaveManager.stage_1_intro_played = valor
		PROLOGO_ARENA_INTRO:
			SaveManager.battlefield_1_intro_played = valor
		PROLOGO_CONCLUIDO:
			SaveManager.prolog_finished = valor
		CAP1_TUTORIAL_AMULETO:
			SaveManager.tutorial_amuleto_visto = valor
		CAP1_PORTAO_PATIO:
			GlobalEvents.escola_portao_destrancado = valor
		CAP2_IGREJA_DESTRANCADA:
			SaveManager.igreja_destrancada = valor
		CAP2_DONA_NICE_DERROTADA:
			# morta = o Jonny caído na igreja (3); desfeito, tudo volta ao começo
			if valor and SaveManager.evento_dona_nice < 3:
				SaveManager.evento_dona_nice = 3
			elif not valor:
				SaveManager.evento_dona_nice = 0
		CAP2_JONNY_NA_MACA:
			# desfeito, o Jonny volta pro colo (o debug liga o hospital claro)
			if valor:
				SaveManager.evento_dona_nice = 6
				SaveManager.jonny_no_hospital = []
				SaveManager.jonny_deixado_em = ""
			elif SaveManager.evento_dona_nice == 6:
				SaveManager.evento_dona_nice = 4
		_:
			return false
	return true


# ==============================================================================
# O QUE OS EVENTOS LIBERAM
# ==============================================================================

## A porta deste lugar da cidade abre?
##
## No prólogo nada muda (o roteiro de lá já se controla sozinho). No Capítulo 1
## a cidade inteira está fechada, menos a casa do Maycow, a do Jimmy e — depois
## do diário — a escola. No Capítulo 2 a casa da Dona Nice abre depois de ele
## a ver entrando na igreja (e só no Capítulo 2), a igreja continua pedindo a
## chave (ver `SaveManager.igreja_aberta`) e o hospital só abre com ela morta.
## A oficina só reabre no Capítulo 5, enquanto o Jimmy está do outro lado; e
## levando o Jimmy ao Jonny, o único lugar que abre é o hospital.
func local_aberto(local: String) -> bool:
	if local == "oficina":
		return oficina_aberta()
	match capitulo_atual():
		PROLOGO:
			return true
		CAPITULO_1:
			match local:
				"casa_maycow", "casa_jimmy":
					return true
				"escola":
					return feito(CAP1_DIARIO_JIMMY)
			return false
		CAPITULO_2:
			match local:
				"casa_nice", "igreja":
					return feito(CAP2_NICE_ENTRA_IGREJA)
				"hospital":
					return feito(CAP2_DONA_NICE_DERROTADA)
			return true
		CAPITULO_5:
			if levando_jimmy():
				return local == "hospital"
			# fora da igreja, até levar o Jimmy: só o objetivo (a oficina, que
			# já respondeu lá em cima) — o resto da cidade fica pra depois
			if feito(CAP5_SAIU_IGREJA):
				return false
	return local != "casa_nice"


## Capítulo 5 fora da igreja, antes de achar o Jimmy: todo lugar que não é o
## objetivo responde "preciso ir atrás do Jimmy" (porta, floresta).
func atras_do_jimmy() -> bool:
	return capitulo_atual() == CAPITULO_5 and feito(CAP5_SAIU_IGREJA) \
		and not feito(CAP5_CONVERSA_OFICINA)


## A frase de "trancado" deste lugar (chave do CSV), ou "" se ele está aberto.
func aviso_local_fechado(local: String) -> String:
	if local_aberto(local):
		return ""
	# levando o Jimmy: não é que esteja trancado, é que agora só importa o hospital
	if levando_jimmy():
		return "AVISO_CAP5_HOSPITAL"
	if atras_do_jimmy():
		return "AVISO_CAP5_JIMMY"
	match local:
		"escola":
			return "PROMPT_ESCOLA_FECHADA"
		"igreja":
			return "PROMPT_CHURCH_LOCKED"
		"hospital":
			return "PROMPT_HOSPITAL_FECHADO"
		"casa_nice":
			return "PROMPT_CASA_NICE_FECHADA"
	return "PROMPT_LOCAL_FECHADO"


## A escola desta visita: a CLARA (fim de expediente, 18 h, gente andando) até
## o raio da quadra; a ESCURA, a de sempre, dali em diante. Antes do Capítulo 1
## (debug, viagem rápida) ela é a escura, como sempre foi.
func escola_clara() -> bool:
	return capitulo_atual() == CAPITULO_1 and not feito(CAP1_ESCOLA_TRANSFORMADA)


## A luta com o Grizzolito na quadra está valendo (a escola já escureceu e
## ele ainda não morreu)?
func luta_grizzolito() -> bool:
	return feito(CAP1_ESCOLA_TRANSFORMADA) and not feito(CAP1_GRIZZOLITO_DERROTADO)


## O Maycow está preso na escola (do portão fechado até destrancar o do pátio).
func escola_presa() -> bool:
	return feito(CAP1_ESCOLA_PRESA) and not feito(CAP1_PORTAO_PATIO)


## O hospital desta visita: o CLARO (funcionando, gente andando, mapa inteiro)
## da morte da Dona Nice até o Jonny ficar na maca; o ESCURO, o de sempre,
## dali em diante (e fora do Capítulo 2).
func hospital_claro() -> bool:
	return capitulo_atual() == CAPITULO_2 and feito(CAP2_DONA_NICE_DERROTADA) \
		and not feito(CAP2_JONNY_NA_MACA)


## A floresta a leste da cidade (do `floresta_local` ao `cemiterio_local`)
## só existe como passagem do Capítulo 3 em diante.
func floresta_aberta() -> bool:
	return capitulo_atual() >= CAPITULO_3


## Na primeira travessia (Capítulo 3, até chegar no cemitério) a floresta
## prende o Maycow: a volta pelo `floresta_local` não leva à cidade.
func floresta_presa() -> bool:
	return feito(CAP3_FLORESTA) and not feito(CAP3_CEMITERIO)


## A luta com a Drizzi monstro no cemitério está valendo?
func luta_drizzi() -> bool:
	return feito(CAP3_DRIZZI_ENCONTRO) and not feito(CAP3_DRIZZI_DERROTADA)


## Do Capítulo 4 em diante a beira da mata deixa de ser interrogação: os dois
## pontos da floresta ganham nome no mapa (ver `capitulo_3_cidade.gd`).
func floresta_com_nomes() -> bool:
	return capitulo_atual() >= CAPITULO_4


## O portal do fim do inferno 4 está selado (do Capítulo 4 em diante, até
## pagar). No Capítulo 1 ele é o limite da gárgula; no 2 e no 3, o de sempre.
func portal_inferno_4_selado() -> bool:
	return capitulo_atual() >= CAPITULO_4 and not feito(CAP4_PORTAL_INFERNO_4)


## O portal do fim do inferno 3 leva à arena 2: só no Capítulo 4, enquanto a
## luta de lá não acontece. Fora disso ele volta pro porão, como sempre foi.
func inferno_3_leva_a_arena() -> bool:
	return capitulo_atual() == CAPITULO_4 and not feito(CAP4_ARENA_2)


## A luta da arena 2 está valendo (Capítulo 4 e não venceu)? A arena só se
## alcança pelo portal do inferno 3, então chegar nela já é a luta — não exige
## o portal pago (o Debug Travel chega sem passar por ele).
func luta_arena_2() -> bool:
	return capitulo_atual() == CAPITULO_4 and not feito(CAP4_ARENA_2)


## O despertar na igreja ainda vai acontecer (a arena passou e o Capítulo 4
## não fechou): a igreja roda a cena em vez do jogo.
func despertar_na_igreja() -> bool:
	return feito(CAP4_ARENA_2) and not feito(CAP4_CONCLUIDO)


## O começo do Capítulo 5, ainda dentro da igreja: sem corrida, estamina presa
## lá embaixo e nenhuma orientação na tela.
func sem_forcas_na_igreja() -> bool:
	return feito(CAP4_CONCLUIDO) and not feito(CAP5_SAIU_IGREJA)


## A oficina reabre (Capítulo 5, fora da igreja, o Jimmy ainda do outro lado):
## a red valve dela leva ao inferno 1.
func oficina_aberta() -> bool:
	return capitulo_atual() == CAPITULO_5 and feito(CAP5_SAIU_IGREJA) \
		and not feito(CAP5_JIMMY_RESGATADO)


## O caminho do Capítulo 5 até o Jimmy está valendo: o inferno 1 volta pra
## oficina pelo portal do começo e os portais do fim dos infernos 1 e 2 pedem
## iron rusks (o do 1 leva ao 2; o do 2, à arena 3).
func caminho_do_jimmy() -> bool:
	return capitulo_atual() == CAPITULO_5 and not feito(CAP5_JIMMY_RESGATADO)


## O portal do fim deste inferno (o evento do pagamento dele) ainda está
## selado no Capítulo 5?
func portal_do_capitulo_5_selado(evento: String) -> bool:
	return caminho_do_jimmy() and not feito(evento)


## A luta da arena 3 está valendo (Capítulo 5 e o Jimmy ainda na jaula)? Como a
## arena 2 do Capítulo 4, chegar nela já é a luta — o Debug Travel chega sem os
## portais pagos.
func luta_arena_3() -> bool:
	return caminho_do_jimmy()


## A conversa na oficina ainda vai acontecer (o Jimmy saiu da jaula e o Maycow
## ainda não contou nada): a oficina roda a cena em vez do jogo.
func conversa_na_oficina() -> bool:
	return feito(CAP5_JIMMY_RESGATADO) and not feito(CAP5_CONVERSA_OFICINA)


## O fim do Capítulo 5: o Jimmy segue o Maycow da oficina até o Jonny, no
## hospital. A cidade fica sem amuleto (dia claro, gente, nada de monstro nem
## de sombra), todo lugar fechado menos o hospital — que é o claro, o de gente.
## O amuleto quebrado: no Capítulo 5, do lado de fora da igreja até levar o
## Jimmy ao hospital, o Maycow é o parasita e não volta a ser o normal. Toda
## cena que punha `is_maycow_normal = true` pergunta isto antes.
## (2026-12-09) Até o resgate do Jimmy: na oficina, logo depois, ele destrói o
## amuleto e volta ao normal (`cutscene_amuleto_destruido.gd`), e o jogador
## da oficina já nasce o normal (o amaldiçoado da chegada é um dublê).
func maycow_amaldicoado() -> bool:
	return feito(CAP5_AMALDICOADO) and not feito(CAP5_JIMMY_RESGATADO) and not levando_jimmy() \
		and not feito(CAP5_FIM)


## A cena do amuleto quebrado ainda não aconteceu (acabou de sair da igreja).
func amuleto_a_quebrar() -> bool:
	# save antigo que já passou da oficina sem esta cena: não volta pra trás
	return feito(CAP5_SAIU_IGREJA) and not feito(CAP5_AMALDICOADO) \
		and not feito(CAP5_RED_VALVE_OFICINA)


func levando_jimmy() -> bool:
	return feito(CAP5_CONVERSA_OFICINA) and not feito(CAP5_FIM)


## O que fazer agora (chave do CSV), ou "" quando não há objetivo.
func objetivo_atual() -> String:
	match capitulo_atual():
		CAPITULO_1:
			if not feito(CAP1_DIARIO_JIMMY):
				return "OBJ_CAP1_CASA_JIMMY"
			if not feito(CAP1_ESCOLA_ADULTOS):
				return "OBJ_CAP1_IR_ESCOLA"
			if not feito(CAP1_FALOU_DO_JONNY):
				return "OBJ_CAP1_ULTIMA_SALA"
			if not feito(CAP1_ESCOLA_TRANSFORMADA):
				return "OBJ_CAP1_CASA_NICE"
			if not feito(CAP1_GRIZZOLITO_DERROTADO):
				return "OBJ_CAP1_GRIZZOLITO"
			if not feito(CAP1_RED_VALVE):
				return "OBJ_CAP1_SAIR_ESCOLA"
			if not feito(CAP1_PORTAO_PATIO):
				return "OBJ_CAP1_ATRAVESSAR_PORAO"
			return "OBJ_CAP1_SAIR_PELO_PATIO"
		CAPITULO_2:
			if not feito(CAP2_NICE_ENTRA_IGREJA):
				return "OBJ_CAP2_BUSCAR_NICE_JONNY"
			# a chave pode ser usada sem a carta: aberta a igreja, o que vale
			# já é ir atrás dela
			if not feito(CAP2_CARTA_NICE) and not feito(CAP2_IGREJA_DESTRANCADA):
				return "OBJ_CAP2_ENTRAR_IGREJA"
			if not feito(CAP2_DONA_NICE_DERROTADA):
				return "OBJ_CAP2_CONFRONTAR_NICE"
			if not feito(CAP2_JONNY_NA_MACA):
				return "OBJ_LEVAR_JONNY_HOSPITAL"
			if not feito(CAP2_DRIZZI):
				return ""
			return "OBJ_CAP2_SAIR_HOSPITAL"
		CAPITULO_3:
			if not feito(CAP3_FLORESTA):
				return "OBJ_CAP3_CEMITERIO"
			if not feito(CAP3_CEMITERIO):
				return "OBJ_CAP3_ATRAVESSAR_FLORESTA"
			if not feito(CAP3_DRIZZI_ENCONTRO):
				return "OBJ_CAP3_CAPELA"
			if not feito(CAP3_DRIZZI_DERROTADA):
				return "OBJ_CAP3_DRIZZI"
			# a Drizzi derrubou o amuleto: sem ele o púlpito não sobe
			if not SaveManager.amuleto_no_chao.is_empty():
				return "OBJ_CAP3_PEGAR_AMULETO"
			if not feito(CAP3_PODER_CUT):
				return "OBJ_CAP3_PULPITO"
			return "OBJ_CAP3_RED_VALVE_ESCOLA"
		CAPITULO_4:
			# dentro do inferno 4 quem fala é a cena (ver `inferno_4.gd`)
			if not feito(CAP4_PORTAL_INFERNO_4):
				return "OBJ_CAP3_RED_VALVE_ESCOLA"
			if not feito(CAP4_PORTAL_INFERNO_3):
				return "OBJ_CAP4_INFERNO_3"
			if not feito(CAP4_ARENA_2):
				return "OBJ_CAP4_ARENA_2"
			return ""
		CAPITULO_5:
			# acordou na igreja: até sair dela, o drama fica no ar
			if not feito(CAP5_SAIU_IGREJA):
				return ""
			# dentro dos infernos quem fala é a cena (ver `inferno.gd`)
			if not feito(CAP5_PORTAL_INFERNO_1):
				return "OBJ_CAP5_OFICINA"
			if not feito(CAP5_PORTAL_INFERNO_2):
				return "OBJ_CAP5_INFERNO_2"
			if not feito(CAP5_JIMMY_RESGATADO):
				return "OBJ_CAP5_ARENA_3"
			if not feito(CAP5_CONVERSA_OFICINA):
				return ""
			if not feito(CAP5_FIM):
				return "OBJ_CAP5_HOSPITAL"
			return ""
	return ""
