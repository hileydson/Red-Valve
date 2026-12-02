extends Node

## Monta os clipes de primeira pessoa da MK3 e da Granola na
## `armas_fp_clipes.tres` (a biblioteca do AnimationPlayer da mao_armada).
##
##     Godot_v4.6.1 --headless --path red-valve res://tools/maos_fp/gerar_clipes_armas_novas.tscn
##
## Cena (e nao `-s`): a mao_armada tem scripts que leem autoload.
##
## MK3: idle/tiro/sacar/guardar sao os da pistola com os caminhos trocados
## (Armas/Pistola -> Armas/Mk3; o pente da arma e' o `Modelo/Pente`). A recarga
## e' propria: a mao esquerda vai ao pente (na frente do guarda-mato), puxa,
## JOGA FORA (ele sai voando pra esquerda e cai), busca outro no bolso e
## encaixa por baixo; depois bate no ferrolho, como a pistola.
##
## Granola: idle/tiro/sacar/guardar sao os da cacadeira, sem as trilhas da
## dobra e das camaras. A recarga: a mao larga o tubo, pega o foguete no cinto,
## traz ate' a frente da boca e empurra a cauda fina pra dentro; a ogiva fica
## pra fora (o `MunicaoNaArma`, que o codigo liga quando o foguete entra).
##
## As poses-chave da mao e da municao NAO sao chutadas: saem da geometria da
## cena (onde o pente esta' na arma, onde fica a boca do cano), entao o pente
## na mao encaixa exatamente no lugar do pente da arma, e o foguete na mao
## desliza exatamente pra posicao do foguete carregado.
##
## A RECARGA DA PISTOLA tambem sai daqui (`_pistola_recarga`, reescrita no
## lugar) e a da MK3 parte dela: as duas seguem a troca de pente de verdade
## (ver `_recarga_de_pente`). O `autor_armas_editaveis.gd` ainda tem a recarga
## antiga da pistola; rodar ele desfaz esta, rodar este de novo refaz.
##
## Rodar de novo REESCREVE os clipes mk3_*, granola_* e pistola_recarga (e so'
## eles).

const BIBLIOTECA := "res://assets/3d_model/player/hands/maos_fp/armas_fp_clipes.tres"
const CENA := "res://scenes/player/first_person_view/mao_armada.tscn"

var lib: AnimationLibrary
var raiz: Node3D


func _ready() -> void:
	lib = load(BIBLIOTECA)
	raiz = load(CENA).instantiate()
	add_child(raiz)
	raiz.process_mode = Node.PROCESS_MODE_DISABLED
	for nome in lib.get_animation_list():
		if String(nome).begins_with("mk3_") or String(nome).begins_with("granola_"):
			lib.remove_animation(nome)
	_pistola_recarga()
	_mk3()
	_granola()
	var erro := ResourceSaver.save(lib, BIBLIOTECA)
	print("clipes gravados: ", erro, " ", lib.get_animation_list())
	get_tree().quit()


# ------------------------------------------------------------------ comum
func _copiar(origem: String, destino: String, trocas: Array, fora: Array) -> Animation:
	var a: Animation = lib.get_animation(origem).duplicate(true)
	for t in range(a.get_track_count() - 1, -1, -1):
		var caminho := String(a.track_get_path(t))
		var sai := false
		for f in fora:
			if caminho.contains(f):
				sai = true
		if sai:
			a.remove_track(t)
			continue
		for tr in trocas:
			caminho = caminho.replace(tr[0], tr[1])
		a.track_set_path(t, NodePath(caminho))
	lib.add_animation(destino, a)
	return a


func _trilha(a: Animation, tipo: int, caminho: String) -> int:
	var i := a.find_track(NodePath(caminho), tipo)
	if i >= 0:
		a.remove_track(i)
	i = a.add_track(tipo)
	a.track_set_path(i, NodePath(caminho))
	if tipo == Animation.TYPE_VALUE:
		a.value_track_set_update_mode(i, Animation.UPDATE_DISCRETE if caminho.ends_with(":visible") else Animation.UPDATE_CONTINUOUS)
	return i


func _chaves(a: Animation, tipo: int, caminho: String, chaves: Array) -> void:
	var i := _trilha(a, tipo, caminho)
	for k in chaves:
		match tipo:
			Animation.TYPE_POSITION_3D:
				a.position_track_insert_key(i, k[0], k[1])
			Animation.TYPE_ROTATION_3D:
				var v = k[1]
				var q: Quaternion = v if v is Quaternion else Quaternion.from_euler(v * PI / 180.0)
				a.rotation_track_insert_key(i, k[0], q)
			_:
				a.track_insert_key(i, k[0], k[1])


func _eventos(a: Animation, chaves: Array) -> void:
	var i := _trilha(a, Animation.TYPE_METHOD, ".")
	for k in chaves:
		a.track_insert_key(i, k[0], {"method": &"evento_recarga", "args": [k[1]]})


func _no(caminho: String) -> Node3D:
	return raiz.get_node("rig/" + caminho) as Node3D


func _pose(pos: Vector3, rot_graus: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(rot_graus * PI / 180.0), pos)


