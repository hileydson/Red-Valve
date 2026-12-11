extends Node3D

## O PORTAL PEQUENO (2026-12-10): o portal de transferência dos santuários das
## auras — o mesmo redemoinho e a mesma viagem dos portais grandes dos
## infernos (`portal_vortice.gd`: suga, o corpo queima e some, surge do outro
## lado), num anel de pouco mais de 2 m de altura, em pé no chão.
##
## SEM pergunta (2026-12-10, pedido do usuário): entra quem chega perto, na
## ida e na volta — mas o alcance é curto (`CAPTURA`), tem de ir até o anel;
## passar do lado não suga. O nó fica no CHÃO, olhando pra `frente`; quem chega
## por ele aparece no marcador `chegada`, 2,4 m à frente, e é cuspido pra fora
## (o portal só rearma depois que ele se afasta).
##
##     var p = PortalPequeno.new()
##     p.name = "portal_santuario"
##     p.destino = "res://scenes/stages/santuarios/forja_afogada.tscn"
##     p.ponto_destino = "portal_chegada/chegada"
##     p.cor = Color(1.0, 0.42, 0.08)
##     p.frente = Vector3.BACK
##     add_child(p)
##     p.global_position = no_chao
##
## Sem `class_name`: preload deste script.

const PortalVortice := preload("res://scripts/effects/portal_vortice.gd")
const SHADER := preload("res://shaders/environment/portal_vortice.gdshader")

const RAIO := 1.05
const ALTURA_DO_MEIO := 1.35
## Distância horizontal do meio do anel em que o jogador entra.
const CAPTURA := 1.0

var destino := ""
var ponto_destino := ""
var cor := Color(1.0, 0.45, 0.2)
var frente := Vector3.BACK
var chave_prompt := "PROMPT_PORTAL_PEQUENO"

var _vortice: Node3D
var _portal: Node3D
var _chegada: Marker3D
var _anel: MeshInstance3D
var _luz: OmniLight3D
var _t := 0.0


func _ready() -> void:
	frente = Vector3(frente.x, 0.0, frente.z).normalized()
	if frente.length() < 0.5:
		frente = Vector3.BACK
	_montar()


func _montar() -> void:
	# o miolo: um quad com o redemoinho, de frente pra `frente`
	_vortice = Node3D.new()
	_vortice.name = "redemoinho"
	add_child(_vortice)
	_vortice.position = Vector3.UP * ALTURA_DO_MEIO
	_vortice.look_at_from_position(_vortice.global_position, _vortice.global_position - frente, Vector3.UP)
	var quad := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(RAIO * 2.0, RAIO * 2.0)
	quad.mesh = q
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var ruido := NoiseTexture2D.new()
	ruido.width = 256
	ruido.height = 256
	ruido.seamless = true
	ruido.noise = FastNoiseLite.new()
	m.set_shader_parameter("ruido", ruido)
	m.set_shader_parameter("cor_borda", Vector3(cor.r, cor.g, cor.b))
	m.set_shader_parameter("cor_meio", Vector3(cor.r * 0.35, cor.g * 0.12, cor.b * 0.3))
	m.set_shader_parameter("velocidade", 1.2)
	quad.material_override = m
	_vortice.add_child(quad)
	# o anel de pedra em volta e a base
	_anel = MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = RAIO * 0.98
	tor.outer_radius = RAIO * 1.2
	tor.rings = 24
	tor.ring_segments = 8
	_anel.mesh = tor
	var pedra := StandardMaterial3D.new()
	pedra.albedo_color = Color(0.18, 0.15, 0.14)
	pedra.roughness = 0.9
	pedra.emission_enabled = true
	pedra.emission = cor
	pedra.emission_energy_multiplier = 0.35
	_anel.material_override = pedra
	_anel.rotation.x = PI * 0.5
	_vortice.add_child(_anel)
	var base := MeshInstance3D.new()
	var cx := BoxMesh.new()
	cx.size = Vector3(RAIO * 2.2, 0.25, 0.7)
	base.mesh = cx
	base.material_override = pedra
	add_child(base)
	base.position = Vector3.UP * 0.12
	base.look_at_from_position(base.global_position, base.global_position - frente, Vector3.UP)
	_luz = OmniLight3D.new()
	_luz.light_color = cor
	_luz.light_energy = 2.2
	_luz.omni_range = 6.0
	_luz.position = Vector3.UP * ALTURA_DO_MEIO + frente * 0.6
	add_child(_luz)
	# o ponto de quem chega
	_chegada = Marker3D.new()
	_chegada.name = "chegada"
	add_child(_chegada)
	_chegada.position = frente * 2.4
	_chegada.look_at_from_position(_chegada.global_position, _chegada.global_position + frente, Vector3.UP)
	# a viagem é a dos portais grandes
	_portal = PortalVortice.new()
	_portal.name = "vortice"
	_portal.captura_fixa = CAPTURA
	_portal.com_prompt = false
	_portal.chave_prompt = chave_prompt
	_portal.cor = cor
	add_child(_portal)
	_portal.montar(_vortice, RAIO, frente, destino, ponto_destino)


func _process(delta: float) -> void:
	_t += delta
	if is_instance_valid(_luz):
		_luz.light_energy = 2.0 + sin(_t * 3.1) * 0.4
	if is_instance_valid(_anel):
		_anel.rotate_object_local(Vector3.UP, delta * 0.4)


## Chegou por este portal: o jogador sai dele (o portal o cospe).
func chegar(player: CharacterBody3D) -> void:
	if _portal and is_instance_valid(player):
		player.global_transform = Transform3D(_chegada.global_basis, _chegada.global_position + Vector3.UP)
		_portal.ejetar(player, _chegada)
