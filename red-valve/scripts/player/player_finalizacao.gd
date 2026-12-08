extends Node

## FINALIZACAO (estilo Doom), so' do Maycow PARASITA, em primeira pessoa.
##
## Inimigo COMUM com ate' 10% da vida (e vivo) ganha um contorno vermelho
## sutil em volta da silhueta. Chegando perto dele (e olhando pra ele), aparece
## o aviso grande "R3 / Z  FINALIZAR"; apertando, o Maycow agarra o inimigo com
## a mao esquerda e acaba com ele com a cogblade na direita. O corpo e' partido
## de verdade (`fatiar_corpo.gd`) e as metades caem no chao sangrando.
##
## As animacoes moram em `finalizacoes_dados.gd` (8 delas). Cada finalizacao
## sai de um saco embaralhado: as 8 passam antes de alguma repetir, e nunca a
## mesma duas vezes seguidas.
##
## Durante a finalizacao este componente e' dono de tudo: o `_physics_process`
## do jogador para (corpo e camera nao se mexem sozinhos), a entrada fica
## travada, o jogador fica invulneravel e o inimigo fica congelado
## (`PROCESS_MODE_DISABLED`) e e' movido daqui. A cogblade entra na mao na hora,
## qualquer que seja a arma equipada; no fim o rig troca de volta sozinho.
##
## Quem morre continua morrendo pelo `die()` dele (iron rusks, `died`, save do
## lekroso, fim de batalha na arena): o corpo original so' fica escondido e sem
## colisao enquanto as metades tomam o lugar dele.

const Fatiar := preload("res://scripts/effects/fatiar_corpo.gd")
const Dados := preload("res://scripts/player/finalizacoes_dados.gd")
const Sangue := preload("res://scripts/enemies/lekrosos/lekroso_sangue.gd")

## Fracao da vida a partir da qual o inimigo pode ser finalizado.
const LIMITE_VIDA := 0.10
## Distancia (horizontal, do jogador ao inimigo) em que o aviso aparece.
const ALCANCE := 3.0
## Quanto o inimigo pode estar fora do centro da tela (graus).
const ANGULO_MAX := 50.0
## O contorno so' e' posto em quem esta ate' esta distancia.
const ALCANCE_CONTORNO := 40.0
## Chefes nao sao finalizados (pastas dos scripts deles).
const PASTAS_DE_CHEFE := ["/dona_nice/", "/drizzi/", "/grizzolito/", "/pastor/", "/leo_weak/"]
## Camadas do cenario pra linha de visada (cenario 1 + chao 2).
const MASCARA_CENARIO := 3
## Tempo do bote: o jogador anda ate o inimigo e a camera vira pra ele.
const TEMPO_BOTE := 0.16
## Depois do último evento (o corpo largado), o rabo da animação — câmera e
## lâmina voltando pro lugar — anda `RABO_ACELERA` vezes mais rápido: era quase
## um segundo parado com o inimigo já no chão (2026-12-07).
const RABO_FOLGA := 0.12
const RABO_ACELERA := 3.5
var _fim_dos_eventos := 0.0
## Onde o pulso esquerdo fica em relacao ao ponto agarrado (espaco da camera).
const PULSO_NA_PEGA := Vector3(-0.075, -0.045, 0.055)

const SHADER_CONTORNO := """
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled;

uniform vec4 cor : source_color = vec4(0.95, 0.04, 0.03, 1.0);
uniform float largura = 0.013;

void vertex() {
	float escala = max(length(MODEL_MATRIX[0].xyz), 0.0001);
	VERTEX += NORMAL * largura / escala;
}

void fragment() {
	float pulso = 0.5 + 0.5 * sin(TIME * 4.5);
	ALBEDO = cor.rgb;
	ALPHA = mix(0.28, 0.62, pulso);
}
"""

const SONS := {
	"lamina": "res://assets/sounds/player/blade_out.mp3",
	"impacto": "res://assets/sounds/player/blade_in.mp3",
	"volta": "res://assets/sounds/player/blade_back.mp3",
	"sangue": "res://assets/sounds/player/blood_out.mp3",
	"ossos": "res://assets/sounds/igreja/transformacao_ossos.ogg",
	"carne_1": "res://assets/sounds/igreja/mordida_1.ogg",
	"carne_2": "res://assets/sounds/igreja/mordida_2.ogg",
	"carne_3": "res://assets/sounds/igreja/mordida_3.ogg",
	"gota": "res://assets/sounds/igreja/gota_sangue.ogg",
}
const RESPINGOS_TELA := [
	"res://assets/images/vfx/sangue_respingo_1.png",
	"res://assets/images/vfx/sangue_respingo_2.png",
	"res://assets/images/vfx/sangue_respingo_3.png",
]

var player: CharacterBody3D
var _rig: Node3D
var _cam: Camera3D
var _mat_contorno: ShaderMaterial
## inimigo -> Array de MeshInstance3D do contorno
var _marcados := {}
## inimigo -> meia largura do corpo (medida uma vez, ao marcar)
var _raios := {}
var _alvo: Node3D = null

# --- o aviso ---
var _aviso: CanvasLayer
var _aviso_caixa: Control
var _aviso_botao: Label
var _aviso_texto: Label
var _aviso_alfa := 0.0

# --- o sorteio ---
var _saco: Array = []
var _ultima := -1

