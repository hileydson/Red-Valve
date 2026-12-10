extends Node

## A PERNA ARRANCADA — fase 1 da Dona Nice monstro (2026-12-09).
##
## Quando o sangue dela fica abaixo de LIMIAR, ela para, ergue a perna
## esquerda, segura com as duas mãos, QUEBRA o joelho pra trás e ARRANCA a
## perna no quadril. Dali em diante:
##   - anda numa perna só, com a perna arrancada de MULETA, de ponta-cabeça (o
##     toco ensanguentado da coxa no chão, o pé nas mãos como o cabo de uma
##     bengala): planta a muleta, passa o corpo, dá o passo com a perna boa;
##   - de tempos em tempos para, se equilibra na perna boa e segura a outra
##     como uma ESPINGARDA (o pé no ombro, o toco da coxa apontado pro
##     Maycow), mira, dá um FLASH VERMELHO no corpo e atira DUAS vezes,
##     pausado, um jorro de SANGUE ÁCIDO (`sangue_acido.gd`) que, pegando,
##     tira sangue e suja a tela.
##
## Não há clipe pra nada disso: a base é o `parado` dela e tudo é pose por alvo
## (`pose_apontada.gd`) por cima. A perna é a malha do próprio corpo, recortada
## em runtime (os triângulos com peso >= 0,5 na coxa/canela/pé/dedo esquerdos)
## — no corpo ela some encolhendo o osso da coxa (`SemPerna`). O mesmo
## desenho da cabeça do Grizzolito ([[project-grizzolito]]).
##
## O boss (`boss_dona_nice.gd`) cria este nó, chama `arrancar()` quando o
## sangue cruza o limiar e, enquanto `ocupada` ou `ativa`, entrega a IA pra
## `ia()`. Frente = +Z; a perna esquerda dela fica no +X local.

const PoseApontada := preload("res://scripts/cutscenes/pose_apontada.gd")
const Poderes := preload("res://scripts/enemies/pastor/pastor_poderes.gd")
const SangueAcido := preload("res://scripts/enemies/dona_nice/sangue_acido.gd")

## Fração do sangue abaixo da qual ela arranca a perna.
const LIMIAR := 0.6
const OSSOS_DA_PERNA := ["thigh.L", "shin.L", "foot.L", "toe.L"]
## Altura do tornozelo acima do chão (medida no `parado`).
const TORNOZELO := 0.12
## O toco da coxa (o eixo da perna) fica isto acima do chão na muleta.
const TOCO_NO_CHAO := 0.05
## De muleta ela é mais lenta que andando (0,78).
const VELOCIDADE := 0.5
## Um ciclo de muleta: a muleta vai (0-0,42), o pé vai (0,5-0,88).
const PERIODO := 1.15
const GIRO := 1.5
const GIRO_MIRANDO := 1.1
const ALCANCE_TIRO := 16.0
## Não chega mais perto que isso andando (atira de onde está).
const PERTO := 2.2
const ESPERA_TIRO := Vector2(2.6, 4.2)
const PRIMEIRO_TIRO := 1.6
const ENTRE_TIROS := 0.8
## Quanto a mira persegue o Maycow (1/s). Depois do flash ela quase trava:
## é a janela de sair da frente.
const SEGUE_MIRANDO := 6.0
const SEGUE_TRAVADA := 1.2
## O corpo pende pro lado da perna boa (a direita dela).
const PENDE := 0.07
## Onde as mãos pegam na perna (fração do quadril ao tornozelo):
## [mão esquerda, mão direita].
const PEGA_MULETA := Vector2(1.04, 0.84)
const PEGA_ESPINGARDA := Vector2(0.3, 0.64)
## Logo depois de arrancar: as mãos onde estavam, na coxa perto do quadril; e
## erguida atravessada no peito, as mãos no meio.
const PEGA_SOLTA := Vector2(0.3, 0.22)
const PEGA_ERGUIDA := Vector2(0.35, 0.62)
const COR_SANGUE := Color(0.42, 0.0, 0.02)
const SOM_OSSO := "res://assets/sounds/igreja/transformacao_ossos.ogg"
const SOM_TORCE := "res://assets/sounds/igreja/pescoco_torcendo.ogg"
const SOM_GRITO := "res://assets/sounds/igreja/grito_monstro.ogg"
const SOM_RUGIDO := "res://assets/sounds/igreja/rugido_monstro.ogg"
const SOM_JORRO := "res://assets/sounds/igreja/cuspe.ogg"
const SOM_GOTA := "res://assets/sounds/igreja/gota_sangue.ogg"
const SOM_MULETA := "res://assets/sounds/igreja/tapa_chao.ogg"

