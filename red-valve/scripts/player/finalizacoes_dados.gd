extends RefCounted

## AS OITO FINALIZACOES do parasita (quem toca e' o `player_finalizacao.gd`).
##
## Cada uma e' uma linha do tempo com quatro canais de chaves, interpolados por
## Catmull-Rom (chaves perto uma da outra = golpe rapido):
##
##   "cam"  a camera: "a" deslocamento (metros) e "b" giro (graus: inclinacao,
##          giro, rolagem), por cima da camera de base (a que encara o inimigo).
##   "lam"  a cogblade na mao direita, no ESPACO DA CAMERA (+X direita, +Y cima,
##          -Z frente): "a" onde fica a mao, "b" pra onde aponta a lamina (do
##          cabo pra cabeca), "c" pra onde o FIO esta virado (o lado que corta;
##          no golpe, aponta pra onde a cabeca esta indo).
##   "esq"  a mao esquerda, no espaco da camera: "a" o pulso, "b" a palma,
##          "c" os dedos, "s" = (fechada 0..1, presa 0..1). Presa = 1: o pulso
##          vai pro ponto agarrado do inimigo, quadro a quadro.
##   "ini"  o inimigo, pelo ponto agarrado: "a" quanto ele esta fora da mao
##          (metros, eixos do jogador: +X direita, +Y cima, -Z pra longe), "b"
##          giro (graus) em volta do ponto agarrado. "y_chao" (opcional) troca a
##          altura por "metros acima do chao" (pra deitar ele no chao). Depois
##          do corte, este canal move a METADE SEGURADA (se houver).
##
## Chaves especiais: {"k": "idle"} (cogblade em descanso), {"k": "apoio"} (mao
## esquerda no cabo), {"k": "nat"} (inimigo onde estava). Toda finalizacao
## comeca e termina nelas.
##
## "eventos": [tempo, tipo, parametros]. Tipos: "som", "tremor" (graus, dur),
## "pausa" (congela o tempo da animacao: o peso do golpe), "sangue" (estouro
## no corpo, "h" = altura 0..1, "dir" nos eixos do jogador), "tela" (sangue na
## lente), "corte" e "solta".
##
## "corte": "n" normal do plano nos eixos do jogador (girados junto com o
## inimigo), "h" altura do plano (0 pe' .. 1 topo) ou "h_pega" (metros a partir
## do ponto agarrado); "positiva"/"negativa" (o lado pra onde a normal aponta e
## o outro): {"v": velocidade, "w": giro (rad/s), "segura": true = fica na mao
## esquerda, seguindo o canal "ini", ate' o evento "solta" {"v", "w"}}.

## Onde a mao esquerda agarra (espaco da camera de base).
const MAO := Vector3(-0.06, -0.14, -0.50)

const PALMA_PEGA := Vector3(0.10, 0.25, -1.0)
const DEDOS_PEGA := Vector3(1.0, 0.30, -0.25)
const SOLTA_POS := Vector3(-0.36, -0.26, -0.33)
const SOLTA_PALMA := Vector3(0.5, 0.3, -0.8)
const SOLTA_DEDOS := Vector3(0.1, 1.0, -0.2)

const DEDOS_ABERTOS := {
	"indicador": Vector3(6, 4, 2), "medio": Vector3(4, 3, 2), "anelar": Vector3(5, 4, 2),
	"mindinho": Vector3(8, 5, 3), "polegar": Vector3(8, 6, 4),
}
const DEDOS_FECHADOS := {
	"indicador": Vector3(55, 60, 35), "medio": Vector3(60, 62, 35), "anelar": Vector3(62, 60, 35),
	"mindinho": Vector3(65, 58, 32), "polegar": Vector3(40, 28, 20),
}
const ABERTURA_ABERTA := {"indicador": 10.0, "medio": 2.0, "anelar": -6.0, "mindinho": -14.0, "polegar": -30.0}
const ABERTURA_FECHADA := {"indicador": 2.0, "medio": 0.0, "anelar": -2.0, "mindinho": -4.0, "polegar": 8.0}


static func dedos(fechada: float) -> Dictionary:
	var d := {}
	for dedo in DEDOS_ABERTOS:
		d[dedo] = (DEDOS_ABERTOS[dedo] as Vector3).lerp(DEDOS_FECHADOS[dedo], fechada)
	return d


static func aberturas(fechada: float) -> Dictionary:
	var d := {}
	for dedo in ABERTURA_ABERTA:
		d[dedo] = lerpf(ABERTURA_ABERTA[dedo], ABERTURA_FECHADA[dedo], fechada)
	return d


# ============================================================ construtores

