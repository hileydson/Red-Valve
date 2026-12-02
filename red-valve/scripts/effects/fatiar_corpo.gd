extends RefCounted

## O CORTE DA FINALIZACAO (player_finalizacao.gd): parte o corpo de um inimigo
## em duas metades de verdade, na pose em que ele estava.
##
## Serve pra qualquer inimigo, sem nada preparado no modelo:
##   - cada MeshInstance3D visivel vira uma malha parada: a com esqueleto sai
##     por `bake_mesh_from_current_skeleton_pose()` (a pose do quadro do golpe);
##   - os triangulos sao separados pelo plano do corte. Quem fica dos dois lados
##     vai nas DUAS metades: a borda sai rasgada, sem buraco entre elas;
##   - o corpo e' oco, entao por dentro de cada metade aparece a CARNE: o mesmo
##     casco desenhado so' pelas faces de tras (`cull_front`), em vermelho. De
##     fora, a frente tapa; olhando pelo corte, ve-se o vermelho;
##   - cada metade e' um RigidBody3D que so' bate no cenario (camadas 1 e 2):
##     cai, tomba e rola no chao sem empurrar o jogador nem outros inimigos.
##
## As metades somem sozinhas (afundam no chao) depois de VIDA_METADE segundos,
## e nunca passam de MAX_METADES no mapa: a mais velha vai embora antes.

const Sangue := preload("res://scripts/enemies/lekrosos/lekroso_sangue.gd")

## Chao fisico (2) e cenario (1).
const MASCARA_CENARIO := 3
const VIDA_METADE := 28.0
const MAX_METADES := 14

const SHADER_CARNE := """
shader_type spatial;
render_mode unshaded, cull_front;

uniform vec4 cor : source_color = vec4(0.40, 0.025, 0.035, 1.0);
uniform vec4 cor_gordura : source_color = vec4(0.62, 0.30, 0.22, 1.0);

float ruido(vec3 p) {
	return fract(sin(dot(floor(p), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void vertex() {
	// um fio pra dentro: o vermelho fica na frente do avesso da propria pele
	float escala = max(length(MODEL_MATRIX[0].xyz), 0.0001);
	VERTEX -= NORMAL * 0.004 / escala;
}

void fragment() {
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float fino = ruido(w * 55.0);
	float grosso = ruido(w * 13.0);
	vec3 c = mix(cor.rgb, cor_gordura.rgb, step(0.86, grosso) * 0.6);
	ALBEDO = c * (0.55 + 0.6 * fino);
}
"""

static var _carne: ShaderMaterial
static var _vivas: Array = []


static func material_carne() -> ShaderMaterial:
	if _carne == null:
		var sh := Shader.new()
		sh.code = SHADER_CARNE
		_carne = ShaderMaterial.new()
		_carne.shader = sh
	return _carne


## As malhas que contam como o corpo de `raiz`: visiveis, com malha, e que nao
## sejam o contorno da finalizacao.
static func malhas_do_corpo(raiz: Node) -> Array[MeshInstance3D]:
	var saida: Array[MeshInstance3D] = []
	if raiz is MeshInstance3D:
		_talvez(raiz, saida)
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		_talvez(n, saida)
	return saida


static func _talvez(n: Node, saida: Array[MeshInstance3D]) -> void:
	var mi := n as MeshInstance3D
	if mi == null or mi.mesh == null or not mi.is_visible_in_tree():
		return
	if String(mi.name).begins_with("contorno_finalizar"):
		return
	# escala zero (pecas encolhidas ate sumir): nao tem o que cortar
	if absf(mi.global_transform.basis.determinant()) < 1e-12:
		return
	saida.append(mi)


## A caixa do corpo de `raiz` (no espaco dela), SEM assar malha: malha com
## esqueleto conta pelos ossos (mais uma folga de pele); o resto, pela caixa da
## propria malha. Barata o bastante pra rodar no meio da luta.
static func caixa_rapida(raiz: Node3D) -> AABB:
	var para := raiz.global_transform.affine_inverse()
	var caixa := AABB()
	var tem := false
	var vistos := {}
	for mi in malhas_do_corpo(raiz):
		var m := mi.mesh
		var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		var com_ossos: bool = m is ArrayMesh and m.get_surface_count() > 0 \
			and ((m as ArrayMesh).surface_get_format(0) & Mesh.ARRAY_FORMAT_BONES) != 0
		if com_ossos and sk != null:
			if vistos.has(sk):
				continue
			vistos[sk] = true
			var pele := AABB()
			for i in sk.get_bone_count():
				var p := para * (sk.global_transform * sk.get_bone_global_pose(i).origin)
				pele = AABB(p, Vector3.ZERO) if i == 0 else pele.expand(p)
			pele = pele.grow(0.12)
			caixa = pele if not tem else caixa.merge(pele)
			tem = true
			continue
		var cx := (para * mi.global_transform) * m.get_aabb()
		caixa = cx if not tem else caixa.merge(cx)
		tem = true
	return caixa if tem else AABB()