# --- a finalizacao rodando ---
var _rodando := false
var _anim: Dictionary
var _t := 0.0
var _pausa := 0.0
var _proximo_evento := 0
var _ini: Node3D
var _ini_modo := Node.PROCESS_MODE_INHERIT
var _congelar := false
var _ini_xf0: Transform3D
var _pega_local: Vector3 # ponto agarrado, no espaco do inimigo
var _caixa_local: AABB   # o corpo, no espaco do inimigo
var _eixo_local := Vector3.ZERO # o eixo do corpo (x, z), no espaco do inimigo
var _chao_y := 0.0
var _q: Transform3D      # olho + so' o giro (eixos do inimigo e do chao)
var _p: Transform3D      # a camera de base (olho + giro + inclinacao)
var _cam0: Transform3D   # a camera no instante do aperto (mundo)
var _cam_local0: Transform3D
var _player_pos0: Vector3
var _player_rot0: float
var _bote := Vector3.ZERO
var _bote_andado := Vector3.ZERO
var _yaw_alvo := 0.0
var _pitch_alvo := 0.0
var _mao_q: Vector3      # o ponto da mao (MAO), no espaco Q
var _movimento: Node3D
var _pegada_local: Transform3D
var _canais := {}
var _metades := {}       # "positiva"/"negativa" -> RigidBody3D
var _segurada: RigidBody3D = null
var _segurada_rel: Transform3D
var _cortado := false
var _ponto_corte := Vector3.ZERO
var _normal_corte := Vector3.UP
var _ini_pos_ant := Vector3.ZERO
var _ini_vel := Vector3.ZERO
var _tremor := 0.0
var _tremor_forca := 0.0
var _tremor_offset := Vector3.ZERO
var _salvo := {}


func _ready() -> void:
	# antes do rig das maos (10): o Movimento da cogblade e o alvo da mao
	# esquerda tem de estar no lugar quando ele montar os ossos
	process_priority = 5
	player = get_parent()
	_cam = player.get_node_or_null("Camera3D")
	_rig = player.get_node_or_null("Camera3D/hand_with_pistol/rig")
	var sh := Shader.new()
	sh.code = SHADER_CONTORNO
	_mat_contorno = ShaderMaterial.new()
	_mat_contorno.shader = sh
	_mat_contorno.render_priority = 1
	_montar_aviso()


func _exit_tree() -> void:
	if _rodando:
		_encerrar()
	for inimigo in _marcados.keys():
		_desmarcar(inimigo)


func _process(delta: float) -> void:
	if _rodando:
		_passo(delta)
		return
	var pode := _pode_agora()
	_atualizar_contornos(pode)
	_alvo = _escolher_alvo() if pode else null
	_atualizar_aviso(delta)
	if _alvo != null and Input.is_action_just_pressed("ui_finalizar") \
			and not Input.is_action_pressed("ui_lanterna"):
		_comecar(_alvo)


# =================================================================== quem

func _pode_agora() -> bool:
	if GlobalEvents.is_maycow_normal or not is_instance_valid(_rig) or not is_instance_valid(_cam):
		return false
	if not SaveManager.tem_item("cogblade") or not _cam.current or get_tree().paused:
		return false
	if player.current_health <= 0 or player.are_cutscene_inputs_blocked():
		return false
	if player.is_using_ultimate or player.is_magic_attacking or player.cogblade_menu_open or player.armas_menu_open \
			or player.transition_camera or player.camera_bullet_time_ON or player.is_blade_returning:
		return false
	if GlobalEvents.agarrao_rodando or player.carregando_jonny:
		return false
	return true


## Inimigo comum, vivo, com a vida no fim.
func _elegivel(inimigo: Node) -> bool:
	if not (inimigo is CharacterBody3D) or not is_instance_valid(inimigo) or not inimigo.is_inside_tree():
		return false
	if not ("current_health" in inimigo and "max_health" in inimigo and "dead" in inimigo):
		return false
	if inimigo.dead or not inimigo.has_method("die") or not inimigo.is_visible_in_tree():
		return false
	if "cutscene_mode" in inimigo and inimigo.cutscene_mode:
		return false
	var scr: Script = inimigo.get_script()
	if scr != null:
		for pasta in PASTAS_DE_CHEFE:
			if scr.resource_path.contains(pasta):
				return false
	var maximo := float(inimigo.max_health)
	var vida := float(inimigo.current_health)
	return maximo > 0.0 and vida > 0.0 and vida <= maximo * LIMITE_VIDA


func _atualizar_contornos(pode: bool) -> void:
	var querem := {}
	if pode:
		var olho := _cam.global_position
		for inimigo in get_tree().get_nodes_in_group("enemies"):
			if _elegivel(inimigo) and olho.distance_to(inimigo.global_position) <= ALCANCE_CONTORNO:
				querem[inimigo] = true
	for inimigo in _marcados.keys():
		if not querem.has(inimigo):
			_desmarcar(inimigo)
	for inimigo in querem:
		if not _marcados.has(inimigo):
			_marcar(inimigo)


## O contorno e' uma copia de cada malha (mesmo esqueleto, mesma pose), inchada
## pela normal e desenhada so' pelas costas: sobra o anel em volta da silhueta.
## Copia (e nao `material_overlay`) porque varios inimigos ja usam o overlay
## (aura do vizinho, realce do amuleto).
func _marcar(inimigo: Node3D) -> void:
	var caixa := Fatiar.caixa_rapida(inimigo)
	var tem := caixa.size != Vector3.ZERO
	# gigante (o Anti-Lopes fora da escala, das cutscenes) nao se finaliza
	if not tem or caixa.size.y > 5.0:
		_marcados[inimigo] = []
		_raios[inimigo] = -1.0
		return
	_raios[inimigo] = clampf(minf(caixa.size.x, caixa.size.z) * 0.5, 0.2, 1.2)
	var lista: Array = []
	for mi in Fatiar.malhas_do_corpo(inimigo):
		var c := MeshInstance3D.new()
		c.name = "contorno_finalizar"
		c.mesh = mi.mesh
		c.skin = mi.skin
		c.material_override = _mat_contorno
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(c)
		var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		c.skeleton = c.get_path_to(sk) if sk != null else NodePath("")
		lista.append(c)
	_marcados[inimigo] = lista