## Já arrancou: anda de muleta e atira.
var ativa := false
## No meio de arrancar (o boss fica parado).
var ocupada := false

var g: CharacterBody3D
var _visual: Node3D
var _sk: Skeleton3D
var _malha: MeshInstance3D
var _pose
var _sem: SemPerna
var _dados: Dictionary = {}
var _L := 0.74
var _perna: Node3D
var _malha_perna: MeshInstance3D
var _toco: MeshInstance3D
var _pingo: CPUParticles3D
var _flash: StandardMaterial3D
var _relogio := 0.0

# a caminhada de muleta
var _movendo := false
var _ciclo := 0.0
var _no_ciclo := false
var _muleta_saiu := false
var _pe_saiu := false
var _ponta := Vector3.ZERO
var _ponta_de := Vector3.ZERO
var _ponta_para := Vector3.ZERO
var _pe := Vector3.ZERO
var _pe_de := Vector3.ZERO
var _pe_para := Vector3.ZERO
var _sobe := 0.0

# a espingarda
## 0 = muleta, 1 = espingarda.
var _mistura := 0.0
var _mira := Vector3.ZERO
var _segue := SEGUE_MIRANDO
var _coice := 0.0
var _atacando := false
var _prox_tiro := 0.0

static var _feitas: Dictionary = {}


## Encolhe a coxa esquerda (e tudo abaixo dela) por cima da animação.
class SemPerna extends SkeletonModifier3D:
	var osso := -1
	var escala := 1.0

	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		if sk == null or osso < 0 or escala >= 0.999:
			return
		var p := sk.get_bone_pose(osso)
		p.basis = p.basis.orthonormalized() * Basis.from_scale(Vector3.ONE * maxf(escala, 0.001))
		sk.set_bone_pose(osso, p)


func preparar(dono: CharacterBody3D) -> void:
	g = dono
	_visual = g.get("visual") as Node3D
	if _visual == null or not _visual.has_method("esqueleto"):
		return
	_sk = _visual.call("esqueleto") as Skeleton3D
	if _sk == null:
		return
	for filho in _sk.get_children():
		if filho is MeshInstance3D:
			_malha = filho
			break
	if _malha == null or _sk.find_bone("thigh.L") < 0:
		return
	_dados = _montar_malha()
	if _dados.is_empty():
		return
	_L = float(_dados["comprimento"])
	_pose = PoseApontada.new()
	_pose.name = "pose_da_perna"
	_sk.add_child(_pose)
	# a perna boa primeiro, o tronco, e os braços já com o tronco curvado
	_pose.mirar("perna_d", ["thigh.R", "shin.R"], "foot.R", Vector3.ZERO, 0.0)
	_pose.mirar("perna_e", ["thigh.L", "shin.L"], "foot.L", Vector3.ZERO, 0.0)
	_pose.mirar("tronco", ["spine", "chest"], "upper_chest", Vector3.ZERO, 0.0)
	_pose.mirar("braco_e", ["upper_arm.L", "forearm.L"], "hand.L", Vector3.ZERO, 0.0)
	_pose.mirar("braco_d", ["upper_arm.R", "forearm.R"], "hand.R", Vector3.ZERO, 0.0)
	_sem = SemPerna.new()
	_sem.name = "sem_perna"
	_sem.osso = _sk.find_bone("thigh.L")
	_sk.add_child(_sem)


func pronta() -> bool:
	return _pose != null and not _dados.is_empty()


# ==============================================================================
# A MALHA DA PERNA
# ==============================================================================

