extends RefCounted

## AS HABILIDADES (2026-12-05): os upgrades que o Maycow compra com IRON RUSKS,
## na aba HABILIDADES do menu (`habilidades_painel.gd`). O nível de cada uma
## mora no save (`SaveManager.habilidades`, id -> nível; sem entrada = nível 1)
## e quem usa pergunta aqui o multiplicador:
##
##   ARMAS (3 níveis cada, só as que ele tem): mais dano e recarga mais rápida.
##   PODERES DA COGBLADE (3 níveis cada, só os liberados): mais dano e o golpe
##     mais rápido.
##   COGBLADE (5 níveis): mais dano no corte, golpe mais rápido, e uma AURA de
##     cor própria por nível na lâmina (`cor_da_cogblade`).
##   ATRIBUTOS FÍSICOS: velocidade (4 níveis, 80/100/120 rusks; só o Maycow parasita), alcance do
##     dash (3 níveis) e o DASH DE IMPACTO (1 nível: segurar o dash, gasta magia,
##     o inimigo que encostar voa longe).
##
## O custo sobe a cada nível (`CUSTOS`).
##
##     const Habilidades := preload("res://scripts/systems/habilidades.gd")
##     dano *= Habilidades.dano_arma("pistol")

const ARMAS := ["pistol", "shotgun", "mk3", "granola"]
const PODERES := ["thrown", "slain", "cut", "fire_cross"]

## Multiplicadores por nível (índice 0 = nível 1).
const DANO_ARMA := [1.0, 1.35, 1.75]
const RECARGA_ARMA := [1.0, 0.82, 0.66]
const DANO_PODER := [1.0, 1.5, 2.1]
const RAPIDEZ_PODER := [1.0, 0.85, 0.7]
const DANO_COGBLADE := [1.0, 1.3, 1.65, 2.05, 2.5]
const RAPIDEZ_COGBLADE := [1.0, 0.92, 0.85, 0.78, 0.7]
const VELOCIDADE := [1.0, 1.12, 1.24, 1.36]
const ALCANCE_DASH := [1.0, 1.3, 1.6]
## O pente cresce com o nível da arma (2026-12-06). A caçadeira (2 canos) e a
## Granola (1 foguete no tubo) não têm pente: ficam fixas.
const PENTE := {"pistol": [5, 7, 9], "mk3": [18, 24, 30]}

## A aura da cogblade por nível (o nível 1 não tem).
const COR_COGBLADE := [
	Color(0, 0, 0, 0),
	Color(0.25, 0.85, 1.0),
	Color(0.35, 1.0, 0.35),
	Color(0.72, 0.3, 1.0),
	Color(1.0, 0.35, 0.12),
]

## O preço de cada nível que se compra (o nível 2 é o primeiro da lista).
## 2026-12-10: tudo +50% (pedido do usuário; antes arma 30/70, poder 45/100,
## cogblade 40/80/140/220, velocidade 80/100/120, dash 30/65, impacto 120).
const CUSTOS := {
	"arma": [45, 105],
	"poder": [68, 150],
	"cogblade": [60, 120, 210, 330],
	"fisico_velocidade": [120, 150, 180],
	"fisico_dash": [45, 98],
	"fisico_dash_impacto": [180],
}

## Magia que o dash de impacto gasta (a barra é de 30 no começo).
const MAGIA_DASH_IMPACTO := 6.0


static func _grupo(id: String) -> String:
	if id.begins_with("arma_"):
		return "arma"
	if id.begins_with("poder_"):
		return "poder"
	return id


static func nivel(id: String) -> int:
	return maxi(1, int(SaveManager.habilidades.get(id, 1)))


static func nivel_maximo(id: String) -> int:
	return (CUSTOS.get(_grupo(id), []) as Array).size() + 1


## Quanto custa o PRÓXIMO nível (-1 = já está no máximo).
static func custo(id: String) -> int:
	var lista: Array = CUSTOS.get(_grupo(id), [])
	var i := nivel(id) - 1
	return int(lista[i]) if i < lista.size() else -1


