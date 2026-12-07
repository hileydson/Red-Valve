extends RefCounted

## O QUE OS INIMIGOS DA ARENA DEIXAM (2026-12-06).
##
## Na arena do amuleto (`battlefield_1`) todo inimigo que morre deixa balas de
## uma arma que o Maycow TEM (sorteada entre as dele) e, às vezes, uma seringa
## de sangue ou de magia. Nada cai no chão: o que ele deixou vai juntando e,
## quando a batalha termina (vitória), entra direto no inventário e aparece
## no meio da tela, embaixo da contagem dos iron rusks — o ícone e a
## quantidade de cada coisa (`player_amulet._play_iron_rusks_tally`).
##
## Morrer na arena não entrega nada: o game over volta pro save de antes da
## briga, e o que foi juntado aqui some junto.
##
## Quem chama: `shaders/battlefield/battlefield.gd` (`registrar_morte` a cada
## morte, `entregar` no começo da sequência final, `zerar` ao abrir a arena).

## [item de munição, quantidade por drop] de cada arma.
const MUNICAO_DA_ARMA := {
	"pistol": ["pistol_ammo", 5],
	"mk3": ["mk3_ammo", 18],
	"shotgun": ["shotgun_ammo", 2],
	"granola": ["granola_ammo", 1],
}
const CHANCE_SANGUE := 0.3
const CHANCE_MAGIA := 0.2
## Ordem em que aparecem na tela.
const ORDEM := ["pistol_ammo", "shotgun_ammo", "mk3_ammo", "granola_ammo",
	"seringa_adrenalina", "seringa_magia"]


static func zerar() -> void:
	SaveManager.drops_da_batalha = {}


## Um inimigo morreu: sorteia o que ele deixa e guarda pro fim da briga.
static func registrar_morte() -> void:
	var drop := _sortear()
	for id in drop:
		SaveManager.drops_da_batalha[id] = int(SaveManager.drops_da_batalha.get(id, 0)) + int(drop[id])


## A batalha acabou: tudo vai pro inventário e fica pronto pra tela.
static func entregar() -> void:
	var juntos: Dictionary = SaveManager.drops_da_batalha
	SaveManager.drops_da_batalha = {}
	if juntos.is_empty():
		return
	var mostrar := {}
	for id in ORDEM:
		if not juntos.has(id) or int(juntos[id]) <= 0:
			continue
		SaveManager.add_item(String(id), int(juntos[id]))
		mostrar[id] = int(juntos[id])
	SaveManager.drops_para_mostrar = mostrar


## {item: quantidade}: as balas de uma arma dele e, às vezes, sangue/magia.
## Sem arma de fogo nenhuma, ao menos uma seringa (sangue ou magia).
static func _sortear() -> Dictionary:
	var out := {}
	var armas: Array = []
	for a in MUNICAO_DA_ARMA:
		if SaveManager.tem_item(String(a)):
			armas.append(a)
	if not armas.is_empty():
		var m: Array = MUNICAO_DA_ARMA[armas.pick_random()]
		out[String(m[0])] = int(m[1])
	var sangue := randf() < CHANCE_SANGUE
	var magia := randf() < CHANCE_MAGIA
	if armas.is_empty() and not sangue and not magia:
		if randf() < 0.5:
			sangue = true
		else:
			magia = true
	if sangue:
		out["seringa_adrenalina"] = 1
	if magia:
		out["seringa_magia"] = 1
	return out