func _desmarcar(inimigo) -> void:
	for c in _marcados.get(inimigo, []):
		if is_instance_valid(c):
			c.queue_free()
	_marcados.erase(inimigo)
	_raios.erase(inimigo)


func _escolher_alvo() -> Node3D:
	var melhor: Node3D = null
	var nota_melhor := INF
	var olho := _cam.global_position
	var frente := -_cam.global_basis.z
	frente.y = 0.0
	frente = frente.normalized()
	for inimigo in _marcados.keys():
		if not is_instance_valid(inimigo) or not _elegivel(inimigo):
			continue
		var para: Vector3 = inimigo.global_position - player.global_position
		para.y = 0.0
		var d := para.length()
		# inimigo grande para mais longe: conta da pele dele, nao do centro
		var raio := float(_raios.get(inimigo, 0.3))
		if raio < 0.0 or d - raio * 2.0 > ALCANCE:
			continue
		var ang := 0.0 if d < 0.3 else rad_to_deg(frente.angle_to(para / d))
		if ang > ANGULO_MAX:
			continue
		var peito: Vector3 = inimigo.global_position + Vector3.UP * 1.0
		var q := PhysicsRayQueryParameters3D.create(olho, peito, MASCARA_CENARIO, [player.get_rid(), inimigo.get_rid()])
		if not player.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			continue
		var nota := d + ang * 0.03
		if nota < nota_melhor:
			nota_melhor = nota
			melhor = inimigo
	return melhor


# =================================================================== o aviso

func _montar_aviso() -> void:
	_aviso = CanvasLayer.new()
	_aviso.layer = 60
	add_child(_aviso)
	_aviso_caixa = Control.new()
	_aviso_caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso_caixa.modulate.a = 0.0
	_aviso.add_child(_aviso_caixa)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 14)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso_caixa.add_child(linha)

	var botao := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.55, 0.02, 0.02, 0.92)
	estilo.border_color = Color(1.0, 0.85, 0.8, 1.0)
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(30)
	estilo.content_margin_left = 14
	estilo.content_margin_right = 14
	estilo.content_margin_top = 4
	estilo.content_margin_bottom = 4
	botao.add_theme_stylebox_override("panel", estilo)
	botao.custom_minimum_size = Vector2(60, 60)
	linha.add_child(botao)
	_aviso_botao = Label.new()
	_aviso_botao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso_botao.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aviso_botao.add_theme_font_size_override("font_size", 30)
	_aviso_botao.add_theme_color_override("font_color", Color.WHITE)
	botao.add_child(_aviso_botao)

	_aviso_texto = Label.new()
	_aviso_texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aviso_texto.add_theme_font_size_override("font_size", 40)
	_aviso_texto.add_theme_color_override("font_color", Color(1.0, 0.93, 0.9))
	_aviso_texto.add_theme_color_override("font_outline_color", Color(0.35, 0.0, 0.0))
	_aviso_texto.add_theme_constant_override("outline_size", 10)
	linha.add_child(_aviso_texto)


func _atualizar_aviso(delta: float) -> void:
	var quer := _alvo != null
	_aviso_alfa = move_toward(_aviso_alfa, 1.0 if quer else 0.0, delta / 0.12)
	_aviso_caixa.modulate.a = _aviso_alfa
	_aviso_caixa.visible = _aviso_alfa > 0.0
	if not quer:
		return
	_aviso_botao.text = "R3" if GlobalEvents.usando_controle else "Z"
	_aviso_texto.text = tr("FINALIZAR_ACAO")
	# em cima do inimigo, um pouco acima do peito; preso dentro da tela
	var tela := get_viewport().get_visible_rect().size
	var ponto: Vector3 = _alvo.global_position + Vector3.UP * 1.9
	var p := tela * Vector2(0.5, 0.35)
	if not _cam.is_position_behind(ponto):
		p = _cam.unproject_position(ponto)
	var linha := _aviso_caixa.get_child(0) as Control
	var tam := linha.get_combined_minimum_size()
	p -= tam * 0.5
	p.x = clampf(p.x, 20.0, tela.x - tam.x - 20.0)
	p.y = clampf(p.y, 20.0, tela.y * 0.7)
	_aviso_caixa.position = p
	var pulso := 1.0 + 0.06 * sin(Time.get_ticks_msec() / 1000.0 * 7.0)
	_aviso_caixa.pivot_offset = tam * 0.5
	_aviso_caixa.scale = Vector2(pulso, pulso)


# ============================================================= o comeco

func _sortear() -> int:
	var total: int = Dados.quantas()
	if _saco.is_empty():
		for i in total:
			_saco.append(i)
		_saco.shuffle()
		if _saco[0] == _ultima and _saco.size() > 1:
			_saco.push_back(_saco.pop_front())
	_ultima = _saco.pop_front()
	return _ultima