static func C(t: float, p := Vector3.ZERO, r := Vector3.ZERO) -> Dictionary:
	return {"t": t, "a": p, "b": r}

static func L(t: float, punho: Vector3, ponta: Vector3, fio: Vector3) -> Dictionary:
	return {"t": t, "a": punho, "b": ponta.normalized(), "c": fio.normalized()}

static func LI(t: float) -> Dictionary:
	return {"t": t, "k": "idle"}

static func E(t: float, p: Vector3, palma: Vector3, dedos_dir: Vector3, fechada := 1.0, presa := 0.0) -> Dictionary:
	return {"t": t, "a": p, "b": palma.normalized(), "c": dedos_dir.normalized(), "s": Vector3(fechada, presa, 0)}

static func EA(t: float) -> Dictionary:
	return {"t": t, "k": "apoio"}

## Mao esquerda presa no inimigo (a posicao vem dele).
static func EP(t: float) -> Dictionary:
	return E(t, MAO, PALMA_PEGA, DEDOS_PEGA, 1.0, 1.0)

## Mao esquerda largou e saiu do caminho da lamina.
static func ES(t: float, fechada := 0.25) -> Dictionary:
	return E(t, SOLTA_POS, SOLTA_PALMA, SOLTA_DEDOS, fechada, 0.0)

static func I(t: float, p := Vector3.ZERO, r := Vector3.ZERO) -> Dictionary:
	return {"t": t, "a": p, "b": r}

static func IC(t: float, p: Vector3, r: Vector3, y_chao: float) -> Dictionary:
	return {"t": t, "a": p, "b": r, "y_chao": y_chao}

static func IN(t: float) -> Dictionary:
	return {"t": t, "k": "nat"}

## O agarrao comum: a mao abre, vai e fecha no pescoco enquanto o inimigo e'
## puxado ate ela.
static func _pega_esq() -> Array:
	return [EA(0.0), E(0.08, MAO + Vector3(-0.07, 0.04, 0.13), PALMA_PEGA, DEDOS_PEGA, 0.0, 0.0), EP(0.16)]


static func quantas() -> int:
	return 8


static func animacao(i: int) -> Dictionary:
	match i:
		0: return _rasgo_horizontal()
		1: return _partir_ao_meio()
		2: return _lancar_e_rasgar()
		3: return _diagonal()
		4: return _decapitar()
		5: return _empalar_e_abrir()
		6: return _rasgar_com_as_maos()
		_: return _derrubar_e_cortar()


# ===================================================================== 1
## Segura pelo pescoco, abaixa e passa a cogblade da direita pra esquerda na
## cintura. As pernas caem pra tras; o tronco fica na mao e e' jogado de lado.
static func _rasgo_horizontal() -> Dictionary:
	return {
		"nome": "rasgo_horizontal", "duracao": 2.0,
		"cam": [C(0.0), C(0.16, Vector3(0, 0, -0.03)), C(0.45, Vector3(0, -0.04, 0), Vector3(-6, 6, 2)),
			C(0.60, Vector3(0.02, -0.10, 0), Vector3(-22, 10, 4)), C(0.665, Vector3(-0.02, -0.12, 0), Vector3(-26, -6, -5)),
			C(0.76, Vector3(-0.04, -0.12, 0), Vector3(-24, -12, -6)), C(1.0, Vector3(0, -0.06, 0), Vector3(-12, -4, -2)),
			C(1.25, Vector3(-0.03, -0.02, 0), Vector3(-2, 8, 3)), C(1.6, Vector3.ZERO, Vector3(-1, 2, 0)), C(2.0)],
		"lam": [LI(0.0), L(0.18, Vector3(0.32, -0.25, -0.42), Vector3(0.70, 0.55, -0.45), Vector3(-0.30, 0.55, -0.75)),
			L(0.5, Vector3(0.53, -0.16, -0.13), Vector3(0.65, 0.00, -0.76), Vector3(-0.76, 0.00, -0.65)),
			L(0.6, Vector3(0.42, -0.20, -0.09), Vector3(0.55, 0.00, -0.83), Vector3(-0.83, 0.00, -0.55)),
			L(0.64, Vector3(0.49, -0.18, -0.17), Vector3(0.00, -0.01, -1.00), Vector3(-1.00, 0.00, 0.00)),
			L(0.665, Vector3(0.43, -0.16, -0.32), Vector3(-0.45, -0.02, -0.89), Vector3(-0.89, 0.00, 0.45)),
			L(0.7, Vector3(0.23, -0.17, -0.45), Vector3(-0.80, -0.02, -0.60), Vector3(-0.60, 0.00, 0.80)),
			L(0.76, Vector3(0.00, -0.20, -0.45), Vector3(-0.97, 0.00, -0.25), Vector3(-0.25, 0.00, 0.97)),
			L(0.9, Vector3(0.12, -0.55, -0.30), Vector3(-0.55, -0.35, -0.76), Vector3(-0.60, 0.00, 0.80)),
			L(1.2, Vector3(0.22, -0.25, -0.55), Vector3(0.60, 0.50, -0.62), Vector3(-0.60, 0.75, -0.25)), LI(2.0)],
		"esq": _pega_esq() + [EP(0.66), EP(1.10),
			E(1.24, Vector3(-0.30, -0.02, -0.58), Vector3(0.3, 0.3, -0.9), Vector3(0.0, 1.0, -0.3), 0.0, 0.0),
			ES(1.6), EA(2.0)],
		"ini": [IN(0.0), I(0.16), I(0.45, Vector3(0, 0.06, -0.10)), I(0.66, Vector3(0, 0.06, -0.12)),
			I(0.90, Vector3(-0.04, 0.10, -0.08), Vector3(-8, 0, 6)), I(1.15, Vector3(-0.12, 0.14, -0.10), Vector3(-12, -10, 12))],
		"eventos": [
			[0.50, "som", {"som": "lamina", "tom": 0.85}],
			[0.665, "corte", {"n": Vector3.UP, "h": 0.5,
				"positiva": {"segura": true},
				"negativa": {"v": Vector3(0, -0.3, -0.9), "w": Vector3(-2.2, 0, 0)}}],
			[0.665, "pausa", {"dur": 0.07}],
			[0.665, "tremor", {"forca": 2.2, "dur": 0.3}],
			[1.18, "solta", {"v": Vector3(-2.2, 1.2, -2.6), "w": Vector3(4, 3, -2)}],
		],
	}


