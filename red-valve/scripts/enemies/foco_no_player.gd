extends RefCounted

## UM DE CADA VEZ (2026-12-06: "não deixe os inimigos simplesmente irem
## diretamente em cima do player").
##
## Só UM inimigo tem o Maycow em foco por vez: esse persegue, usa poder e
## ataca. Todos os outros que estão em briga ficam RONDANDO em volta dele, a
## uns metros, olhando pra ele, sem atacar. Quando o dono do foco morre, sai
## do campo de foco dele (fica longe demais) ou para de brigar (virou sombra,
## voltou a vagar), o primeiro que pedir a vez fica com ela — e assim por
## diante.
##
## Os lekrosos não entram nisto (pedido explícito): eles nem chamam aqui.
## Chefes também não; os comuns que lutam junto de um chefe dividem a vez
## entre eles.
##
## Quem usa: `enemy.gd` (zumbi, Cobalt, anti-lopes), `folded_neighbor.gd`,
## `shadow_rock.gd`, `shadow_seraph.gd` e `criaturas/criatura.gd`. Cada um
## pergunta `tem_vez` na hora de decidir o que fazer; sem a vez, anda no rumo
## de `rumo_de_ronda`.

## Sem pedir a vez por este tempo, o dono a perde (ele saiu da briga). Folga
## pra cobrir golpes e poderes compridos, que não passam pela decisão.
const PEDIDO_VALIDO_MS := 4000
## Dono mais longe que isto (ou que a percepção dele + `FOLGA_DO_FOCO`) perde
## a vez.
const SAIU_DO_FOCO := 30.0
const FOLGA_DO_FOCO := 5.0
## A roda dos que esperam: raio sorteado por inimigo, giro lento em volta do
## Maycow, sentido trocado de tempos em tempos.
const RONDA_RAIO := Vector2(6.5, 10.0)
const RONDA_GIRO := 0.22
const RONDA_TROCA := Vector2(5.0, 11.0)
## Perto do ponto da roda ele desacelera (fração da velocidade).
const RONDA_FREIO_METROS := 2.0

static var _dono: WeakRef = null
static var _dono_pediu_ms := 0


## true = é a vez dele (persegue e ataca). false = ronda.
static func tem_vez(inimigo: Node3D, alvo: Node3D) -> bool:
	if inimigo == null or not is_instance_valid(alvo):
		return true
	var agora := Time.get_ticks_msec()
	var dono: Node3D = null
	if _dono != null:
		dono = _dono.get_ref() as Node3D
	if dono == inimigo:
		_dono_pediu_ms = agora
		if _segue_no_foco(dono, alvo):
			return true
		_dono = null
		return false
	if dono != null and agora - _dono_pediu_ms < PEDIDO_VALIDO_MS and _segue_no_foco(dono, alvo):
		return false
	_dono = weakref(inimigo)
	_dono_pediu_ms = agora
	_esquece_ronda(inimigo)
	return true


## É ele quem tem o foco agora?
static func e_o_dono(inimigo: Node3D) -> bool:
	return _dono != null and _dono.get_ref() == inimigo


static func _segue_no_foco(dono: Node3D, alvo: Node3D) -> bool:
	if not is_instance_valid(dono) or not dono.is_inside_tree() or not dono.can_process():
		return false
	if not dono.is_visible_in_tree():
		return false
	if "dead" in dono and dono.dead:
		return false
	var limite := SAIU_DO_FOCO
	if "distance_to_aproach" in dono:
		limite = maxf(limite, float(dono.distance_to_aproach) + FOLGA_DO_FOCO)
	return dono.global_position.distance_to(alvo.global_position) <= limite


## Para onde andar enquanto espera a vez: um vetor no chão cujo comprimento
## (0..1) é a fração da velocidade de andar dele.
static func rumo_de_ronda(inimigo: Node3D, alvo: Node3D, delta: float) -> Vector3:
	if not is_instance_valid(alvo):
		return Vector3.ZERO
	var centro := alvo.global_position
	if not inimigo.has_meta("_ronda_ang"):
		var de_la := inimigo.global_position - centro
		inimigo.set_meta("_ronda_ang", atan2(de_la.z, de_la.x))
		inimigo.set_meta("_ronda_raio", randf_range(RONDA_RAIO.x, RONDA_RAIO.y))
		inimigo.set_meta("_ronda_sentido", 1.0 if randf() < 0.5 else -1.0)
		inimigo.set_meta("_ronda_troca", randf_range(RONDA_TROCA.x, RONDA_TROCA.y))
	var troca := float(inimigo.get_meta("_ronda_troca")) - delta
	if troca <= 0.0:
		troca = randf_range(RONDA_TROCA.x, RONDA_TROCA.y)
		if randf() < 0.6:
			inimigo.set_meta("_ronda_sentido", -float(inimigo.get_meta("_ronda_sentido")))
		inimigo.set_meta("_ronda_raio", randf_range(RONDA_RAIO.x, RONDA_RAIO.y))
	inimigo.set_meta("_ronda_troca", troca)
	var ang := float(inimigo.get_meta("_ronda_ang")) \
		+ RONDA_GIRO * float(inimigo.get_meta("_ronda_sentido")) * delta
	inimigo.set_meta("_ronda_ang", ang)
	var ponto := centro + Vector3(cos(ang), 0.0, sin(ang)) * float(inimigo.get_meta("_ronda_raio"))
	var rumo := ponto - inimigo.global_position
	rumo.y = 0.0
	var dist := rumo.length()
	if dist < 0.05:
		return Vector3.ZERO
	return rumo / dist * clampf(dist / RONDA_FREIO_METROS, 0.0, 1.0)


static func _esquece_ronda(inimigo: Node3D) -> void:
	for chave in ["_ronda_ang", "_ronda_raio", "_ronda_sentido", "_ronda_troca"]:
		if inimigo.has_meta(chave):
			inimigo.remove_meta(chave)
