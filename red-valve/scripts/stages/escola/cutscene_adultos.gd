extends "res://scripts/cutscenes/cutscene_cap1.gd"

## A CHEGADA NA ESCOLA (Capítulo 1): seis da tarde, fim de expediente.
##
## Só câmera passando pela escola acesa: professores e funcionários andando e
## conversando, os alunos já foram embora. Nenhuma fala — é o retrato do lugar
## ANTES do raio, pra o jogador saber o que vai perder.
##
## Os planos ficam onde o `capitulo_1_escola.gd` pôs os adultos (as mesmas
## coordenadas da planta da escola). Cada um anda um pouco, sem corte seco:
## a tela escurece rápido entre um e outro.

## [de, olhando, até, olhando, segundos]
##
## Dois planos longos e lentos (eram quatro de ~3 s, corridos demais — pedido
## de 2026-12-03): o pátio inteiro e o corredor norte com o povo indo embora.
const PLANOS := [
	# o pátio, do alto do canto do portão: a quadra, os bancos, gente conversando
	[Vector3(3.0, 6.5, 47.0), Vector3(16.0, 0.5, 30.0),
		Vector3(4.6, 5.6, 42.5), Vector3(15.0, 0.7, 26.0), 7.5],
	# o corredor norte, rasteiro, alguém vindo na direção da câmera
	[Vector3(62.0, 1.5, 12.5), Vector3(20.0, 1.4, 12.9),
		Vector3(57.5, 1.6, 12.7), Vector3(20.0, 1.5, 12.9), 7.0],
]


func rodar(dono: Node3D, jogador: CharacterBody3D) -> void:
	# fim de tarde dourado, poeira no sol, o fundo de cada plano no desfoque
	travar(dono, jogador, 55.0, "entardecer")
	if filtro:
		filtro.mao = 1.1
		filtro.atmosfera(cam, "poeira", 90)
		filtro.foco(cam, 16.0, 30.0, 0.035)
	await escurecer(1.0, 0.35)
	for i in PLANOS.size():
		var p: Array = PLANOS[i]
		plantar(p[0], p[1])
		await escurecer(0.0, 0.7)
		if not vale():
			break
		var ate: float = p[4] - 0.8
		await plano(p[0], p[1], p[2], p[3], ate)
		if not vale():
			break
		await escurecer(1.0, 0.6)
	# de volta pro Maycow, na tela preta
	encerrar(1.0)