# ===================================================================== 2
## Empurra pra longe, levanta a cogblade acima da cabeca e parte o inimigo ao
## meio de cima a baixo. Cada metade tomba pro seu lado.
static func _partir_ao_meio() -> Dictionary:
	return {
		"nome": "partir_ao_meio", "duracao": 2.2,
		"cam": [C(0.0), C(0.16, Vector3(0, 0, -0.03)), C(0.50, Vector3(0, 0.04, 0.04), Vector3(8, 0, 0)),
			C(0.64, Vector3(0, -0.06, -0.04), Vector3(-6, 0, 0)), C(0.70, Vector3(0, -0.12, -0.05), Vector3(-11, 0, 0)),
			C(0.78, Vector3(0, -0.16, -0.06), Vector3(-14, 0, 0)), C(1.1, Vector3(0, -0.08, 0), Vector3(-7, 0, 0)),
			C(1.6, Vector3(0, -0.02, 0), Vector3(-2, 0, 0)), C(2.2)],
		"lam": [LI(0.0), L(0.2, Vector3(0.30, -0.10, -0.42), Vector3(0.50, 0.80, -0.20), Vector3(-0.30, 0.20, -0.95)),
			L(0.5, Vector3(0.30, 0.20, -0.10), Vector3(-0.10, 0.80, -0.60), Vector3(0.00, 0.60, 0.80)),
			L(0.6, Vector3(0.00, 0.37, -0.16), Vector3(0.00, 0.55, -0.83), Vector3(0.00, -0.83, -0.55)),
			L(0.67, Vector3(-0.05, 0.48, -0.18), Vector3(0.00, 0.10, -0.99), Vector3(0.00, -0.99, -0.10)),
			L(0.7, Vector3(-0.05, 0.37, -0.24), Vector3(0.00, -0.30, -0.95), Vector3(0.00, -0.95, 0.30)),
			L(0.75, Vector3(-0.05, 0.22, -0.36), Vector3(0.00, -0.62, -0.78), Vector3(0.00, -0.78, 0.62)),
			L(0.82, Vector3(-0.05, 0.12, -0.37), Vector3(0.00, -0.85, -0.52), Vector3(0.00, -0.52, 0.85)),
			L(1.25, Vector3(0.22, -0.25, -0.55), Vector3(0.60, 0.50, -0.62), Vector3(-0.60, 0.75, -0.25)), LI(2.2)],
		"esq": _pega_esq() + [EP(0.45), EP(0.58), ES(0.68), ES(1.5), EA(2.2)],
		"ini": [IN(0.0), I(0.16), I(0.45, Vector3(0, 0.05, -0.12), Vector3(-6, 0, 0)),
			I(0.60, Vector3(0, 0.03, -0.16), Vector3(-4, 0, 0)), I(0.71, Vector3(0, -0.02, -0.16))],
		"eventos": [
			[0.55, "som", {"som": "lamina", "tom": 0.8}],
			[0.70, "corte", {"n": Vector3.RIGHT, "h": 0.5,
				"positiva": {"v": Vector3(1.5, 0.4, -0.5), "w": Vector3(0, 0.5, -3.2)},
				"negativa": {"v": Vector3(-1.5, 0.4, -0.5), "w": Vector3(0, -0.5, 3.2)}}],
			[0.70, "pausa", {"dur": 0.08}],
			[0.70, "tremor", {"forca": 2.6, "dur": 0.35}],
		],
	}