## Pra testar (harness / sala de teste): forca a proxima finalizacao.
func forcar_proxima(indice: int) -> void:
	_saco = [indice]


func _comecar(inimigo: Node3D) -> void:
	_movimento = _rig.comecar_finalizacao()
	if _movimento == null:
		return
	_rodando = true
	_anim = Dados.animacao(_sortear())
	_fim_dos_eventos = 0.0
	for ev in _anim.get("eventos", []):
		_fim_dos_eventos = maxf(_fim_dos_eventos, float(ev[0]))
	_t = 0.0
	_pausa = 0.0
	_proximo_evento = 0
	_cortado = false
	_metades = {}
	_segurada = null
	_tremor = 0.0
	_tremor_offset = Vector3.ZERO
	_ini = inimigo
	_desmarcar(inimigo)
	for outro in _marcados.keys():
		_desmarcar(outro)
	_aviso_alfa = 0.0
	_aviso_caixa.visible = false
	var hud := get_tree().root.get_node_or_null("GlobalEnemyHealthUI")
	if hud != null and hud.has_method("hide_if_showing"):
		hud.hide_if_showing(inimigo)

	# o jogador para
	_salvo = {
		"inputs": player._cutscene_inputs_disabled,
		"maos_vitoria": player.maos_na_vitoria,
		"invulneravel": player.invulnerable,
		"maos_visiveis": player.hand_with_pistol.visible,
	}
	player.set_physics_process(false)
	player._cutscene_inputs_disabled = true
	player.maos_na_vitoria = true
	player.invulnerable = true
	player.velocity = Vector3.ZERO
	player.hand_with_pistol.visible = true

	# o inimigo congela no proximo quadro: antes, quem sabe se poe na pose de
	# golpeado (`preparar_finalizacao`), e o esqueleto precisa de um quadro pra
	# assumir essa pose
	_ini_modo = inimigo.process_mode
	_congelar = true
	if inimigo.has_method("preparar_finalizacao"):
		inimigo.preparar_finalizacao()
	_ini_xf0 = inimigo.global_transform
	_medir_inimigo(inimigo)

	# o bote: anda ate o inimigo e encara o ponto agarrado
	_cam0 = _cam.global_transform
	_cam_local0 = _cam.transform
	_player_pos0 = player.global_position
	_player_rot0 = player.rotation.y
	var pega_mundo := inimigo.global_transform * _pega_local
	var para := pega_mundo - _cam0.origin
	para.y = 0.0
	var dist := para.length()
	var dir := para / dist if dist > 0.01 else -_cam0.basis.z * Vector3(1, 0, 1)
	dir = dir.normalized()
	_bote = dir * maxf(0.0, dist - 0.58)
	_bote_andado = Vector3.ZERO
	_yaw_alvo = atan2(-dir.x, -dir.z)
	var olho_final := _cam0.origin + _bote
	var alto := pega_mundo.y - olho_final.y
	_pitch_alvo = clampf(atan2(alto + 0.10, maxf(dist - _bote.length(), 0.3)), deg_to_rad(-28.0), deg_to_rad(18.0))
	var giro := Basis(Vector3.UP, _yaw_alvo)
	_q = Transform3D(giro, olho_final)
	_p = Transform3D(giro * Basis(Vector3.RIGHT, _pitch_alvo), olho_final)
	_mao_q = _q.affine_inverse() * (_p * Dados.MAO)
	_ini_pos_ant = inimigo.global_position

	_pegada_local = _movimento.get_node("PegadaDireita").transform
	_resolver_canais()
	_som("carne_%d" % randi_range(1, 3), -4.0, randf_range(0.85, 1.0))


## A caixa do corpo (espaco do inimigo), o chao embaixo dele e o ponto que a
## mao esquerda agarra: a frente do pescoco/peito, nunca acima do alcance.
func _medir_inimigo(inimigo: Node3D) -> void:
	var para_ini := inimigo.global_transform.affine_inverse()
	var caixa := Fatiar.caixa_rapida(inimigo)
	if caixa.size == Vector3.ZERO:
		caixa = AABB(Vector3(-0.3, 0.0, -0.3), Vector3(0.6, 1.8, 0.6))
	# o pe' e' a origem do corpo (as malhas de pedra/fogo passam do chao);
	# a caixa comeca nele
	var pe_local := para_ini * inimigo.global_position
	caixa = AABB(Vector3(caixa.position.x, pe_local.y, caixa.position.z),
		Vector3(caixa.size.x, maxf(caixa.end.y - pe_local.y, 0.4), caixa.size.z))
	_caixa_local = caixa
	_chao_y = inimigo.global_position.y
	var alcance := (_cam.global_position.y - _chao_y) + 0.12
	var pega := float(_anim.get("pega", 0.80))
	var altura := minf(caixa.size.y * pega, alcance)
	# O EIXO do corpo: braco esticado ou garra aberta entortam a caixa, entao
	# quando ha esqueleto o eixo sai dos ossos (quadril/pescoco) e o pescoco
	# vira o ponto agarrado.
	var centro := inimigo.global_transform * caixa.get_center()
	var raio := minf(caixa.size.x, caixa.size.z) * 0.32
	var ossos := _ossos_do_corpo(inimigo)
	if ossos.has("pescoco"):
		var pescoco: Vector3 = ossos["pescoco"]
		var baixo: Vector3 = ossos.get("quadril", pescoco + Vector3.DOWN * 0.6)
		var ponto := pescoco if pega >= 0.85 else pescoco.lerp(baixo, 0.18)
		altura = minf(ponto.y - _chao_y, alcance)
		centro = Vector3(ponto.x, centro.y, ponto.z)
		raio = 0.10
	_eixo_local = para_ini * centro
	# a frente: do eixo do corpo na direcao do jogador
	var para_mim := _cam.global_position - centro
	para_mim.y = 0.0
	para_mim = para_mim.normalized() if para_mim.length() > 0.01 else Vector3.FORWARD
	var pega_mundo := Vector3(centro.x, _chao_y + altura, centro.z) + para_mim * raio
	_pega_local = para_ini * pega_mundo


