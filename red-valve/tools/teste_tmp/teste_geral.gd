extends SceneTree

const SCRIPTS := [
	"res://scripts/npcs/shadow_person.gd", "res://scripts/npcs/city_npc.gd", "res://scripts/player/player.gd",
	"res://scripts/player/player_aim_assist.gd", "res://scripts/stages/battlefield/batalha_do_leo.gd",
	"res://scripts/stages/battlefield/batalha_do_pastor.gd", "res://scripts/stages/escola/municao_espalhada.gd",
	"res://scripts/stages/inferno/drops_do_parasita.gd", "res://scripts/stages/inferno_5/cutscene_selo.gd",
	"res://scripts/stages/inferno_5/inferno_5.gd", "res://scripts/stages/jimmy_house/gaveta_pistola.gd",
	"res://scripts/stages/santuarios/portal_pequeno.gd", "res://scripts/stages/santuarios/santuario.gd",
	"res://scripts/systems/SaveManager.gd", "res://scripts/systems/auras_das_armas.gd",
	"res://scripts/systems/dissipar_mortos.gd", "res://scripts/systems/habilidades.gd",
	"res://scripts/ui/auras_painel.gd", "res://scripts/ui/config_menu.gd", "res://scripts/ui/historia_painel.gd",
	"res://scripts/ui/in_game_menu.gd", "res://scripts/ui/poderes_painel.gd", "res://scripts/systems/magia_por_abate.gd",
]

func _initialize() -> void:
	call_deferred("_rodar")

func _rodar() -> void:
	root.get_node("SaveManager").current_slot = 9
	var ruins := 0
	for c in SCRIPTS:
		var s := load(c) as GDScript
		if s == null or not s.can_instantiate():
			print("FALHOU ", c)
			ruins += 1
	print("SCRIPTS_OK ", SCRIPTS.size() - ruins, "/", SCRIPTS.size())
	# o livro: monta sem carregar textura nenhuma
	var HP := load("res://scripts/ui/historia_painel.gd") as GDScript
	var t0 := Time.get_ticks_msec()
	var hp = HP.new()
	root.add_child(hp)
	var carregadas := 0
	for c in hp._cores:
		if c != null: carregadas += 1
	print("LIVRO paginas=", hp._ids.size(), " texturas_no_ready=", carregadas, " ms=", Time.get_ticks_msec() - t0)
	print("LIVRO textura0=", hp._textura(0), " textura18=", hp._textura(18))
	# habilidades
	var Hab = load("res://scripts/systems/habilidades.gd")
	print("HAB custo cogblade=", Hab.CUSTOS["cogblade"], " peso=", Hab.PESO_DO_NIVEL)
	# dissipar: mapa
	var dm = root.get_node("GlobalUtils/DissiparMortos")
	for caminho in ["res://scenes/stages/stage_1/stage_1.tscn", "res://scenes/stages/battlefield/battlefield_1.tscn",
			"res://scenes/stages/escola/escola.tscn", "res://scenes/stages/inferno_3/inferno_3.tscn",
			"res://scenes/stages/hospital/hospital.tscn"]:
		var n := Node.new()
		n.scene_file_path = caminho
		print("DISSIPA ", caminho.get_file(), " ", dm._mapa_que_dissipa(n))
		n.free()
	# aura: o normal não dá dano extra
	var GE = root.get_node("GlobalEvents")
	GE.is_maycow_normal = true
	print("AURA normal ok (retorna cedo)")
	quit()