# ===================================================================== 3
## Joga o inimigo pro alto com a mao esquerda, salta atras dele e rasga de
## baixo pra cima no ar. As duas metades voam pros lados.
static func _lancar_e_rasgar() -> Dictionary:
	return {
		"nome": "lancar_e_rasgar", "duracao": 2.5,
		"cam": [C(0.0), C(0.16, Vector3(0, 0, -0.03)), C(0.30, Vector3(0, -0.10, 0), Vector3(-4, 0, 0)),
			C(0.48, Vector3(0, 0.20, -0.05), Vector3(14, 0, 0)), C(0.70, Vector3(0, 0.70, -0.15), Vector3(24, 0, 0)),
			C(0.80, Vector3(0, 0.72, -0.15), Vector3(26, 0, -3)), C(1.15, Vector3(0, 0.25, -0.05), Vector3(5, 0, 0)),
			C(1.32, Vector3(0, -0.12, 0), Vector3(-6, 0, 0)), C(1.55, Vector3(0, -0.02, 0), Vector3(-2, 0, 0)), C(2.5)],
		"lam": [LI(0.0), L(0.3, Vector3(0.30, -0.38, -0.25), Vector3(0.40, -0.30, -0.85), Vector3(0.00, 1.00, -0.30)),
			L(0.56, Vector3(0.01, -0.53, -0.06), Vector3(0.10, -0.50, -0.86), Vector3(0.00, 0.86, -0.50)),
			L(0.66, Vector3(-0.05, -0.63, -0.01), Vector3(0.00, -0.20, -0.98), Vector3(0.00, 0.98, -0.20)),
			L(0.72, Vector3(-0.05, -0.78, -0.44), Vector3(0.00, 0.25, -0.97), Vector3(0.00, 0.97, 0.25)),
			L(0.78, Vector3(-0.05, -0.76, -0.94), Vector3(0.00, 0.60, -0.80), Vector3(0.00, 0.80, 0.60)),
			L(0.86, Vector3(-0.03, -0.35, -0.96), Vector3(0.00, 0.95, -0.30), Vector3(0.00, 0.30, 0.95)),
			L(1.35, Vector3(0.22, -0.25, -0.55), Vector3(0.60, 0.50, -0.62), Vector3(-0.60, 0.75, -0.25)), LI(2.5)],
		"esq": _pega_esq() + [EP(0.30), EP(0.42),
			E(0.50, Vector3(-0.12, 0.20, -0.58), Vector3(0.0, 0.3, -1), Vector3(0.1, 1, 0.1), 0.0, 0.0),
			ES(0.80, 0.3), ES(1.9, 0.3), EA(2.5)],
		"ini": [IN(0.0), I(0.16), I(0.30, Vector3(0, 0.02, -0.02), Vector3(4, 0, 0)),
			I(0.46, Vector3(0, 0.75, -0.30), Vector3(-15, 0, 0)), I(0.62, Vector3(0, 1.20, -0.45), Vector3(-28, 0, 0)),
			I(0.74, Vector3(0, 1.32, -0.50), Vector3(-34, 0, 0))],
		"eventos": [
			[0.40, "som", {"som": "carne_2", "tom": 0.8, "vol": -4.0}],
			[0.60, "som", {"som": "lamina", "tom": 0.9}],
			[0.72, "corte", {"n": Vector3.RIGHT, "h": 0.55,
				"positiva": {"v": Vector3(1.6, 1.0, -0.6), "w": Vector3(0, 0, -4.5)},
				"negativa": {"v": Vector3(-1.6, 1.0, -0.6), "w": Vector3(0, 0, 4.5)}}],
			[0.72, "pausa", {"dur": 0.08}],
			[0.72, "tremor", {"forca": 2.4, "dur": 0.3}],
			[1.32, "tremor", {"forca": 1.2, "dur": 0.18}],
		],
	}