## Pulso (controle de mao) a partir de onde a palma deve ficar: -Z do controle
## segue os dedos, +Y aponta pra palma.
func _pulso(palma: Vector3, dedos: Vector3, normal_palma: Vector3, recuo := 0.09, afasta := 0.035) -> Transform3D:
	var z := -dedos.normalized()
	var y := (normal_palma - z * normal_palma.dot(z)).normalized()
	var x := y.cross(z).normalized()
	var b := Basis(x, y, z)
	return Transform3D(b, palma - dedos.normalized() * recuo - normal_palma.normalized() * afasta)


## A dobra maxima do punho esquerdo nas recargas, em graus: o angulo entre os
## dedos e a linha do antebraco (do cotovelo ao pulso). As poses da mao saem
## da geometria da arma e, cruas, dobravam o punho ate' 150 graus.
const LIMITE_PULSO := 55.0


## Desentorta o punho: gira a pose da mao em volta da PALMA ate' os dedos
## ficarem a no maximo LIMITE_PULSO da linha do antebraco. E' a conta do
## `_assentar_pulso` da mao_armada, mas feita na pose: o braco continua saindo
## do mesmo cotovelo, e o que esta' na mao (pente, foguete) e' recalculado a
## partir da pose nova, entao continua encaixando exato.
func _desentortar(pose: Transform3D, pai: Node3D) -> Transform3D:
	var rig := raiz.get_node("rig") as Node3D
	var cotovelo := rig.to_global(rig.get("cotovelo_esquerdo"))
	var limite := deg_to_rad(LIMITE_PULSO)
	var g := pai.global_transform * pose
	for _i in 4:
		var dedos := -g.basis.z.normalized()
		var antebraco := (g.origin - cotovelo).normalized()
		var angulo := dedos.angle_to(antebraco)
		if angulo <= limite + 0.001:
			break
		var palma := g.origin + dedos * 0.09 + g.basis.y.normalized() * 0.035
		var giro := Basis(dedos.cross(antebraco).normalized(), angulo - limite)
		g = Transform3D(giro * g.basis, palma + giro * (g.origin - palma))
	return pai.global_transform.affine_inverse() * g


# ------------------------------------------------------------------ recargas de pente
## A recarga das duas pistolas de pente (pistola e MK3), do jeito que se faz de
## verdade numa troca rapida:
##
## 1. a arma sobe e deita pro lado da mao esquerda (o "espaco de trabalho"
##    na frente do peito, onde os olhos enxergam o poco do pente);
## 2. o pente vazio SAI: na pistola o polegar direito aperta o retem e ele cai
##    sozinho pelo peso; na MK3 (pente na frente do guarda-mato, como uma
##    TEC-9) a mao esquerda agarra o pente pela base, puxa pra baixo e larga;
## 3. a mao esquerda vai ao porta-pentes no cinto e volta com o pente novo:
##    a base na palma, o indicador correndo pela FRENTE do pente;
## 4. o pente entra primeiro inclinado, a traseira dele encostada na traseira
##    do poco, endireita e e' empurrado ate' o fim; a palma da' o tapa na base
##    (a arma sobe um pouco com o tapa);
## 5. a mao vai por cima da traseira do ferrolho, agarra e puxa pra tras.
##
## Nada aqui e' chute: o eixo do pente, a base, o topo e a frente saem dos
## VERTICES do pente da cena, e a pose da mao em cada chave e' derivada da pose
## do PENTE que esta' nela. Como o pente na mao e' rigido em relacao a mao, ele
## nunca fica solto no ar nem torto: entra alinhado com o poco porque a conta
## parte do pente encaixado.
##
## Os eventos (som, municao) caem nos mesmos momentos do gesto.

## A linha do tempo de cada arma, em segundos.
const T_PISTOLA := {
	"ergue": 0.30, "polegar": 0.36, "solta": 0.40, "cai_som": 0.92,
	"desce": 0.30, "bolso": 0.62, "sobe_fora": 0.95, "sobe": 1.22, "indexa": 1.46, "entra": 1.58,
	"assenta": 1.68, "tapa": 1.74, "larga": 1.84, "abaixa": 1.96,
	"sobre": 2.14, "agarra": 2.26, "puxado": 2.38, "solto_ferrolho": 2.44, "afasta": 2.62, "fim": 3.0,
}
const T_MK3 := {
	"ergue": 0.30, "chega": 0.30, "agarra_velho": 0.42, "retem": 0.48, "puxa": 0.62, "afasta_velho": 0.70,
	"larga_velho": 0.72, "cai_som": 1.10,
	"bolso": 0.98, "sobe_fora": 1.18, "sobe": 1.36, "indexa": 1.58, "entra": 1.70,
	"assenta": 1.78, "tapa": 1.84, "larga": 1.94, "abaixa": 2.06,
	"sobre": 2.20, "agarra": 2.32, "puxado": 2.44, "solto_ferrolho": 2.50, "afasta": 2.66, "fim": 3.0,
}
## Dedos da mao esquerda (falanges em graus).
const DEDOS_ABERTOS := Vector3(12, 15, 8)
const DEDOS_NO_PENTE := Vector3(58, 62, 34)
const INDICADOR_NO_PENTE := Vector3(8, 10, 6)
const POLEGAR_NO_PENTE := Vector3(30, 22, 14)
const DEDOS_NO_FERROLHO := Vector3(48, 58, 36)
const POLEGAR_NO_FERROLHO := Vector3(35, 30, 18)


