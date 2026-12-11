extends Node

const CONFIG_PATH = "user://config.json"
## Os idiomas do jogo, na ordem da tela de escolha e do menu de configuracoes.
## O codigo e' o locale do TranslationServer e o nome da coluna nos CSVs de
## `assets/textos` (chines = mandarim simplificado, o da China continental).
const IDIOMAS := ["en", "pt", "es", "zh_CN", "ja", "it"]
var current_slot: int = 1

func get_save_path(slot_index: int = -1) -> String:
	if slot_index == -1:
		slot_index = current_slot
	return "user://save_game_" + str(slot_index) + ".json"

var current_stage: String = ""
var inventory_normal: Array = []
var inventory_combat: Array = []
var equipped_items: Array = ["cogblade"] # Cogblade sempre equipada
## A ultima ARMA que o jogador equipou de propria vontade.
##
## Existe por causa de um vaivem: pra ir pra arena ele PRECISA trocar pro
## amuleto (e' o amuleto que leva os inimigos pra la'), e ate' aqui ele chegava
## na batalha desarmado. Agora a arena devolve esta arma sozinha, e a volta
## devolve o que ele estava usando na cidade (`equipado_na_cidade`).
var ultima_arma_equipada: String = ""
## O que o Maycow NORMAL estava com a mao na ida pra arena. Vazio fora dela;
## `MAOS_VAZIAS` quando ele foi sem nada na mao.
var equipado_na_cidade: String = ""

## O sangue do Maycow de uma cena pra outra (-1 = cheio).
##
## Cada cena tem o seu `player.tscn`, que nasce com a vida cheia: sem isto,
## sair da igreja depois da luta devolvia todo o sangue perdido. O jogador
## grava aqui ao sair da arvore e o proximo le' ao nascer. Nao vai pro arquivo
## de save: carregar um jogo (ou morrer, que carrega) comeca de vida cheia.
var sangue_entre_cenas: int = -1
## Verdadeiro entre o `load_game` e a HUD do próximo Maycow ler o sangue: o
## player morto que sai da cena no game over não zera o sangue do save.
var sangue_do_save_carregado: bool = false
## A vida do Maycow no momento do save. Antes ela nao ia pro arquivo, e todo
## "Carregar" (e o game over) devolvia o Maycow com o sangue cheio. -1 = cheio.
var sangue_salvo: int = -1
const MAOS_VAZIAS := "-"

## Ids dos itens de cenario que ja' foram recolhidos ("hospital_municao_1"...).
##
## E' o que permite haver DUAS caixas de bala no mesmo balcao: "ja' peguei este
## item" nao serve de resposta pra item empilhavel — quem tem 25 balas ainda
## pode pegar mais 25. A pergunta certa e' "ja' peguei ESTE objeto ali".
var pickups_pegos: Array = []

## Inimigos POSTOS A MAO que lembram do que aconteceu com eles (os lekrosos da
## escola e do porao): id -> {"morto": bool, "vida": int, "perdidas": [pecas]}.
##
## Morto nao volta; vivo volta do jeito que ficou (a vida e os pedacos que ja'
## cairam). Ver `inimigo_estado()` e `lekroso.gd` (`id_save`).
var inimigos_estado: Dictionary = {}

## Atalhos do direcional: "esquerda"/"cima"/"direita"/"baixo" -> id do item.
##
## Existe porque so' UM item equipavel cabe por vez (ver EQUIPAMENTO_EXCLUSIVO):
## sem um jeito de trocar sem abrir o menu, mudar de pistola pra caçadeira custaria
## tres telas no meio da rua. Quem le' isto fora do menu e' `player_atalhos.gd`.
var atalhos: Dictionary = {}
var max_mp: float = 30.0
var current_mp: float = 30.0
var prolog_finished: bool = false
var battlefield_1_intro_played: bool = false
var stage_1_intro_played: bool = false
var iron_rusks: int = 0
## Posicao exata do player no stage_1, gravada pela opcao "Salvar" do menu de pause.
## Fica vazio enquanto o jogador nunca usou essa opcao — nesse caso o stage_1 usa o
## ponto de spawn de sempre. Formato: {"x": float, "y": float, "z": float, "ry": float}.
var stage_1_saved_position: Dictionary = {}
## Ligado so no momento em que um save e carregado; o stage_1 consome pra saber que
## deve nascer na posicao gravada em vez do ponto de entrada do capitulo.
var spawn_from_saved_position: bool = false
## O tutorial do amuleto (levar o inimigo pra arena) ja foi mostrado? Ele aparece
## uma unica vez na vida do save, no comeco da gameplay do Capitulo 1 na cidade.
var tutorial_amuleto_visto: bool = false
## Ids dos outros tutoriais/explicações de uma vez só ("realidade_cap2",
## "dash_grizzolito", "cap5_amaldicoado"...). Ver `tutorial_visto` / `marcar_tutorial`.
var tutoriais_vistos: Array = []
## O amuleto esta no pescoco? Do Capitulo 1 em diante o R3 / H tira e poe —
## e e' isso que troca a REALIDADE da cidade: com ele, a rua e das sombras e
## os inimigos enxergam o Maycow; sem ele, a rua e de gente e de carro, e os
## inimigos viram sombras cegas. Comeca no pescoco (o Capitulo 1 abre assim).
var amuleto_equipado: bool = true
## Ids dos arquivos de texto (aba ARQUIVOS do menu) que o jogador ja encontrou.
## O conteudo mora em ArquivosDados; aqui so fica o que ja foi liberado.
var arquivos_desbloqueados: Array = []
## Que parte do mapa de cada interior ja foi descoberta, por caminho do JSON
## da planta: {"res://...escolamap.json": {"n": 256, "m": "<base64>", ...}}.
##
## A mascara em si e do MapaNevoa; aqui ela so fica guardada entre uma visita
## e outra. Ver scripts/ui/mapa_nevoa.gd.
var mapas_descobertos: Dictionary = {}
## Onde o evento da Dona Nice (a igreja) esta' — ver `scripts/stages/igreja/`.
##   0 nada aconteceu (a primeira entrada na igreja dispara a cutscene)
##   1 cutscene vista, luta contra a fase 1
##   2 luta contra a fase 2
##   3 ela morreu; o Jonny ainda esta' caido na igreja
##   4 o Maycow esta' carregando o Jonny (da porta da igreja ate' o hospital,
##     andando pela cidade, e dentro do hospital)
##   5 o Jonny ficou no chao, onde o Maycow o deixou (na cidade ou no hospital)
##   6 o Jonny ficou na maca da cirurgia do hospital (Capitulo 2): o hospital
##     virou o escuro e ele nao sai mais de la'
## E' daqui que a igreja sabe se roda a cutscene, recomeca a luta (morte do
## jogador volta pro comeco da fase em que ele estava) ou so' mostra o
## resultado final.
var evento_dona_nice: int = 0
## A igreja vive TRANCADA ate' o Maycow usar a chave reserva que a Dona Nice
## guarda no quarto dela (ver `igreja_aberta()`).
var igreja_destrancada: bool = false
## O AMULETO NO CHÃO DO CEMITÉRIO (2026-12-04): tentou usar contra a Drizzi,
## ela o derrubou. [x, y, z] de onde ele caiu; vazio = está com o Maycow.
## Enquanto estiver no chão o amuleto não responde (`amuleto_disponivel`).
var amuleto_no_chao: Array = []
## Juntando iron rusks no portal selado de um inferno (`sessao_de_rusks.gd`):
## ali o amuleto vale, pra levar os inimigos pra arena. Não vai no save.
var juntando_rusks: bool = false
## Morreu numa luta que tem de ser refeita NA HORA (o Leo Weaky, 2026-12-04):
## o `load_game` carrega o save mas abre ESTA cena em vez do checkpoint, e ela
## sabe pular a intro (`repetindo_luta`). Só em memória.
var reviver_na_luta: String = ""
var repetindo_luta: bool = false
## Onde o Jonny foi deixado (estado 5): [x, y, z, giro_y]. O nome ficou do
## tempo em que so' dava pra deixar ele no hospital; a cena vai em
## `jonny_deixado_em` (vazio = save antigo = hospital).
var jonny_no_hospital: Array = []
var jonny_deixado_em: String = ""
## Ids dos eventos da historia ja' concluidos (os NOVOS; os antigos continuam
## nas variaveis proprias). Quem le' e escreve e' o autoload `Eventos`
## (scripts/systems/eventos_historia.gd) — aqui so' fica guardado.
var eventos_concluidos: Array = []
## Ids dos poderes da cogblade ja' liberados ("thrown", "slain", "cut",
## "fire_cross"). O jogo comeca SEM nenhum; quem libera e' o `Eventos`
## (`liberar_poder`), a aura do amuleto no inferno 4 libera o primeiro.
var poderes_cogblade: Array = []
## AS AURAS DAS ARMAS (2026-12-10): as auras de fogo, gelo e luz que ele já
## pegou nos púlpitos dos santuários, e em que arma cada uma está
## (`auras_das_armas.gd`). arma -> aura.
var auras_obtidas: Array = []
var aura_das_armas: Dictionary = {}
## Os upgrades comprados com iron rusks (`habilidades.gd`): id -> nível.
var habilidades: Dictionary = {}
var iron_rusks_pending: int = 0 # Ganho na luta atual, ainda não somado visualmente no HUD
var iron_rusks_display: int = 0 # Valor mostrado no canto da tela, só sobe com a animação de tally
## O que os inimigos da arena deixaram nesta briga e o que a próxima contagem
## de rusks mostra embaixo dela ({item: quantidade}). Só em memória — ver
## `drops_da_arena.gd`.
var drops_da_batalha: Dictionary = {}
var drops_para_mostrar: Dictionary = {}

var brightness_rect: ColorRect
var _contador_fps: Label
const QualidadeGrafica := preload("res://scripts/systems/qualidade_grafica.gd")

var default_config = {
	"aim_mode": "hold",
	"language": "pt",
	"run_mode": "hold",
	"deadzone": 0.2,
	"sensitivity_look": 1.0,
	"sensitivity_aim": 0.4,
	"resolution": "1080p",
	"display_mode": "windowed",
	"brightness": 1.0,
	"aim_assist": true,
	"aim_assist_strength": 0.1, # 0.1 = o mais fraco (o padrao do jogo), 2.0 = bem grudento (menu: 10-200%)
	"cogblade_trava_gatilho": false, # cogblade do parasita: true = a mira só trava segurando o gatilho esquerdo (menu: Gameplay)
	"balanco_corrida": true, # a câmera balança leve na corrida do Maycow normal (menu: Gameplay)
	"balanco_intensidade": 1.0, # 0,05-1,0 do balanço acima (1 = o máximo; desde 2026-12-09 equivale aos 60% de antes)
	"cel_shading": false,
	"cel_shading_intensity": 0.65 # Faixa útil: 0.55 a 0.85 (ver menu de vídeo)
}

var config = default_config.duplicate()
## O que esta' no `config.json` (lido no boot ou gravado por ultimo). Comparar
## com `config` diz se o menu de configuracoes mudou alguma coisa.
var _config_em_disco: Dictionary = {}

## No menu principal, antes de o jogador escolher o slot (carregar ou novo
## jogo): NADA e' gravado — nem save, nem `config.json`. O que o menu de
## configuracoes muda fica em memoria e vai pro slot quando ele for escolhido
## (`escolher_slot` / `load_game`). Liga no `_ready` do menu principal.
var sem_slot_escolhido: bool = false
## O que as abas de debug mudaram sem slot escolhido, na ordem da ultima mexida:
## chave do controle -> acao (Callable de autoload, nunca do menu, que morre).
var _alteracoes_do_menu: Dictionary = {}
var _last_applied_mode: String = ""
var _last_applied_resolution: String = ""