# ===================================================================== 4
## Golpe em diagonal do ombro direito ao quadril esquerdo: o pedaco de cima
## escorrega pelo corte.
static func _diagonal() -> Dictionary:
	return {
		"nome": "diagonal", "duracao": 2.2,
		"cam": [C(0.0), C(0.16, Vector3(0, 0, -0.03)), C(0.50, Vector3(0.04, 0.04, 0.02), Vector3(6, 6, 6)),
			C(0.60, Vector3(0, -0.06, -0.04), Vector3(-4, -2, -8)), C(0.665, Vector3(-0.02, -0.10, -0.04), Vector3(-7, -5, -10)),
			C(0.75, Vector3(-0.04, -0.14, -0.04), Vector3(-10, -8, -12)),
			C(1.0, Vector3(0, -0.08, 0), Vector3(-6, -3, -4)), C(1.7, Vector3.ZERO, Vector3(-2, 0, 0)), C(2.2)],
		"lam": [LI(0.0), L(0.2, Vector3(0.30, -0.10, -0.45), Vector3(0.60, 0.70, -0.30), Vector3(-0.40, 0.30, -0.85)),
			L(0.5, Vector3(0.42, 0.16, -0.12), Vector3(0.35, 0.80, 0.48), Vector3(-0.45, -0.35, 0.80)),
			L(0.6, Vector3(0.38, 0.15, -0.18), Vector3(0.10, 0.55, -0.83), Vector3(-0.45, -0.75, -0.48)),
			L(0.665, Vector3(0.40, 0.18, -0.23), Vector3(-0.45, -0.30, -0.84), Vector3(-0.50, -0.85, 0.10)),
			L(0.72, Vector3(0.33, -0.09, -0.54), Vector3(-0.75, -0.55, -0.36), Vector3(-0.40, -0.65, 0.65)),
			L(0.8, Vector3(0.06, -0.41, -0.66), Vector3(-0.85, -0.50, 0.10), Vector3(-0.20, -0.40, 0.90)),
			L(1, Vector3(0.30, -0.55, -0.30), Vector3(0.10, -0.30, -0.95), Vector3(-0.90, 0.30, 0.00)),
			L(1.3, Vector3(0.22, -0.25, -0.55), Vector3(0.60, 0.50, -0.62), Vector3(-0.60, 0.75, -0.25)), LI(2.2)],
		"esq": _pega_esq() + [EP(0.46), EP(0.54), ES(0.64), ES(1.6), EA(2.2)],
		"ini": [IN(0.0), I(0.16), I(0.45, Vector3(0, 0.04, -0.12), Vector3(-4, 0, 0)), I(0.62, Vector3(0, 0.03, -0.14))],
		"eventos": [
			[0.52, "som", {"som": "lamina", "tom": 0.95}],
			[0.665, "corte", {"n": Vector3(-0.87, 0.49, 0), "h": 0.6,
				"positiva": {"v": Vector3(-0.9, -0.1, -0.3), "w": Vector3(0, 0, 1.6)},
				"negativa": {"v": Vector3(0.1, -0.1, -0.4), "w": Vector3(-1.6, 0, -0.4)}}],
			[0.665, "pausa", {"dur": 0.07}],
			[0.665, "tremor", {"forca": 2.0, "dur": 0.3}],
		],
	}