## Os triângulos da perna esquerda, na pose de repouso, numa malha sem pele, e
## o quadro dela: origem no quadril, +Y do quadril pro tornozelo, +Z pra frente
## do corpo (os dedos). Feita uma vez por recurso.
func _montar_malha() -> Dictionary:
	var chave := _malha.mesh.get_instance_id()
	if _feitas.has(chave):
		return _feitas[chave]
	var skin := _malha.skin
	if skin == null:
		return {}
	var da_perna := {}
	var bind_coxa := -1
	var bind_pe := -1
	for i in skin.get_bind_count():
		var osso := skin.get_bind_bone(i)
		if osso < 0:
			osso = _sk.find_bone(skin.get_bind_name(i))
		if osso < 0:
			continue
		var nome := _sk.get_bone_name(osso)
		if nome in OSSOS_DA_PERNA:
			da_perna[i] = true
		if nome == "thigh.L":
			bind_coxa = i
		elif nome == "foot.L":
			bind_pe = i
	if bind_coxa < 0 or bind_pe < 0:
		return {}
	var quadril := skin.get_bind_pose(bind_coxa).affine_inverse().origin
	var tornozelo := skin.get_bind_pose(bind_pe).affine_inverse().origin
	var arr := _malha.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ossos: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var pesos: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	if vs.is_empty() or ossos.is_empty() or idx.is_empty():
		return {}
	var tem_normal: bool = arr[Mesh.ARRAY_NORMAL] != null
	var tem_uv: bool = arr[Mesh.ARRAY_TEX_UV] != null
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if tem_normal else PackedVector3Array()
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if tem_uv else PackedVector2Array()
	var por := int(float(ossos.size()) / float(vs.size()))
	var na_perna := PackedByteArray()
	na_perna.resize(vs.size())
	for v in vs.size():
		var w := 0.0
		for k in por:
			if da_perna.has(ossos[v * por + k]):
				w += pesos[v * por + k]
		na_perna[v] = 1 if w >= 0.5 else 0
	var novo := PackedInt32Array()
	novo.resize(vs.size())
	novo.fill(-1)
	var nv := PackedVector3Array()
	var nn := PackedVector3Array()
	var nuv := PackedVector2Array()
	var ni := PackedInt32Array()
	for t in range(0, idx.size() - 2, 3):
		var a := idx[t]
		var b := idx[t + 1]
		var c := idx[t + 2]
		if na_perna[a] == 0 or na_perna[b] == 0 or na_perna[c] == 0:
			continue
		for v in [a, b, c]:
			if novo[v] < 0:
				novo[v] = nv.size()
				nv.append(vs[v])
				if tem_normal:
					nn.append(ns[v])
				if tem_uv:
					nuv.append(uvs[v])
			ni.append(novo[v])
	if nv.is_empty():
		return {}
	var saida := []
	saida.resize(Mesh.ARRAY_MAX)
	saida[Mesh.ARRAY_VERTEX] = nv
	if tem_normal:
		saida[Mesh.ARRAY_NORMAL] = nn
	if tem_uv:
		saida[Mesh.ARRAY_TEX_UV] = nuv
	saida[Mesh.ARRAY_INDEX] = ni
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, saida)
	var mat := _malha.get_active_material(0)
	if mat:
		malha.surface_set_material(0, mat)
	var d := {
		"malha": malha,
		"quadro": _quadro(quadril, tornozelo - quadril, Vector3.BACK),
		"comprimento": quadril.distance_to(tornozelo),
	}
	_feitas[chave] = d
	return d


## Um quadro com origem em `origem`, +Y em `eixo` e +Z o mais perto possível de
## `frente`.
static func _quadro(origem: Vector3, eixo: Vector3, frente: Vector3) -> Transform3D:
	var y := eixo.normalized()
	var z := frente - y * frente.dot(y)
	if z.length_squared() < 0.0001:
		z = y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP)
	z = z.normalized()
	return Transform3D(Basis(y.cross(z), y, z), origem)


## A perna com o TORNOZELO em `tornozelo` e o quadril pra `rumo_do_quadril`.
func _perna_pelo_pe(tornozelo: Vector3, rumo_do_quadril: Vector3, frente: Vector3) -> Transform3D:
	var t := _quadro(Vector3.ZERO, -rumo_do_quadril, frente)
	t.origin = tornozelo - t.basis.y * _L
	return t


## Um ponto do eixo da perna (0 = quadril, 1 = tornozelo).
func _ponto(t: Transform3D, s: float) -> Vector3:
	return t.origin + t.basis.y.normalized() * (s * _L)


# ==============================================================================
# ARRANCAR
# ==============================================================================

