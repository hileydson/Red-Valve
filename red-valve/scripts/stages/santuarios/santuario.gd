extends "res://scripts/stages/inferno_5/inferno_5.gd"

## OS SANTUÁRIOS DAS AURAS (2026-12-10): a Forja Afogada (fogo), a Torre do
## Raio (luz) e o Poço Gelado (gelo).
##
## A mesma ideia do inferno 5 (o comportamento todo vem de lá: os três selos
## com emboscada, as grades, o portão, o terror, os inimigos do capítulo, as
## regras dos infernos), num lugar de vários andares. O que é daqui:
##
##   - os dois PORTAIS PEQUENOS (`portal_pequeno.gd`): o da chegada e o do
##     altar, os dois de volta pro inferno de onde ele veio;
##   - o PÚLPITO da aura no altar, atrás do portão (`pulpito_da_aura.gd`);
##   - o ELEVADOR (`elevador.gd`), o IMPULSOR (`impulsor.gd`) e o CHÃO QUE
##     QUEIMA (os canais de brasa da forja), todos dos dados;
##   - a orientação do lugar (os selos -> a aura -> a volta).
##
## Cena, modelo e dados: `tools/godot/santuarios/` (construir.sh).

const PortalPequeno := preload("res://scripts/stages/santuarios/portal_pequeno.gd")
const Elevador := preload("res://scripts/stages/santuarios/elevador.gd")
const Impulsor := preload("res://scripts/stages/santuarios/impulsor.gd")
const PulpitoDaAura := preload("res://scripts/stages/santuarios/pulpito_da_aura.gd")
const AurasDasArmas := preload("res://scripts/systems/auras_das_armas.gd")

var _impulsores: Array = []
var _elevadores: Array = []
var _danos: Array = []
var _queima := 0.0


func _preparar() -> void:
	_dados = _ler_dados()
	_montar_portais()
	super._preparar()
	_montar_elevadores()
	_montar_impulsores()
	_montar_danos()


func _aura() -> String:
	return String(_dados.get("aura", ""))


func _marcar_visita() -> void:
	SaveManager.marcar_pickup("sa_%s_visitado" % String(_dados.get("id", "")))


func _aviso_do_portao() -> String:
	return "AVISO_SA_PORTAO"


func _cor() -> Color:
	return AurasDasArmas.cor(_aura())


# ------------------------------------------------------------------ portais
func _montar_portais() -> void:
	var volta: Dictionary = _dados.get("volta", {})
	for par in [["portal_chegada", "chegada"], ["portal_altar", "portal_altar"]]:
		var d: Dictionary = _dados.get(par[1], {})
		if d.is_empty():
			continue
		var p = PortalPequeno.new()
		p.name = par[0]
		p.destino = String(volta.get("cena", ""))
		p.ponto_destino = String(volta.get("ponto", ""))
		p.cor = _cor()
		var f: Array = d.get("frente", [0.0, 1.0])
		p.frente = Vector3(float(f[0]), 0.0, float(f[1]))
		p.position = Vector3(float(d["x"]), float(d["y"]), float(d["z"]))
		add_child(p)


# ------------------------------------------------------------------ o prêmio
func _por_a_aura() -> void:
	var a := _aura()
	if a == "" or AurasDasArmas.obtida(a):
		return
	var pos: Array = _dados.get("pulpito", [0.0, 0.0, 0.0])
	var p = PulpitoDaAura.new()
	p.name = "pulpito_aura"
	p.aura_id = a
	p.iluminado = true
	add_child(p)
	p.global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
	p.absorvida.connect(_orientacao)


# ------------------------------------------------------------------ andares
func _montar_elevadores() -> void:
	for e in _dados.get("elevadores", []):
		var el = Elevador.new()
		el.name = String(e.get("nome", "elevador"))
		el.x0 = float(e["x0"])
		el.z0 = float(e["z0"])
		el.x1 = float(e["x1"])
		el.z1 = float(e["z1"])
		el.y0 = float(e["y0"])
		el.y1 = float(e["y1"])
		# descansa no andar de quem chega primeiro (o mais perto da chegada)
		var ch: Dictionary = _dados.get("chegada", {})
		var yc := float(ch.get("y", 0.0))
		el.descanso = 0 if absf(yc - el.y0) <= absf(yc - el.y1) else 1
		add_child(el)
		_elevadores.append(el)


func _montar_impulsores() -> void:
	for d in _dados.get("impulsores", []):
		var im = Impulsor.new()
		im.name = String(d.get("nome", "impulsor"))
		var ate: Array = d["ate"]
		im.ate = Vector3(float(ate[0]), float(ate[1]), float(ate[2]))
		im.altura = float(d.get("altura", 3.0))
		im.cor = _cor()
		im.position = Vector3(float(d["x"]), float(d["y"]), float(d["z"]))
		add_child(im)
		_impulsores.append(im)


func _montar_danos() -> void:
	for d in _dados.get("danos", []):
		_danos.append(d)


func _passo(delta: float) -> void:
	super._passo(delta)
	# com uma emboscada correndo, nada de impulsor nem elevador (ninguém foge)
	var emboscada := false
	for nome in _emboscadas:
		if int(_emboscadas[nome]["estado"]) == 1:
			emboscada = true
	for im in _impulsores:
		im.bloqueado = emboscada
	for el in _elevadores:
		el.bloqueado = emboscada
	_passo_danos(delta)


## O chão que queima (os canais de brasa): pisando nele, sangue a cada 0,5 s.
func _passo_danos(delta: float) -> void:
	if _danos.is_empty() or _player == null or GlobalEvents.in_cutscene:
		return
	_queima -= delta
	if _queima > 0.0:
		return
	var p := _player.global_position
	for d in _danos:
		if p.x > float(d["x0"]) and p.x < float(d["x1"]) and p.z > float(d["z0"]) and p.z < float(d["z1"]) \
				and absf(p.y - 1.0 - float(d.get("y", 0.0))) < 0.8:
			_queima = 0.5
			if _player.has_method("take_damage"):
				_player.take_damage(int(d.get("dano", 5)))
			GlobalUtils.show_center_message("sa_queima", tr("AVISO_SA_BRASA"), 16, 1.2)
			return


# ------------------------------------------------------------------ texto
func _orientacao() -> void:
	if not is_inside_tree():
		return
	var linhas: Array[String] = []
	var a := _aura()
	var nome_aura := tr(String(AurasDasArmas.AURAS.get(a, {}).get("nome", "")))
	if not _portao_aberto:
		linhas.append("[b]%s[/b]" % (tr("ORI_SA_SELOS") % [_rompidos, maxi(_selos.size(), 3)]))
		for id in _selos:
			var s: Dictionary = _selos[id]
			var nome := tr("ORI_SA_SELO_" + String(s["sala"]).to_upper())
			if s["rompido"]:
				linhas.append("[color=#7a716b]   [s]%s[/s][/color]" % nome)
			else:
				linhas.append("   • %s" % nome)
		linhas.append("[color=#b9aea5][i]%s[/i][/color]" % tr("ORI_SA_DICA_SELOS"))
	elif not AurasDasArmas.obtida(a):
		linhas.append("[b]%s[/b]" % (tr("ORI_SA_AURA") % nome_aura))
		linhas.append("[color=#b9aea5][i]%s[/i][/color]" % tr("ORI_SA_DICA_AURA"))
	else:
		linhas.append("[b]%s[/b]" % tr("ORI_SA_SAIR"))
	GlobalUtils.mostrar_orientacao_local("\n".join(linhas))
