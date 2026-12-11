extends RefCounted

## AS AURAS DAS ARMAS (2026-12-10).
##
## Além da Aura Rubra, o amuleto ganha três auras de magia, cada uma num
## púlpito no fim de um santuário (os mapas que se abrem pelos portais
## pequenos do meio dos infernos 1, 3 e 4):
##
##   fogo  (inferno 1 -> a Forja Afogada)   bala queima: dano extra e o
##                                          inimigo pega fogo uns segundos;
##   gelo  (inferno 4 -> o Poço Gelado)     bala congela: dano extra e o
##                                          inimigo fica lento;
##   luz   (inferno 3 -> a Torre do Raio)   bala eletrifica: dano extra, o
##                                          inimigo trava num choque e o raio
##                                          pula pro vizinho.
##
## Na aba AURAS do menu (`auras_painel.gd`) cada aura que ele já tem pode ser
## posta numa arma que ele já tem (uma aura por arma; pôr numa arma tira da
## outra). Atirando com ela, além do dano da arma, o elemento pega no inimigo
## (`efeito_elemental.gd`).
##
## Estado no save: `SaveManager.auras_obtidas` e `SaveManager.aura_das_armas`
## (arma -> aura). Sem `class_name`: preload deste script.

const EfeitoElemental := preload("res://scripts/effects/efeito_elemental.gd")

const FOGO := "fogo"
const GELO := "gelo"
const LUZ := "luz"
const ORDEM := [FOGO, GELO, LUZ]

const AURAS := {
	FOGO: {"nome": "AURA_FOGO_NOME", "desc": "AURA_FOGO_DESC", "cor": Color(1.0, 0.42, 0.08),
		"miolo": Color(1.0, 0.85, 0.3), "bonus": 0.3},
	GELO: {"nome": "AURA_GELO_NOME", "desc": "AURA_GELO_DESC", "cor": Color(0.35, 0.8, 1.0),
		"miolo": Color(0.85, 0.97, 1.0), "bonus": 0.2},
	LUZ: {"nome": "AURA_LUZ_NOME", "desc": "AURA_LUZ_DESC", "cor": Color(1.0, 0.92, 0.35),
		"miolo": Color(1.0, 1.0, 0.92), "bonus": 0.25},
}

## O nome de cada arma no menu (as mesmas chaves do inventário).
const NOME_DA_ARMA := {"pistol": "ITEM_PISTOL_NAME", "shotgun": "ITEM_SHOTGUN_NAME",
	"mk3": "ITEM_MK3_NAME", "granola": "ITEM_GRANOLA_NAME"}


static func obtida(aura: String) -> bool:
	return SaveManager.auras_obtidas.has(aura)


static func obter(aura: String) -> void:
	if not AURAS.has(aura) or obtida(aura):
		return
	SaveManager.auras_obtidas.append(aura)


static func obtidas() -> Array:
	var out: Array = []
	for a in ORDEM:
		if obtida(a):
			out.append(a)
	return out


## As armas de fogo que ele tem no inventário agora.
static func armas() -> Array:
	var out: Array = []
	for arma in SaveManager.ARMAS_DE_FOGO:
		if SaveManager.tem_item(arma):
			out.append(arma)
	return out


static func aura_da_arma(arma: String) -> String:
	var a := String(SaveManager.aura_das_armas.get(arma, ""))
	return a if obtida(a) else ""


static func arma_da_aura(aura: String) -> String:
	for arma in SaveManager.aura_das_armas:
		if String(SaveManager.aura_das_armas[arma]) == aura:
			return String(arma)
	return ""


## Põe a aura na arma (ou tira, com aura ""). Uma aura mora numa arma só.
static func associar(arma: String, aura: String) -> void:
	if aura != "":
		var antiga := arma_da_aura(aura)
		if antiga != "":
			SaveManager.aura_das_armas.erase(antiga)
		SaveManager.aura_das_armas[arma] = aura
	else:
		SaveManager.aura_das_armas.erase(arma)


static func cor(aura: String) -> Color:
	return AURAS.get(aura, {}).get("cor", Color.WHITE)


## A bala da `arma` acertou `alvo` com `dano` no `ponto`: com aura nela, o
## elemento entra (dano extra + o efeito no corpo).
static func no_acerto(alvo: Object, arma: String, dano: int, ponto: Vector3) -> void:
	# o dano (e o efeito) da aura é só do Maycow parasita (2026-12-10, pedido do
	# usuário); o normal atira com a arma pura
	if GlobalEvents.is_maycow_normal:
		return
	var aura := aura_da_arma(arma)
	if aura == "" or not is_instance_valid(alvo) or not (alvo is Node):
		return
	var corpo := alvo as Node
	if not corpo.is_in_group("enemies") or not corpo.has_method("take_damage"):
		return
	if "dead" in corpo and bool(corpo.get("dead")):
		return
	var extra := maxi(1, int(round(float(dano) * float(AURAS[aura]["bonus"]))))
	corpo.take_damage(extra)
	EfeitoElemental.aplicar(corpo, aura, dano, ponto)