func arrancar() -> void:
	if ocupada or ativa or not pronta():
		return
	ocupada = true
	g.call("_tocar", &"parado", 0.3)
	var passos := g.get("som_passos") as AudioStreamPlayer3D
	if passos:
		passos.stop()
	var fr := _frente()
	var es := _esq()
	_pe = _no_chao(g.global_position + fr * 0.02 - es * 0.08)
	var quadril := func() -> Vector3: return _pose.osso_no_mundo("thigh.L")

	# 1. ergue a perna (a coxa pra frente, a canela pendurada) e as mãos vão no
	# joelho e na coxa
	_som(SOM_GRITO, 0.85, -2.0)
	var ok: bool = await _fase(0.6, func(k: float) -> void:
		var e := _suave(k)
		var q: Vector3 = quadril.call()
		_perna_boa(e)
		_corpo(Vector3(-PENDE * e, -0.06 * e, 0.0))
		_pose.mirar("perna_e", ["thigh.L", "shin.L"], "foot.L",
			q + fr * 0.4 + Vector3.DOWN * 0.33, e, fr + Vector3.UP * 0.3)
		_tronco(fr * 0.55 + es * 0.15 + Vector3.UP * 0.75, 0.85 * e)
		_maos(q + fr * 0.37 + Vector3.UP * 0.12 + es * 0.07, q + fr * 0.2 + Vector3.UP * 0.1, e))
	if not ok:
		return
	# 2. aperta e torce (tremendo)
	_som(SOM_TORCE, 0.8, 2.0)
	ok = await _fase(0.55, func(k: float) -> void:
		var q: Vector3 = quadril.call()
		var treme := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)) * 0.012 * k
		_corpo(Vector3(-PENDE, -0.06, 0.0) + treme)
		_maos(q + fr * 0.37 + Vector3.UP * 0.12 + es * 0.07 + treme,
			q + fr * 0.2 + Vector3.UP * 0.1 - treme, 1.0))
	if not ok:
		return
	# 3. CRAC: o joelho dobra pro lado errado
	_som(SOM_OSSO, 1.25, 4.0)
	_jorro(_pose.osso_no_mundo("thigh.L") + fr * 0.38 + Vector3.UP * 0.05, fr + Vector3.DOWN, 22, 2.0)
	ok = await _fase(0.9, func(k: float) -> void:
		var q: Vector3 = quadril.call()
		var e := _suave(minf(k * 3.0, 1.0))
		_pose.mirar("perna_e", ["thigh.L", "shin.L"], "foot.L",
			q + fr * 0.36 + Vector3.UP * (0.2 * e) + Vector3.DOWN * (0.33 * (1.0 - e)), 1.0,
			fr.lerp(-fr + Vector3.DOWN * 0.4, e))
		# agarra a coxa perto do quadril e puxa, o corpo indo pra trás
		var puxa := _suave(k)
		var treme := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * 0.015 * puxa
		_corpo(Vector3(-PENDE, -0.06, -0.05 * puxa) + treme)
		_tronco(fr * (0.55 - 0.4 * puxa) + es * 0.15 + Vector3.UP * 0.75, 0.85)
		_maos(q + fr * (0.18 + 0.06 * puxa) + Vector3.UP * 0.1 + es * 0.06 + treme,
			q + fr * (0.12 + 0.06 * puxa) + Vector3.UP * 0.05 - es * 0.04, 1.0))
	if not ok:
		return
	# 4. ARRANCA: a perna sai da malha e vira o adereço, o quadril jorra
	var q0: Vector3 = quadril.call()
	var solta := _quadro(q0 + fr * 0.05, fr * 0.45 + Vector3.DOWN * 0.15, Vector3.UP)
	_criar_perna(solta)
	_sem.escala = 0.0
	_pose.peso("perna_e", 0.0)
	_criar_toco()
	_som(SOM_OSSO, 0.85, 6.0)
	_som(SOM_RUGIDO, 1.0, 2.0)
	_jorro(q0, fr + Vector3.UP * 0.4, 40, 2.6)
	_jorro(q0, Vector3.DOWN + es * 0.5, 30, 1.4)
	# 5. ergue a perna, e 6. leva pra muleta
	var erguida := _quadro(g.global_position + fr * 0.42 + Vector3.UP * 1.3 + es * 0.42,
		-es + Vector3.DOWN * 0.25 + fr * 0.1, Vector3.UP)
	ok = await _fase(0.75, func(k: float) -> void:
		var e := _suave(k)
		_corpo(Vector3(-PENDE, -0.06 * (1.0 - e), -0.05 * (1.0 - e)))
		_tronco(fr * 0.1 + Vector3.UP, 0.5)
		_segurar(solta.interpolate_with(erguida, e), PEGA_SOLTA.lerp(PEGA_ERGUIDA, e), 1.0))
	if not ok:
		return
	_ponta = _no_chao(g.global_position + fr * 0.55 + es * 0.16)
	ok = await _fase(0.7, func(k: float) -> void:
		var e := _suave(k)
		_corpo(Vector3(-PENDE, 0.0, 0.0))
		_tronco(fr * 0.3 + Vector3.UP, 0.6)
		_segurar(erguida.interpolate_with(_muleta(), e), PEGA_ERGUIDA.lerp(PEGA_MULETA, e), 1.0))
	if not ok:
		return
	_som(SOM_MULETA, 1.4, -10.0)
	ocupada = false
	ativa = true
	_prox_tiro = _relogio + PRIMEIRO_TIRO