var inventory: Array:
	get:
		if GlobalEvents.is_maycow_normal:
			return inventory_normal
		else:
			return inventory_combat
	set(val):
		if GlobalEvents.is_maycow_normal:
			inventory_normal = val
		else:
			inventory_combat = val

var item_db = {
	# A chave reserva da igreja: no quarto da Dona Nice, em cima da comoda. Some
	# do menu quando abre a porta da igreja (`stage_1.gd`).
	"chave_igreja": {
		"name_key": "ITEM_CHAVE_IGREJA_NAME",
		"desc_key": "ITEM_CHAVE_IGREJA_DESC",
		"icon_path": "res://assets/images/menu/itens/red_valve/chave_igreja.png",
		"model_path": "res://assets/3d_model/objects/chave_igreja/chave_igreja.glb",
		"stackable": false,
		"type": "inspectable"
	},
	# A seringa de adrenalina: usada pelo menu, devolve CURA_SERINGA do sangue.
	"seringa_adrenalina": {
		"name_key": "ITEM_SERINGA_NAME",
		"desc_key": "ITEM_SERINGA_DESC",
		"icon_path": "res://assets/images/menu/itens/red_valve/seringa_adrenalina.png",
		"model_path": "res://assets/3d_model/objects/seringa_adrenalina/seringa_adrenalina.glb",
		"stackable": true,
		"type": "usable"
	},
	# A seringa de magia: a mesma seringa, com o liquido roxo. Usada pelo menu,
	# devolve RECARGA_SERINGA_MAGIA da magia — a magia nao volta sozinha.
	"seringa_magia": {
		"name_key": "ITEM_SERINGA_MAGIA_NAME",
		"desc_key": "ITEM_SERINGA_MAGIA_DESC",
		"icon_path": "res://assets/images/menu/itens/red_valve/seringa_magia.png",
		"model_path": "res://assets/3d_model/objects/seringa_magia/seringa_magia.glb",
		"stackable": true,
		"type": "usable"
	},
	"maycow_watch": {
		"name_key": "ITEM_MAYCOW_WATCH_NAME",
		"desc_key": "ITEM_MAYCOW_WATCH_DESC",
		"icon_path": "res://assets/images/menu/itens/relogio.png",
		"model_path": "res://assets/3d_model/player/Maycow Lopes/relogio.glb",
		"stackable": false,
		"type": "inspectable"
	},
	"amuleto": {
		"name_key": "ITEM_AMULETO_NAME",
		"desc_key": "ITEM_AMULETO_DESC",
		"icon_path": "res://assets/images/menu/itens/amuleto_2d.png",
		"model_path": "res://assets/3d_model/player/Maycow Lopes/amuleto_power.glb",
		"stackable": false,
		# So' "inspectable": o jogador nao equipa o amuleto. Ele vale sozinho na
		# cidade e apaga dentro dos lugares — ver `amuleto_disponivel()`.
		"type": "inspectable"
	},
	"lanterna": {
		"name_key": "ITEM_LANTERNA_NAME",
		"desc_key": "ITEM_LANTERNA_DESC",
		"icon_path": "res://assets/images/menu/itens/lanterna_2d.png",
		"model_path": "res://assets/3d_model/player/lanterna/lanterna.glb",
		"stackable": false,
		"type": "inspectable"
	},
	"pistol": {
		"name_key": "ITEM_PISTOL_NAME",
		"desc_key": "ITEM_PISTOL_DESC",
		"icon_path": "res://assets/images/menu/itens/red_valve/pistola.png",
		"model_path": "res://assets/3d_model/player/the_negotiator_V1/the_negotiator_v1.glb",
		"stackable": false,
		"type": "equippable"
	},
	"cogblade": {
		"name_key": "ITEM_COGBLADE_NAME",
		"desc_key": "ITEM_COGBLADE_DESC",
		"icon_path": "res://assets/images/menu/itens/red_valve/cogblade.png",
		"stackable": false,
		"type": "equippable",
		# Empunhar e' o toque no `ui_cogblade_power` (LB / C), nao o menu: la'
		# ela aparece sempre equipada e sem "Equipar" nem "Atalho".
		"equipavel": false
	},
	"pistol_ammo": {
		"name_key": "ITEM_AMMO_NAME",
		"desc_key": "ITEM_AMMO_DESC",
		"icon_path": "res://assets/images/menu/itens/red_valve/pistola_bala.png",
		"model_path": "res://assets/3d_model/player/the_negotiator_V1/cartridge/scene.gltf",
		"stackable": true,
		"type": "inspectable"
	},
	# A caçadeira e a munição dela. Vêm do MESMO balcão da pistola, do outro
	# lado do círculo — ver `tools/godot/hospital/gerar_cena_hospital.py`.
	#
	# O `model_path` da arma é a V3 INTEIRA, e não a versão dobrável: aquela é
	# cortada em duas peças para a recarga, e o menu não tem por que mostrar a
	# costura de uma arma que o jogador ainda nem viu abrir.
	"shotgun": {
		"name_key": "ITEM_SHOTGUN_NAME",
		"desc_key": "ITEM_SHOTGUN_DESC",
		"icon_path": "res://assets/images/menu/itens/red_valve/shotgun.png",
		"model_path": "res://assets/3d_model/player/the_negotiator_V3/the_negotiator_V3.glb",
		"stackable": false,
		"type": "equippable"
	},
	"shotgun_ammo": {
		"name_key": "ITEM_SHOTGUN_AMMO_NAME",
		"desc_key": "ITEM_SHOTGUN_AMMO_DESC",
		"icon_path": "res://assets/images/menu/itens/red_valve/shotgun_bala.png",
		"model_path": "res://assets/3d_model/player/the_negotiator_V3/cartridge/the_negotiator_V3_bullet_x2.glb",
		"stackable": true,
		"type": "inspectable"
	},
	# A MK3 (the_negotiator_V2) e a Granola (the_negotiator_V4), com as
	# municoes. Tambem no balcao do hospital. A MK3 atira em rajadas de 3 e
	# troca de pente; a Granola leva um mini-foguete por vez, pela boca.
	"mk3": {
		"name_key": "ITEM_MK3_NAME",
		"desc_key": "ITEM_MK3_DESC",
		"icon_path": "res://assets/images/menu/itens/red_valve/mk3.png",
		"model_path": "res://assets/3d_model/player/the_negotiator_V2/the_negotiator_V2.glb",
		"stackable": false,
		"type": "equippable"
	},
	"mk3_ammo": {
		"name_key": "ITEM_MK3_AMMO_NAME",
		"desc_key": "ITEM_MK3_AMMO_DESC",
		"icon_path": "res://assets/images/menu/itens/red_valve/mk3_bala.png",
		"model_path": "res://assets/3d_model/player/the_negotiator_V2/cartridge/the_negotiator_V2_bullet.glb",
		"stackable": true,
		"type": "inspectable"
	},
	"granola": {
		"name_key": "ITEM_GRANOLA_NAME",
		"desc_key": "ITEM_GRANOLA_DESC",
		"icon_path": "res://assets/images/menu/itens/red_valve/granola.png",
		"model_path": "res://assets/3d_model/player/the_negotiator_V4/the_negotiator_V4.glb",
		"stackable": false,
		"type": "equippable"
	},
	"granola_ammo": {
		"name_key": "ITEM_GRANOLA_AMMO_NAME",
		"desc_key": "ITEM_GRANOLA_AMMO_DESC",
		"icon_path": "res://assets/images/menu/itens/red_valve/granola_bala.png",
		"model_path": "res://assets/3d_model/player/the_negotiator_V4/cartridge/the_negotiator_V4_bullet.glb",
		"stackable": true,
		"type": "inspectable"
	}
}

## Itens que sao do MAYCOW, e nao da forma dele.
##
## A pistola e a municao sao pegas uma vez so', no hospital, e a partir dali
## existem nos DOIS inventarios ao mesmo tempo: quem atira e' a mesma pessoa, com
## a mesma arma e a mesma caixa de balas, esteja ela andando na cidade ou lutando
## na arena. Por isso `add_item` e `remove_item_amount` mexem nas duas listas
## quando o item e' um destes — senao o pente esvaziado na arena voltaria cheio
## do outro lado, e a arma pega no hospital so' apareceria no menu de um deles.
## Quantas balas ha' em cada PENTE agora ({"pistol": 5, ...}). E' um so' pros
## dois Maycows e pra toda cena (ver `player.carregar_pentes`). Vazio = cada
## arma nasce cheia.
var pentes := {}

const ITENS_COMPARTILHADOS := ["pistol", "pistol_ammo", "shotgun", "shotgun_ammo",
	"mk3", "mk3_ammo", "granola", "granola_ammo", "seringa_adrenalina", "seringa_magia"]

## So' UM destes fica equipado por vez.
##
## Toda arma de fogo do Maycow normal usa o mesmo botao de mira e so' uma cabe
## na mao. Trocar de uma pra outra e' equipar a outra — no menu ou pelo atalho
## do direcional.
##
## A cogblade fica de fora: ela e' do Maycow parasita, nunca sai da mao dele e
## nao disputa o gatilho com nada. O AMULETO tambem: ele tem botao proprio
## (`ui_amuleto`) e nao se equipa — ver `amuleto_disponivel()`.
const EQUIPAMENTO_EXCLUSIVO := ["pistol", "shotgun", "mk3", "granola"]

## Quais dos exclusivos sao ARMA (e nao poder). E' o que a arena devolve.
const ARMAS_DE_FOGO := ["pistol", "shotgun", "mk3", "granola"]

## A cogblade esta empunhada como arma corpo a corpo (duas maos)?
## Quando ativo, substitui a arma de fogo na primeira pessoa e libera os
## ataques melee variados e a defesa. Os poderes da cogblade (segurar C)
## continuam funcionando independente disto.
var cogblade_arma_ativa: bool = false


## Tem ALGUMA arma de fogo na mao?
##
## Quase todo lugar que perguntava `is_equipped("pistol")` na verdade queria
## isto — "a mao da arma aparece?". Com a cacadeira tambem na primeira pessoa,
## perguntar so' pela pistola escondia a mao com a cacadeira equipada.
func arma_de_fogo_equipada() -> bool:
	for arma in ARMAS_DE_FOGO:
		if is_equipped(arma):
			return true
	return false


## A cogblade esta empunhada como arma E o jogador a tem no inventario?
func cogblade_como_arma() -> bool:
	return cogblade_arma_ativa and tem_item("cogblade")