## A malha `mi` na pose de agora, em espaco local dela.
static func malha_parada(mi: MeshInstance3D) -> Mesh:
	var m := mi.mesh
	if m.get_surface_count() == 0:
		return null
	# so' ArrayMesh tem formato; malha primitiva (esfera, caixa...) nunca tem osso
	var tem_ossos: bool = m is ArrayMesh and ((m as ArrayMesh).surface_get_format(0) & Mesh.ARRAY_FORMAT_BONES) != 0
	var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D
	if tem_ossos and sk != null:
		var assada := mi.bake_mesh_from_current_skeleton_pose()
		if assada != null and assada.get_surface_count() > 0:
			return assada
	return m


## Corta `raiz` pelo `plano` (MUNDO). As metades nascem em `pai`, congeladas
## (cinematicas): quem chama solta com `soltar()`. Devolve
## {"positiva": RigidBody3D|null, "negativa": RigidBody3D|null}: a positiva e'
## a do lado pra onde a normal do plano aponta.
static func fatiar(raiz: Node3D, plano: Plane, pai: Node) -> Dictionary:
	var lados := {true: [], false: []}
	var caixas := {true: AABB(), false: AABB()}
	var tem := {true: false, false: false}
	var base := Basis(raiz.global_basis.orthonormalized())
	var para_base := Transform3D(base, Vector3.ZERO).affine_inverse()

	for mi in malhas_do_corpo(raiz):
		var malha := malha_parada(mi)
		if malha == null:
			continue
		var xf := mi.global_transform
		var pl: Plane = xf.affine_inverse() * plano
		var por_lado := _partir_malha(malha, pl, mi)
		for lado in [true, false]:
			var d: Dictionary = por_lado[lado]
			if d.is_empty():
				continue
			(lados[lado] as Array).append({"malha": d["malha"], "xf": xf,
				"sombra": mi.cast_shadow})
			# a caixa da metade, nos eixos do corpo (pra colisao e centro de massa)
			var cx: AABB = d["caixa"]
			for i in 8:
				var p := para_base * (xf * cx.get_endpoint(i))
				if not tem[lado]:
					caixas[lado] = AABB(p, Vector3.ZERO)
					tem[lado] = true
				else:
					caixas[lado] = (caixas[lado] as AABB).expand(p)

	var saida := {"positiva": null, "negativa": null}
	for lado in [true, false]:
		if (lados[lado] as Array).is_empty():
			continue
		var corpo := _montar_metade(lados[lado], caixas[lado], base, pai)
		saida["positiva" if lado else "negativa"] = corpo
	return saida


## Separa os triangulos de cada superficie. Devolve {true: {malha, caixa},
## false: {...}} (dicionario vazio pro lado que nao recebeu nada).
static func _partir_malha(malha: Mesh, pl: Plane, mi: MeshInstance3D) -> Dictionary:
	var saidas := {true: ArrayMesh.new(), false: ArrayMesh.new()}
	var caixas := {true: AABB(), false: AABB()}
	var tem := {true: false, false: false}
	for s in malha.get_surface_count():
		if malha is ArrayMesh and (malha as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var arrays := malha.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if verts.is_empty():
			continue
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.is_empty():
			idx.resize(verts.size())
			for i in verts.size():
				idx[i] = i
		var dist := PackedFloat32Array()
		dist.resize(verts.size())
		var menor := INF
		var maior := -INF
		for i in verts.size():
			var d := pl.distance_to(verts[i])
			dist[i] = d
			menor = minf(menor, d)
			maior = maxf(maior, d)
		var mat := mi.get_active_material(s)
		# a superficie inteira de um lado so': vai sem recortar (pecas pequenas,
		# olhos, acessorios, as pedras de um corpo de pedra)
		if menor >= 0.0 or maior <= 0.0:
			var lado := menor >= 0.0
			_juntar(saidas[lado], arrays, idx, mat)
			caixas[lado] = _caixa_de(verts, idx, caixas[lado], tem[lado])
			tem[lado] = true
			continue
		var pos := PackedInt32Array()
		var neg := PackedInt32Array()
		var t := 0
		while t + 2 < idx.size():
			var a := idx[t]
			var b := idx[t + 1]
			var c := idx[t + 2]
			var da := dist[a]
			var db := dist[b]
			var dc := dist[c]
			if da > 0.0 or db > 0.0 or dc > 0.0:
				pos.append(a); pos.append(b); pos.append(c)
			if da < 0.0 or db < 0.0 or dc < 0.0:
				neg.append(a); neg.append(b); neg.append(c)
			t += 3
		for lado in [true, false]:
			var lista: PackedInt32Array = pos if lado else neg
			if lista.is_empty():
				continue
			_juntar(saidas[lado], arrays, lista, mat)
			caixas[lado] = _caixa_de(verts, lista, caixas[lado], tem[lado])
			tem[lado] = true
	var r := {true: {}, false: {}}
	for lado in [true, false]:
		if tem[lado]:
			r[lado] = {"malha": saidas[lado], "caixa": caixas[lado]}
	return r


static func _juntar(destino: ArrayMesh, arrays: Array, idx: PackedInt32Array, mat: Material) -> void:
	var novo := arrays.duplicate()
	novo[Mesh.ARRAY_INDEX] = idx
	# parada: sem pesos de osso (senao o Godot procura um esqueleto)
	novo[Mesh.ARRAY_BONES] = null
	novo[Mesh.ARRAY_WEIGHTS] = null
	destino.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, novo)
	if mat != null:
		destino.surface_set_material(destino.get_surface_count() - 1, mat)