## Pescoco e quadril (MUNDO), pelos nomes dos ossos do primeiro esqueleto
## visivel do inimigo. Vazio quando nao ha esqueleto (corpo de pedra, etc.).
func _ossos_do_corpo(inimigo: Node) -> Dictionary:
	var saida := {}
	for sk in inimigo.find_children("*", "Skeleton3D", true, false):
		var esq := sk as Skeleton3D
		if not esq.is_visible_in_tree() or esq.get_bone_count() < 4:
			continue
		var achados := {}
		for i in esq.get_bone_count():
			var nome := esq.get_bone_name(i).to_lower()
			if not achados.has("pescoco") and (nome.contains("neck") or nome.contains("pescoc")):
				achados["pescoco"] = i
			elif not achados.has("cabeca") and (nome.contains("head") or nome.contains("cabec")) \
					and not nome.contains("end") and not nome.contains("top"):
				achados["cabeca"] = i
			if not achados.has("quadril") and (nome.contains("hips") or nome.contains("pelvis") or nome.contains("quadril")):
				achados["quadril"] = i
		if not achados.has("pescoco") and achados.has("cabeca"):
			achados["pescoco"] = achados["cabeca"]
		if achados.has("pescoco"):
			for k in achados:
				saida[k] = esq.global_transform * esq.get_bone_global_pose(achados[k]).origin
			return saida
	return saida


# ======================================================= os canais (chaves)

## Troca as chaves especiais (IDLE da cogblade, APOIO da mao, NAT do inimigo)
## pelos valores medidos agora; tudo vira vetor pra interpolar.
func _resolver_canais() -> void:
	_canais = {}
	var ci := _cam.global_transform.affine_inverse()
	# a cogblade em descanso (no espaco da camera)
	var mov: Transform3D = ci * _movimento.global_transform
	var idle_lam := {"a": mov * _pegada_local.origin, "b": mov.basis.y.normalized(), "c": -mov.basis.x.normalized()}
	var apoio: Node3D = _rig.apoio_esquerdo_cogblade()
	var ap: Transform3D = ci * apoio.global_transform
	var idle_esq := {"a": ap.origin, "b": ap.basis.y.normalized(), "c": -ap.basis.z.normalized(), "s": Vector3(1, 0, 0)}
	# o inimigo onde esta, em relacao a mao
	var pega_q := _q.affine_inverse() * (_ini_xf0 * _pega_local)
	var nat_ini := {"a": pega_q - _mao_q, "b": Vector3.ZERO}

	for nome in ["cam", "esq", "lam", "ini"]:
		var lista: Array = []
		for k in _anim.get(nome, []):
			var c: Dictionary = (k as Dictionary).duplicate()
			match String(c.get("k", "")):
				"idle":
					c.merge(idle_lam, true)
				"apoio":
					c.merge(idle_esq, true)
				"nat":
					c.merge(nat_ini, true)
			lista.append(c)
		_canais[nome] = lista


## Catmull-Rom nos campos vetoriais da chave, no tempo `t`.
func _avaliar(nome: String, t: float) -> Dictionary:
	var ks: Array = _canais.get(nome, [])
	if ks.is_empty():
		return {}
	if t <= float(ks[0]["t"]):
		return ks[0]
	if t >= float(ks[-1]["t"]):
		return ks[-1]
	var i := 0
	while i < ks.size() - 2 and t >= float(ks[i + 1]["t"]):
		i += 1
	var k1: Dictionary = ks[i]
	var k2: Dictionary = ks[i + 1]
	var k0: Dictionary = ks[maxi(i - 1, 0)]
	var k3: Dictionary = ks[mini(i + 2, ks.size() - 1)]
	var u := (t - float(k1["t"])) / maxf(float(k2["t"]) - float(k1["t"]), 0.0001)
	var saida := {}
	for campo in ["a", "b", "c", "s"]:
		if not k1.has(campo):
			continue
		saida[campo] = _cr(k0.get(campo, k1[campo]), k1[campo], k2.get(campo, k1[campo]), k3.get(campo, k2.get(campo, k1[campo])), u)
	return saida


static func _cr(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, u: float) -> Vector3:
	var u2 := u * u
	var u3 := u2 * u
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u2 \
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u3)


static func _base_por(y: Vector3, menos_x: Vector3) -> Basis:
	var by := y.normalized()
	var bx := (-menos_x - by * (-menos_x).dot(by))
	if bx.length() < 0.001:
		bx = by.cross(Vector3.FORWARD if absf(by.y) > 0.9 else Vector3.UP)
	bx = bx.normalized()
	return Basis(bx, by, bx.cross(by).normalized())


# ======================================================== quadro a quadro