func _ready():
	self.process_mode = Node.PROCESS_MODE_ALWAYS
	(func() -> void:
		if not Eventos.mudou.is_connected(_ao_mudar_evento):
			Eventos.mudou.connect(_ao_mudar_evento)
		atualizar_amuleto()).call_deferred()
	iron_rusks_display = iron_rusks
	
	var canvas = CanvasLayer.new()
	canvas.layer = 125
	add_child(canvas)
	brightness_rect = ColorRect.new()
	brightness_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	brightness_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brightness_rect.color = Color(0, 0, 0, 0)
	canvas.add_child(brightness_rect)
	_contador_fps = QualidadeGrafica.ContadorFps.new()
	_contador_fps.visible = false
	canvas.add_child(_contador_fps)
	
	if inventory_normal.is_empty():
		inventory_normal.append({"id": "maycow_watch", "amount": 1})
	# A pistola e a municao NAO nascem mais aqui: elas ficam no balcao da
	# recepcao do hospital e entram nos dois inventarios quando o jogador pega
	# (ver `scripts/stages/hospital/item_de_balcao.gd`).
	if inventory_combat.is_empty():
		inventory_combat.append({"id": "cogblade", "amount": 1})

	# Lê apenas as configurações globais
	if FileAccess.file_exists(CONFIG_PATH):
		var file = FileAccess.open(CONFIG_PATH, FileAccess.READ)
		if file:
			var content = file.get_as_text()
			file.close()
			var json = JSON.new()
			if json.parse(content) == OK:
				var data = json.get_data()
				if typeof(data) == TYPE_DICTIONARY:
					for key in data.keys():
						config[key] = data[key]
	_config_em_disco = config.duplicate(true)
	apply_configs()

	# Ao rodar qualquer scene do game pelo editor (ou ao iniciar), o default sempre é o save do Slot 1:
	current_slot = 1
	if FileAccess.file_exists(get_save_path(1)):
		load_slot_data_only(1)

## Troca o idioma e grava na hora no `config.json`, com ou sem slot escolhido:
## o idioma vale pro jogo todo (a tela de idioma da primeira abertura e o menu
## de configuracoes), nao vai e volta com o save de cada slot. So' a chave do
## idioma entra no arquivo aqui; o resto das opcoes segue a regra do slot.
func gravar_idioma(codigo: String) -> void:
	if not codigo in IDIOMAS:
		codigo = "en"
	config["language"] = codigo
	TranslationServer.set_locale(codigo)
	var no_disco := {}
	if FileAccess.file_exists(CONFIG_PATH):
		var leitura = FileAccess.open(CONFIG_PATH, FileAccess.READ)
		if leitura:
			var lido = JSON.parse_string(leitura.get_as_text())
			leitura.close()
			if typeof(lido) == TYPE_DICTIONARY:
				no_disco = lido
	if no_disco.is_empty():
		no_disco = config.duplicate(true)
	no_disco["language"] = codigo
	var file = FileAccess.open(CONFIG_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(no_disco))
		file.close()
	_config_em_disco["language"] = codigo


## O idioma gravado, ja' corrigido (configs antigas tem "en_US"/"pt_BR").
func idioma_atual() -> String:
	var codigo := String(config.get("language", "pt"))
	if codigo in IDIOMAS:
		return codigo
	if codigo.begins_with("zh"):
		return "zh_CN"
	var lingua := codigo.split("_")[0]
	return lingua if lingua in IDIOMAS else "en"


func save_config() -> void:
	if sem_slot_escolhido:
		return
	var file = FileAccess.open(CONFIG_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(config))
		file.close()
		_config_em_disco = config.duplicate(true)


## O menu de configuracoes mudou alguma opcao desde o que esta' gravado?
func config_alterada_no_menu() -> bool:
	return config != _config_em_disco


## O menu de configuracoes mexendo no jogo (abas de debug). A acao vale na hora;
## com slot escolhido grava nele, sem slot guarda pra quando ele for escolhido.
## `acao` tem de ser de autoload: o menu e' destruido antes de ela rodar de novo.
func alterar_pelo_menu(chave: String, acao: Callable) -> void:
	acao.call()
	if sem_slot_escolhido:
		_alteracoes_do_menu.erase(chave)
		_alteracoes_do_menu[chave] = acao
	else:
		save_game("", false)


## O jogador escolheu o slot no menu principal: dali em diante grava nele, e o
## que o menu de debug mudou antes passa a valer pro progresso dele.
func escolher_slot(slot_id: int) -> void:
	current_slot = slot_id
	sem_slot_escolhido = false
	for chave in _alteracoes_do_menu:
		(_alteracoes_do_menu[chave] as Callable).call()
	_alteracoes_do_menu.clear()


## As opcoes gravadas no slot (saves antigos nao tem: fica a atual).
func _ler_config_do_slot(data: Dictionary) -> void:
	var cfg = data.get("config", {})
	if typeof(cfg) != TYPE_DICTIONARY or cfg.is_empty():
		return
	for key in cfg.keys():
		# o idioma e' do aparelho, nao do slot (ver `gravar_idioma`)
		if key == "language":
			continue
		config[key] = cfg[key]
	apply_configs()

func is_window_embedded() -> bool:
	if Engine.has_method("is_embedded_in_editor") and Engine.is_embedded_in_editor():
		return true
	var win = get_window() if has_method("get_window") else null
	if win:
		if win.has_method("is_embedded") and win.is_embedded():
			return true
		if win.has_method("get_embedder") and win.get_embedder() != null:
			return true
	if get_tree() and get_tree().root:
		if get_tree().root.has_method("is_embedded") and get_tree().root.is_embedded():
			return true
		if get_tree().root.has_method("get_embedder") and get_tree().root.get_embedder() != null:
			return true
	return false

func apply_configs() -> void:
	config["language"] = idioma_atual()
	TranslationServer.set_locale(config["language"])
	
	var cur_mode = config.get("display_mode", "windowed")
	var cur_res = config.get("resolution", "1080p")
	
	var res_map = {
		"720p": Vector2i(1280, 720),
		"1080p": Vector2i(1920, 1080),
		"1440p": Vector2i(2560, 1440)
	}
	var target_res = res_map.get(cur_res, Vector2i(1920, 1080))
	
	if get_tree() and get_tree().root:
		get_tree().root.content_scale_size = Vector2i(1920, 1080)
	# escala do 3D, AA, sombras, LOD, VSync, FPS (aba Vídeo)
	QualidadeGrafica.aplicar(get_tree(), config)
	if is_instance_valid(_contador_fps):
		_contador_fps.visible = bool(QualidadeGrafica.valor(config, "mostrar_fps"))
	
	if cur_mode != _last_applied_mode or cur_res != _last_applied_resolution:
		_last_applied_mode = cur_mode
		_last_applied_resolution = cur_res
		
		if not is_window_embedded():
			if cur_mode == "fullscreen":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			else:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_set_size(target_res)
				var screen_size = DisplayServer.screen_get_size()
				var win_size = DisplayServer.window_get_size()
				DisplayServer.window_set_position((screen_size - win_size) / 2)
		
	var actions = ["ui_left", "ui_right", "ui_up", "ui_down", "ui_mover_esquerda", "ui_mover_direita", "ui_mover_cima", "ui_mover_baixo", "ui_look_left", "ui_look_right", "ui_look_up", "ui_look_down"]
	for action in actions:
		if InputMap.has_action(action):
			InputMap.action_set_deadzone(action, config["deadzone"])
			
	_apply_cel_shading_config()

	if is_instance_valid(brightness_rect):
		var b = clamp(config["brightness"], 0.1, 2.0)
		if b <= 1.0:
			brightness_rect.color = Color(0, 0, 0, 1.0 - b)
		else:
			brightness_rect.color = Color(1, 1, 1, (b - 1.0) * 0.5)

func _apply_cel_shading_config() -> void:
	# Repassa a config de vídeo para o overlay de cel shading que estiver ativo
	# (ele se registra no grupo ao entrar na árvore).
	if not get_tree(): return
	for overlay in get_tree().get_nodes_in_group("cel_shading_overlay"):
		if is_instance_valid(overlay):
			overlay.apply_config()

func get_slots_info() -> Array:
	var info = []
	for i in range(1, 4):
		var path = get_save_path(i)
		if FileAccess.file_exists(path):
			var file = FileAccess.open(path, FileAccess.READ)
			if file:
				var content = file.get_as_text()
				file.close()
				var json = JSON.new()
				if json.parse(content) == OK:
					var data = json.get_data()
					if typeof(data) == TYPE_DICTIONARY:
						var ch := _capitulo_do_save(data)
						info.append({"empty": false, "slot": i, "chapter": ch,
							"local": nome_do_local(str(data.get("current_stage", ""))),
							"iron_rusks": int(data.get("iron_rusks", 0))})
						continue
		info.append({"empty": true, "slot": i, "chapter": "", "local": "", "iron_rusks": 0})
	return info

## Chave de tradução do capítulo em que o save parou.
func _capitulo_do_save(data: Dictionary) -> String:
	var ch := "TXT_PROLOGUE"
	if data.get("prolog_finished", false):
		ch = "TXT_CHAPTER_1"
	var feitos: Array = data.get("eventos_concluidos", [])
	if feitos.has("cap1_concluido"):
		ch = "TXT_CHAPTER_2"
	if feitos.has("cap2_concluido"):
		ch = "TXT_CHAPTER_3"
	if feitos.has("cap3_concluido"):
		ch = "TXT_CHAPTER_4"
	if feitos.has("cap4_concluido"):
		ch = "TXT_CHAPTER_5"
	return ch

## Chave de tradução do lugar onde o save parou (pela cena salva). Vazio se a
## cena não tiver nome conhecido; quem mostra decide o que fazer.
func nome_do_local(caminho: String) -> String:
	const LOCAIS := {
		"stage_1/": "SAVE_LOCAL_CIDADE",
		"city/": "SAVE_LOCAL_CIDADE",
		"prolog/the_house": "SAVE_LOCAL_CASA_MAYCOW",
		"prolog/oficina_jimmy": "SAVE_LOCAL_OFICINA_JIMMY",
		"jimmy_house/": "SAVE_LOCAL_CASA_JIMMY",
		"nice_house/": "SAVE_LOCAL_CASA_NICE",
		"igreja/": "SAVE_LOCAL_IGREJA",
		"hospital/": "SAVE_LOCAL_HOSPITAL",
		"escola/porao": "SAVE_LOCAL_PORAO",
		"escola/": "SAVE_LOCAL_ESCOLA",
		"cemiterio/": "SAVE_LOCAL_CEMITERIO",
		"capela/": "SAVE_LOCAL_CAPELA",
		"santuarios/forja": "SAVE_LOCAL_FORJA",
		"santuarios/torre": "SAVE_LOCAL_TORRE",
		"santuarios/poco": "SAVE_LOCAL_POCO",
		"inferno_5/": "SAVE_LOCAL_INFERNO_5",
		"inferno_2/": "SAVE_LOCAL_INFERNO_2",
		"inferno_3/": "SAVE_LOCAL_INFERNO_3",
		"inferno_4/": "SAVE_LOCAL_INFERNO_4",
		"inferno/": "SAVE_LOCAL_INFERNO",
		"battlefield/": "SAVE_LOCAL_ARENA",
		"prolog/": "SAVE_LOCAL_CIDADE",
	}
	# A ordem do dicionário importa: o mais específico vem antes ("escola/porao"
	# antes de "escola/", "prolog/the_house" antes de "prolog/").
	for trecho in LOCAIS:
		if caminho.contains("/stages/" + trecho):
			return LOCAIS[trecho]
	return ""

## Cena que NAO pode virar checkpoint sozinha depois do prologo.
##
## A arena e lugar de PASSAGEM: entra-se nela pelo amuleto, de dentro do
## stage_1, e sai-se dela de volta pro mesmo ponto da cidade. Gravar "voce
## estava na arena" larga o jogador, ao carregar, dentro de um campo de batalha
## vazio — sem inimigos, sem o Maycow normal e sem caminho de volta.
##
## No PROLOGO e o contrario: ali a arena e etapa obrigatoria do roteiro, e quem
## fecha o jogo no meio dela tem de voltar PRA ELA. Por isso a trava so vale
## depois que o prologo terminou.
const CENA_DE_PASSAGEM := "battlefield"