# ==============================================================================
# DE PERNA NA MÃO
# ==============================================================================

## A IA de uma perna só (o boss chama antes do move_and_slide): vira pra ele,
## anda de muleta até PERTO e, de tempos em tempos, para e atira.
func ia(delta: float, jogador: Node3D) -> void:
	var para := jogador.global_position - g.global_position
	para.y = 0.0
	var dist := para.length()
	var alvo_giro := atan2(para.x, para.z)
	g.rotation.y = rotate_toward(g.rotation.y, alvo_giro, (GIRO_MIRANDO if _atacando else GIRO) * delta)
	_movendo = false
	if _atacando:
		return
	if _relogio > _prox_tiro and dist < ALCANCE_TIRO \
			and absf(angle_difference(g.rotation.y, alvo_giro)) < 0.5 and _ve(jogador):
		_atacar(jogador)
		return
	if dist > PERTO:
		var fr := _frente()
		g.velocity.x = fr.x * VELOCIDADE
		g.velocity.z = fr.z * VELOCIDADE
		_movendo = true


func _physics_process(delta: float) -> void:
	_relogio += delta
	_seguir_toco()
	if not ativa or not is_instance_valid(g) or g.get("dead") == true:
		return
	_coice = move_toward(_coice, 0.0, delta * 4.0)
	var jogador := get_tree().get_first_node_in_group("player") as Node3D
	if jogador and _mistura > 0.0:
		var alvo := _peito(jogador)
		_mira = _mira.lerp(alvo, 1.0 - exp(-_segue * delta))
	_passo_de_muleta(delta)
	var t := _muleta()
	var pega := PEGA_MULETA
	if _mistura > 0.0:
		t = t.interpolate_with(_espingarda(), _mistura)
		pega = PEGA_MULETA.lerp(PEGA_ESPINGARDA, _mistura)
	_perna_boa(1.0)
	_corpo(Vector3(-PENDE, _sobe, 0.0))
	var fr := _frente()
	var tronco_muleta := fr * 0.5 + Vector3.UP
	var tronco_mira := fr * -0.06 + Vector3.UP
	_tronco(tronco_muleta.lerp(tronco_mira, _mistura), 0.6)
	_segurar(t, pega, 1.0)


## A muleta, de ponta-cabeça: o toco da coxa em `_ponta`, no chão, e o pé lá
## em cima, nas mãos, à frente do peito.
func _muleta() -> Transform3D:
	var fr := _frente()
	var no_chao := _ponta + Vector3.UP * TOCO_NO_CHAO
	var topo := g.global_position + fr * 0.32 + _esq() * 0.1 + Vector3.UP * 0.95
	return _quadro(no_chao, topo - no_chao, fr)


## A espingarda: o pé no ombro direito e o toco da coxa apontado pra `_mira`.
func _espingarda() -> Transform3D:
	var fr := _frente()
	var ombro := g.global_position + Vector3.UP * 1.14 + fr * 0.24 - _esq() * 0.1
	var rumo := _mira - ombro
	if rumo.length_squared() < 0.01:
		rumo = fr
	rumo = (rumo.normalized() + Vector3.UP * 0.35 * _coice).normalized()
	ombro -= rumo * 0.12 * _coice
	return _perna_pelo_pe(ombro, rumo, Vector3.UP)