# ===================================================================== 5
## Corta a cabeca rente a mao, levanta ela pra ver e joga longe. O corpo cai
## de costas.
static func _decapitar() -> Dictionary:
	return {
		"nome": "decapitar", "duracao": 2.4, "pega": 0.88,
		"cam": [C(0.0), C(0.16, Vector3(0, 0, -0.03)), C(0.50, Vector3(0.03, 0.02, 0.03), Vector3(2, 6, 3)),
			C(0.64, Vector3(-0.02, -0.03, -0.03), Vector3(-2, -8, -5)), C(0.90, Vector3.ZERO, Vector3(3, -2, 0)),
			C(1.20, Vector3(0, 0.02, 0.02), Vector3(6, 4, 0)), C(1.50, Vector3.ZERO, Vector3(0, -4, 0)), C(2.4)],
		"lam": [LI(0.0), L(0.2, Vector3(0.30, -0.15, -0.45), Vector3(0.75, 0.50, -0.25), Vector3(-0.20, 0.50, -0.85)),
			L(0.5, Vector3(0.53, -0.06, -0.01), Vector3(0.65, 0.00, -0.76), Vector3(-0.76, 0.00, -0.65)),
			L(0.59, Vector3(0.36, -0.08, 0.00), Vector3(0.50, 0.00, -0.87), Vector3(-0.87, 0.00, -0.50)),
			L(0.62, Vector3(0.42, -0.09, -0.09), Vector3(0.00, 0.00, -1.00), Vector3(-1.00, 0.00, 0.00)),
			L(0.645, Vector3(0.40, -0.09, -0.24), Vector3(-0.45, 0.00, -0.89), Vector3(-0.89, 0.00, 0.45)),
			L(0.68, Vector3(0.26, -0.09, -0.38), Vector3(-0.80, 0.00, -0.60), Vector3(-0.60, 0.00, 0.80)),
			L(0.74, Vector3(0.05, -0.10, -0.40), Vector3(-0.97, 0.00, -0.25), Vector3(-0.25, 0.00, 0.97)),
			L(1.15, Vector3(0.22, -0.25, -0.55), Vector3(0.60, 0.50, -0.62), Vector3(-0.60, 0.75, -0.25)), LI(2.4)],
		"esq": _pega_esq() + [EP(0.64), EP(1.30),
			E(1.42, Vector3(-0.30, 0.05, -0.60), Vector3(0.2, 0.4, -0.9), Vector3(0.1, 1, -0.4), 0.0, 0.0),
			ES(1.9, 0.3), EA(2.4)],
		"ini": [IN(0.0), I(0.16), I(0.45, Vector3(0, 0.10, -0.05), Vector3(-10, 0, 0)),
			I(0.64, Vector3(0, 0.12, -0.06), Vector3(-12, 0, 0)), I(0.85, Vector3(0.02, 0.14, 0.02), Vector3(-10, 10, 0)),
			I(1.15, Vector3(0.06, 0.20, 0.10), Vector3(-14, 25, 6)), I(1.32, Vector3(0.0, 0.24, 0.05), Vector3(-20, 30, 10))],
		"eventos": [
			[0.52, "som", {"som": "lamina", "tom": 1.0}],
			[0.645, "corte", {"n": Vector3.UP, "h_pega": -0.05,
				"positiva": {"segura": true},
				"negativa": {"v": Vector3(0, -0.2, -0.9), "w": Vector3(-2.6, 0, 0.3)}}],
			[0.645, "pausa", {"dur": 0.07}],
			[0.645, "tremor", {"forca": 1.8, "dur": 0.25}],
			[1.36, "solta", {"v": Vector3(-2.6, 2.2, -3.2), "w": Vector3(7, 4, 3)}],
		],
	}


# ===================================================================== 6
## Crava a cogblade na barriga e rasga pra cima ate a cabeca, abrindo o
## inimigo em dois.
static func _empalar_e_abrir() -> Dictionary:
	return {
		"nome": "empalar_e_abrir", "duracao": 2.5,
		"cam": [C(0.0), C(0.16, Vector3(0, 0, -0.03)), C(0.42, Vector3(0.03, 0, 0.05), Vector3(-20, 4, 0)),
			C(0.52, Vector3(0, -0.02, -0.05), Vector3(-24, -2, 0)), C(0.85, Vector3(0, -0.01, -0.04), Vector3(-18, 0, 0)),
			C(1.0, Vector3(0, 0.03, -0.03), Vector3(-4, 0, 0)), C(1.12, Vector3(0, 0.05, -0.02), Vector3(8, 0, 0)),
			C(1.5, Vector3.ZERO, Vector3.ZERO), C(2.5)],
		"lam": [LI(0.0), L(0.2, Vector3(0.30, -0.20, -0.45), Vector3(0.60, 0.50, -0.60), Vector3(-0.30, 0.60, -0.70)),
			L(0.42, Vector3(0.30, -0.50, 0.00), Vector3(-0.38, 0.25, -0.89), Vector3(0.00, 0.96, 0.27)),
			L(0.52, Vector3(0.22, -0.50, -0.26), Vector3(-0.38, 0.25, -0.89), Vector3(0.00, 0.96, 0.27)),
			L(0.85, Vector3(0.18, -0.42, -0.27), Vector3(-0.30, 0.50, -0.81), Vector3(0.00, 0.85, 0.52)),
			L(1, Vector3(0.12, -0.25, -0.30), Vector3(-0.15, 0.80, -0.58), Vector3(0.00, 0.58, 0.81)),
			L(1.1, Vector3(0.12, -0.05, -0.24), Vector3(-0.05, 0.98, -0.20), Vector3(0.00, 0.20, 0.98)),
			L(1.55, Vector3(0.22, -0.25, -0.55), Vector3(0.60, 0.50, -0.62), Vector3(-0.60, 0.75, -0.25)), LI(2.5)],
		"esq": _pega_esq() + [EP(0.95), ES(1.08), ES(1.9), EA(2.5)],
		"ini": [IN(0.0), I(0.16), I(0.40, Vector3(0, 0.02, -0.06)), I(0.52, Vector3(0, 0.0, -0.10), Vector3(4, 0, 0)),
			I(0.95, Vector3(0, -0.04, -0.08), Vector3(6, 0, 0)), I(1.10, Vector3(0, 0.0, -0.10), Vector3(2, 0, 0))],
		"eventos": [
			[0.44, "som", {"som": "lamina", "tom": 1.1}],
			[0.52, "sangue", {"h": 0.48, "dir": Vector3(0, 0.2, 1), "forca": 0.9}],
			[0.52, "som", {"som": "impacto", "tom": 0.8}],
			[0.52, "pausa", {"dur": 0.07}],
			[0.52, "tremor", {"forca": 1.6, "dur": 0.2}],
			[0.62, "som", {"som": "carne_2", "tom": 0.85}],
			[0.75, "tremor", {"forca": 0.6, "dur": 0.3}],
			[0.80, "som", {"som": "carne_3", "tom": 0.8}],
			[1.00, "corte", {"n": Vector3.RIGHT, "h": 0.5,
				"positiva": {"v": Vector3(1.2, 0.3, -0.6), "w": Vector3(0, 1.0, -2.8)},
				"negativa": {"v": Vector3(-1.2, 0.3, -0.6), "w": Vector3(0, -1.0, 2.8)}}],
			[1.00, "tremor", {"forca": 2.0, "dur": 0.3}],
		],
	}