func _pistola_recarga() -> void:
	var a: Animation = lib.get_animation("pistola_recarga")
	_recarga_de_pente(a, "Armas/Pistola", _no("Armas/Pistola/Movimento/Carregador"),
		_no("Armas/Pistola/Movimento/Modelo/Ferrolho"), "Armas/Pistola/Movimento/Carregador:visible", false)


## Os vertices de um no' (e das malhas dentro dele) no espaco de `ref`.
func _vertices(no: Node3D, ref: Node3D) -> PackedVector3Array:
	var pontos := PackedVector3Array()
	var malhas: Array = no.find_children("*", "MeshInstance3D", true, false)
	if no is MeshInstance3D:
		malhas.append(no)
	var para_ref := ref.global_transform.affine_inverse()
	for m in malhas:
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := para_ref * mi.global_transform
		for s in mi.mesh.get_surface_count():
			for v in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				pontos.append(xf * v)
	return pontos


## O pente, no espaco do Movimento da arma: o eixo de encaixe (o comprimento
## do pente, da base pro topo, pela componente principal dos vertices), a
## frente (pro lado do cano), o lado (direita da arma) e a base e o topo.
func _geometria_do_pente(pente: Node3D, movimento: Node3D) -> Dictionary:
	var pontos := _vertices(pente, movimento)
	var centro := Vector3.ZERO
	for p in pontos:
		centro += p
	centro /= float(pontos.size())
	var linhas := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	for p in pontos:
		var d := p - centro
		linhas[0] += d * d.x
		linhas[1] += d * d.y
		linhas[2] += d * d.z
	var eixo := Vector3.UP
	for _i in 60:
		eixo = Vector3((linhas[0] as Vector3).dot(eixo), (linhas[1] as Vector3).dot(eixo), (linhas[2] as Vector3).dot(eixo)).normalized()
	if eixo.y < 0.0:
		eixo = -eixo
	var frente := (Vector3.FORWARD - eixo * Vector3.FORWARD.dot(eixo)).normalized()
	var lado := frente.cross(eixo).normalized()
	var baixo := INF
	var alto := -INF
	var diante := -INF
	var atras := INF
	for p in pontos:
		var d := p - centro
		baixo = minf(baixo, d.dot(eixo))
		alto = maxf(alto, d.dot(eixo))
		diante = maxf(diante, d.dot(frente))
		atras = minf(atras, d.dot(frente))
	return {"centro": centro, "eixo": eixo, "frente": frente, "lado": lado,
		"base": centro + eixo * baixo, "topo": centro + eixo * alto, "comprimento": alto - baixo,
		"frente_do_pente": centro + frente * diante, "tras_do_pente": centro + frente * atras,
		"topo_tras": centro + eixo * alto + frente * atras}


## Gira `xf` em volta de um eixo que passa por `ponto`.
func _girar_em(xf: Transform3D, ponto: Vector3, eixo: Vector3, angulo: float) -> Transform3D:
	var b := Basis(eixo.normalized(), angulo)
	return Transform3D(b * xf.basis, ponto + b * (xf.origin - ponto))