## O NÍVEL DO MAYCOW (2026-12-07): 0 sem melhoria nenhuma, e cada melhoria
## comprada soma pelo peso dela — o preço em rusks, de 75 em 75 arredondando
## pra cima (a primeira da arma soma 1, a última da cogblade soma 5). Assim o
## nível conta o quanto ele ficou mais forte, e não quantos botões apertou.
## (era 50; subiu junto com os preços +50% pra o nível do Maycow continuar
## contando o mesmo tanto por melhoria)
const PESO_DO_NIVEL := 75.0

static func nivel_geral() -> int:
	var total := 0
	for id in SaveManager.habilidades:
		var lista: Array = CUSTOS.get(_grupo(String(id)), [])
		for i in range(mini(nivel(String(id)) - 1, lista.size())):
			total += maxi(1, ceili(float(lista[i]) / PESO_DO_NIVEL))
	return total


## O ÚLTIMO NÍVEL SELADO (2026-12-08): o último nível de toda habilidade que
## tem mais de um aparece no menu, mas trancado, até o amuleto absorver a AURA
## RUBRA no altar do santuário do inferno 5 (a red valve da capela do
## cemitério, depois dos três selos — `aura_rubra.gd`). O dash de impacto (um
## nível só) fica de fora. Quem já tinha comprado o último nível antes disto
## continua com ele.
const PICKUP_AURA := "i5_aura_rubra"

static func ultimos_liberados() -> bool:
	return SaveManager.pickup_ja_pego(PICKUP_AURA)


## O PRÓXIMO nível desta habilidade é o último e ainda está selado.
static func trancado(id: String) -> bool:
	if ultimos_liberados():
		return false
	var lista: Array = CUSTOS.get(_grupo(id), [])
	return lista.size() >= 2 and nivel(id) == nivel_maximo(id) - 1


static func pode_comprar(id: String) -> bool:
	var c := custo(id)
	return c > 0 and SaveManager.iron_rusks >= c and not trancado(id)


## Gasta os rusks e sobe um nível. false = sem rusks, selado ou já no máximo.
static func comprar(id: String) -> bool:
	var c := custo(id)
	if c <= 0 or trancado(id) or not SaveManager.gastar_iron_rusks(c):
		return false
	SaveManager.habilidades[id] = nivel(id) + 1
	SaveManager.gravar_ajuste()
	return true


static func _de(tabela: Array, id: String) -> float:
	return float(tabela[clampi(nivel(id) - 1, 0, tabela.size() - 1)])


static func dano_arma(arma: String) -> float:
	return _de(DANO_ARMA, "arma_" + arma)


static func recarga_arma(arma: String) -> float:
	return _de(RECARGA_ARMA, "arma_" + arma)


## Quantas balas cabem no pente da `arma` no nível atual (`base` = sem tabela).
static func pente(arma: String, base: int) -> int:
	var tabela: Array = PENTE.get(arma, [])
	if tabela.is_empty():
		return base
	return int(tabela[clampi(nivel("arma_" + arma) - 1, 0, tabela.size() - 1)])


static func dano_poder(poder: String) -> float:
	return _de(DANO_PODER, "poder_" + poder)


static func rapidez_poder(poder: String) -> float:
	return _de(RAPIDEZ_PODER, "poder_" + poder)


static func dano_cogblade() -> float:
	return _de(DANO_COGBLADE, "cogblade")


static func rapidez_cogblade() -> float:
	return _de(RAPIDEZ_COGBLADE, "cogblade")


static func cor_da_cogblade() -> Color:
	return COR_COGBLADE[clampi(nivel("cogblade") - 1, 0, COR_COGBLADE.size() - 1)]


## Só o Maycow parasita corre mais (o normal não é afetado).
static func velocidade() -> float:
	if GlobalEvents.is_maycow_normal:
		return 1.0
	return _de(VELOCIDADE, "fisico_velocidade")


static func alcance_dash() -> float:
	return _de(ALCANCE_DASH, "fisico_dash")


static func dash_de_impacto() -> bool:
	return nivel("fisico_dash_impacto") >= 2