# ===================================================================== 7
## Crava na barriga e, com as duas maos, arranca: a esquerda puxa o tronco pra
## cima, a cogblade desce rasgando. O tronco e' jogado longe.
static func _rasgar_com_as_maos() -> Dictionary:
	return {
		"nome": "rasgar_com_as_maos", "duracao": 2.5,
		"cam": [C(0.0), C(0.16, Vector3(0, 0, -0.03)), C(0.40, Vector3(0.03, 0, 0.05), Vector3(-20, 4, 0)),
			C(0.50, Vector3(0, -0.02, -0.05), Vector3(-24, -2, 0)), C(0.95, Vector3(0, -0.02, -0.02), Vector3(-24, 2, -3)),
			C(1.05, Vector3.ZERO, Vector3(-16, 6, 4)), C(1.35, Vector3.ZERO, Vector3(-2, 8, 2)), C(2.5)],
		"lam": [LI(0.0), L(0.2, Vector3(0.30, -0.20, -0.45), Vector3(0.60, 0.50, -0.60), Vector3(-0.30, 0.60, -0.70)),
			L(0.4, Vector3(0.30, -0.50, 0.00), Vector3(-0.38, 0.25, -0.89), Vector3(0.00, 0.96, 0.27)),
			L(0.5, Vector3(0.22, -0.50, -0.26), Vector3(-0.38, 0.25, -0.89), Vector3(0.00, 0.96, 0.27)),
			L(0.95, Vector3(0.32, -0.60, -0.18), Vector3(-0.25, 0.35, -0.90), Vector3(0.00, 0.93, 0.36)),
			L(1.04, Vector3(0.40, -0.70, -0.10), Vector3(-0.10, 0.25, -0.96), Vector3(0.00, 0.97, 0.25)),
			L(1.15, Vector3(0.46, -0.78, -0.04), Vector3(0.10, 0.10, -0.99), Vector3(0.00, 0.99, 0.10)),
			L(1.65, Vector3(0.22, -0.25, -0.55), Vector3(0.60, 0.50, -0.62), Vector3(-0.60, 0.75, -0.25)), LI(2.5)],
		"esq": _pega_esq() + [EP(1.25),
			E(1.38, Vector3(-0.45, 0.05, -0.50), Vector3(-0.3, 0.4, -0.9), Vector3(-0.3, 1, -0.3), 0.0, 0.0),
			ES(1.9, 0.3), EA(2.5)],
		"ini": [IN(0.0), I(0.16), I(0.45, Vector3(0, 0.02, -0.08)), I(0.55, Vector3(0, 0.02, -0.10)),
			I(0.95, Vector3(-0.06, 0.08, -0.08), Vector3(0, 0, 6)), I(1.05, Vector3(-0.10, 0.14, -0.06), Vector3(-4, 0, 10)),
			I(1.25, Vector3(-0.20, 0.22, -0.02), Vector3(-10, -15, 18))],
		"eventos": [
			[0.42, "som", {"som": "lamina", "tom": 1.1}],
			[0.50, "sangue", {"h": 0.45, "dir": Vector3(0, 0.2, 1), "forca": 0.8}],
			[0.50, "som", {"som": "impacto", "tom": 0.85}],
			[0.50, "pausa", {"dur": 0.06}],
			[0.50, "tremor", {"forca": 1.4, "dur": 0.2}],
			[0.65, "som", {"som": "carne_1", "tom": 0.8}],
			[0.62, "tremor", {"forca": 0.8, "dur": 0.4}],
			[0.85, "som", {"som": "ossos", "tom": 0.9}],
			[1.02, "corte", {"n": Vector3(-0.45, 0.89, 0), "h": 0.47,
				"positiva": {"segura": true},
				"negativa": {"v": Vector3(0.5, -0.2, -0.6), "w": Vector3(-1.4, 0, -1.6)}}],
			[1.02, "tremor", {"forca": 1.8, "dur": 0.3}],
			[1.28, "solta", {"v": Vector3(-2.4, 1.0, -1.8), "w": Vector3(2, -3, 5)}],
		],
	}