func _recarga_de_pente(a: Animation, arma_caminho: String, pente: Node3D, ferrolho: Node3D,
		pente_visivel: String, puxa_o_velho: bool) -> void:
	var T: Dictionary = T_MK3 if puxa_o_velho else T_PISTOLA
	a.length = T["fim"]
	var arma := _no(arma_caminho)
	var movimento := _no(arma_caminho + "/Movimento")
	var c := arma_caminho + "/ControleRecargaEsquerdo"
	var g := _geometria_do_pente(pente, movimento)
	var U: Vector3 = g["eixo"]
	var F: Vector3 = g["frente"]
	var R: Vector3 = g["lado"]

	# a arma erguida e deitada pra esquerda (a mesma pose de antes: o
	# enquadramento ja' era o certo), e o "pra baixo" da tela visto dela
	var erguida := _pose(Vector3(-0.045, 0.165, -0.015), Vector3(27, -12, -32))
	var no_rig: Transform3D = _no("Armas").transform * arma.transform
	var baixo_tela := ((no_rig * erguida).basis.inverse() * Vector3.DOWN).normalized()
	# o tapa na base levanta a arma 1 cm pelo eixo do pente
	var com_tapa := Transform3D(erguida.basis, erguida.origin + erguida.basis * U * 0.011)
	# no puxar do ferrolho a arma vai um pouco pra frente (empurra-e-puxa)
	var empurrada := Transform3D(erguida.basis, erguida.origin + erguida.basis * F * 0.014)

	# ---- a pegada do pente: a base na palma, os dedos subindo pela frente e
	# cruzando pra direita (o pulso fica embaixo e a esquerda, do lado do
	# cotovelo, longe da mao direita no cabo)
	var palma: Vector3 = (g["base"] as Vector3) - U * 0.006 + F * 0.012
	var dedos := (F * 0.55 + U * 0.55 + R * 0.40).normalized()
	var pega_mov := _pulso(palma, dedos, U, 0.085, 0.030)
	# o pente na mao: e' o pente da arma visto da mao nessa pose
	var pente_no_mov: Transform3D = (movimento.global_transform.affine_inverse() * pente.global_transform)
	var na_mao := pega_mov.affine_inverse() * pente_no_mov
	# a pose da mao que poe o pente em `p` (no espaco do Movimento)
	var mao_do_pente := func(p: Transform3D) -> Transform3D: return p * na_mao.affine_inverse()

	# o pente nas etapas do encaixe, no espaco do Movimento
	var topo_tras: Vector3 = g["topo_tras"]
	var comp: float = g["comprimento"]
	var indexa := _girar_em(Transform3D(pente_no_mov.basis, pente_no_mov.origin - U * comp * 0.42), topo_tras - U * comp * 0.42, R, deg_to_rad(-9.0))
	var entra := Transform3D(pente_no_mov.basis, pente_no_mov.origin - U * comp * 0.16)
	var sobe := _girar_em(Transform3D(pente_no_mov.basis, pente_no_mov.origin - U * 0.20 - R * 0.07 + F * 0.03), g["centro"], F, deg_to_rad(-24.0))
	sobe = _girar_em(sobe, g["centro"], R, deg_to_rad(-14.0))
	var sobe_fora := Transform3D(sobe.basis, sobe.origin + baixo_tela * 0.22 - R * 0.06)

	# ---- o ferrolho: pinca pela LATERAL esquerda da traseira (a palma contra
	# o lado do ferrolho, os dedos subindo por cima dele). Com a mao por cima,
	# palma pra baixo, o cotovelo tinha de subir e o antebraco tapava a tela.
	var caixa_f := AABB()
	var vf := _vertices(ferrolho, movimento)
	caixa_f.position = vf[0]
	for p in vf:
		caixa_f = caixa_f.expand(p)
	var lateral := Vector3(caixa_f.position.x - 0.010, caixa_f.end.y - 0.022, caixa_f.end.z - 0.035)
	var sobre_mov := _pulso(lateral, (Vector3.UP * 0.82 + Vector3.FORWARD * 0.18).normalized(), Vector3.RIGHT, 0.075, 0.026)
	var acima_mov := Transform3D(sobre_mov.basis, sobre_mov.origin + Vector3.LEFT * 0.04 + Vector3.DOWN * 0.03)
	var puxado_mov := Transform3D(sobre_mov.basis, sobre_mov.origin + Vector3.BACK * 0.035)

	var repouso: Transform3D = _no(c).transform
	# a mao no cinto (fora da tela): o mesmo lugar de antes
	var bolso := _pose(Vector3(-0.388, -0.389, -0.008), Vector3(49.079, -138.0, 136.124))

	var poses := []          # [t, pose no espaco da arma]
	var dedos_k := []        # [t, dedos, indicador, polegar]
	var mov_k := [[0.0, Transform3D.IDENTITY], [T["ergue"], erguida]]
	poses.append([0.0, repouso])
	dedos_k.append([0.0, Vector3(18, 24, 16), Vector3(18, 24, 16), Vector3(20, 20, 12)])

	var descarte := []       # o pente velho caindo: [t, pose no Movimento]
	if puxa_o_velho:
		# a mao vai ao pente velho, agarra pela base, aperta o retem e puxa
		var chega := Transform3D(pega_mov.basis, pega_mov.origin - U * 0.05 - R * 0.03)
		var puxa_p := Transform3D(pente_no_mov.basis, pente_no_mov.origin - U * (comp + 0.02) - R * 0.02)
		var afasta_p := _girar_em(Transform3D(puxa_p.basis, puxa_p.origin - R * 0.07 + baixo_tela * 0.03), puxa_p.origin, F, deg_to_rad(-30.0))
		poses.append([T["chega"], erguida * chega])
		poses.append([T["agarra_velho"], erguida * pega_mov])
		poses.append([T["retem"], erguida * pega_mov])
		poses.append([T["puxa"], erguida * mao_do_pente.call(puxa_p)])
		poses.append([T["afasta_velho"], erguida * mao_do_pente.call(afasta_p)])
		dedos_k.append([T["chega"], DEDOS_ABERTOS, DEDOS_ABERTOS, Vector3(18, 20, 10)])
		dedos_k.append([T["agarra_velho"], DEDOS_NO_PENTE, INDICADOR_NO_PENTE, POLEGAR_NO_PENTE])
		dedos_k.append([T["afasta_velho"], DEDOS_NO_PENTE, INDICADOR_NO_PENTE, POLEGAR_NO_PENTE])
		dedos_k.append([T["larga_velho"] + 0.08, DEDOS_ABERTOS, DEDOS_ABERTOS, Vector3(18, 20, 10)])
		# solto da mao, cai pelo peso (pra baixo da TELA), girando
		var t0: float = T["larga_velho"]
		descarte = [[t0, afasta_p],
			[t0 + 0.12, _girar_em(Transform3D(afasta_p.basis, afasta_p.origin + baixo_tela * 0.10 - R * 0.04), afasta_p.origin, F, deg_to_rad(-25.0))],
			[t0 + 0.30, _girar_em(Transform3D(afasta_p.basis, afasta_p.origin + baixo_tela * 0.85 - R * 0.12), afasta_p.origin, F + R * 0.4, deg_to_rad(-110.0))]]
		poses.append([T["bolso"], bolso])
	else:
		# o polegar direito aperta o retem e o pente cai sozinho: desliza pra
		# fora do poco pelo proprio eixo e depois cai pelo peso
		var t0: float = T["solta"]
		var fora := Transform3D(pente_no_mov.basis, pente_no_mov.origin - U * comp * 0.45)
		descarte = [[t0, pente_no_mov], [t0 + 0.07, fora],
			[t0 + 0.20, _girar_em(Transform3D(fora.basis, fora.origin + baixo_tela * 0.16), fora.origin, R, deg_to_rad(12.0))],
			[t0 + 0.38, _girar_em(Transform3D(fora.basis, fora.origin + baixo_tela * 0.90 + F * 0.05), fora.origin, (R + F * 0.5).normalized(), deg_to_rad(55.0))]]
		# enquanto isso a mao esquerda ja' desce pro cinto
		poses.append([T["desce"], repouso.interpolate_with(bolso, 0.35)])
		poses.append([T["bolso"], bolso])
		dedos_k.append([T["desce"], DEDOS_ABERTOS, DEDOS_ABERTOS, Vector3(18, 20, 10)])

	# pega o pente novo no cinto e traz pro poco
	dedos_k.append([T["bolso"] - 0.06, DEDOS_ABERTOS, DEDOS_ABERTOS, Vector3(18, 20, 10)])
	dedos_k.append([T["bolso"], DEDOS_NO_PENTE, INDICADOR_NO_PENTE, POLEGAR_NO_PENTE])
	poses.append([T["sobe_fora"], erguida * mao_do_pente.call(sobe_fora)])
	poses.append([T["sobe"], erguida * mao_do_pente.call(sobe)])
	poses.append([T["indexa"], erguida * mao_do_pente.call(indexa)])
	poses.append([T["entra"], erguida * mao_do_pente.call(entra)])
	poses.append([T["assenta"], erguida * pega_mov])
	poses.append([T["tapa"], com_tapa * Transform3D(pega_mov.basis, pega_mov.origin + U * 0.004)])
	poses.append([T["larga"], erguida * Transform3D(pega_mov.basis, pega_mov.origin - U * 0.012)])
	poses.append([T["abaixa"], erguida * Transform3D(pega_mov.basis, pega_mov.origin - U * 0.06 - R * 0.05)])
	mov_k.append([T["assenta"], erguida])
	mov_k.append([T["tapa"], com_tapa])
	mov_k.append([T["larga"], erguida])
	dedos_k.append([T["tapa"], DEDOS_NO_PENTE, INDICADOR_NO_PENTE, POLEGAR_NO_PENTE])
	dedos_k.append([T["larga"] + 0.04, DEDOS_ABERTOS, Vector3(14, 14, 8), Vector3(22, 20, 12)])

	# o ferrolho
	poses.append([T["sobre"], erguida * acima_mov])
	poses.append([T["agarra"], erguida * sobre_mov])
	poses.append([T["puxado"], empurrada * puxado_mov])
	poses.append([T["solto_ferrolho"], empurrada * Transform3D(puxado_mov.basis, puxado_mov.origin + Vector3.LEFT * 0.015)])
	poses.append([T["afasta"], erguida * Transform3D(acima_mov.basis, acima_mov.origin + Vector3.LEFT * 0.05 + Vector3.DOWN * 0.06)])
	poses.append([T["fim"], repouso])
	mov_k.append([T["agarra"], erguida])
	mov_k.append([T["puxado"], empurrada])
	mov_k.append([T["solto_ferrolho"] + 0.06, erguida])
	mov_k.append([T["afasta"], erguida])
	mov_k.append([T["fim"], Transform3D.IDENTITY])
	dedos_k.append([T["sobre"], DEDOS_ABERTOS, DEDOS_ABERTOS, Vector3(25, 20, 12)])
	dedos_k.append([T["agarra"], DEDOS_NO_FERROLHO, DEDOS_NO_FERROLHO, POLEGAR_NO_FERROLHO])
	dedos_k.append([T["puxado"], DEDOS_NO_FERROLHO, DEDOS_NO_FERROLHO, POLEGAR_NO_FERROLHO])
	dedos_k.append([T["solto_ferrolho"] + 0.04, DEDOS_ABERTOS, DEDOS_ABERTOS, Vector3(22, 20, 12)])
	dedos_k.append([T["fim"], Vector3(18, 24, 16), Vector3(18, 24, 16), Vector3(20, 20, 12)])

	_chaves(a, Animation.TYPE_POSITION_3D, c, poses.map(func(k): return [k[0], (k[1] as Transform3D).origin]))
	_chaves(a, Animation.TYPE_ROTATION_3D, c, poses.map(func(k): return [k[0], (k[1] as Transform3D).basis.orthonormalized().get_rotation_quaternion()]))
	_chaves(a, Animation.TYPE_POSITION_3D, arma_caminho + "/Movimento", mov_k.map(func(k): return [k[0], (k[1] as Transform3D).origin]))
	_chaves(a, Animation.TYPE_ROTATION_3D, arma_caminho + "/Movimento", mov_k.map(func(k): return [k[0], (k[1] as Transform3D).basis.get_rotation_quaternion()]))
	for dedo in ["medio", "anelar", "mindinho"]:
		_chaves(a, Animation.TYPE_VALUE, c + ":" + dedo, dedos_k.map(func(k): return [k[0], k[1]]))
	_chaves(a, Animation.TYPE_VALUE, c + ":indicador", dedos_k.map(func(k): return [k[0], k[2]]))
	_chaves(a, Animation.TYPE_VALUE, c + ":polegar", dedos_k.map(func(k): return [k[0], k[3]]))
	_chaves(a, Animation.TYPE_VALUE, c + ":torcao_antebraco", [[0.0, 0.0]])
	_chaves(a, Animation.TYPE_VALUE, ".:mao_esquerda_na_recarga", [[0.0, 0.0], [0.10, 0.0],
		[0.30, 1.0], [T["afasta"], 1.0], [T["fim"], 0.0]])

	# o pente na mao (velho ate' largar, novo do cinto ao encaixe), preso a'
	# palma na pose da pegada. A escala do no' da cena fica: a trilha so' leva
	# a rotacao.
	var na_mao_local := na_mao
	_chaves(a, Animation.TYPE_POSITION_3D, c + "/CarregadorNaMao", [[0.0, na_mao_local.origin]])
	_chaves(a, Animation.TYPE_ROTATION_3D, c + "/CarregadorNaMao", [[0.0, na_mao_local.basis.orthonormalized().get_rotation_quaternion()]])
	var vis_mao := [[0.0, false]]
	var vis_arma := [[0.0, true]]
	if puxa_o_velho:
		vis_mao += [[T["agarra_velho"], true], [T["larga_velho"], false]]
		vis_arma += [[T["agarra_velho"], false]]
	else:
		vis_arma += [[T["solta"], false]]
	vis_mao += [[T["bolso"], true], [T["assenta"], false]]
	vis_arma += [[T["assenta"], true]]
	_chaves(a, Animation.TYPE_VALUE, c + "/CarregadorNaMao:visible", vis_mao)
	_chaves(a, Animation.TYPE_VALUE, pente_visivel, vis_arma)

	# o pente velho caindo (filho do Movimento, que esta' parado em `erguida`)
	var s := arma_caminho + "/Movimento/CarregadorSolto"
	var t_ini: float = descarte[0][0]
	var t_fim: float = descarte[-1][0]
	_chaves(a, Animation.TYPE_VALUE, s + ":visible", [[0.0, false], [t_ini, true], [t_fim + 0.02, false]])
	# a cena do CarregadorSolto pode ter escala (a MK3 e' 0,189): a trilha so'
	# leva a posicao e a rotacao, a escala do no' fica
	_chaves(a, Animation.TYPE_POSITION_3D, s, [[0.0, (descarte[0][1] as Transform3D).origin]] + descarte.map(func(k): return [k[0], (k[1] as Transform3D).origin]))
	_chaves(a, Animation.TYPE_ROTATION_3D, s, [[0.0, (descarte[0][1] as Transform3D).basis.orthonormalized().get_rotation_quaternion()]] \
		+ descarte.map(func(k): return [k[0], (k[1] as Transform3D).basis.orthonormalized().get_rotation_quaternion()]))

	# o polegar direito no retem
	var direita := _no(arma_caminho + "/Movimento/PegadaDireita")
	var polegar_base: Vector3 = direita.get("polegar")
	var t_retem: float = T["retem"] if puxa_o_velho else T["polegar"]
	_chaves(a, Animation.TYPE_VALUE, arma_caminho + "/Movimento/PegadaDireita:polegar", [[0.0, polegar_base],
		[t_retem - 0.08, polegar_base], [t_retem, polegar_base + Vector3(12, 18, 8)], [t_retem + 0.10, polegar_base]])

	if puxa_o_velho:
		_eventos(a, [[T["retem"], "mk3_pente_sai"], [T["cai_som"], "mk3_pente_cai"],
			[T["assenta"], "mk3_pente"], [T["puxado"], "mk3_ferrolho"]])
	else:
		_eventos(a, [[T["solta"], "pistola_pente_sai"], [T["cai_som"], "pistola_pente_cai"],
			[T["assenta"], "pente"], [T["puxado"], "pistola_ferrolho"]])
		_chaves(a, Animation.TYPE_VALUE, arma_caminho + ":recuo_ferrolho", [[0.0, 0.0], [T["agarra"], 0.0],
			[T["puxado"], 0.035], [T["solto_ferrolho"] + 0.03, 0.0], [T["fim"], 0.0]])


