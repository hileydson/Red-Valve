extends RefCounted

## O QUE OS INIMIGOS DA ARENA DEIXAM (2026-12-06).
##
## Na arena do amuleto (`battlefield_1`) todo inimigo que morre pode deixar UMA
## coisa: balas de uma arma que o Maycow TEM ou uma seringa. Nada cai no chão:
## o que ele deixou vai juntando e, quando a batalha termina (vitória), entra
## direto no inventário e aparece no meio da tela, embaixo da contagem dos
## iron rusks, um item de cada vez (`player_amulet._mostra_drops`).
##
## 2026-12-07 ("menos generosos"): um drop por inimigo, e cada um tem
## `CHANCE_NADA` de não deixar nada — mas numa batalha de mais de um inimigo
## só UM pode sair de mãos vazias: depois dele, os outros deixam algo com
## certeza. Quantidades sorteadas por drop (`QUANTIDADE`) e o peso de cada
## coisa no sorteio (`PESO`): a granola é a mais difícil e vem uma só.
##
## Morrer na arena não entrega nada: o game over volta pro save de antes da
## briga, e o que foi juntado aqui some junto.
##
## Quem chama: `shaders/battlefield/battlefield.gd` (`registrar_morte` a cada
## morte, `entregar` no começo da sequência final, `zerar` ao abrir a arena).

## A munição de cada arma (a arma tem de estar no inventário).
const MUNICAO_DA_ARMA := {
	"pistol": "pistol_ammo",
	"mk3": "mk3_ammo",
	"shotgun": "shotgun_ammo",
	"granola": "granola_ammo",
}
## [mínimo, máximo] por drop.
const QUANTIDADE := {
	"pistol_ammo": [2, 6],
	"mk3_ammo": [4, 8],
	"shotgun_ammo": [1, 3],
	"granola_ammo": [1, 1],
	"seringa_adrenalina": [1, 1],
	"seringa_magia": [1, 1],
}
## Peso no sorteio (só entram as balas das armas que ele tem).
const PESO := {
	"pistol_ammo": 30.0,
	"mk3_ammo": 24.0,
	"shotgun_ammo": 22.0,
	"seringa_adrenalina": 10.0,
	"seringa_magia": 7.0,
	"granola_ammo": 2.5,
}
const CHANCE_NADA := 0.3
## Quanto sobra da chance de deixar algo no Capítulo 1 antes da primeira arma.
const FATOR_ANTES_DA_ARMA := 0.25
## Ordem em que aparecem na tela.
const ORDEM := ["pistol_ammo", "shotgun_ammo", "mk3_ammo", "granola_ammo",
	"seringa_adrenalina", "seringa_magia"]

## Já houve um inimigo sem drop nesta batalha.
static var _um_ficou_sem := false


static func zerar() -> void:
	SaveManager.drops_da_batalha = {}
	_um_ficou_sem = false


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


## {item: quantidade} do drop de UM inimigo (vazio = não deixou nada).
static func _sortear() -> Dictionary:
	# (2026-12-09) Capítulo 1 antes da primeira arma de fogo: a chance de
	# deixar alguma coisa cai 75% (`FATOR_ANTES_DA_ARMA`), cada um por si (sem
	# a garantia de "só um sai de mãos vazias").
	if _antes_da_primeira_arma():
		if randf() >= (1.0 - CHANCE_NADA) * FATOR_ANTES_DA_ARMA:
			return {}
	elif not _um_ficou_sem and randf() < CHANCE_NADA:
		_um_ficou_sem = true
		return {}
	var opcoes: Array = ["seringa_adrenalina", "seringa_magia"]
	for arma in MUNICAO_DA_ARMA:
		if SaveManager.tem_item(String(arma)):
			opcoes.append(MUNICAO_DA_ARMA[arma])
	var total := 0.0
	for id in opcoes:
		total += float(PESO[id])
	var sorte := randf() * total
	var escolhido: String = String(opcoes[0])
	for id in opcoes:
		sorte -= float(PESO[id])
		if sorte <= 0.0:
			escolhido = String(id)
			break
	var faixa: Array = QUANTIDADE[escolhido]
	return {escolhido: randi_range(int(faixa[0]), int(faixa[1]))}


static func _antes_da_primeira_arma() -> bool:
	if Eventos.capitulo_atual() != 1:
		return false
	for arma in SaveManager.ARMAS_DE_FOGO:
		if SaveManager.tem_item(String(arma)):
			return false
	return true