## O mapa da cidade. E pra ca que se volta quando o checkpoint gravado nao serve.
const CENA_CIDADE := "res://scenes/stages/stage_1/stage_1.tscn"
const CENA_ESCOLA := "res://scenes/stages/escola/escola.tscn"
const CENA_CEMITERIO := "res://scenes/stages/cemiterio/cemiterio.tscn"
## A bancada de inimigos (`scripts/tools/sala_de_teste.gd`): o amuleto vale
## sempre la', pra testar a ida de qualquer inimigo pra arena.
const CENA_SALA_DE_TESTE := "res://scenes/tests/sala_de_teste.tscn"


## Esta cena pode ser gravada como o ponto pra onde o "Carregar" leva?
func _pode_virar_checkpoint(caminho: String) -> bool:
	if caminho.contains("main_menu"):
		return false
	if prolog_finished and caminho.contains(CENA_DE_PASSAGEM):
		return false
	return true


## `scene_path` explicito SEMPRE vence: quem passa um caminho a mao sabe onde
## quer que o jogador reapareca (o fim do prologo faz isso pra mandar pro
## stage_1). Sem ele, vale a cena atual — desde que ela sirva de checkpoint.
##
## `empilhar` (2026-12-06): o save automatico (entrar num mapa, evento da
## historia) vira tambem um ponto novo no HISTORICO do slot (os ultimos
## `HISTORICO_MAX`, ver `_empilhar_no_historico`). Quem so' atualiza o save
## (a ida e a volta da arena, a posicao gravada ao sair) passa false. Ajuste
## de menu (equipar, atalho, tutorial, config) nao chama isto direto: passa
## por `gravar_ajuste`, que espera a briga acabar.
func save_game(scene_path: String = "", empilhar: bool = true):
	if sem_slot_escolhido:
		return
	# onde o save anterior parou: diz se este é a ENTRADA num mapa (histórico)
	var palco_antes := String(current_stage)
	var temp_stage = current_stage
	
	if scene_path != "":
		temp_stage = scene_path
	elif get_tree().current_scene and _pode_virar_checkpoint(get_tree().current_scene.scene_file_path):
		temp_stage = get_tree().current_scene.scene_file_path
		
	if temp_stage != "":
		current_stage = temp_stage
		
	# A mascara viva vence a guardada: o jogador pode ter descoberto meio
	# predio desde o ultimo save, e quem tem isso na mao e o MapaNevoa.
	MapaNevoa.recolher(mapas_descobertos)
	var jogador_vivo := _jogador_da_cena() if is_inside_tree() else null
	if jogador_vivo != null and int(jogador_vivo.current_health) > 0:
		sangue_salvo = int(jogador_vivo.current_health)
		# O player.tscn novo nasce com a vida cheia e só recebe o sangue que
		# vinha da cena anterior quando a HUD dele nasce (2 quadros depois do
		# _ready). As cenas que salvam ao abrir (a cidade) gravavam a vida
		# CHEIA nesse meio tempo, e morrer/carregar devolvia todo o sangue.
		if not jogador_vivo.has_node("PlayerHUD"):
			sangue_salvo = sangue_entre_cenas

	var save_data = {
		"current_stage": current_stage,
		"prolog_finished": prolog_finished,
		"battlefield_1_intro_played": battlefield_1_intro_played,
		"stage_1_intro_played": stage_1_intro_played,
		"inventory_normal": inventory_normal,
		"inventory_combat": inventory_combat,
		"equipped_items": equipped_items,
		"atalhos": atalhos,
		"ultima_arma_equipada": ultima_arma_equipada,
		"equipado_na_cidade": equipado_na_cidade,
		"pickups_pegos": pickups_pegos,
		"inimigos_estado": inimigos_estado,
		"max_mp": max_mp,
		"current_mp": current_mp,
		"iron_rusks": iron_rusks,
		"arquivos_desbloqueados": arquivos_desbloqueados,
		"tutorial_amuleto_visto": tutorial_amuleto_visto,
		"tutoriais_vistos": tutoriais_vistos,
		"sangue": sangue_salvo,
		"amuleto_equipado": amuleto_equipado,
		"escola_portao_destrancado": GlobalEvents.escola_portao_destrancado,
		"stage_1_saved_position": stage_1_saved_position,
		"mapas_descobertos": mapas_descobertos,
		"cogblade_arma_ativa": cogblade_arma_ativa,
		"evento_dona_nice": evento_dona_nice,
		"igreja_destrancada": igreja_destrancada,
		"amuleto_no_chao": amuleto_no_chao,
		# o que há em cada PENTE (2026-12-04): sem isto, carregar o save
		# enchia todo pente de graça e as balas "voltavam"
		"pentes": pentes,
		"jonny_no_hospital": jonny_no_hospital,
		"jonny_deixado_em": jonny_deixado_em,
		"eventos_concluidos": eventos_concluidos,
		"poderes_cogblade": poderes_cogblade,
		"auras_obtidas": auras_obtidas,
		"aura_das_armas": aura_das_armas,
		"habilidades": habilidades,
		"config": config,
		# quando (relógio do sistema, UTC): a lista do "Carregar" do pause
		"salvo_em": Time.get_unix_time_from_system()
	}
	
	save_config() # Sempre salvar config junto
	var path = get_save_path()
	var file = FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(save_data))
		file.close()
		_ajuste_pendente = false
		print("Game Saved in slot ", current_slot, "! Stage: ", current_stage)
		if empilhar:
			_empilhar_no_historico(save_data, palco_antes)


# ------------------------------------------------- historico e ajustes

## OS ULTIMOS 4 SAVES (2026-12-06). Cada slot guarda, alem do save de sempre
## (`save_game_N.json`, o que o "Carregar" do menu principal e o game over
## abrem), os ultimos `HISTORICO_MAX` saves AUTOMATICOS completos — tudo o que
## o Maycow tinha e tudo o que ja tinha acontecido naquele instante — em
## `save_game_N_historico.json`, do mais novo pro mais velho. O quinto empurra
## o mais velho pra fora. E' a lista do "Carregar" do menu de pause.
const HISTORICO_MAX := 4
## Dois saves automaticos no mesmo mapa e em seguida (a cena que salva ao
## abrir e o Maycow que salva 6 quadros depois) sao UM ponto: o segundo
## substitui o primeiro.
const HISTORICO_JUNTAR_MS := 20000
## Depois de carregar, o save de entrada do mapa carregado nao e' ponto novo
## (seria o mesmo estado repetido): ele e o que vier junto, no mesmo mapa e
## dentro de `HISTORICO_JUNTAR_MS`, ficam fora do historico.
const POS_CARGA_MS := 120000
var _ultimo_empilhado_ms := -1
var _carregou_ms := -1
var _carregou_palco := ""
var _pular_ate_ms := -1
var _pular_palco := ""

## Um ajuste esperando a briga acabar (ver `gravar_ajuste`).
var _ajuste_pendente := false
var _relogio_ajuste := 0.0


func get_historico_path(slot_index: int = -1) -> String:
	if slot_index == -1:
		slot_index = current_slot
	return "user://save_game_" + str(slot_index) + "_historico.json"


## Os saves do historico do slot, do mais novo pro mais velho. Slot que ainda
## nao tem historico (save de antes disto) comeca com o save de sempre.
func ler_historico(slot_index: int = -1) -> Array:
	var caminho := get_historico_path(slot_index)
	if FileAccess.file_exists(caminho):
		var f := FileAccess.open(caminho, FileAccess.READ)
		if f:
			var lido = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(lido) == TYPE_ARRAY:
				var out: Array = []
				for d in lido:
					if typeof(d) == TYPE_DICTIONARY:
						out.append(d)
				return out
	var principal := get_save_path(slot_index)
	if FileAccess.file_exists(principal):
		var f2 := FileAccess.open(principal, FileAccess.READ)
		if f2:
			var dado = JSON.parse_string(f2.get_as_text())
			f2.close()
			if typeof(dado) == TYPE_DICTIONARY:
				return [dado]
	return []