# ------------------------------------------------------------------ MK3
func _mk3() -> void:
	var trocas := [["Armas/Pistola", "Armas/Mk3"], ["Movimento/Carregador:visible", "Movimento/Modelo/Pente:visible"]]
	var fora := ["recuo_ferrolho"]
	for acao in ["idle", "tiro", "sacar", "guardar"]:
		_copiar("pistola_" + acao, "mk3_" + acao, trocas, fora)
	# o coice da rajada e' mais curto (tres tiros em 0,15 s)
	var tiro := lib.get_animation("mk3_tiro")
	tiro.length = 0.12
	_chaves(tiro, Animation.TYPE_POSITION_3D, "Armas/Mk3/Movimento", [
		[0.0, Vector3.ZERO], [0.03, Vector3(0.003, -0.004, 0.02)], [0.12, Vector3.ZERO]])
	_chaves(tiro, Animation.TYPE_ROTATION_3D, "Armas/Mk3/Movimento", [
		[0.0, Vector3.ZERO], [0.03, Vector3(7, 0, -2)], [0.12, Vector3.ZERO]])

	var a := _copiar("pistola_recarga", "mk3_recarga", trocas, fora)
	_recarga_de_pente(a, "Armas/Mk3", _no("Armas/Mk3/Movimento/Modelo/Pente"),
		_no("Armas/Mk3/Movimento/Modelo/Corpo"), "Armas/Mk3/Movimento/Modelo/Pente:visible", true)