## Muleta vai, corpo passa, pé vai. Parada, ela ainda acerta a muleta e o pé
## até ficarem no lugar.
func _passo_de_muleta(delta: float) -> void:
	var fr := _frente()
	var es := _esq()
	var base := g.global_position
	var ponta_ideal := base + fr * 0.55 + es * 0.16
	var pe_ideal := base + fr * 0.02 - es * 0.08
	if _movendo:
		ponta_ideal += fr * VELOCIDADE * PERIODO * 0.5
		pe_ideal += fr * VELOCIDADE * PERIODO * 0.35
	ponta_ideal = _no_chao(ponta_ideal)
	pe_ideal = _no_chao(pe_ideal)
	if not _no_ciclo:
		var longe := _ponta.distance_to(ponta_ideal) > 0.14 or _pe.distance_to(pe_ideal) > 0.12
		if not (_movendo or longe) or _atacando:
			_sobe = move_toward(_sobe, 0.0, delta * 0.3)
			return
		_no_ciclo = true
		_ciclo = 0.0
		_muleta_saiu = false
		_pe_saiu = false
	_ciclo += delta / PERIODO
	if not _muleta_saiu:
		_muleta_saiu = true
		_ponta_de = _ponta
		_ponta_para = ponta_ideal
	var km := clampf(_ciclo / 0.42, 0.0, 1.0)
	if km < 1.0:
		_ponta = _ponta_de.lerp(_ponta_para, _suave(km)) + Vector3.UP * sin(PI * km) * 0.14
	elif _ponta.y > _ponta_para.y + 0.001:
		_ponta = _ponta_para
		_som(SOM_MULETA, randf_range(1.3, 1.5), -12.0)
	if _ciclo >= 0.5 and not _pe_saiu:
		_pe_saiu = true
		_pe_de = _pe
		_pe_para = pe_ideal
	var kp := clampf((_ciclo - 0.5) / 0.38, 0.0, 1.0)
	if _pe_saiu:
		_pe = _pe_de.lerp(_pe_para, _suave(kp)) + Vector3.UP * sin(PI * kp) * 0.11
	# o corpo sobe pulando por cima da muleta enquanto o pé está no ar
	_sobe = 0.035 * sin(PI * kp) - 0.02 * sin(PI * km)
	if _ciclo >= 1.0:
		_no_ciclo = false
		_pe = _pe_para


func _atacar(jogador: Node3D) -> void:
	_atacando = true
	_segue = SEGUE_MIRANDO
	_mira = _peito(jogador)
	# ergue a perna no ombro
	var ok: bool = await _fase(0.55, func(k: float) -> void: _mistura = _suave(k))
	if not ok:
		return
	_som(SOM_RUGIDO, 1.35, -6.0)
	ok = await _esperar(0.45)
	if not ok:
		return
	# o FLASH: a mira trava
	_flash_vermelho()
	_segue = SEGUE_TRAVADA
	ok = await _esperar(0.42)
	if not ok:
		return
	for i in 2:
		_atirar()
		ok = await _esperar(ENTRE_TIROS if i == 0 else 0.55)
		if not ok:
			return
		_segue = SEGUE_TRAVADA * 1.5
	ok = await _fase(0.5, func(k: float) -> void: _mistura = 1.0 - _suave(k))
	if not ok:
		return
	_atacando = false
	_prox_tiro = _relogio + randf_range(ESPERA_TIRO.x, ESPERA_TIRO.y)


func _atirar() -> void:
	if not is_instance_valid(_perna):
		return
	var t := _perna.global_transform
	var rumo := -t.basis.y.normalized()
	var boca := t.origin + rumo * 0.06
	var alvo := _mira
	SangueAcido.disparar(g.get_parent(), boca, alvo, g)
	_jorro(boca, (alvo - boca), 30, 4.0, 18.0)
	_som(SOM_JORRO, randf_range(0.55, 0.65), 6.0)
	_som(SOM_GOTA, randf_range(0.7, 0.8), 0.0)
	_coice = 1.0


## O corpo e a perna acendem em vermelho por um instante (antes do tiro).
func _flash_vermelho() -> void:
	if _flash == null:
		_flash = StandardMaterial3D.new()
		_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_flash.albedo_color = Color(1.0, 0.04, 0.02, 0.0)
	_malha.material_overlay = _flash
	if is_instance_valid(_malha_perna):
		_malha_perna.material_overlay = _flash
	_visual.set("veias", 1.0)
	var t := create_tween()
	t.tween_property(_flash, "albedo_color:a", 0.95, 0.08)
	t.tween_property(_flash, "albedo_color:a", 0.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_visual, "veias", 0.35, 0.5)
	t.tween_callback(func() -> void:
		if is_instance_valid(_malha):
			_malha.material_overlay = null
		if is_instance_valid(_malha_perna):
			_malha_perna.material_overlay = null)
	_som(SOM_GRITO, 1.5, -4.0)