static func _caixa_de(verts: PackedVector3Array, idx: PackedInt32Array, caixa: AABB, ja_tem: bool) -> AABB:
	var c := caixa
	var tem := ja_tem
	for i in idx:
		var v := verts[i]
		if not tem:
			c = AABB(v, Vector3.ZERO)
			tem = true
		else:
			c = c.expand(v)
	return c


static func _montar_metade(pedacos: Array, caixa: AABB, base: Basis, pai: Node) -> RigidBody3D:
	var corpo := RigidBody3D.new()
	corpo.name = "metade_finalizada"
	corpo.collision_layer = 0
	corpo.collision_mask = MASCARA_CENARIO
	corpo.mass = clampf(caixa.get_volume() * 600.0, 6.0, 60.0)
	corpo.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	corpo.freeze = true
	corpo.continuous_cd = true
	corpo.angular_damp = 1.2
	corpo.linear_damp = 0.15
	var fisica := PhysicsMaterial.new()
	fisica.friction = 0.9
	fisica.bounce = 0.05
	corpo.physics_material_override = fisica
	pai.add_child(corpo)
	var centro := base * caixa.get_center()
	corpo.global_transform = Transform3D(base, centro)

	var forma := CollisionShape3D.new()
	var caixa_forma := BoxShape3D.new()
	# menor que a malha: pedaco largo (asas, bracos abertos) com caixa do
	# tamanho todo fica de pe' no chao em vez de tombar
	caixa_forma.size = Vector3(maxf(caixa.size.x * 0.6, 0.08), maxf(caixa.size.y * 0.7, 0.08),
		maxf(caixa.size.z * 0.6, 0.08))
	forma.shape = caixa_forma
	corpo.add_child(forma)

	var carne := material_carne()
	for p in pedacos:
		var mi := MeshInstance3D.new()
		mi.mesh = p["malha"]
		mi.cast_shadow = p["sombra"]
		mi.material_overlay = carne
		corpo.add_child(mi)
		mi.global_transform = p["xf"]

	_vivas.append(corpo)
	while _vivas.size() > MAX_METADES:
		var velha = _vivas.pop_front()
		if is_instance_valid(velha):
			velha.queue_free()
	corpo.tree_exiting.connect(func(): _vivas.erase(corpo))
	return corpo


## Solta uma metade na fisica com velocidade e giro (MUNDO). Ela sangra pelo
## corte (`normal_do_corte`, pra fora dela) e deixa poca onde parar.
static func soltar(corpo: RigidBody3D, velocidade: Vector3, giro: Vector3,
		ponto_do_corte: Vector3, normal_do_corte: Vector3, sangra := true) -> void:
	if not is_instance_valid(corpo):
		return
	corpo.freeze = false
	corpo.linear_velocity = velocidade
	corpo.angular_velocity = giro
	corpo.sleeping = false
	if sangra:
		var jato := Sangue.jorro(0.85)
		corpo.add_child(jato)
		jato.global_position = ponto_do_corte
		var alvo := ponto_do_corte + normal_do_corte
		var cima := Vector3.FORWARD if absf(normal_do_corte.normalized().dot(Vector3.UP)) > 0.97 else Vector3.UP
		jato.look_at(alvo, cima)
		Sangue.pulsar(jato, 3.2, 0.5)
		var pingos := Sangue.pingos(0.8)
		corpo.add_child(pingos)
		pingos.global_position = ponto_do_corte
		pingos.emitting = true
		_depois(corpo, 5.0, func(): pingos.emitting = false)
	_depois(corpo, 1.4, func():
		Sangue.poca(corpo.get_tree(), corpo.get_world_3d(), corpo.global_position, 0.9, 5.0, 60.0))
	_depois(corpo, VIDA_METADE, func(): _afundar(corpo))


## Timer filho da metade: se ela for embora antes (o teto de metades), o
## timer vai junto e a chamada nunca acontece com a metade ja liberada.
static func _depois(corpo: Node, segundos: float, acao: Callable) -> void:
	var tm := Timer.new()
	tm.one_shot = true
	tm.wait_time = segundos
	tm.timeout.connect(acao)
	tm.timeout.connect(tm.queue_free)
	corpo.add_child(tm)
	tm.start()


static func _afundar(corpo: RigidBody3D) -> void:
	if not is_instance_valid(corpo) or not corpo.is_inside_tree():
		return
	corpo.freeze = true
	var tw := corpo.create_tween()
	tw.tween_property(corpo, "global_position", corpo.global_position + Vector3.DOWN * 0.7, 4.0)
	tw.tween_callback(corpo.queue_free)