# ------------------------------------------------------------------ Granola
func _granola() -> void:
	var trocas := [["Armas/Shotgun", "Armas/Granola"]]
	# a Granola nao dobra: fora a dobra, as camaras e a pose do apoio (que na
	# cacadeira e' relativa a Articulacao dela)
	var fora := ["Articulacao/Camara"]
	for acao in ["idle", "tiro", "sacar", "guardar"]:
		var c := _copiar("shotgun_" + acao, "granola_" + acao, trocas, fora)
		_tirar_trilhas_de_pose(c, ["Armas/Granola/Movimento/Articulacao", "Armas/Granola/Movimento/Articulacao/ApoioEsquerdo"])
	# o coice do foguete: mais lento que o da cacadeira, e o cano sobe mais
	var tiro := lib.get_animation("granola_tiro")
	_chaves(tiro, Animation.TYPE_POSITION_3D, "Armas/Granola/Movimento", [
		[0.0, Vector3.ZERO], [0.06, Vector3(0.004, -0.004, 0.07)], [0.2, Vector3(0, 0, 0.03)], [0.65, Vector3.ZERO]])
	_chaves(tiro, Animation.TYPE_ROTATION_3D, "Armas/Granola/Movimento", [
		[0.0, Vector3.ZERO], [0.06, Vector3(16, 0, -3)], [0.22, Vector3(6, 0, 0)], [0.65, Vector3.ZERO]])

	var a := _copiar("shotgun_recarga", "granola_recarga", trocas, fora)
	_tirar_trilhas_de_pose(a, ["Armas/Granola/Movimento/Articulacao", "Armas/Granola/Movimento/Articulacao/ApoioEsquerdo"])
	a.length = 2.9
	# tira as chaves de cartucho/dobra da cacadeira que sobraram
	for t in range(a.get_track_count() - 1, -1, -1):
		var caminho := String(a.track_get_path(t))
		if caminho.contains("CartuchoNaMao") or caminho == "." or caminho.contains("ControleEsquerdo") \
				or caminho.ends_with(":apoio_esquerdo") or caminho == "Armas/Granola/Movimento":
			a.remove_track(t)
	# a arma sobe, o cano vira pra cima e pra esquerda (a boca vem pra mao) e
	# recua pro peito, pra boca ficar ao alcance e o foguete entrar sem o braco
	# esticado
	var erguida := _pose(Vector3(-0.03, -0.24, 0.19), Vector3(28, 24, -10))
	_chaves(a, Animation.TYPE_POSITION_3D, "Armas/Granola/Movimento", [
		[0.0, Vector3.ZERO], [0.35, erguida.origin], [2.35, erguida.origin], [2.7, Vector3.ZERO]])
	_chaves(a, Animation.TYPE_ROTATION_3D, "Armas/Granola/Movimento", [
		[0.0, Vector3.ZERO], [0.35, erguida.basis.get_rotation_quaternion()], [2.35, erguida.basis.get_rotation_quaternion()], [2.7, Vector3.ZERO]])
	_chaves(a, Animation.TYPE_VALUE, ".:apoio_esquerdo", [[0.0, 1.0], [0.25, 1.0], [0.45, 0.0], [2.3, 0.0], [2.55, 1.0]])

	# tudo da mao livre (AjusteEsquerdo/ControleEsquerdo) e' no espaco do rig
	var no_rig := _no("Armas").transform * _no("Armas/Granola").transform * erguida
	var municao := _no("Armas/Granola/Movimento/MunicaoNaArma").transform
	var carregado := no_rig * municao
	var tras := (no_rig.basis * Vector3.BACK).normalized()      # do cano pra culatra
	var dir_da_arma := (no_rig.basis * Vector3.RIGHT).normalized()
	# a ogiva do foguete carregado (x -0,6 do .glb dele) e a mao segurando-a
	# pela esquerda. Os dedos ATRAVESSAM o foguete no rumo do antebraco (a
	# pegada de quem segura um bastao): correndo ao longo do cano, pro lado da
	# culatra, eles apontavam de volta pro cotovelo, e o punho chegava dobrado
	# pra tras, com as costas da mao contra o antebraco.
	var ogiva := carregado * Vector3(-0.6, 0.0, 0.0)
	var ajuste := _no("AjusteEsquerdo")
	var antebraco: Vector3 = ogiva - (raiz.get_node("rig").get("cotovelo_esquerdo") as Vector3)
	var dedos := antebraco - tras * antebraco.dot(tras)
	var empurra := _desentortar(_pulso(ogiva, dedos, dir_da_arma, 0.075, 0.04), ajuste)
	# na frente da boca a mao tem a MESMA orientacao do empurrao: o foguete
	# chega alinhado com o cano e so' desliza pra dentro
	var na_frente := Transform3D(empurra.basis, empurra.origin - tras * 0.24)
	var afasta := Transform3D(empurra.basis, empurra.origin - tras * 0.08 - dir_da_arma * 0.05)
	var repouso := _pose(Vector3(-0.23, -0.19, -0.32), Vector3(21.582, -8.531, -88.977))
	var cinto := _desentortar(_pose(Vector3(-0.406, -0.569, -0.217), Vector3(43.875, -91.901, 157.469)), ajuste)
	var descendo := _desentortar(_pose(Vector3(-0.30, -0.45, -0.20), Vector3(43.875, -91.901, 157.469)), ajuste)
	var c := "AjusteEsquerdo/ControleEsquerdo"
	var poses := [[0.0, repouso], [0.45, descendo],
		[0.7, cinto], [0.85, cinto], [1.3, na_frente], [1.62, empurra], [1.8, afasta], [2.3, repouso], [2.9, repouso]]
	_chaves(a, Animation.TYPE_POSITION_3D, c, poses.map(func(k): return [k[0], (k[1] as Transform3D).origin]))
	_chaves(a, Animation.TYPE_ROTATION_3D, c, poses.map(func(k): return [k[0], (k[1] as Transform3D).basis.get_rotation_quaternion()]))
	# o foguete na mao: preso a mao na pose do empurrao, onde ele coincide com
	# o carregado (e na frente, 24 cm antes, ele esta' fora do tubo)
	var na_mao := empurra.affine_inverse() * carregado
	_chaves(a, Animation.TYPE_POSITION_3D, c + "/FogueteNaMao", [[0.0, na_mao.origin]])
	_chaves(a, Animation.TYPE_ROTATION_3D, c + "/FogueteNaMao", [[0.0, na_mao.basis.orthonormalized().get_rotation_quaternion()]])
	_chaves(a, Animation.TYPE_VALUE, c + "/FogueteNaMao:visible", [[0.0, false], [0.78, true], [1.62, false]])
	_chaves(a, Animation.TYPE_VALUE, c + "/CartuchoNaMao:visible", [[0.0, false]])
	# dedos: abertos indo, fechados no foguete, abertos voltando
	var aberta := Vector3(18, 24, 16)
	var fechada := Vector3(48, 52, 30)
	for dedo in ["indicador", "medio", "anelar", "mindinho"]:
		_chaves(a, Animation.TYPE_VALUE, c + ":" + dedo, [[0.0, aberta], [0.7, aberta], [0.82, fechada], [1.62, fechada], [1.72, aberta]])
	_chaves(a, Animation.TYPE_VALUE, c + ":polegar", [[0.0, Vector3(20, 20, 12)], [0.82, Vector3(8, 15, 10)], [1.72, Vector3(20, 20, 12)]])
	_chaves(a, Animation.TYPE_VALUE, c + ":torcao_antebraco", [[0.0, 0.0]])
	_eventos(a, [[1.6, "granola_foguete"], [2.45, "granola_trava"]])
	_chaves(a, Animation.TYPE_VALUE, ".:mao_esquerda_na_recarga", [[0.0, 0.0]])
	# nos clipes da pistola/cacadeira tambem ha' estas trilhas; aqui garantem
	# que o foguete da mao nao vaze pra outros clipes
	for nome in ["granola_idle", "granola_tiro", "granola_sacar", "granola_guardar", "mk3_idle", "mk3_tiro",
			"mk3_sacar", "mk3_guardar", "mk3_recarga"]:
		_chaves(lib.get_animation(nome), Animation.TYPE_VALUE, c + "/FogueteNaMao:visible", [[0.0, false]])


func _tirar_trilhas_de_pose(a: Animation, caminhos: Array) -> void:
	for t in range(a.get_track_count() - 1, -1, -1):
		var tipo := a.track_get_type(t)
		if (tipo == Animation.TYPE_POSITION_3D or tipo == Animation.TYPE_ROTATION_3D) \
				and String(a.track_get_path(t)) in caminhos:
			a.remove_track(t)