## Ela morreu: os alvos soltam (o `morrer` cai sozinho) e a perna cai no chão.
func morreu() -> void:
	_atacando = false
	if _pose:
		for c in ["perna_d", "perna_e", "tronco", "braco_e", "braco_d"]:
			_pose.peso(c, 0.0)
	if is_instance_valid(_visual):
		_visual.position = Vector3.ZERO
	if not is_instance_valid(_perna):
		return
	var fr := _frente()
	var deitada := _quadro(_no_chao(_perna.global_position) + Vector3.UP * 0.09 - _esq() * 0.1,
		fr.rotated(Vector3.UP, randf_range(-0.8, 0.8)), Vector3.UP)
	var t := _perna.create_tween()
	t.tween_property(_perna, "global_transform", deitada, 0.45).set_trans(Tween.TRANS_QUAD) \
		.set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void: _som(SOM_MULETA, 0.9, -4.0))


## A perna que ela arrancou (largada no chão quando a fase 1 morre) sai do
## boss e fica na cena, pra voltar pro corpo na cutscene da transformação
## (`evento_dona_nice._perna_volta`). Null se ela ainda tinha as duas pernas.
func entregar_perna() -> Node3D:
	if not is_instance_valid(_perna):
		return null
	var cena := get_tree().current_scene
	if cena == null:
		return null
	var p := _perna
	_perna = null
	p.reparent(cena, true)
	return p


# ==============================================================================
# PEÇAS DA POSE
# ==============================================================================

## A perna boa plantada em `_pe` (peso 0..1).
func _perna_boa(peso: float) -> void:
	_pose.mirar("perna_d", ["thigh.R", "shin.R"], "foot.R", _pe + Vector3.UP * TORNOZELO, peso, _frente())


## Desloca o corpo (no espaço dela: x = esquerda dela, y = cima, z = frente).
func _corpo(local: Vector3) -> void:
	_visual.position = local


func _tronco(rumo: Vector3, peso: float) -> void:
	var base: Vector3 = _pose.osso_no_mundo("spine")
	_pose.mirar("tronco", ["spine", "chest"], "upper_chest", base + rumo.normalized(), peso)


## As duas mãos em pontos do mundo, cotovelos pra baixo e pra fora.
func _maos(mao_e: Vector3, mao_d: Vector3, peso: float) -> void:
	var es := _esq()
	var fr := _frente()
	_pose.mirar("braco_e", ["upper_arm.L", "forearm.L"], "hand.L", mao_e, peso,
		Vector3.DOWN * 0.6 + es * 0.7 - fr * 0.2)
	_pose.mirar("braco_d", ["upper_arm.R", "forearm.R"], "hand.R", mao_d, peso,
		Vector3.DOWN * 0.6 - es * 0.7 - fr * 0.2)


## Põe a perna em `t` e as mãos nela (`pega` = [esquerda, direita] ao longo do
## eixo), cada mão um pouco pro lado dela, por fora da perna.
func _segurar(t: Transform3D, pega: Vector2, peso: float) -> void:
	if is_instance_valid(_perna):
		_perna.global_transform = t
	var es := _esq()
	_maos(_ponto(t, pega.x) + es * 0.05 + Vector3.UP * 0.03,
		_ponto(t, pega.y) - es * 0.05 + Vector3.UP * 0.03, peso)


func _criar_perna(t: Transform3D) -> void:
	_perna = Node3D.new()
	_perna.name = "perna_da_dona_nice"
	# filha do boss (some com ele), mas no mundo
	_perna.top_level = true
	g.add_child(_perna)
	_perna.global_transform = t
	_malha_perna = MeshInstance3D.new()
	_malha_perna.mesh = _dados["malha"]
	_malha_perna.transform = (_dados["quadro"] as Transform3D).affine_inverse()
	_perna.add_child(_malha_perna)
	# o toco da coxa (a "boca" da espingarda) e o sangue pingando dele
	var corte := _disco(0.085)
	corte.scale = Vector3(1.0, 0.35, 1.0)
	_perna.add_child(corte)
	var pinga := _gotejar()
	pinga.position = Vector3.UP * -0.02
	_perna.add_child(pinga)
	pinga.emitting = true