func _passo(delta: float) -> void:
	if not is_instance_valid(_ini) and not _cortado:
		_encerrar()
		return
	if _congelar:
		_congelar = false
		if is_instance_valid(_ini):
			_ini.process_mode = Node.PROCESS_MODE_DISABLED
	if _pausa > 0.0:
		_pausa -= delta
	elif _t > _fim_dos_eventos + RABO_FOLGA:
		# o golpe já aconteceu: o resto (câmera e lâmina voltando) corre
		# depressa, pra ele poder se mexer logo (2026-12-07)
		_t += delta * RABO_ACELERA
	else:
		_t += delta
	_tremor = maxf(0.0, _tremor - delta)
	if _tremor > 0.0:
		var f := _tremor_forca * clampf(_tremor / 0.25, 0.0, 1.0)
		_tremor_offset = Vector3(randf_range(-f, f), randf_range(-f, f), randf_range(-f, f) * 0.5)
	else:
		_tremor_offset = Vector3.ZERO

	_mover_jogador()
	_mover_camera()
	_mover_inimigo(delta)
	_mover_cogblade()
	_mover_mao_esquerda()
	_disparar_eventos()
	if _t >= float(_anim["duracao"]):
		_encerrar()


func _mover_jogador() -> void:
	var k := clampf(_t / TEMPO_BOTE, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	var quer := _bote * k
	var falta := quer - _bote_andado
	if falta.length() > 0.0005:
		var antes := player.global_position
		player.move_and_collide(falta)
		_bote_andado += player.global_position - antes
	# preso numa parede: o que faltou, o inimigo vem buscar (tudo que mora no
	# espaco Q/P anda junto com o jogador de verdade)
	if k >= 1.0 and _bote_andado != _bote:
		var desvio := _bote_andado - _bote
		_q.origin += desvio
		_p.origin += desvio
		_bote = _bote_andado
	player.rotation.y = lerp_angle(_player_rot0, _yaw_alvo, k)


func _mover_camera() -> void:
	var k := clampf(_t / TEMPO_BOTE, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	var c := _avaliar("cam", _t)
	var desloc: Vector3 = c.get("a", Vector3.ZERO)
	var giro: Vector3 = c.get("b", Vector3.ZERO) + _tremor_offset
	var base := Transform3D(_p.basis, _p.origin - _bote + _bote_andado)
	var alvo := base * Transform3D(Basis.from_euler(Vector3(deg_to_rad(giro.x), deg_to_rad(giro.y), deg_to_rad(giro.z))), desloc)
	if k < 1.0:
		alvo = _cam0.interpolate_with(alvo, k)
	_cam.global_transform = alvo


## A transformacao "virtual" do inimigo (ou da metade segurada) no tempo atual.
func _xf_inimigo_agora() -> Transform3D:
	var c := _avaliar("ini", _t)
	var desloc: Vector3 = c.get("a", Vector3.ZERO)
	var giro: Vector3 = c.get("b", Vector3.ZERO)
	var alvo_q := _mao_q + desloc
	var ks: Array = _canais["ini"]
	# "y_chao": a altura do ponto agarrado acima do chao (deitar no chao)
	var peso_chao := _peso_chao(ks, _t)
	if peso_chao > 0.0:
		var alto_q := (_chao_y - _q.origin.y) + _y_chao(ks, _t)
		alvo_q.y = lerpf(alvo_q.y, alto_q, peso_chao)
	var r := Basis.from_euler(Vector3(deg_to_rad(giro.x), deg_to_rad(giro.y), deg_to_rad(giro.z)))
	var gira_mundo := _q.basis * r * _q.basis.inverse()
	var pega0 := _ini_xf0 * _pega_local
	var pos := _q * alvo_q
	return Transform3D(gira_mundo, pos) * Transform3D(Basis(), -pega0) * _ini_xf0


func _peso_chao(ks: Array, t: float) -> float:
	# o peso do "y_chao" e' interpolado como o resto: 1 nas chaves que tem
	var antes: Dictionary = ks[0]
	var depois: Dictionary = ks[-1]
	for k in ks:
		if float(k["t"]) <= t:
			antes = k
		else:
			depois = k
			break
	var pa := 1.0 if antes.has("y_chao") else 0.0
	var pd := 1.0 if depois.has("y_chao") else 0.0
	var t0 := float(antes["t"])
	var t1 := float(depois["t"])
	var u := 1.0 if t1 <= t0 else clampf((t - t0) / (t1 - t0), 0.0, 1.0)
	return lerpf(pa, pd, smoothstep(0.0, 1.0, u))


func _y_chao(ks: Array, t: float) -> float:
	var v := 0.2
	for k in ks:
		if k.has("y_chao"):
			v = float(k["y_chao"])
			if float(k["t"]) >= t:
				break
	return v


func _mover_inimigo(delta: float) -> void:
	var xf := _xf_inimigo_agora()
	if not _cortado:
		if is_instance_valid(_ini):
			_ini.global_transform = xf
			if delta > 0.0:
				_ini_vel = (xf.origin - _ini_pos_ant) / delta
			_ini_pos_ant = xf.origin
	elif is_instance_valid(_segurada):
		_segurada.global_transform = xf * _segurada_rel


func _mover_cogblade() -> void:
	var c := _avaliar("lam", _t)
	if c.is_empty():
		return
	var base := _base_por(c["b"], c["c"])
	var punho_cam: Vector3 = c["a"]
	var mov_cam := Transform3D(base, punho_cam - base * _pegada_local.origin)
	_movimento.global_transform = _cam.global_transform * mov_cam


func _mover_mao_esquerda() -> void:
	var c := _avaliar("esq", _t)
	if c.is_empty():
		return
	var s: Vector3 = c.get("s", Vector3(1, 0, 0))
	var punho := clampf(s.x, 0.0, 1.0)
	var prende := clampf(s.y, 0.0, 1.0)
	var pos: Vector3 = c["a"]
	if prende > 0.0:
		var pega_cam := _cam.global_transform.affine_inverse() * _ponto_agarrado()
		pos = pos.lerp(pega_cam + PULSO_NA_PEGA, prende)
	# +Y do controle = palma; -Z = dedos
	var palma: Vector3 = (c["b"] as Vector3).normalized()
	var dedos: Vector3 = (c["c"] as Vector3).normalized()
	var z := -dedos
	var x := palma.cross(z)
	if x.length() < 0.001:
		x = Vector3.RIGHT
	x = x.normalized()
	z = x.cross(palma).normalized()
	_rig.finalizacao_esq = _cam.global_transform * Transform3D(Basis(x, palma, z), pos)
	_rig.finalizacao_dedos_esq = Dados.dedos(punho)
	_rig.finalizacao_aberturas_esq = Dados.aberturas(punho)


func _ponto_agarrado() -> Vector3:
	return _xf_inimigo_agora() * _pega_local


# ================================================================ eventos

func _disparar_eventos() -> void:
	var evs: Array = _anim.get("eventos", [])
	while _proximo_evento < evs.size() and float(evs[_proximo_evento][0]) <= _t:
		var ev: Array = evs[_proximo_evento]
		_proximo_evento += 1
		_evento(String(ev[1]), ev[2] if ev.size() > 2 else {})


func _evento(tipo: String, a: Dictionary) -> void:
	match tipo:
		"som":
			_som(String(a.get("som", "lamina")), float(a.get("vol", 0.0)), float(a.get("tom", 1.0)) * randf_range(0.94, 1.06))
		"tremor":
			_tremor = float(a.get("dur", 0.2))
			_tremor_forca = float(a.get("forca", 1.5))
			GlobalUtils.vibrate_controller(Input, 0.5, 0.6, _tremor)
		"pausa":
			_pausa = float(a.get("dur", 0.06))
		"sangue":
			_respingo(a)
		"tela":
			_sangue_na_tela(float(a.get("forca", 1.0)))
		"corte":
			_cortar(a)
		"solta":
			_soltar_segurada(a)


func _respingo(a: Dictionary) -> void:
	var cena := get_tree().current_scene
	if cena == null:
		return
	var onde: Vector3
	if is_instance_valid(_ini) and not _cortado:
		var h := float(a.get("h", 0.55))
		var local := Vector3(_eixo_local.x, _caixa_local.position.y + _caixa_local.size.y * h, _eixo_local.z)
		onde = _ini.global_transform * local
	else:
		onde = _ponto_corte
	var dir: Vector3 = _q.basis * (a.get("dir", Vector3(0, 0.3, 1)) as Vector3)
	Sangue.estouro(cena, onde, dir, float(a.get("forca", 1.0)))
	_som("sangue", -3.0, randf_range(0.9, 1.1))


## O corte: parte o inimigo pelo plano da chave, mata ele (sem corpo) e solta as
## metades (a segurada fica na mao).
func _cortar(a: Dictionary) -> void:
	if _cortado or not is_instance_valid(_ini):
		return
	var cena := get_tree().current_scene
	if cena == null:
		return
	var xf := _ini.global_transform
	var c := _avaliar("ini", _t)
	var giro: Vector3 = c.get("b", Vector3.ZERO)
	var r := Basis.from_euler(Vector3(deg_to_rad(giro.x), deg_to_rad(giro.y), deg_to_rad(giro.z)))
	var n_q: Vector3 = (a.get("n", Vector3.UP) as Vector3).normalized()
	var normal := (_q.basis * r * n_q).normalized()
	var altura := _caixa_local.position.y + _caixa_local.size.y * float(a.get("h", 0.5))
	if a.has("h_pega"):
		altura = _pega_local.y + float(a["h_pega"])
	var local := Vector3(_eixo_local.x, altura, _eixo_local.z)
	var ponto := xf * local
	_ponto_corte = ponto
	_normal_corte = normal
	var plano := Plane(normal, ponto)
	_metades = Fatiar.fatiar(_ini, plano, cena)
	_cortado = true
	_matar(_ini)

	for lado in ["positiva", "negativa"]:
		var corpo: RigidBody3D = _metades.get(lado)
		if corpo == null:
			continue
		var d: Dictionary = a.get(lado, {})
		var fora := normal if lado == "positiva" else -normal
		if bool(d.get("segura", false)):
			_segurada = corpo
			_segurada_rel = _xf_inimigo_agora().affine_inverse() * corpo.global_transform
			_segurada.set_meta("fora", -fora)
			# segurada tambem sangra pelo corte, mas sem cair
			var jato := Sangue.jorro(0.7)
			corpo.add_child(jato)
			jato.global_position = ponto
			jato.look_at(ponto - fora, Vector3.FORWARD if absf(fora.dot(Vector3.UP)) > 0.97 else Vector3.UP)
			Sangue.pulsar(jato, 2.0, 0.45)
			continue
		var v: Vector3 = _q.basis * (d.get("v", Vector3.ZERO) as Vector3) + _ini_vel * 0.5
		var w: Vector3 = _q.basis * (d.get("w", Vector3.ZERO) as Vector3)
		Fatiar.soltar(corpo, v, w, ponto, -fora)

	# o estouro do golpe
	Sangue.estouro(cena, ponto, normal, 1.0)
	Sangue.estouro(cena, ponto, -normal, 1.0)
	Sangue.estouro(cena, ponto, _cam.global_position - ponto, 0.8)
	Sangue.poca(get_tree(), player.get_world_3d(), ponto, 1.2, 4.0, 70.0)
	_som("impacto", 2.0, randf_range(0.75, 0.9))
	_som("ossos", -2.0, randf_range(0.9, 1.1))
	_som("carne_%d" % randi_range(1, 3), 0.0, randf_range(0.8, 0.95))
	_som("sangue", 0.0, randf_range(0.8, 1.0))
	if bool(a.get("tela", true)):
		_sangue_na_tela(float(a.get("forca_tela", 1.0)))


func _soltar_segurada(a: Dictionary) -> void:
	if not is_instance_valid(_segurada):
		return
	var v: Vector3 = _q.basis * (a.get("v", Vector3.ZERO) as Vector3)
	var w: Vector3 = _q.basis * (a.get("w", Vector3.ZERO) as Vector3)
	var fora: Vector3 = _segurada.get_meta("fora", Vector3.DOWN)
	Fatiar.soltar(_segurada, v, w, _segurada.global_position, fora, false)
	_segurada = null
	_som("volta", -6.0, randf_range(0.9, 1.05))


## O inimigo morre pelo caminho dele, mas sem corpo: escondido e sem colisao.
func _matar(inimigo: Node3D) -> void:
	inimigo.visible = false
	if inimigo is CollisionObject3D:
		(inimigo as CollisionObject3D).collision_layer = 0
	for co in inimigo.find_children("*", "CollisionObject3D", true, false):
		(co as CollisionObject3D).collision_layer = 0
		if co is Area3D:
			(co as Area3D).set_deferred("monitorable", false)
	inimigo.process_mode = _ini_modo
	inimigo.current_health = 0
	# os rusks desta morte ganham o bônus da finalização (2026-12-06)
	SaveManager.morte_por_finalizacao = true
	inimigo.die()
	SaveManager.morte_por_finalizacao = false
	var hud := get_tree().root.get_node_or_null("GlobalEnemyHealthUI")
	if hud != null and hud.has_method("hide_if_showing"):
		hud.hide_if_showing(inimigo)


# ================================================================ o fim

func _encerrar() -> void:
	if not _rodando:
		return
	_rodando = false
	# quem foi largado no meio (inimigo que sumiu) volta a andar
	if is_instance_valid(_ini) and not _cortado:
		_ini.process_mode = _ini_modo
	if is_instance_valid(_segurada):
		_soltar_segurada({"v": Vector3(0, 0, -1.0)})
	_ini = null
	if is_instance_valid(_rig):
		_rig.terminar_finalizacao()
	if is_instance_valid(player):
		# a camera volta pro lugar dela, olhando pra onde estava olhando
		player.rotation.y = _yaw_alvo
		var pitch := clampf(_pitch_alvo, deg_to_rad(-60.0), deg_to_rad(60.0))
		_cam.transform = Transform3D(Basis(Vector3.RIGHT, pitch), _cam_local0.origin)
		player._cutscene_inputs_disabled = _salvo.get("inputs", false)
		player.maos_na_vitoria = _salvo.get("maos_vitoria", false)
		player.invulnerable = _salvo.get("invulneravel", false)
		player.velocity = Vector3.ZERO
		player.set_physics_process(true)
		if not _salvo.get("maos_visiveis", true):
			player.hand_with_pistol.visible = player._deve_mostrar_maos_fp()


func em_finalizacao() -> bool:
	return _rodando


# ================================================================ efeitos

func _som(qual: String, vol := 0.0, tom := 1.0) -> void:
	var caminho: String = SONS.get(qual, qual)
	if not ResourceLoader.exists(caminho):
		return
	var s := AudioStreamPlayer.new()
	s.stream = load(caminho)
	s.volume_db = vol
	s.pitch_scale = clampf(tom, 0.05, 4.0)
	add_child(s)
	s.play()
	s.finished.connect(s.queue_free)


## Respingos na lente: o corte foi a um palmo do rosto.
func _sangue_na_tela(forca: float) -> void:
	var camada := CanvasLayer.new()
	camada.layer = 55
	add_child(camada)
	var tela := get_viewport().get_visible_rect().size
	var quantos := int(round(lerpf(2.0, 5.0, clampf(forca, 0.0, 1.0))))
	for i in quantos:
		var tex := load(RESPINGOS_TELA[randi() % RESPINGOS_TELA.size()]) as Texture2D
		if tex == null:
			continue
		var r := TextureRect.new()
		r.texture = tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var lado := tela.y * randf_range(0.28, 0.55) * lerpf(0.7, 1.0, forca)
		r.size = Vector2(lado, lado)
		r.pivot_offset = r.size * 0.5
		r.rotation = randf() * TAU
		r.position = Vector2(randf_range(0.0, tela.x - lado), randf_range(tela.y * 0.05, tela.y - lado))
		r.modulate = Color(0.55, 0.02, 0.02, randf_range(0.55, 0.8))
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		camada.add_child(r)
		var tw := r.create_tween()
		tw.tween_interval(randf_range(0.5, 0.9))
		tw.tween_property(r, "modulate:a", 0.0, randf_range(1.0, 1.6))
		tw.parallel().tween_property(r, "position:y", r.position.y + randf_range(20.0, 60.0), 1.6)
	var fim := Timer.new()
	fim.one_shot = true
	fim.wait_time = 3.0
	fim.timeout.connect(camada.queue_free)
	camada.add_child(fim)
	fim.start()