func _gravar_historico(lista: Array) -> void:
	var f := FileAccess.open(get_historico_path(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(lista))
		f.close()


func apagar_historico(slot_id: int) -> void:
	var caminho := get_historico_path(slot_id)
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(caminho)


## SÓ OS SAVES QUE IMPORTAM (2026-12-08: "não é qualquer save"). O jogo
## salva a todo instante (item pego, evento, entrar e sair de casa), e a lista
## do pause virava os quatro últimos quaisquer. Agora entra no histórico:
##   - a ENTRADA num lugar ou mapa (igreja, escola, inferno 4 pelo portal...).
##     A cidade é o corredor entre eles: voltar pra ela (sair da igreja) não
##     conta;
##   - o save logo depois de um CHEFE derrotado (`EVENTOS_DE_CHEFE`), onde for;
##   - o primeiro save de um CAPÍTULO novo (e o primeiro do slot).
## E não entra o que já está lá: entrou na escola, saiu, entrou de novo sem
## pegar nada nem fazer nada (`_assinatura` igual a um ponto da lista) — é o
## mesmo save. O save do mesmo lugar logo em seguida (a cena salva ao abrir e
## o Maycow 6 quadros depois) continua substituindo o ponto que ele criou.
const EVENTOS_DE_CHEFE := ["cap1_grizzolito_derrotado", "cap2_dona_nice_derrotada",
	"cap3_drizzi_derrotada", "cap4_arena_2", "cap5_jimmy_resgatado"]


func _save_importante(dado: Dictionary, palco_antes: String, lista: Array) -> bool:
	if lista.is_empty():
		return true
	var palco := String(dado.get("current_stage", ""))
	if palco != palco_antes and palco != CENA_CIDADE:
		return true
	var ultimo: Dictionary = lista[0]
	var feitos_antes: Array = ultimo.get("eventos_concluidos", [])
	for chefe in EVENTOS_DE_CHEFE:
		if (dado.get("eventos_concluidos", []) as Array).has(chefe) and not feitos_antes.has(chefe):
			return true
	return _capitulo_do_save(dado) != _capitulo_do_save(ultimo)


## O que diz se dois saves são "o mesmo" pro histórico: o lugar, os eventos e
## os itens (o que se tem e o que já se pegou do cenário). Bala gasta e sangue
## não contam — andar e voltar com um tiro a menos é o mesmo ponto.
func _assinatura(d: Dictionary) -> String:
	var ids: Array = []
	for chave in ["inventory_normal", "inventory_combat"]:
		for it in d.get(chave, []):
			if typeof(it) == TYPE_DICTIONARY and int(it.get("amount", 0)) > 0:
				ids.append("%s:%s" % [chave, String(it.get("id", ""))])
	ids.sort()
	var feitos: Array = (d.get("eventos_concluidos", []) as Array).duplicate()
	feitos.sort()
	var pegos: Array = (d.get("pickups_pegos", []) as Array).duplicate()
	pegos.sort()
	var poderes: Array = (d.get("poderes_cogblade", []) as Array).duplicate()
	poderes.sort()
	return JSON.stringify([String(d.get("current_stage", "")), ids, feitos, pegos, poderes,
		d.get("habilidades", {})], "", true)


func _empilhar_no_historico(dado: Dictionary, palco_antes: String = "") -> void:
	var agora := Time.get_ticks_msec()
	var palco := String(dado.get("current_stage", ""))
	if _carregou_ms >= 0:
		var recem := agora - _carregou_ms < POS_CARGA_MS and palco == _carregou_palco
		_carregou_ms = -1
		if recem:
			_pular_ate_ms = agora + HISTORICO_JUNTAR_MS
			_pular_palco = palco
			return
	if agora < _pular_ate_ms and palco == _pular_palco:
		return
	var lista := ler_historico()
	var copia: Dictionary = dado.duplicate(true)
	var junta := not lista.is_empty() and _ultimo_empilhado_ms >= 0 \
		and agora - _ultimo_empilhado_ms < HISTORICO_JUNTAR_MS \
		and String((lista[0] as Dictionary).get("current_stage", "")) == palco
	var assinatura := _assinatura(copia)
	if junta:
		# o mesmo ponto, um pouco depois: substitui (se não virou cópia de outro)
		for i in range(1, lista.size()):
			if _assinatura(lista[i]) == assinatura:
				return
		lista[0] = copia
	else:
		if not _save_importante(copia, palco_antes, lista):
			return
		for antigo in lista:
			if _assinatura(antigo) == assinatura:
				return
		lista.push_front(copia)
	while lista.size() > HISTORICO_MAX:
		lista.pop_back()
	_ultimo_empilhado_ms = agora
	_gravar_historico(lista)


## O que a lista do "Carregar" do pause mostra de cada save do historico:
## {indice, chapter, local, iron_rusks, salvo_em}.
func historico_info() -> Array:
	var out: Array = []
	var lista := ler_historico()
	for i in lista.size():
		var d: Dictionary = lista[i]
		out.append({"indice": i, "chapter": _capitulo_do_save(d),
			"local": nome_do_local(str(d.get("current_stage", ""))),
			"iron_rusks": int(d.get("iron_rusks", 0)),
			"salvo_em": float(d.get("salvo_em", 0.0))})
	return out


## Volta pro save `indice` do historico: ele vira o save de sempre do slot
## (o "Carregar" do menu principal e o game over passam a abrir ele) e a cena
## dele abre. As opcoes de agora continuam valendo (nao voltam com o save).
func carregar_do_historico(indice: int) -> bool:
	var lista := ler_historico()
	if indice < 0 or indice >= lista.size():
		return false
	var dado: Dictionary = (lista[indice] as Dictionary).duplicate(true)
	dado["config"] = config
	var f := FileAccess.open(get_save_path(), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(dado))
	f.close()
	reviver_na_luta = ""
	# vem do menu de pause, com a arvore pausada: a cena nova nasce rodando
	var arvore := get_tree()
	if arvore.paused and not arvore.scene_changed.is_connected(_despausar_na_cena_nova):
		arvore.scene_changed.connect(_despausar_na_cena_nova, CONNECT_ONE_SHOT)
	return load_game(current_slot)


func _despausar_na_cena_nova() -> void:
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


## AJUSTE DE MENU (equipar, atalho, tutorial visto, arquivo, compra de
## habilidade, opcoes). Fora de briga grava na hora, sem virar ponto novo do
## historico. EM BRIGA NAO GRAVA (2026-12-06: "o que gasto na batalha e' gasto
## pra sempre"): gravar ali carimbava no save o sangue perdido, as balas
## gastas e a seringa usada no meio da luta, e morrer pro chefe carregava esse
## estado — tentar de novo sem recurso nenhum. Fica pendente e grava sozinho
## quando a briga acaba (`_process`); morrer antes descarta. So' as opcoes vao
## pro disco na hora.
func gravar_ajuste(scene_path: String = "") -> void:
	if sem_slot_escolhido:
		return
	if em_batalha():
		_ajuste_pendente = true
		save_config()
		_gravar_so_config_no_slot()
		return
	save_game(scene_path, false)


## Briga rolando: a arena, a batalha forcada pelo toque, ou inimigo vivo perto
## do Maycow (o mesmo `_em_combate` que liga a estamina, com a folga dele).
func em_batalha() -> bool:
	if not is_inside_tree():
		return false
	var cena := get_tree().current_scene
	if cena != null and cena.scene_file_path.contains("/battlefield/"):
		return true
	if GlobalEvents.forced_battle_running or is_instance_valid(GlobalEvents.paused_scene_for_amulet):
		return true
	var jogador := _jogador_da_cena()
	return jogador != null and jogador.get("_em_combate") == true


## O ajuste adiado ainda leva as opcoes pro save do slot (o resto espera).
func _gravar_so_config_no_slot() -> void:
	var caminho := get_save_path()
	if not FileAccess.file_exists(caminho):
		return
	var f := FileAccess.open(caminho, FileAccess.READ)
	if f == null:
		return
	var dado = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(dado) != TYPE_DICTIONARY:
		return
	dado["config"] = config
	var w := FileAccess.open(caminho, FileAccess.WRITE)
	if w:
		w.store_string(JSON.stringify(dado))
		w.close()


func _process(delta: float) -> void:
	if not _ajuste_pendente:
		return
	_relogio_ajuste -= delta
	if _relogio_ajuste > 0.0:
		return
	_relogio_ajuste = 0.5
	if sem_slot_escolhido or em_batalha() or GlobalEvents.in_cutscene:
		return
	var jogador := _jogador_da_cena()
	if jogador == null or int(jogador.current_health) <= 0:
		return
	save_game("", false)

func delete_save(slot_id: int) -> void:
	apagar_historico(slot_id)
	var path = get_save_path(slot_id)
	if FileAccess.file_exists(path):
		var dir = DirAccess.open("user://")
		if dir:
			dir.remove(path.get_file())
			print("Game save deleted from slot ", slot_id)

func load_game(slot_id: int = -1) -> bool:
	sangue_entre_cenas = -1
	# o que estava em curso na sessao (briga, contagem, ajuste adiado) e' da
	# partida que esta sendo descartada
	_ajuste_pendente = false
	iron_rusks_pending = 0
	drops_da_batalha = {}
	drops_para_mostrar = {}
	if slot_id != -1:
		current_slot = slot_id
		
	var path = get_save_path()
	if not FileAccess.file_exists(path):
		return false
		
	var file = FileAccess.open(path, FileAccess.READ)
	if file:
		var content = file.get_as_text()
		file.close()
		
		var json = JSON.new()
		var error = json.parse(content)
		if error == OK:
			var data = json.get_data()
			if typeof(data) == TYPE_DICTIONARY:
				current_stage = data.get("current_stage", "")
				prolog_finished = data.get("prolog_finished", false)
				battlefield_1_intro_played = data.get("battlefield_1_intro_played", false)
				stage_1_intro_played = data.get("stage_1_intro_played", false)
				inventory_normal = data.get("inventory_normal", [{"id": "maycow_watch", "amount": 1}])
				inventory_combat = data.get("inventory_combat", [{"id": "cogblade", "amount": 1}])
				equipped_items = data.get("equipped_items", ["cogblade"])
				atalhos = data.get("atalhos", {})
				ultima_arma_equipada = data.get("ultima_arma_equipada", "")
				equipado_na_cidade = data.get("equipado_na_cidade", "")
				pickups_pegos = data.get("pickups_pegos", [])
				inimigos_estado = data.get("inimigos_estado", {})
				_sincronizar_itens_compartilhados()
				garantir_equipamento_do_normal()
				max_mp = data.get("max_mp", 30.0)
				current_mp = data.get("current_mp", 30.0)
				iron_rusks = data.get("iron_rusks", 0)
				iron_rusks_display = iron_rusks
				arquivos_desbloqueados = data.get("arquivos_desbloqueados", [])
				tutorial_amuleto_visto = data.get("tutorial_amuleto_visto", false)
				tutoriais_vistos = data.get("tutoriais_vistos", [])
				sangue_salvo = int(data.get("sangue", -1))
				# o Maycow da cena que vai abrir nasce com o sangue do save
				sangue_entre_cenas = sangue_salvo
				# ...e o Maycow MORTO que sai da cena agora (game over) não
				# pode apagar isto no `_exit_tree` dele (voltava cheio)
				sangue_do_save_carregado = sangue_salvo > 0
				amuleto_equipado = bool(data.get("amuleto_equipado", true))
				GlobalEvents.escola_portao_destrancado = data.get("escola_portao_destrancado", false)
				stage_1_saved_position = data.get("stage_1_saved_position", {})
				mapas_descobertos = data.get("mapas_descobertos", {})
				cogblade_arma_ativa = data.get("cogblade_arma_ativa", false)
				evento_dona_nice = int(data.get("evento_dona_nice", 0))
				igreja_destrancada = bool(data.get("igreja_destrancada", false))
				amuleto_no_chao = data.get("amuleto_no_chao", [])
				pentes = data.get("pentes", {})
				jonny_no_hospital = data.get("jonny_no_hospital", [])
				jonny_deixado_em = data.get("jonny_deixado_em", "")
				eventos_concluidos = data.get("eventos_concluidos", [])
				atualizar_amuleto()
				poderes_cogblade = data.get("poderes_cogblade", [])
				auras_obtidas = data.get("auras_obtidas", [])
				aura_das_armas = data.get("aura_das_armas", {})
				habilidades = data.get("habilidades", {})
				# As mascaras vivas sao do save ANTERIOR: sem isto, a escola
				# descoberta no slot 1 apareceria descoberta no slot 2.
				MapaNevoa.esquecer_tudo()

				# Conserto de save gravado dentro da arena. Ate a trava do
				# `_pode_virar_checkpoint` existir, entrar na arena carimbava o
				# checkpoint nela — e carregar esse save largava o jogador num
				# campo de batalha vazio, sem inimigos e sem saida, com o save
				# ja gravado la: nao dava nem pra sair andando.
				#
				# Fica aqui pra sempre, nao so como migracao: a arena nunca e um
				# lugar valido pra reaparecer depois do prologo, venha o valor de
				# onde vier. Com posicao gravada o jogador volta pra ela; sem
				# ela, pro ponto de entrada do capitulo 1.
				if prolog_finished and current_stage.contains(CENA_DE_PASSAGEM):
					print("Save apontava pra arena; devolvendo pro mapa da cidade.")
					current_stage = CENA_CIDADE

				# So vale pro mapa da cidade: e la que a posicao exata foi gravada.
				spawn_from_saved_position = not stage_1_saved_position.is_empty() \
					and current_stage == CENA_CIDADE

				# Vindo do menu principal: as opcoes mudadas la' valem pra este
				# slot (e vao pra ele); sem mudanca, valem as que o slot gravou.
				var do_menu := sem_slot_escolhido
				var mudou_no_menu := do_menu and (config_alterada_no_menu() or not _alteracoes_do_menu.is_empty())
				if not (do_menu and config_alterada_no_menu()):
					_ler_config_do_slot(data)
				if do_menu:
					escolher_slot(current_slot)
					if mudou_no_menu:
						save_game("", false)
				
				var destino: String = current_stage
				if reviver_na_luta != "" and ResourceLoader.exists(reviver_na_luta):
					destino = reviver_na_luta
					repetindo_luta = true
				reviver_na_luta = ""
				if destino != "" and ResourceLoader.exists(destino):
					# o save de entrada deste mapa nao e' ponto novo do historico
					_carregou_ms = Time.get_ticks_msec()
					_carregou_palco = current_stage
					print("Game Loaded from slot ", current_slot, "! ", destino)
					LoadingScreen.load_scene(destino)
					return true
	return false

## Carrega os dados do save em memória SEM disparar troca de cena e sem resetar texturas do jogo ativo.
## Usado pelo menu Debug para inspecionar e alterar eventos do Slot 1 (ou outro slot).
func load_slot_data_only(slot_id: int = 1) -> bool:
	current_slot = slot_id
	var path = get_save_path(slot_id)
	if not FileAccess.file_exists(path):
		return false
		
	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		return false
		
	var content = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	var error = json.parse(content)
	if error != OK:
		return false
		
	var data = json.get_data()
	if typeof(data) != TYPE_DICTIONARY:
		return false
		
	var loaded_stage = data.get("current_stage", "")
	if loaded_stage != "":
		current_stage = loaded_stage
	prolog_finished = data.get("prolog_finished", false)
	battlefield_1_intro_played = data.get("battlefield_1_intro_played", false)
	stage_1_intro_played = data.get("stage_1_intro_played", false)
	inventory_normal = data.get("inventory_normal", [{"id": "maycow_watch", "amount": 1}])
	inventory_combat = data.get("inventory_combat", [{"id": "cogblade", "amount": 1}])
	equipped_items = data.get("equipped_items", ["cogblade"])
	atalhos = data.get("atalhos", {})
	ultima_arma_equipada = data.get("ultima_arma_equipada", "")
	equipado_na_cidade = data.get("equipado_na_cidade", "")
	pickups_pegos = data.get("pickups_pegos", [])
	inimigos_estado = data.get("inimigos_estado", {})
	_sincronizar_itens_compartilhados()
	garantir_equipamento_do_normal()
	max_mp = data.get("max_mp", 30.0)
	current_mp = data.get("current_mp", 30.0)
	iron_rusks = data.get("iron_rusks", 0)
	iron_rusks_display = iron_rusks
	arquivos_desbloqueados = data.get("arquivos_desbloqueados", [])
	tutorial_amuleto_visto = data.get("tutorial_amuleto_visto", false)
	tutoriais_vistos = data.get("tutoriais_vistos", [])
	sangue_salvo = int(data.get("sangue", -1))
	amuleto_equipado = bool(data.get("amuleto_equipado", true))
	GlobalEvents.escola_portao_destrancado = data.get("escola_portao_destrancado", false)
	stage_1_saved_position = data.get("stage_1_saved_position", {})
	mapas_descobertos = data.get("mapas_descobertos", {})
	cogblade_arma_ativa = data.get("cogblade_arma_ativa", false)
	evento_dona_nice = int(data.get("evento_dona_nice", 0))
	igreja_destrancada = bool(data.get("igreja_destrancada", false))
	amuleto_no_chao = data.get("amuleto_no_chao", [])
	pentes = data.get("pentes", {})
	jonny_no_hospital = data.get("jonny_no_hospital", [])
	jonny_deixado_em = data.get("jonny_deixado_em", "")
	eventos_concluidos = data.get("eventos_concluidos", [])
	atualizar_amuleto()
	poderes_cogblade = data.get("poderes_cogblade", [])
	auras_obtidas = data.get("auras_obtidas", [])
	aura_das_armas = data.get("aura_das_armas", {})
	habilidades = data.get("habilidades", {})
	print("Game data loaded into memory from slot ", slot_id, " (no scene change)")
	return true


## O amuleto do item_db (ícone e modelo) acompanha a história: do amuleto
## quebrado no Capítulo 5 em diante, todo lugar que lê o item mostra ele
## quebrado (`AuraDoAmuleto.modelo_atual` / `icone_atual`). Roda ao carregar,
## ao zerar e a cada evento que muda.
func _ao_mudar_evento(_id: String, _feito: bool) -> void:
	atualizar_amuleto()


func atualizar_amuleto() -> void:
	var aura: Script = load("res://scripts/systems/aura_do_amuleto.gd")
	var info: Dictionary = item_db.get("amuleto", {})
	info["icon_path"] = aura.icone_atual()
	info["model_path"] = aura.modelo_atual()


func reset_progress() -> void:
	sangue_entre_cenas = -1
	sangue_salvo = -1
	current_stage = ""
	prolog_finished = false
	battlefield_1_intro_played = false
	stage_1_intro_played = false
	GlobalEvents.escola_portao_destrancado = false
	inventory_normal = [{"id": "maycow_watch", "amount": 1}]
	inventory_combat = [{"id": "cogblade", "amount": 1}]
	equipped_items = ["cogblade"]
	atalhos = {}
	ultima_arma_equipada = ""
	equipado_na_cidade = ""
	pickups_pegos = []
	inimigos_estado = {}
	max_mp = 30.0
	current_mp = 30.0
	iron_rusks = 0
	iron_rusks_display = 0
	arquivos_desbloqueados = []
	tutorial_amuleto_visto = false
	tutoriais_vistos = []
	amuleto_equipado = true
	stage_1_saved_position = {}
	spawn_from_saved_position = false
	mapas_descobertos = {}
	evento_dona_nice = 0
	igreja_destrancada = false
	amuleto_no_chao = []
	pentes = {}
	jonny_no_hospital = []
	jonny_deixado_em = ""
	eventos_concluidos = []
	atualizar_amuleto()
	poderes_cogblade = []
	auras_obtidas = []
	aura_das_armas = {}
	habilidades = {}
	MapaNevoa.esquecer_tudo()


## Grava o que ja foi descoberto dos mapas SEM mexer no checkpoint.
##
## Passar `current_stage` de volta e o que faz isso: `save_game` so troca a
## cena gravada quando recebe outra ou quando decide pela cena atual. Quem
## chama e o minimapa, ao sair do predio — descobrir mapa e progresso, e sair
## da escola nao pode marcar a escola como o lugar pra onde o "Carregar" leva.
func gravar_mapas() -> void:
	# Sem checkpoint nao ha arquivo pra carimbar, e gravar um com
	# "current_stage" vazio deixaria no slot um save que existe e nao carrega.
	# A mascara nao se perde: ela fica viva na sessao e entra no proximo save.
	if current_stage == "":
		return
	gravar_ajuste(current_stage)



## Grava a posicao exata do player no mapa da cidade e salva na hora. So faz sentido
## no stage_1 e a partir do capitulo 1, e quem chama ja checa isso:
##   - o menu de pause, na opcao "Salvar";
##   - o amuleto, ao partir pra arena (`_grava_checkpoint_antes_da_arena`), pra
##     que fechar o jogo dentro da batalha devolva o jogador a este ponto.
## Nao vira ponto novo do historico: quem quer isso (a entrada na floresta)
## chama `save_game()` logo depois.
func save_player_position(pos: Vector3, rot_y: float) -> void:
	stage_1_saved_position = {"x": pos.x, "y": pos.y, "z": pos.z, "ry": rot_y}
	save_game("", false)


## Ha uma posicao gravada no stage_1 pela opcao "Salvar"?
func has_saved_position() -> bool:
	return not stage_1_saved_position.is_empty()


## Devolve a posicao gravada, ou Vector3.ZERO se nao houver nenhuma.
func get_saved_position() -> Vector3:
	if stage_1_saved_position.is_empty():
		return Vector3.ZERO
	return Vector3(
		float(stage_1_saved_position.get("x", 0.0)),
		float(stage_1_saved_position.get("y", 0.0)),
		float(stage_1_saved_position.get("z", 0.0))
	)


## Rotacao Y gravada junto com a posicao.
func get_saved_rotation_y() -> float:
	return float(stage_1_saved_position.get("ry", 0.0))


## O jogador ja tem este arquivo?
func tem_arquivo(id: String) -> bool:
	return arquivos_desbloqueados.has(id)


## Libera um arquivo pra aba ARQUIVOS e grava na hora — encontrar um arquivo e
## progresso, e o jogador nao deveria perde-lo se fechar o jogo em seguida.
## Devolve true so na primeira vez, pra quem chamou poder avisar na tela sem
## repetir o aviso quando a cena for revisitada.
func desbloquear_arquivo(id: String) -> bool:
	if arquivos_desbloqueados.has(id):
		return false
	arquivos_desbloqueados.append(id)
	gravar_ajuste()
	return true

## Marca o tutorial do amuleto como visto e grava na hora: e progresso de uma vez
## so, e o jogador nao pode ve-lo de novo se fechar o jogo logo depois.
func marcar_tutorial_amuleto_visto() -> void:
	if tutorial_amuleto_visto:
		return
	tutorial_amuleto_visto = true
	gravar_ajuste()


func tutorial_visto(id: String) -> bool:
	return tutoriais_vistos.has(id)


## Marca e grava na hora (mesmo motivo do tutorial do amuleto).
func marcar_tutorial(id: String) -> void:
	if tutoriais_vistos.has(id):
		return
	tutoriais_vistos.append(id)
	gravar_ajuste()


## A finalização (`player_finalizacao._matar`) liga isto só em volta do `die()`
## do inimigo: a soma daquela morte ganha o bônus dela.
var morte_por_finalizacao := false
## Quanto do que ainda não foi contado na tela veio de finalização: a contagem
## (`player_amulet._play_iron_rusks_tally`) sai maior e vermelha.
var rusks_da_finalizacao_pendentes := 0

## Toda morte de inimigo passa por aqui. Desde 2026-12-06 cada uma rende 20% a
## mais (sempre arredondado pra cima), e a finalização mais 20% em cima disso.
func add_iron_rusks(amount: int) -> void:
	amount = _mais_20_por_cento(amount)
	if morte_por_finalizacao:
		amount = _mais_20_por_cento(amount)
		rusks_da_finalizacao_pendentes += amount
	iron_rusks += amount
	iron_rusks_pending += amount


## 20% a mais, pra cima (10 -> 12, 2 -> 3). O desconto tira o erro do float
## (10 * 1.2 dá 12,000000000000002, e o ceil virava 13).
func _mais_20_por_cento(n: int) -> int:
	if n <= 0:
		return n
	return ceili(float(n) * 1.2 - 0.0001)


## Avisa o contador da HUD (a animação de gasto). `restam` já é o saldo novo.
signal iron_rusks_gastos(qtd: int, restam: int)

## Paga `qtd` iron rusks. Sem saldo não gasta nada e devolve false.
func gastar_iron_rusks(qtd: int) -> bool:
	if qtd <= 0 or iron_rusks < qtd:
		return false
	iron_rusks -= qtd
	iron_rusks_display = maxi(iron_rusks_display - qtd, 0)
	iron_rusks_gastos.emit(qtd, iron_rusks)
	return true

## As listas em que este item mora.
##
## Quase todo item vive so' no inventario da forma atual (`inventory`); os de
## ITENS_COMPARTILHADOS vivem nos dois ao mesmo tempo.
func _listas_do_item(item_id: String) -> Array:
	if item_id in ITENS_COMPARTILHADOS:
		return [inventory_normal, inventory_combat]
	return [inventory]


func add_item(item_id: String, amount: int = 1):
	if not item_db.has(item_id): return
	for lista in _listas_do_item(item_id):
		_add_item_na_lista(lista, item_id, amount)


## Iguala os itens compartilhados nos dois inventarios.
##
## Rede pra save antigo e pra qualquer dessincronia: a pistola nasceu, por
## muito tempo, so' no inventario de combate — carregar um desses deixava o
## Maycow normal sem a arma que ele "tem". A quantidade que vale e' a MAIOR:
## ninguem perde bala por causa de um conserto.
func _sincronizar_itens_compartilhados() -> void:
	for id in ITENS_COMPARTILHADOS:
		var maior := 0
		for lista in [inventory_normal, inventory_combat]:
			for item in lista:
				if item.get("id", "") == id:
					maior = maxi(maior, int(item.get("amount", 0)))
		if maior <= 0:
			continue
		for lista in [inventory_normal, inventory_combat]:
			var achou := false
			for item in lista:
				if item.get("id", "") == id:
					item["amount"] = maior
					achou = true
					break
			if not achou:
				lista.append({"id": id, "amount": maior})


func _add_item_na_lista(lista: Array, item_id: String, amount: int) -> void:
	var empilhavel: bool = item_db[item_id]["stackable"]
	for item in lista:
		if item["id"] == item_id:
			if empilhavel:
				item["amount"] += amount
			return
	lista.append({"id": item_id, "amount": amount if empilhavel else 1})

## O jogador TEM este item, esteja ele no inventário do Maycow normal ou no do
## de combate?
##
## `inventory` sozinho não serve para isto: ele devolve um inventário ou outro
## conforme `GlobalEvents.is_maycow_normal`, e quem pergunta "já peguei a
## lanterna?" (o player, para acender; a igreja, para não oferecer de novo)
## precisa da resposta certa nos dois lados.
func tem_item(item_id: String) -> bool:
	for lista in [inventory_normal, inventory_combat]:
		for item in lista:
			if item.get("id", "") == item_id and int(item.get("amount", 0)) > 0:
				return true
	return false


func get_item_amount(item_id: String) -> int:
	for item in inventory:
		if item["id"] == item_id:
			return item["amount"]
	return 0

func remove_item_amount(item_id: String, amount: int) -> void:
	for lista in _listas_do_item(item_id):
		for i in range(lista.size()):
			if lista[i]["id"] == item_id:
				lista[i]["amount"] = maxi(0, int(lista[i]["amount"]) - amount)
				break


# --- acoes das abas de debug do menu de configuracoes ---------------------------
# Moram aqui (e nao no menu) porque, sem slot escolhido, rodam de novo depois
# que o menu ja' foi fechado (ver `alterar_pelo_menu`).

func debug_definir_item(item_id: String, active: bool, amount: int = 1) -> void:
	if active:
		if not tem_item(item_id):
			add_item(item_id, amount)
	else:
		for lista in [inventory_normal, inventory_combat]:
			for i in range(lista.size() - 1, -1, -1):
				if lista[i].get("id") == item_id:
					lista.remove_at(i)
		if item_id in equipped_items:
			equipped_items.erase(item_id)
		if ultima_arma_equipada == item_id:
			ultima_arma_equipada = ""
		if equipado_na_cidade == item_id:
			equipado_na_cidade = ""
		garantir_equipamento_do_normal()


## A quantidade do item em qualquer dos dois inventarios.
func debug_quantidade_do_item(item_id: String) -> int:
	for item in inventory_normal:
		if item.get("id") == item_id:
			return int(item.get("amount", 0))
	for item in inventory_combat:
		if item.get("id") == item_id:
			return int(item.get("amount", 0))
	return 0


func debug_definir_quantidade(item_id: String, new_amount: int) -> void:
	if new_amount <= 0:
		for lista in [inventory_normal, inventory_combat]:
			for i in range(lista.size() - 1, -1, -1):
				if lista[i].get("id") == item_id:
					lista.remove_at(i)
	else:
		var current_amt = debug_quantidade_do_item(item_id)
		if current_amt == 0:
			add_item(item_id, new_amount)
		else:
			for lista in [inventory_normal, inventory_combat]:
				for item in lista:
					if item.get("id") == item_id:
						item["amount"] = new_amount


## Liga/desliga `entry_id` na lista de nome `lista` (pelo nome: o load troca o
## Array inteiro, e uma referencia guardada apontaria pro do save anterior).
func debug_marcar_na_lista(lista: String, entry_id: String, active: bool) -> void:
	var alvo: Array = get(lista)
	if active:
		if not alvo.has(entry_id):
			alvo.append(entry_id)
	else:
		alvo.erase(entry_id)


func debug_definir_iron_rusks(valor: int) -> void:
	iron_rusks = valor
	iron_rusks_display = valor


## Equipado E' TER: um save antigo carrega com "pistol" na lista de equipados, e
## a pistola agora so' existe depois do hospital. Sem esta segunda metade o jogo
## desenhava a mao com a arma de quem nunca a pegou.
func is_equipped(item_id: String) -> bool:
	if item_id == "cogblade":
		return cogblade_arma_ativa and tem_item("cogblade")
	if item_id == "amuleto":
		return amuleto_disponivel()
	return item_id in equipped_items and tem_item(item_id)


## O amuleto esta "equipado" agora?
##
## Nao e' escolha do jogador: na cidade ele vale sempre (segurar `ui_amuleto`
## abre a visao dele), e dentro de qualquer lugar — igreja, hospital, escola,
## casas — ele apaga sozinho. A pergunta e' pela CENA atual, e nao por uma lista
## de interiores: lugar novo ja' nasce sem amuleto. Na arena a cena atual e' a
## battlefield, e na volta o `battlefield.gd` devolve a cidade como atual.
func amuleto_disponivel() -> bool:
	if not tem_item("amuleto"):
		return false
	# levando o Jimmy ao hospital (fim do Capitulo 5) o amuleto nao responde mais
	if Eventos.levando_jimmy():
		return false
	# nos infernos 3 e 4 o amuleto não leva ninguém pra arena (2026-12-07): ali
	# é briga no chão, com a munição e as seringas espalhadas pelo cenário — e
	# os iron rusks do portal selado saem das mortes (`sessao_de_rusks.gd`)
	if nos_infernos_3_e_4():
		return false
	# fora do pescoço (R3) ele só apaga onde o R3 o põe de volta (a cidade): no
	# cemitério não há como pô-lo, e tirado na cidade ele chegava lá morto
	# (2026-12-07: "no inferno não consigo selecionar inimigos pra levar pra
	# arena")
	if not amuleto_equipado and _capitulo_1() and pode_alternar_realidade():
		return false
	# derrubado pela Drizzi: está no chão do cemitério até ele ir buscar
	if not amuleto_no_chao.is_empty():
		return false
	# contra a Drizzi o amuleto NÃO vale mais (2026-12-04): tentar faz ela
	# investir e derrubá-lo (ver `drizzi_monstro.tentou_o_amuleto`)
	return na_cidade() or _na_quadra_contra_o_grizzolito() or _na_sala_de_teste() or juntando_rusks \
		or _no_cemiterio_depois_da_drizzi()


## Depois da luta com a Drizzi (2026-12-07) o cemitério é a céu aberto como a
## cidade: o amuleto leva os inimigos de lá (os lekrosos do campo) pra arena.
func _no_cemiterio_depois_da_drizzi() -> bool:
	var cena := get_tree().current_scene if is_inside_tree() else null
	return cena != null and cena.scene_file_path == CENA_CEMITERIO \
		and Eventos.feito(Eventos.CAP3_DRIZZI_DERROTADA)


## Os infernos 3 e 4 são a cidade escura, a céu aberto. De 2026-12-05 a
## 2026-12-07 o amuleto levava inimigos de lá pra arena; agora é o contrário:
## nesses dois o amuleto NÃO vale (ver `amuleto_disponivel`).
const CENAS_AMULETO_NOS_INFERNOS := ["res://scenes/stages/inferno_3/inferno_3.tscn",
	"res://scenes/stages/inferno_4/inferno_4.tscn"]

func nos_infernos_3_e_4() -> bool:
	var cena := get_tree().current_scene if is_inside_tree() else null
	return cena != null and CENAS_AMULETO_NOS_INFERNOS.has(cena.scene_file_path)


## A sala de teste: o amuleto vale sempre (`sala_de_teste.gd` da' o item e
## mantem a magia cheia).
func _na_sala_de_teste() -> bool:
	var cena := get_tree().current_scene if is_inside_tree() else null
	return cena != null and cena.scene_file_path == CENA_SALA_DE_TESTE


## A excecao do Capitulo 1: na escola escura, enquanto o Grizzolito esta' vivo,
## o amuleto vale — e' ele que leva o Grizzolito pra arena. Fora dessa luta a
## escola e' um lugar fechado como os outros.
func _na_quadra_contra_o_grizzolito() -> bool:
	var cena := get_tree().current_scene if is_inside_tree() else null
	return cena != null and cena.scene_file_path == CENA_ESCOLA and Eventos.luta_grizzolito()


## A do Capitulo 3: o cemiterio e' a ceu aberto, e durante a luta com a Drizzi
## monstro o amuleto vale — da' pra leva-la pra arena, se ele quiser.
func no_cemiterio_contra_a_drizzi() -> bool:
	return _no_cemiterio_contra_a_drizzi()


func _no_cemiterio_contra_a_drizzi() -> bool:
	var cena := get_tree().current_scene if is_inside_tree() else null
	return cena != null and cena.scene_file_path == CENA_CEMITERIO and Eventos.luta_drizzi()


func na_cidade() -> bool:
	var cena := get_tree().current_scene if is_inside_tree() else null
	return cena != null and cena.scene_file_path == CENA_CIDADE


## Mesmo teste da stage_1 e do ShadowCrowd: o prologo acabou?
func _capitulo_1() -> bool:
	return prolog_finished or GlobalEvents.entering_chapter_1


## O R3 / H pode trocar de realidade agora? So' do Capitulo 1 em diante, so' na
## cidade, so' com o amuleto no inventario e so' o Maycow normal (o outro ja'
## vive na outra realidade e nao tem amuleto).
func pode_alternar_realidade() -> bool:
	if Eventos.levando_jimmy():
		return false
	if _capitulo_1() and tem_item("amuleto") and realidade_nos_infernos():
		return true
	return GlobalEvents.is_maycow_normal and _capitulo_1() and tem_item("amuleto") and na_cidade()


## A TROCA DE REALIDADE NOS INFERNOS 2 E 3 (2026-12-05): o R3 vale lá também
## (com qualquer um dos Maycows). Sem o amuleto tudo fica um pouco mais claro,
## os inimigos viram sombra (como na cidade) e os ITENS somem — e as "?" deles
## no mapa junto (`item_de_balcao.gd`, `Realidade.itens_somem`).
## (o inferno 2 saiu em 2026-12-06: nos infernos 1 e 2 a realidade não faz
## mais sentido — ver `regras_dos_infernos.gd`)
const CENAS_REALIDADE_NOS_INFERNOS := ["res://scenes/stages/inferno_3/inferno_3.tscn"]

func realidade_nos_infernos() -> bool:
	var cena := get_tree().current_scene if is_inside_tree() else null
	return cena != null and CENAS_REALIDADE_NOS_INFERNOS.has(cena.scene_file_path)


## A cidade esta na realidade "de gente" (amuleto fora do pescoco)? E' a
## pergunta que as sombras, os carros e os inimigos fazem.
##
## Levando o Jimmy ao hospital (fim do Capitulo 5) ela e' SEMPRE a de gente,
## de graca e sem volta: o R3 nao troca (`pode_alternar_realidade`) e nada e'
## cobrado (`realidade_cobrada`).
func realidade_normal() -> bool:
	if Eventos.levando_jimmy():
		return GlobalEvents.is_maycow_normal and na_cidade()
	return pode_alternar_realidade() and not amuleto_equipado


## A realidade de gente esta custando iron rusks agora (o amuleto tirado com o
## R3)? Levando o Jimmy ela nao custa nada.
func realidade_cobrada() -> bool:
	return realidade_normal() and not Eventos.levando_jimmy()


## Os inimigos da cidade enxergam o Maycow? Sem o amuleto, nao: eles viram
## sombras e nao atacam nem agarram.
func maycow_oculto() -> bool:
	return realidade_normal()


## Este item aceita ser equipado?
##
## O `type` do item_db so' guarda UM papel, e o amuleto tem dois (equipavel e
## inspecionavel). Por isso a chave extra `equipavel` vence quando existe.
func pode_equipar(item_id: String) -> bool:
	var info: Dictionary = item_db.get(item_id, {})
	return bool(info.get("equipavel", info.get("type", "") == "equippable"))


func equip_item(item_id: String) -> void:
	# Equipar a cogblade como arma corpo a corpo: desliga as armas de fogo
	# do slot exclusivo, mas a cogblade continua em equipped_items
	# (ela nunca sai de la').
	if item_id == "cogblade":
		for outro in EQUIPAMENTO_EXCLUSIVO:
			equipped_items.erase(outro)
		cogblade_arma_ativa = true
		return
	# Qualquer outro item exclusivo desativa a cogblade-arma.
	if item_id in EQUIPAMENTO_EXCLUSIVO:
		cogblade_arma_ativa = false
	# Um item do grupo exclusivo derruba o outro: e' o mesmo botao de mira que
	# muda de funcao, entao os dois juntos nao querem dizer nada.
	if item_id in EQUIPAMENTO_EXCLUSIVO:
		for outro in EQUIPAMENTO_EXCLUSIVO:
			if outro != item_id:
				equipped_items.erase(outro)
	# Arma fica lembrada: e' a que a arena devolve (ver `entrar_na_arena`).
	if item_id in ARMAS_DE_FOGO:
		ultima_arma_equipada = item_id
	if not item_id in equipped_items:
		equipped_items.append(item_id)

## O FIM DO JOGO (2026-12-06): levando o Jimmy ao hospital o Maycow não tem
## arma nenhuma na mão — nem de fogo, nem a cogblade empunhada.
func desarmar_pro_fim() -> void:
	for a in ARMAS_DE_FOGO:
		equipped_items.erase(a)
	cogblade_arma_ativa = false


func unequip_item(item_id: String) -> void:
	if item_id == "cogblade":
		cogblade_arma_ativa = false
		return
	if item_id in equipped_items:
		equipped_items.erase(item_id)


## A porta da igreja abre? So' depois de usar a chave — ou em save antigo em
## que o evento da Dona Nice ja' comecou (ele entrou quando a porta nao tinha
## tranca, e trancar agora o prenderia do lado de fora no meio da historia).
func igreja_aberta() -> bool:
	return igreja_destrancada or evento_dona_nice > 0


## A chave entra na fechadura: some do menu e a igreja fica aberta pra sempre.
func usar_chave_da_igreja() -> void:
	igreja_destrancada = true
	consumir_item("chave_igreja", 1)
	save_game()


## Quanto do sangue maximo a seringa de adrenalina devolve.
const CURA_SERINGA := 0.30
## Quanto da magia maxima a seringa de magia devolve. E' o UNICO jeito de a
## magia voltar: gastou, fica gasto.
const RECARGA_SERINGA_MAGIA := 0.40

## Usa um item pelo menu ("Usar"). Devolve false quando nao da' — a seringa
## com o sangue (ou a magia) cheio nao se gasta.
func usar_item(item_id: String) -> bool:
	match item_id:
		"seringa_adrenalina":
			var jogador := _jogador_da_cena()
			if jogador == null or jogador.current_health >= jogador.max_health:
				return false
			var cura := int(ceil(jogador.max_health * CURA_SERINGA))
			jogador.current_health = mini(jogador.max_health, jogador.current_health + cura)
			consumir_item(item_id, 1)
			return true
		"seringa_magia":
			if current_mp >= max_mp:
				return false
			current_mp = minf(max_mp, current_mp + max_mp * RECARGA_SERINGA_MAGIA)
			consumir_item(item_id, 1)
			return true
	consumir_item(item_id, 1)
	return true


## Tira do inventario e, se acabou, some com a linha do item (a seringa e a
## chave nao ficam no menu com zero, como a caixa de bala vazia fica).
func consumir_item(item_id: String, quantidade: int) -> void:
	remove_item_amount(item_id, quantidade)
	for lista in _listas_do_item(item_id):
		for i in range(lista.size() - 1, -1, -1):
			if lista[i]["id"] == item_id and int(lista[i]["amount"]) <= 0:
				lista.remove_at(i)


## O Maycow da cena atual. Na arena a cidade continua na arvore (escondida),
## com o Maycow dela no grupo "player": o que vale e' o da cena que esta' em uso.
func _jogador_da_cena() -> Node:
	var cena := get_tree().current_scene if is_inside_tree() else null
	var reserva: Node = null
	for p in get_tree().get_nodes_in_group("player"):
		if not ("current_health" in p) or not p.is_inside_tree():
			continue
		# o que esta' a' vista e rodando e' o que o jogador controla (na arena
		# a cidade fica escondida na arvore, com o Maycow dela no mesmo grupo)
		var vivo: bool = (p as Node3D).is_visible_in_tree() if p is Node3D else true
		vivo = vivo and p.can_process()
		if vivo and cena != null and (cena == p or cena.is_ancestor_of(p)):
			return p
		if vivo and reserva == null:
			reserva = p
	if reserva != null:
		return reserva
	for p in get_tree().get_nodes_in_group("player"):
		if cena != null and (cena == p or cena.is_ancestor_of(p)) and "current_health" in p:
			return p
	return null


## Limpa o amuleto "equipado a mao" de save antigo.
##
## Houve um tempo em que o amuleto se equipava no menu e disputava a mira com as
## armas. Agora ele tem botao proprio e vale sozinho na cidade, entao o id dele
## na lista de equipados — e um atalho do direcional apontando pra ele — so'
## sobram de saves antigos e nao querem dizer mais nada. A cogblade tambem
## perdeu o atalho: ela se empunha pelo proprio botao (`ui_cogblade_power`).
func garantir_equipamento_do_normal() -> void:
	equipped_items.erase("amuleto")
	# `atalhos.erase` direto, e nao `limpar_atalho`: aquele grava o jogo, e isto
	# roda no meio do `load_game`.
	for item in ["amuleto", "cogblade"]:
		var direcao := atalho_do_item(item)
		if direcao != "":
			atalhos.erase(direcao)


# ==============================================================================
# A IDA E A VOLTA DA ARENA
# ==============================================================================
## Chegou na arena: guarda o que o Maycow normal tinha na mao e devolve a ARMA.
##
## Na arena a arma serve pra alguma coisa, entao ele chega com a ultima que
## usou mesmo tendo saido da cidade de maos vazias. A volta desfaz.
func entrar_na_arena() -> void:
	# "Nada na mao" tambem e' lembrado: sem isto ele voltaria da arena com a
	# arma que ela entregou, e nao como saiu da cidade.
	equipado_na_cidade = MAOS_VAZIAS
	if cogblade_arma_ativa:
		equipado_na_cidade = "cogblade"
	else:
		for id in EQUIPAMENTO_EXCLUSIVO:
			if is_equipped(id):
				equipado_na_cidade = id
				break
	if ultima_arma_equipada != "" and tem_item(ultima_arma_equipada):
		equip_item(ultima_arma_equipada)


## Voltou pra cidade: devolve o que ele estava usando antes de partir.
##
## Sem isto o jogador volta da arena com a arma que ela entregou, e nao com o
## que tinha na mao na cidade.
func sair_da_arena() -> void:
	if equipado_na_cidade == "":
		return
	if equipado_na_cidade == MAOS_VAZIAS:
		for arma in EQUIPAMENTO_EXCLUSIVO:
			equipped_items.erase(arma)
		cogblade_arma_ativa = false
	elif tem_item(equipado_na_cidade):
		equip_item(equipado_na_cidade)
	equipado_na_cidade = ""


# ==============================================================================
# ITENS DE CENARIO JA' RECOLHIDOS
# ==============================================================================
## Este objeto do cenario ja' foi pego?
##
## Pergunta por OBJETO e nao por item: duas caixas de bala no mesmo balcao sao
## dois objetos, e "ja' tenho bala" nao responde se a segunda ainda esta' la'.
func pickup_ja_pego(id: String) -> bool:
	return id != "" and pickups_pegos.has(id)


func marcar_pickup(id: String) -> void:
	if id == "" or pickups_pegos.has(id):
		return
	pickups_pegos.append(id)


# ==============================================================================
# INIMIGOS QUE LEMBRAM
# ==============================================================================
## O que ficou guardado deste inimigo ({} = nunca foi tocado).
func inimigo_estado(id: String) -> Dictionary:
	if id == "":
		return {}
	var e = inimigos_estado.get(id, {})
	return e if typeof(e) == TYPE_DICTIONARY else {}


func inimigo_morto(id: String) -> bool:
	return bool(inimigo_estado(id).get("morto", false))


## Guarda na memoria (o arquivo sai no proximo save_game).
func guardar_inimigo(id: String, estado: Dictionary) -> void:
	if id == "":
		return
	inimigos_estado[id] = estado


# ==============================================================================
# ATALHOS DO DIRECIONAL
# ==============================================================================
## Liga um item a um direcional. Um item mora num direcional so': repetir o
## mesmo item noutra direcao MUDA ele de lugar, em vez de aparecer nos dois.
func definir_atalho(direcao: String, item_id: String) -> void:
	for d in atalhos.keys():
		if atalhos[d] == item_id:
			atalhos.erase(d)
	atalhos[direcao] = item_id
	gravar_ajuste()


func limpar_atalho(direcao: String) -> void:
	if not atalhos.has(direcao):
		return
	atalhos.erase(direcao)
	gravar_ajuste()


## Em que direcional este item esta', ou "" se nao esta' em nenhum.
func atalho_do_item(item_id: String) -> String:
	for d in atalhos.keys():
		if atalhos[d] == item_id:
			return String(d)
	return ""


## Que item esta' neste direcional, ou "" se nenhum.
func item_do_atalho(direcao: String) -> String:
	return String(atalhos.get(direcao, ""))

var menu_instance = null
func _unhandled_input(event: InputEvent) -> void:
	# Y (ou T) abre no inventario; o Select (ou M) abre direto no mapa.
	var no_mapa := event.is_action_pressed("ui_menu_mapa")
	if event.is_action_pressed("ui_menu_game") or no_mapa:
		if get_tree().current_scene and (get_tree().current_scene.scene_file_path.contains("main_menu") or get_tree().current_scene.scene_file_path.contains("cutscene")):
			return # Não abre menu nessas telas
			
		if GlobalEvents.in_cutscene:
			return # Não abre menu durante a cutscene da oficina

		# levando o Jimmy ao hospital (o fim do jogo) o menu não abre mais
		if Eventos.levando_jimmy():
			GlobalUtils.mostrar_aviso_no_mapa(tr("AVISO_CAP5_SEM_MENU"))
			return
			
		var players = get_tree().get_nodes_in_group("player")
		if players.size() == 0:
			return # Só abre o inventário se o Player estiver presente na cena
			
		var player = players[0]
		if "is_using_ultimate" in player and player.is_using_ultimate:
			return # Não abre menu durante o ultimate da cogblade

		# o botão do inventário SEGURADO abre a roda de armas: quem decide entre
		# toque e segurar é o `player_armas_menu.gd`, que devolve o toque pra cá
		if not no_mapa:
			for p in players:
				var roda = p.get_node_or_null("PlayerArmasMenu")
				if roda and roda.cuida_do_botao():
					return

		abrir_menu_do_jogo(no_mapa)


## Abre o menu do inventário (ou direto no mapa). Também é o toque curto da
## roda de armas (`player_armas_menu.gd`).
func abrir_menu_do_jogo(no_mapa: bool) -> void:
	if menu_instance == null or not is_instance_valid(menu_instance):
		if get_tree().paused:
			return # Não abre se o jogo já estiver pausado (ex: Pause menu)
		var menu_script = load("res://scripts/ui/in_game_menu.gd")
		if menu_script:
			menu_instance = menu_script.new()
			menu_instance.name = "InGameMenu"
			menu_instance.aba_inicial = menu_instance.TAB_MAPA if no_mapa else 0
			get_tree().root.add_child(menu_instance)