## O toco no quadril (segue o osso) e o sangue escorrendo dele.
func _criar_toco() -> void:
	_toco = _disco(0.07)
	_toco.scale = Vector3(1.0, 0.55, 1.0)
	_toco.top_level = true
	g.add_child(_toco)
	_pingo = _gotejar()
	_pingo.top_level = true
	g.add_child(_pingo)
	_pingo.emitting = true
	_seguir_toco()


func _seguir_toco() -> void:
	if not is_instance_valid(_toco) or _pose == null:
		return
	var p: Vector3 = _pose.osso_no_mundo("thigh.L")
	_toco.global_position = p
	if is_instance_valid(_pingo):
		_pingo.global_position = p + Vector3.DOWN * 0.04


func _gotejar() -> CPUParticles3D:
	var p := Poderes.particulas(COR_SANGUE, Color(0.25, 0.0, 0.0, 0.0), 18, 0.6, 0.02, 0.04, 0.5, false, false)
	p.name = "pingando"
	p.emission_sphere_radius = 0.04
	p.spread = 25.0
	p.direction = Vector3.DOWN
	p.gravity = Vector3(0.0, -9.0, 0.0)
	return p


func _jorro(onde: Vector3, rumo: Vector3, quantas: int, vel: float, abre: float = 35.0) -> void:
	var cena := get_tree().current_scene
	if cena == null:
		return
	var j := Poderes.particulas(COR_SANGUE, Color(0.25, 0.0, 0.0, 0.0), quantas, 0.7, 0.025, 0.07, vel, true, false)
	j.emission_sphere_radius = 0.04
	j.direction = rumo.normalized() if rumo.length_squared() > 0.0001 else Vector3.UP
	j.spread = abre
	j.gravity = Vector3(0.0, -9.8, 0.0)
	cena.add_child(j)
	j.global_position = onde
	j.emitting = true
	var some := j.create_tween()
	some.tween_interval(1.6)
	some.tween_callback(j.queue_free)


func _disco(raio: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = raio
	s.height = raio * 2.0
	s.radial_segments = 12
	s.rings = 6
	mi.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.2, 0.0, 0.01)
	m.roughness = 0.55
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# ==============================================================================
# UTILIDADES
# ==============================================================================

func _frente() -> Vector3:
	var f := g.global_basis.z
	f.y = 0.0
	return f.normalized() if f.length_squared() > 0.0001 else Vector3.BACK


## A esquerda dela (o +X local: a perna arrancada é a esquerda).
func _esq() -> Vector3:
	var e := g.global_basis.x
	e.y = 0.0
	return e.normalized() if e.length_squared() > 0.0001 else Vector3.RIGHT


func _no_chao(p: Vector3) -> Vector3:
	return Vector3(p.x, g.global_position.y, p.z)


## O peito do Maycow (a origem do jogador fica no meio do corpo).
func _peito(jogador: Node3D) -> Vector3:
	return jogador.global_position + Vector3.UP * 0.3


func _ve(jogador: Node3D) -> bool:
	var fora: Array[RID] = [g.get_rid()]
	if jogador is CollisionObject3D:
		fora.append((jogador as CollisionObject3D).get_rid())
	var q := PhysicsRayQueryParameters3D.create(g.global_position + Vector3.UP * 1.2, _peito(jogador), 3, fora)
	return g.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _parar() -> bool:
	return not is_instance_valid(g) or g.get("dead") == true or g.get("cutscene_mode") == true


func _fase(duracao: float, passo: Callable) -> bool:
	var t := 0.0
	while t < duracao:
		await get_tree().physics_frame
		if _parar():
			return false
		t += get_physics_process_delta_time()
		passo.call(clampf(t / duracao, 0.0, 1.0))
	return true


func _esperar(segundos: float) -> bool:
	return await _fase(segundos, func(_k: float) -> void: pass)


static func _suave(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)


func _som(caminho: String, tom: float, volume: float) -> void:
	if not ResourceLoader.exists(caminho) or not is_instance_valid(g):
		return
	var s := AudioStreamPlayer3D.new()
	s.stream = load(caminho)
	s.pitch_scale = tom
	s.volume_db = volume
	s.unit_size = 10.0
	s.max_distance = 40.0
	g.add_child(s)
	s.position = Vector3.UP * 1.2
	s.play()
	s.finished.connect(s.queue_free)