# ===================================================================== 8
## Derruba o inimigo de costas no chao, prende pelo pescoco e parte ele ao
## meio no comprimento, com a cogblade de cima pra baixo.
static func _derrubar_e_cortar() -> Dictionary:
	return {
		"nome": "derrubar_e_cortar", "duracao": 2.6,
		"cam": [C(0.0), C(0.16, Vector3(0, 0, -0.03)), C(0.30, Vector3(0, 0.03, 0), Vector3(4, 0, 0)),
			C(0.52, Vector3(0, -0.40, -0.10), Vector3(-50, 0, 0)), C(0.58, Vector3(0, -0.46, -0.10), Vector3(-54, 0, 2)),
			C(0.85, Vector3(0.05, -0.38, -0.05), Vector3(-42, 4, 4)), C(1.02, Vector3(0, -0.48, -0.12), Vector3(-58, 0, -2)),
			C(1.40, Vector3(0, -0.40, -0.08), Vector3(-48, 0, 0)), C(2.0, Vector3(0, -0.10, 0), Vector3(-10, 0, 0)), C(2.6)],
		"lam": [LI(0.0), L(0.25, Vector3(0.30, -0.15, -0.45), Vector3(0.60, 0.70, -0.30), Vector3(-0.40, 0.30, -0.85)),
			L(0.6, Vector3(0.32, -0.10, -0.30), Vector3(0.60, 0.60, -0.50), Vector3(-0.60, 0.30, -0.75)),
			L(0.8, Vector3(0.18, -0.29, -0.37), Vector3(-0.05, 0.75, -0.66), Vector3(0.00, 0.66, 0.75)),
			L(0.93, Vector3(-0.04, 0.40, -0.25), Vector3(0.00, 0.45, -0.89), Vector3(0.00, -0.89, -0.45)),
			L(0.99, Vector3(-0.07, 0.54, -0.37), Vector3(0.00, 0.00, -1.00), Vector3(0.00, -1.00, 0.00)),
			L(1.04, Vector3(-0.07, 0.51, -0.31), Vector3(0.00, -0.40, -0.92), Vector3(0.00, -0.92, 0.40)),
			L(1.45, Vector3(0.22, -0.25, -0.55), Vector3(0.60, 0.50, -0.62), Vector3(-0.60, 0.75, -0.25)), LI(2.6)],
		"esq": _pega_esq() + [EP(0.30), EP(0.95), ES(1.10, 0.3), ES(2.0, 0.3), EA(2.6)],
		"ini": [IN(0.0), I(0.16), I(0.30, Vector3(0, 0.10, -0.04), Vector3(-6, 0, 0)),
			IC(0.52, Vector3(0, 0, -0.30), Vector3(80, 0, 0), 0.25), IC(0.60, Vector3(0, 0, -0.30), Vector3(86, 0, 0), 0.16),
			IC(1.0, Vector3(0, 0, -0.30), Vector3(86, 0, 0), 0.16)],
		"eventos": [
			[0.56, "tremor", {"forca": 2.0, "dur": 0.25}],
			[0.56, "som", {"som": "ossos", "tom": 0.8}],
			[0.56, "sangue", {"h": 0.9, "dir": Vector3(0, 1, 0), "forca": 0.6}],
			[0.88, "som", {"som": "lamina", "tom": 0.85}],
			[0.99, "corte", {"n": Vector3.RIGHT, "h": 0.5,
				"positiva": {"v": Vector3(0.8, 0.6, -0.2), "w": Vector3(0, 0, -2.5)},
				"negativa": {"v": Vector3(-0.8, 0.6, -0.2), "w": Vector3(0, 0, 2.5)}}],
			[0.99, "pausa", {"dur": 0.08}],
			[0.99, "tremor", {"forca": 2.5, "dur": 0.35}],
		],
	}
