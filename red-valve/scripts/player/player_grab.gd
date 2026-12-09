extends Node

## O AGARRAO: o que acontece quando o jogador encosta num inimigo FORA da arena.
##
## Antes, encostar num inimigo na cidade arrastava o jogador para a arena
## (player_amulet.force_battle_from_touch). Agora o inimigo AGARRA: a camera
## entra no corpo do Maycow, as maos aparecem se defendendo, e conforme o
## inimigo ele MORDE (e solta) ou LEVANTA e ARREMESSA o jogador longe. O dano
## sai dai — e' o dano padrao do encostao fora da arena.
##
## DENTRO da arena nada disto vale: la' o encostao continua sendo a pancada de
## sempre (empurrao + `take_damage`), que e' o que o combate espera.
##
## Quem entra aqui: `<inimigo>._tenta_agarrao()` -> `player.grab_from_touch()`
## -> este componente. Vale para TODOS os inimigos, cada um com os proprios
## scripts (enemy.gd, shadow_rock.gd, shadow_seraph.gd, folded_neighbor.gd);
## por isso tudo que este arquivo le' do inimigo e' lido com `in`/`has_method`,
## nunca assumindo um tipo.
##
## A camera e as maos moram numa cena separada e reaproveitavel
## (scenes/player/cutscene_fp/player_cutscene_fp.tscn). O `player.tscn` NAO e'
## tocado: so' o modelo de 3a pessoa some enquanto a cena roda.

const CENA_FP := "res://scenes/player/cutscene_fp/player_cutscene_fp.tscn"

## A ORIGEM DO JOGADOR NAO FICA NOS PES.
##
## A CollisionShape3D do player.tscn esta em y = 0 com uma capsula de 2 m: a
## origem e' o MEIO dela, cerca de 1 m acima do chao. Tratar a origem como se
## fossem os pes enterrava metade do corpo no chao no arremesso e deixava a
## camera um metro acima da cabeca do inimigo.
##
## Por isso duas medidas separadas, as duas tiradas do proprio jogador em vez
## de chutadas: `_altura_do_olho()` (o marcador de 1a pessoa) e
## `_altura_do_corpo` (raio para baixo, medido quando a cena comeca).
const ALTURA_OLHO_PADRAO := 0.5
const ALTURA_CORPO_PADRAO := 1.0
## Altura do olho ACIMA DO CHAO de quem esta caido, apoiado nas proprias maos.
const ALTURA_CAIDO := 0.5

## Quanto do sangue que AINDA RESTA cada agarrao cobra. Fracao, e nao valor
## fixo, pelo mesmo motivo do toque antigo: um numero fixo mata quem esta no
## fim da barra e nao arranha quem esta cheio.
const DANO_MORDIDA := 0.26
const DANO_ARREMESSO := 0.32
## Piso, para o agarrao nunca sair de graca quando o jogador esta com pouca vida.
const DANO_MINIMO := 7

## Quanto o jogador voa no arremesso (metros), antes de encurtar por parede.
const DISTANCIA_ARREMESSO := 7.5

## Nenhum outro inimigo agarra dentro desta janela depois de um agarrao. Sem
## isso, cair no meio de tres inimigos vira uma fila de cinematicas e o jogador
## nunca mais joga.
const ESPERA_ENTRE_AGARROES := 5.0
## E logo depois de ser solto ele ainda tem um respiro sem levar dano.
const INVULNERAVEL_DEPOIS := 1.6
## Nem todo encostão vira agarrão (2026-12-06: "agarram fácil demais, 100%
## das vezes"): cada tentativa tem esta chance. A que falha deixa o bicho sem
## agarrar por `RESPIRO_SEM_SORTE` s (senão o encostão do quadro seguinte
## sortearia de novo e, na prática, pegaria sempre) — e, sem agarrão, vale o
## que o inimigo faz sem ele (na arena, o golpe; fora dela, nada).
const CHANCE_AGARRAO := 0.75
const RESPIRO_SEM_SORTE := 1.5
var _sem_sorte_ate := {}

## O agarrao PELO PESCOCO (a Dona Nice da igreja): os olhos do Maycow ficam
## logo acima das maos do inimigo — o pescoco dele esta' entre elas — e um
## palmo pra tras, do lado dele. Mais perto que isso os dedos dela (garras que
## fecham pra cima, em volta do pescoco) cobrem a lente.
const OLHO_ACIMA_DAS_MAOS := 0.26
const OLHO_ATRAS_DAS_MAOS := 0.24
## A camera so' vai pras maos dela depois que elas FECHAM no pescoco: no
## comeco do bote as maos passam na frente do peito dela, e seguir ali era
## atravessar o corpo. Daí, quanto leva pra chegar.
const MAOS_FECHADAS := 0.45
const ENTRADA_NO_PESCOCO := 0.35

## Tempo maximo da cena. O watchdog em GlobalUtils destrava o input se a
## sequencia morrer no meio (troca de cena, jogador morreu, inimigo sumiu).
const TETO_DA_CENA := 14.0

## --- a troca de camera (3a <-> 1a pessoa) ---
##
## Os dois momentos em que a imagem troca de dono sao os mais faceis de
## estragar: sem nada, a cinematica comeca e acaba com um CORTE seco. O que
## costura e' sempre o mesmo par — a lente abre para `FOV_TROCA` e volta, e um
## borrao radial entra no talo e cai. Na entrada a camera anda PARA FRENTE
## enquanto a lente fecha (zoom in); na saida ela recua enquanto a lente abre
## (zoom out).
## Valores de proposito CURTOS: o pedido era um borrao pequeno, e a lente
## abrindo 15 graus ja' entorta as bordas o bastante para a troca ler como
## movimento. Mais que isto vira efeito de menu de opcoes.
const FOV_TROCA := 90.0
const BORRAO_TROCA := 0.7
## Quanto dura o mergulho da entrada (camera de 3a pessoa -> olho).
const DURACAO_MERGULHO := 0.34
## Quanto dura o recuo da saida (olho -> marcador de 3a pessoa).
const DURACAO_RECUO := 0.26
## O FIM DO AGARRÃO (2026-12-07: "no final quero me mover logo"): a pausa
## depois de soltar e o levantar do chão encurtaram — o controle volta assim
## que a câmera chega no ombro.
const FIM_CURTO := 0.18
const DURACAO_LEVANTAR := 1.15
## E quanto o borrao ainda fica na tela DEPOIS de a camera do jogador voltar a
## mandar: e' esse rabo que faz a volta parecer uma coisa so'.
const DESCIDA_DO_BORRAO := 0.34

var player: CharacterBody3D
var _rodando: bool = false
var _liberado_em: float = 0.0
## Como o modelo de 3a pessoa estava antes da cena, para devolver igual.
var _modelo_estava_visivel: bool = true
## Quanto a origem do jogador fica acima do chao (ver as constantes).
var _altura_do_corpo: float = ALTURA_CORPO_PADRAO


func _ready() -> void:
	player = get_parent()


# ============================================================ porta de entrada

## Chamado pelo inimigo que encostou. true = o toque foi consumido e o inimigo
## NAO deve aplicar o dano normal dele.
func grab_from_touch(inimigo: Node3D) -> bool:
	if not _pode_agarrar(inimigo):
		return false

	# Um segundo inimigo encostando durante a cena tem o toque consumido do
	# mesmo jeito: deixar cair no dano normal seria tirar vida por cima da
	# cinematica, e poderia matar o jogador no meio dela.
	if _rodando or GlobalEvents.agarrao_rodando:
		return true

	# a sorte é de cada inimigo: um que falhou não segura os outros
	var agora := Time.get_ticks_msec() / 1000.0
	var id := inimigo.get_instance_id()
	if agora < float(_sem_sorte_ate.get(id, 0.0)):
		return false
	if randf() >= CHANCE_AGARRAO:
		_sem_sorte_ate[id] = agora + RESPIRO_SEM_SORTE
		return false

	_rodando = true
	GlobalEvents.agarrao_rodando = true
	GlobalEvents.agarrao_id += 1
	GlobalUtils.watchdog_agarrao(TETO_DA_CENA, GlobalEvents.agarrao_id)
	_sequencia(inimigo)
	return true


## Esta' numa arena (battlefield, battlefield_2, battlefield_3)? La' o
## agarrao vale tambem, mas so' a mordida (o arremesso jogaria pra fora).
static func na_arena(arvore: SceneTree) -> bool:
	if arvore == null or arvore.current_scene == null:
		return false
	return arvore.current_scene.scene_file_path.contains("battlefield")


func _pode_agarrar(inimigo: Node3D) -> bool:
	if not is_instance_valid(player) or not is_instance_valid(inimigo):
		return false
	if not player.is_inside_tree() or get_tree() == null:
		return false
	if ("dead" in inimigo) and inimigo.dead:
		return false
	# Vale em TODO lugar, arena inclusive (pedidos de 2026-12-04): chegar perto
	# e' agarrao, nunca pancada de encostar. Quem nao deve agarrar (os comuns
	# das lutas do Pastor e do Leo) vem com `permite_agarrao` desligado.
	if Time.get_ticks_msec() / 1000.0 < _liberado_em:
		return false
	if player.current_health <= 0:
		return false
	if player.invulnerable or GlobalEvents.in_cutscene:
		return false
	if player.get("is_using_ultimate") == true:
		return false
	if player.get("is_teleporting_enemies") == true or player.get("is_playing_return_effect") == true:
		return false
	if GlobalUtils.in_cinematic_cutscene or GlobalEvents.telefone_cutscene_active:
		return false
	return true


# ============================================================ a cena

func _sequencia(inimigo: Node3D) -> void:
	var tipo := "mordida"
	if "tipo_agarrao" in inimigo and String(inimigo.tipo_agarrao) != "":
		tipo = String(inimigo.tipo_agarrao)
	# na arena ninguem arremessa: a plataforma tem beirada e vazio em volta
	if tipo == "arremesso" and na_arena(get_tree()):
		tipo = "mordida"

	_entrar_em_cena()

	var fp := load(CENA_FP).instantiate() as Node3D
	get_tree().current_scene.add_child(fp)

	var olho := _olho()
	var frente := _direcao_ate(inimigo)
	var alvo_olhar := _cabeca(inimigo)

	# A camera nasce EXATAMENTE onde a de 3a pessoa esta e mergulha ate o olho:
	# e' esse mergulho, e nao um corte, que faz o jogador entender que passou a
	# ver pelos proprios olhos.
	var cam3 := get_viewport().get_camera_3d()
	var partida := cam3.global_position if is_instance_valid(cam3) else olho - frente * 3.0
	fp.plantar(partida, alvo_olhar)
	# A lente entra ABERTA e o borrao no talo, os dois escritos na hora: e' o
	# quadro em que a camera vira a atual, e um FOV tweenado a partir daqui
	# comecaria errado.
	fp.lente(FOV_TROCA)
	fp.borrar(BORRAO_TROCA)
	fp.assumir_camera()
	fp.tocar(&"sacar")
	fp.piscar(Color(1.0, 0.96, 0.92), 0.4, 0.02, 0.28)
	GlobalUtils.vibrate_controller(null, 0.35, 0.35, 0.25)
	# ZOOM IN: a lente fecha no mesmo tempo do mergulho, e o borrao cai um pouco
	# depois — assim ele ainda esta' na tela quando a camera para.
	fp.lente_padrao(DURACAO_MERGULHO)
	fp.borrar(0.0, DURACAO_MERGULHO * 1.25)

	await _viajar(fp, partida, olho, alvo_olhar, alvo_olhar, DURACAO_MERGULHO,
			0.0, 0.0, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	if not _vale_continuar(fp):
		_sair(fp, inimigo)
		return

	# A Dona Nice da igreja agarra PELO PESCOCO: a cena e' outra, presa nas
	# maos dela do bote ate' ela soltar (ver `_ramo_pescoco`).
	if tipo == "pescoco":
		await _ramo_pescoco(fp, inimigo)
		_sair(fp, inimigo)
		return
	# A Dona Nice gigante (fase 2) pega PELA CABECA e ergue ate' o rosto.
	if tipo == "cabeca":
		await _ramo_cabeca(fp, inimigo)
		_sair(fp, inimigo)
		return

	# --- o inimigo chega ---
	# Quem tem `agarrao_rapido` (o lekroso) ja' entra agarrando: sem a
	# chegada lenta em que ele ficava parado na frente antes de pegar.
	var rapido: bool = inimigo.get("agarrao_rapido") == true
	_congelar_inimigo(inimigo, true)
	fp.tocar(&"defesa")
	var posto := _ponto_na_frente(inimigo, 1.05)
	_mover_inimigo(inimigo, posto, 0.12 if rapido else 0.45)
	_rosnar(inimigo)
	fp.mirar(olho - frente * 0.10, _cabeca(inimigo), 6.0, 7.0)
	fp.tremer(0.006, 0.5)
	await _esperar(0.12 if rapido else 0.55)
	if not _vale_continuar(fp):
		_sair(fp, inimigo)
		return

	# --- agarrou ---
	_atacar_inimigo(inimigo)
	_gritar_no_agarrao(inimigo, tipo)
	if tipo != "mordida":
		_grunhido_do_maycow(-1.0, randf_range(0.9, 1.0))
	var preso := olho + frente * 0.16 + Vector3.UP * 0.16
	fp.tocar(&"agarrado")
	fp.mirar(preso, _cabeca(inimigo), 7.0, 8.0, 0.045)
	fp.tremer(0.016, 0.8)
	GlobalUtils.vibrate_controller(null, 0.7, 0.7, 0.5)
	await _esperar(0.7)
	if not _vale_continuar(fp):
		_sair(fp, inimigo)
		return

	if tipo == "arremesso":
		await _ramo_arremesso(fp, inimigo, frente)
	elif tipo == "chute":
		await _ramo_chute(fp, inimigo, frente)
	else:
		await _ramo_mordida(fp, inimigo, preso, frente)

	_sair(fp, inimigo)


# ------------------------------------------------------------------ mordida

## O SOM DA MORDIDA (2026-12-05: "quando o Rukist agarra não faz barulho
## nenhum, nem do Maycow nem do bicho"): o bicho rosna ao puxar, a mordida
## estala e espirra, o Maycow grunhe preso, grita na dentada e arfa ao se
## soltar. Sem posição (a câmera está colada no rosto do bicho).
const SOM_MORDIDAS := ["res://assets/sounds/igreja/mordida_1.ogg",
	"res://assets/sounds/igreja/mordida_2.ogg", "res://assets/sounds/igreja/mordida_3.ogg"]
const SOM_SANGUE := "res://assets/sounds/player/blood_out.mp3"
const SOM_ESFORCO := "res://assets/sounds/amuleto_quebrado/esforco_%d.ogg"

func _som_da_cena(caminho: String, volume: float, tom: float) -> void:
	if not ResourceLoader.exists(caminho):
		return
	var a := AudioStreamPlayer.new()
	a.stream = load(caminho)
	a.volume_db = volume
	a.pitch_scale = tom
	a.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(a)
	a.play()
	a.finished.connect(a.queue_free)


func _voz_do_bicho(inimigo: Node3D, tipo: String) -> void:
	# só as criaturas (`criatura.gd`): o `falar` do Leo e do Pastor é outro
	# (o `enemy.gd` também tem `frente_no_menos_z` e não fala: erro no agarrão)
	if _eh_criatura(inimigo):
		inimigo.call("falar", tipo, 4.0)


func _eh_criatura(inimigo: Node3D) -> bool:
	return is_instance_valid(inimigo) and inimigo.get("frente_no_menos_z") == true \
		and inimigo.has_method("falar")


## O ESFORÇO DO BICHO (2026-12-09: "o Husk não faz som de monstro quando
## agarra o Maycow... algo de esforço ao jogar ele longe"): criatura usa a
## própria voz; quem tem rosnado na cena (o Husk: `growl_1`/`growl_2`) solta
## um deles mais grave; o resto, um dos gritos de monstro do jogo.
func _esforco_do_bicho(inimigo: Node3D, volume: float, tom: float) -> void:
	if not is_instance_valid(inimigo):
		return
	if _eh_criatura(inimigo):
		inimigo.call("falar", "ataque", volume)
		return
	var vozes: Array[AudioStream] = []
	for nome in ["growl_2", "growl_1", "growl_3"]:
		var no := inimigo.get_node_or_null(nome)
		if no is AudioStreamPlayer3D and no.stream != null:
			vozes.append(no.stream)
	if not vozes.is_empty():
		_som_do_stream(vozes.pick_random(), volume, tom)
		return
	_som_da_cena(String(GRITOS_DE_MONSTRO.pick_random()), volume, tom * 0.85)


func _som_do_stream(stream: AudioStream, volume: float, tom: float) -> void:
	var a := AudioStreamPlayer.new()
	a.stream = stream
	a.volume_db = volume
	a.pitch_scale = tom
	a.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(a)
	a.play()
	a.finished.connect(a.queue_free)


## O Maycow grunhe: preso, voando e no chão (os mesmos grunhidos da mordida).
func _grunhido_do_maycow(volume: float, tom: float) -> void:
	_som_da_cena(SOM_ESFORCO % randi_range(1, 6), volume, tom)


func _ramo_mordida(fp: Node3D, inimigo: Node3D, preso: Vector3, frente: Vector3) -> void:
	# O bicho puxa o jogador para perto do proprio rosto.
	_voz_do_bicho(inimigo, "grito")
	_som_da_cena(SOM_ESFORCO % randi_range(1, 6), -2.0, randf_range(0.95, 1.05))
	_mover_inimigo(inimigo, _ponto_na_frente(inimigo, 0.5), 0.22)
	var colado := preso + frente * 0.16
	fp.mirar(colado, _cabeca(inimigo), 11.0, 11.0, 0.08)
	await _esperar(0.26)
	if not _vale_continuar(fp):
		return

	# A MORDIDA.
	_som_da_cena(SOM_MORDIDAS.pick_random(), 2.0, randf_range(0.85, 1.0))
	_som_da_cena(SOM_SANGUE, -4.0, randf_range(0.9, 1.1))
	_som_da_cena(SOM_ESFORCO % randi_range(1, 6), 3.0, randf_range(1.05, 1.15))
	fp.tocar(&"mordida")
	fp.tremer(0.055, 0.45)
	fp.piscar(Color(0.85, 0.05, 0.05), 0.34, 0.02, 0.4)
	fp.sangrar(0.55, 1.6)
	GlobalUtils.vibrate_controller(null, 1.0, 1.0, 0.55)
	# quem morde mais fraco diz quanto (`dano_agarrao`, fração do normal)
	var fator: float = float(inimigo.get("dano_agarrao")) if is_instance_valid(inimigo) \
		and inimigo.get("dano_agarrao") != null else 1.0
	_aplicar_dano(DANO_MORDIDA * fator)
	if player.current_health <= 0:
		return
	_camera_lenta_curta(0.35, 0.30)
	await _esperar(0.45)
	if not _vale_continuar(fp):
		return

	# Solta e recua.
	#
	# A espera acompanha a animacao `mordida`, que dura 1,43 s: o ultimo terco
	# dela e' a supinacao do antebraco voltando para a guarda baixa, e cortar no
	# meio dessa volta deixa o giro parado na metade (era o que acontecia com
	# 0,45 s aqui).
	_mover_inimigo(inimigo, _ponto_na_frente(inimigo, 2.1), 0.35)
	_voz_do_bicho(inimigo, "ronco")
	_som_da_cena(SOM_ESFORCO % randi_range(1, 6), -3.0, randf_range(0.85, 0.92))
	fp.mirar(_olho() - frente * 0.12 - Vector3.UP * 0.08, _cabeca(inimigo), 5.0, 5.0, -0.10)
	await _esperar(0.55)
	if not _vale_continuar(fp):
		return

	# Se recompoe. A mistura e' longa de proposito: a `mordida` para na metade da
	# volta para a guarda baixa e o resto do giro acontece aqui, em linha reta.
	# (2026-12-07: o fim encurtou — ele volta a se mexer logo depois de soltar;
	# a mão termina de voltar enquanto a câmera já recua.)
	fp.tocar(&"idle", 1.0, 0.4)
	fp.mirar(_olho(), _cabeca(inimigo), 4.0, 4.0, 0.0)
	await _esperar(FIM_CURTO)


# ------------------------------------------------------------------ pescoco

## O inimigo segura o Maycow pelo pescoco e morde. A camera (os olhos dele)
## fica PRESA entre as maos do inimigo o agarrao inteiro, e so' volta pro olho
## depois que ele solta — quem diz onde estao as maos, onde esta' o rosto,
## quanto dura e quando cada mordida cai e' o proprio inimigo
## (`ponto_do_agarrao`, `cabeca_do_agarrao`, `duracao_do_agarrao`,
## `mordidas_do_agarrao`, `distancia_do_agarrao`).
func _ramo_pescoco(fp: Node3D, inimigo: Node3D) -> void:
	_congelar_inimigo(inimigo, true)
	fp.tocar(&"defesa")
	_rosnar(inimigo)
	var dist: float = float(inimigo.get("distancia_do_agarrao"))
	var duracao: float = float(inimigo.get("duracao_do_agarrao"))
	var mordidas: Array = inimigo.get("mordidas_do_agarrao")
	_mover_inimigo(inimigo, _ponto_na_frente(inimigo, dist), 0.3)
	_atacar_inimigo(inimigo)
	_gritar_no_agarrao(inimigo, "pescoco")
	GlobalUtils.vibrate_controller(null, 0.7, 0.7, 0.4)

	var t := 0.0
	var proxima := 0
	var agarrou := false
	while t < duracao:
		await get_tree().process_frame
		if not _vale_continuar(fp) or not is_instance_valid(inimigo):
			return
		t += get_process_delta_time()
		var peso := smoothstep(MAOS_FECHADAS, MAOS_FECHADAS + ENTRADA_NO_PESCOCO, t)
		var para_ele := -_direcao_ate(inimigo)
		var olhos: Vector3 = inimigo.ponto_do_agarrao() + Vector3.UP * OLHO_ACIMA_DAS_MAOS \
			+ para_ele * OLHO_ATRAS_DAS_MAOS
		fp.mirar(_olho().lerp(olhos, peso), inimigo.cabeca_do_agarrao(), 18.0, 12.0, 0.05 * peso)
		if not agarrou and peso >= 1.0:
			agarrou = true
			fp.luz_das_maos(0.3)
			fp.tocar(&"agarrado")
			fp.tremer(0.016, 0.6)
		if proxima < mordidas.size() and t >= float(mordidas[proxima]):
			_mordida_no_pescoco(fp, proxima)
			proxima += 1
			if player.current_health <= 0:
				return

	# Solta: ela cambaleia pra tras e os olhos voltam pro lugar deles.
	if inimigo.has_method("agarrao_soltou"):
		inimigo.agarrao_soltou()
	fp.tocar(&"idle", 1.0, 0.4)
	fp.luz_das_maos(1.0)
	fp.mirar(_olho(), _cabeca(inimigo), 7.0, 6.0, 0.0)
	await _esperar(FIM_CURTO)


## Cada mordida: tranco, flash vermelho e sangue nas bordas. So' a primeira
## tira vida (a mesma fracao da mordida dos outros inimigos) e puxa a camera
## lenta — quatro mordidas cobrando cada uma matariam em um agarrao. As maos
## dele tomam o tranco na primeira e voltam a segurar os bracos dela na segunda.
func _mordida_no_pescoco(fp: Node3D, indice: int) -> void:
	var primeira := indice == 0
	if primeira:
		fp.tocar(&"mordida")
	elif indice == 1:
		fp.tocar(&"agarrado", 1.0, 0.4)
	fp.tremer(0.05 if primeira else 0.03, 0.35)
	fp.piscar(Color(0.85, 0.05, 0.05), 0.34 if primeira else 0.1, 0.02, 0.3)
	fp.sangrar(0.55 if primeira else 0.22, 1.0)
	GlobalUtils.vibrate_controller(null, 1.0 if primeira else 0.6, 1.0 if primeira else 0.6, 0.35)
	if primeira:
		_aplicar_dano(DANO_MORDIDA)
		if player.current_health > 0:
			_camera_lenta_curta(0.35, 0.25)


# ------------------------------------------------------------------ cabeca

## O inimigo GIGANTE pega o Maycow pela cabeca e o ergue ate' o rosto (a Dona
## Nice da fase 2, no tapa que acerta): a camera sobe do chao ate' a frente do
## rosto dela e vai sendo puxada mais perto, as maos dele empurrando, e ela da'
## cabecadas nele — cada uma bate na lente (tranco, clarao, borrao, sangue) e
## tira um pouco de vida. No fim ela solta e ele cai de volta no chao. Quem
## diz onde ficam os olhos dele, onde esta' o rosto dela, quanto dura, quando
## cada cabecada bate e quanto tira e' o proprio inimigo (`olhos_no_agarrao`,
## `cabeca_do_agarrao`, `duracao_do_agarrao`, `subida_do_agarrao`,
## `cabecadas_do_agarrao`, `dano_da_cabecada`).
func _ramo_cabeca(fp: Node3D, inimigo: Node3D) -> void:
	_congelar_inimigo(inimigo, true)
	fp.tocar(&"defesa")
	fp.tremer(0.035, 0.45)
	fp.piscar(Color(0.85, 0.05, 0.05), 0.3, 0.02, 0.3)
	GlobalUtils.vibrate_controller(null, 0.9, 0.9, 0.4)
	var duracao: float = float(inimigo.get("duracao_do_agarrao"))
	var subida: float = float(inimigo.get("subida_do_agarrao"))
	var cabecadas: Array = inimigo.get("cabecadas_do_agarrao")
	var dano: int = int(inimigo.get("dano_da_cabecada"))
	var no_chao := _olho()
	_atacar_inimigo(inimigo)
	_gritar_no_agarrao(inimigo, "cabeca")

	var t := 0.0
	var proximo := 0
	var no_alto := false
	while t < duracao:
		await get_tree().process_frame
		if not _vale_continuar(fp) or not is_instance_valid(inimigo):
			return
		t += get_process_delta_time()
		var peso := smoothstep(0.0, subida, t)
		var perto := clampf((t - subida) / maxf(duracao - subida, 0.01), 0.0, 1.0)
		var olhos: Vector3 = no_chao.lerp(inimigo.olhos_no_agarrao(perto), peso)
		# pendurado pela cabeca, o corpo balanca
		fp.mirar(olhos, inimigo.cabeca_do_agarrao(), 10.0, 9.0, sin(t * 2.3) * 0.06 * peso)
		if not no_alto and t >= subida:
			no_alto = true
			fp.tocar(&"agarrado")
			fp.tremer(0.016, 0.6)
		if proximo < cabecadas.size() and t >= float(cabecadas[proximo]):
			_cabecada(fp, proximo, dano)
			proximo += 1
			if player.current_health <= 0:
				return

	# Solta: ele despenca de volta no chao, de olho nela.
	if inimigo.has_method("agarrao_soltou"):
		inimigo.agarrao_soltou()
	fp.tocar(&"queda")
	fp.mirar(_olho(), inimigo.cabeca_do_agarrao(), 16.0, 8.0, 0.12)
	await _esperar(0.3)
	if not _vale_continuar(fp):
		return
	fp.tremer(0.05, 0.3)
	GlobalUtils.vibrate_controller(null, 0.8, 0.8, 0.3)
	fp.tocar(&"idle", 1.0, 0.35)
	fp.mirar(_olho(), _cabeca(inimigo), 6.0, 5.0, 0.0)
	await _esperar(FIM_CURTO)


## Cada cabecada: o tranco forte, um clarao branco de pancada, o borrao de
## quem levou na testa, sangue nas bordas (mais a cada uma) e o dano
## pequeno. As maos dele tomam o tranco na primeira e voltam a empurrar na
## segunda; a primeira ainda puxa um instante de camera lenta.
func _cabecada(fp: Node3D, indice: int, dano: int) -> void:
	if indice == 0:
		fp.tocar(&"mordida")
	elif indice == 1:
		fp.tocar(&"agarrado", 1.0, 0.4)
	fp.tremer(0.07, 0.4)
	fp.piscar(Color(1.0, 0.86, 0.8), 0.32, 0.01, 0.22)
	fp.borrar(0.3)
	fp.borrar(0.0, 0.3)
	fp.sangrar(0.2 + 0.08 * indice, 1.0)
	GlobalUtils.vibrate_controller(null, 1.0, 1.0, 0.35)
	_tirar_vida(dano)
	if indice == 0 and player.current_health > 0:
		_camera_lenta_curta(0.35, 0.18)


# ----------------------------------------------------------------- arremesso

func _ramo_arremesso(fp: Node3D, inimigo: Node3D, frente: Vector3) -> void:
	# `chao` e' o PISO onde ele vai cair. Todas as alturas desta sequencia
	# saem dali, e nao da origem do jogador — que fica no meio da capsula.
	var chao := _ponto_de_queda(inimigo)
	var alt_olho := _altura_do_olho()

	# 1) Levantado do chao.
	#
	# O olhar NAO vai para a cabeca do inimigo: la' de cima, com ele a meio
	# metro, isso aponta a camera quase reto para o chao e o jogador passa a
	# cena olhando para o asfalto. Um ponto acima da cabeca dele deixa o
	# angulo em ~45 graus — da' para ver quem esta segurando.
	fp.tocar(&"arremesso")
	_esforco_do_bicho(inimigo, 1.0, randf_range(0.78, 0.88))
	_grunhido_do_maycow(1.0, randf_range(1.0, 1.08))
	var alto := _olho() + Vector3.UP * 1.15 + frente * 0.25
	var olhar_alto := _cabeca(inimigo) + Vector3.UP * 0.8
	await _viajar(fp, fp.global_position, alto, _cabeca(inimigo), olhar_alto,
			0.55, 0.045, -0.28, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	if not _vale_continuar(fp):
		return
	GlobalUtils.vibrate_controller(null, 0.9, 0.9, 0.35)

	# 2) O voo. O olhar fica preso no inimigo enquanto o corpo se afasta: e' o
	# que da a leitura de "fui jogado", e nao de "a camera andou pra tras".
	fp.tocar(&"queda")
	_esforco_do_bicho(inimigo, 3.0, randf_range(0.7, 0.8))
	_grunhido_do_maycow(2.0, randf_range(1.1, 1.18))
	var no_ar := chao + Vector3.UP * (alt_olho + _altura_do_corpo + 0.4)
	await _viajar(fp, alto, no_ar, olhar_alto, _cabeca(inimigo) + Vector3.UP * 0.3,
			0.42, -0.28, -0.95, Tween.TRANS_QUAD, Tween.EASE_IN)
	if not _vale_continuar(fp):
		return

	# 3) O chao. O corpo de verdade so' se teleporta AQUI: antes disto ele
	# continua onde estava, e o inimigo nao perde o alvo no meio do voo.
	_plantar_jogador(chao)
	var caido := chao + Vector3.UP * ALTURA_CAIDO
	var olhar_chao := chao + frente * 0.55 - Vector3.UP * 0.05
	fp.tocar(&"chao")
	_grunhido_do_maycow(3.0, randf_range(0.86, 0.94))
	fp.plantar(caido, olhar_chao, -0.55)
	fp.tremer(0.075, 0.5)
	fp.piscar(Color(0.8, 0.1, 0.08), 0.38, 0.02, 0.45)
	fp.sangrar(0.6, 1.8)
	GlobalUtils.vibrate_controller(null, 1.0, 1.0, 0.6)
	_aplicar_dano(DANO_ARREMESSO)
	if player.current_health <= 0:
		return
	_camera_lenta_curta(0.4, 0.25)
	await _esperar(0.55)
	if not _vale_continuar(fp):
		return

	# 4) Apoia as maos e levanta. A camera sobe junto com a animacao das maos
	# (`levantar` dura 2,4 s), e e' isso que amarra as duas coisas.
	fp.tocar(&"levantar")
	var de_pe := chao + Vector3.UP * (_altura_do_corpo + alt_olho)
	var olhar_pe := chao + _direcao_ate(inimigo) * 3.0 \
			+ Vector3.UP * (_altura_do_corpo + alt_olho - 0.25)
	await _viajar(fp, caido, de_pe, olhar_chao, olhar_pe, DURACAO_LEVANTAR,
			-0.55, 0.0, Tween.TRANS_CUBIC, Tween.EASE_IN_OUT)
	if not _vale_continuar(fp):
		return
	fp.tocar(&"idle", 1.0, 0.3)
	await _esperar(0.06)


# ------------------------------------------------------------------ chute

## (2026-12-05) O vizinho: pega pelos ombros, puxa e sacode, SOLTA e chuta reto
## no peito — o Maycow voa pra trás e cai de costas. Quem faz a pose é o
## próprio inimigo (`agarrao_chutar`, no `_process` dele).
const DUR_PUXAO := 0.55
const ANTES_DO_PE := 0.44

func _ramo_chute(fp: Node3D, inimigo: Node3D, frente: Vector3) -> void:
	var chao := _ponto_de_queda(inimigo)
	var alt_olho := _altura_do_olho()
	# 1) puxa pra perto e sacode
	_mover_inimigo(inimigo, _ponto_na_frente(inimigo, 0.9), 0.2)
	var colado := _olho() + frente * 0.22
	fp.mirar(colado, _cabeca(inimigo), 10.0, 10.0, 0.06)
	fp.tremer(0.04, DUR_PUXAO)
	GlobalUtils.vibrate_controller(null, 0.6, 0.6, DUR_PUXAO)
	await _esperar(DUR_PUXAO)
	if not _vale_continuar(fp):
		return
	# 2) solta: um passo pra trás dele, e a perna sobe
	_mover_inimigo(inimigo, _ponto_na_frente(inimigo, 1.15), 0.2)
	if inimigo.has_method("agarrao_chutar"):
		inimigo.agarrao_chutar()
	fp.tocar(&"defesa", 1.0, 0.12)
	# o olhar desce pra cintura dele: a perna subindo tem de aparecer
	fp.mirar(_olho() - frente * 0.15, _cabeca(inimigo) - Vector3.UP * 1.0, 9.0, 9.0, 0.0)
	await _esperar(ANTES_DO_PE)
	if not _vale_continuar(fp):
		return
	# 3) o pé no peito: o voo pra trás, rente ao chão
	fp.tocar(&"queda")
	fp.piscar(Color(0.85, 0.1, 0.06), 0.3, 0.02, 0.3)
	GlobalUtils.vibrate_controller(null, 1.0, 1.0, 0.4)
	_camera_lenta_curta(0.45, 0.18)
	var de := fp.global_position
	var no_ar := chao + Vector3.UP * (alt_olho + _altura_do_corpo * 0.7)
	await _viajar(fp, de, no_ar, _cabeca(inimigo), _cabeca(inimigo) + Vector3.UP * 0.4,
			0.38, 0.0, -0.6, Tween.TRANS_QUAD, Tween.EASE_OUT)
	if not _vale_continuar(fp):
		return
	# 4) o chão
	_plantar_jogador(chao)
	var caido := chao + Vector3.UP * ALTURA_CAIDO
	var olhar_chao := chao - frente * 0.4 + Vector3.UP * 0.5
	fp.tocar(&"chao")
	fp.plantar(caido, olhar_chao, -0.45)
	fp.tremer(0.07, 0.45)
	fp.sangrar(0.5, 1.6)
	_aplicar_dano(DANO_ARREMESSO)
	if player.current_health <= 0:
		return
	await _esperar(0.5)
	if not _vale_continuar(fp):
		return
	# 5) levanta
	fp.tocar(&"levantar")
	var de_pe := chao + Vector3.UP * (_altura_do_corpo + alt_olho)
	var olhar_pe := chao + _direcao_ate(inimigo) * 3.0 + Vector3.UP * (_altura_do_corpo + alt_olho - 0.25)
	await _viajar(fp, caido, de_pe, olhar_chao, olhar_pe, DURACAO_LEVANTAR,
			-0.45, 0.0, Tween.TRANS_CUBIC, Tween.EASE_IN_OUT)
	if not _vale_continuar(fp):
		return
	fp.tocar(&"idle", 1.0, 0.3)
	await _esperar(0.06)


# ============================================================ entra/sai

func _entrar_em_cena() -> void:
	GlobalEvents.in_cutscene = true
	player.velocity = Vector3.ZERO
	_medir_altura_do_corpo()
	if player.has_method("cutscene_set_hud_enabled"):
		player.cutscene_set_hud_enabled(false)
	if player.has_method("cutscene_set_camera_current"):
		player.cutscene_set_camera_current(false)

	# O modelo de 3a pessoa fica DENTRO da camera nova: sem esconder, a tela
	# inteira vira o peito do Maycow.
	#
	# E nao basta apagar a visibilidade daqui: o `_physics_process` do player
	# REESCREVE `modelo_visual.visible` todo quadro a partir da camera de 1a
	# pessoa dele, entao o corpo voltava no quadro seguinte e dava para ver o
	# Maycow inteiro de pe' ao lado da cinematica. Quem manda e' a trava do
	# proprio player.
	var modelo = player.get("modelo_visual")
	if is_instance_valid(modelo):
		_modelo_estava_visivel = modelo.visible
		modelo.visible = false
	if player.has_method("cutscene_set_model_hidden"):
		player.cutscene_set_model_hidden(true)
	# as maos e a arma de primeira pessoa do PARASITA sao filhas da camera dele:
	# sem apagar, a pistola boiava na frente da camera do agarrao
	var cam_j = player.get("camera")
	if cam_j is Node3D:
		(cam_j as Node3D).visible = false


func _sair(fp: Node3D, inimigo: Node3D) -> void:
	_congelar_inimigo(inimigo, false)
	if is_instance_valid(inimigo) and inimigo.has_method("agarrao_soltou"):
		inimigo.agarrao_soltou()

	if is_instance_valid(fp):
		fp.tocar(&"guardar")
		fp.piscar(Color(1.0, 0.96, 0.92), 0.35, 0.02, 0.3)
		# ZOOM OUT: o espelho da entrada. A lente ABRE e o borrao SOBE enquanto a
		# camera recua para o ombro — e o pico dos dois cai junto com a troca.
		fp.lente(FOV_TROCA, DURACAO_RECUO)
		fp.borrar(BORRAO_TROCA, DURACAO_RECUO * 0.85)

	# Deixa o SpringArm assentar na posicao nova antes de ler o marcador: logo
	# depois de um arremesso ele ainda esta com o valor do lugar antigo.
	await get_tree().physics_frame
	await get_tree().physics_frame

	if is_instance_valid(fp) and is_instance_valid(player):
		var marcador = player.get("camera_third_person_marker")
		if is_instance_valid(marcador):
			var chegada: Vector3 = marcador.global_position
			await _viajar(fp, fp.global_position, chegada,
					_olho() + _frente_do_jogador() * 4.0, _olho() + _frente_do_jogador() * 4.0,
					DURACAO_RECUO, 0.0, 0.0, Tween.TRANS_CUBIC, Tween.EASE_IN)

	_restaurar()

	# A troca acontece AQUI, no pico do borrao. O 3D desta cena se apaga (as maos
	# ficam coladas na camera dela, que parou exatamente onde a de 3a pessoa
	# esta': sem apagar, elas apareceriam penduradas na frente do Maycow), mas a
	# TELA dela fica mais um instante — e' o borrao descendo ja' sobre a imagem de
	# terceira pessoa que faz a volta parecer uma coisa so', e nao um corte.
	if is_instance_valid(fp):
		fp.apagar_3d()
		fp.borrar(0.0, DESCIDA_DO_BORRAO)
		await _esperar(DESCIDA_DO_BORRAO + 0.06)
	if is_instance_valid(fp):
		fp.queue_free()


func _restaurar() -> void:
	GlobalEvents.agarrao_rodando = false
	_rodando = false
	_liberado_em = Time.get_ticks_msec() / 1000.0 + ESPERA_ENTRE_AGARROES
	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0
	GlobalEvents.in_cutscene = false

	if not is_instance_valid(player):
		return
	var cam_j = player.get("camera")
	if cam_j is Node3D:
		(cam_j as Node3D).visible = true
	if player.has_method("cutscene_set_model_hidden"):
		player.cutscene_set_model_hidden(false)
	var modelo = player.get("modelo_visual")
	if is_instance_valid(modelo):
		modelo.visible = _modelo_estava_visivel
	if player.has_method("cutscene_set_camera_current"):
		player.cutscene_set_camera_current(true)
	if player.has_method("cutscene_set_hud_enabled"):
		player.cutscene_set_hud_enabled(true)
	player.velocity = Vector3.ZERO

	# Respiro: sem isto o mesmo inimigo (ou o vizinho dele) conecta um golpe no
	# quadro seguinte, com o jogador ainda sem controle nenhum na mao.
	if player.current_health > 0:
		player.invulnerable = true
		await get_tree().create_timer(INVULNERAVEL_DEPOIS).timeout
		if is_instance_valid(player):
			player.invulnerable = false


# ============================================================ peças

## Onde ficam os olhos do Maycow. O marcador de 1a pessoa do proprio player e'
## a fonte: e' exatamente onde a Camera3D dele senta.
func _altura_do_olho() -> float:
	var marcador = player.get("camera_first_person_marker")
	if is_instance_valid(marcador):
		return (marcador as Node3D).position.y
	return ALTURA_OLHO_PADRAO


func _olho() -> Vector3:
	return player.global_position + Vector3.UP * _altura_do_olho()


## Mede, com um raio para baixo, a que altura do chao a origem do jogador esta.
## Medir em vez de assumir: a capsula pode mudar, e o mesmo numero serve para
## pousar o corpo no arremesso sem enterrar nem flutuar.
func _medir_altura_do_corpo() -> void:
	if not is_instance_valid(player) or player.get_world_3d() == null:
		return
	var espaco := player.get_world_3d().direct_space_state
	var consulta := PhysicsRayQueryParameters3D.create(
			player.global_position + Vector3.UP * 0.2,
			player.global_position - Vector3.UP * 5.0, player.collision_mask)
	consulta.exclude = [player.get_rid()]
	var piso := espaco.intersect_ray(consulta)
	if piso:
		_altura_do_corpo = clampf(player.global_position.y - piso.position.y, 0.05, 2.5)


func _frente_do_jogador() -> Vector3:
	return -player.global_transform.basis.z


## Direcao horizontal do jogador para o inimigo.
func _direcao_ate(inimigo: Node3D) -> Vector3:
	if not is_instance_valid(inimigo):
		return _frente_do_jogador()
	var d := inimigo.global_position - player.global_position
	d.y = 0.0
	if d.length_squared() < 0.0004:
		return _frente_do_jogador()
	return d.normalized()


## Onde a camera deve olhar: a cabeca do inimigo, ou o topo dele quando o
## script nao diz a altura.
func _cabeca(inimigo: Node3D) -> Vector3:
	if not is_instance_valid(inimigo):
		return _olho() + _frente_do_jogador() * 3.0
	# Os inimigos vao de um zumbi a um Seraph de quase tres metros, e cada um foi
	# montado de um jeito. Em ordem de confianca:
	#
	# 1. `altura` — os que declaram (shadow_rock, shadow_seraph, folded_neighbor).
	# 2. O Area3D "heart", que e' literalmente a area da CABECA nos inimigos do
	#    enemy.tscn: da' a altura certa de graca, sem adivinhar capsula.
	# 3. A capsula "body_shape" (o nome da forma no enemy.tscn nao e'
	#    "CollisionShape3D", entao procurar por esse nome nunca achava nada).
	if "altura" in inimigo and float(inimigo.altura) > 0.5:
		return inimigo.global_position + Vector3.UP * (float(inimigo.altura) * 0.88)

	var coracao := inimigo.get_node_or_null("heart") as Node3D
	if coracao != null:
		return coracao.global_position

	for nome in ["body_shape", "CollisionShape3D"]:
		var forma := inimigo.get_node_or_null(nome) as CollisionShape3D
		if forma != null and forma.shape is CapsuleShape3D:
			var alt: float = (forma.shape as CapsuleShape3D).height * forma.scale.y
			return inimigo.global_position + Vector3.UP * (forma.position.y + alt * 0.42)

	return inimigo.global_position + Vector3.UP * 1.55


## Ponto a `metros` do jogador, na direcao do inimigo — onde ele deve ficar.
func _ponto_na_frente(inimigo: Node3D, metros: float) -> Vector3:
	var p := player.global_position + _direcao_ate(inimigo) * metros
	p.y = inimigo.global_position.y if is_instance_valid(inimigo) else player.global_position.y
	return p


## Para onde o jogador voa — devolve o ponto no CHAO, nao a posicao do corpo
## (quem soma a altura do corpo e' `_plantar_jogador`). Encurta antes de
## qualquer parede: e' o mesmo cuidado do empurrao em enemy.gd, que sem isto
## atravessava o jogador para fora do cenario.
##
## Dentro de um lugar fechado (a oficina) o ponto ainda precisa: ter o MESMO
## piso de onde ele saiu (o raio de chao vindo de cima pousava ele no alto de
## prateleira e de pilha de pecas) e ter teto em cima (senao a parede tinha
## fresta e ele caia do lado de fora). Nao serviu, encurta; no pior caso cai
## onde esta.
func _ponto_de_queda(inimigo: Node3D) -> Vector3:
	var fuga := -_direcao_ate(inimigo)
	var espaco := player.get_world_3d().direct_space_state
	var piso0 := player.global_position.y - _altura_do_corpo
	var origem := Vector3(player.global_position.x, piso0, player.global_position.z)
	var coberto := _tem_teto(espaco, origem)

	# a capsula inteira, e nao um raio so': uma esfera na altura da canela e
	# outra na do peito, varrendo o caminho
	var livre := DISTANCIA_ARREMESSO
	var bola := SphereShape3D.new()
	bola.radius = 0.4
	for h in [0.55, 1.35]:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = bola
		q.collision_mask = player.collision_mask
		q.exclude = [player.get_rid()]
		q.transform = Transform3D(Basis.IDENTITY, origem + Vector3.UP * h)
		q.motion = fuga * DISTANCIA_ARREMESSO
		var fracao: PackedFloat32Array = espaco.cast_motion(q)
		if fracao.size() > 0:
			livre = minf(livre, DISTANCIA_ARREMESSO * fracao[0])
	livre = maxf(livre - 0.5, 0.0)

	for parte: float in [1.0, 0.8, 0.6, 0.45, 0.3, 0.15]:
		var destino: Vector3 = origem + fuga * livre * parte
		var chao := PhysicsRayQueryParameters3D.create(
				destino + Vector3.UP * 1.2, destino - Vector3.UP * 12.0, player.collision_mask)
		chao.exclude = [player.get_rid()]
		var piso := espaco.intersect_ray(chao)
		if not piso or absf(piso.position.y - piso0) > 0.6:
			continue
		destino.y = piso.position.y
		if coberto and not _tem_teto(espaco, destino):
			continue
		return destino
	# Sem lugar bom na direcao do voo, cai onde esta: melhor um arremesso
	# curto do que afundar num buraco ou sair da sala.
	return origem


func _tem_teto(espaco: PhysicsDirectSpaceState3D, ponto: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(ponto + Vector3.UP * 1.0,
			ponto + Vector3.UP * 9.0, player.collision_mask)
	q.exclude = [player.get_rid()]
	return not espaco.intersect_ray(q).is_empty()


## Poe o corpo no ponto de queda. `chao` e' o piso; a origem do jogador sobe
## `_altura_do_corpo` a partir dali — sem isso metade do corpo fica enterrada.
func _plantar_jogador(chao: Vector3) -> void:
	if not is_instance_valid(player):
		return
	player.velocity = Vector3.ZERO
	player.global_position = chao + Vector3.UP * _altura_do_corpo


func _aplicar_dano(fracao: float) -> void:
	if not is_instance_valid(player):
		return
	_tirar_vida(maxi(int(floor(player.current_health * fracao)), DANO_MINIMO))


func _tirar_vida(dano: int) -> void:
	if not is_instance_valid(player):
		return
	# `take_damage` sai fora quando `in_cutscene` esta ligado — e' o que impede
	# dano de cutscene em todo o resto do jogo. Aqui o dano E' a cutscene, entao
	# a trava cai e volta na MESMA chamada: nada de `await` no meio, nenhum
	# quadro passa, e o input continua bloqueado o tempo todo.
	var estava := GlobalEvents.in_cutscene
	GlobalEvents.in_cutscene = false
	player.take_damage(dano)
	GlobalEvents.in_cutscene = estava


## Camera lenta curtinha no impacto. Conta em tempo de verdade (o timer ignora
## o time_scale), senao ela mesma esticaria a propria espera.
func _camera_lenta_curta(escala: float, segundos: float) -> void:
	Engine.time_scale = escala
	AudioServer.playback_speed_scale = escala
	await get_tree().create_timer(segundos, true, false, true).timeout
	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0


# ------------------------------------------------------------------ inimigo

## Cada inimigo tem o proprio script; nenhum deles herda de um tronco comum.
## Por isso nada aqui assume metodo ou propriedade — tenta o modo de cutscene
## (que enemy.gd tem) e cai no desligamento da fisica quando nao existe.
func _congelar_inimigo(inimigo: Node3D, congelar: bool) -> void:
	if not is_instance_valid(inimigo):
		return
	if "cutscene_mode" in inimigo:
		inimigo.cutscene_mode = congelar
	# O modo de cutscene do enemy.gd ainda roda `move_and_slide()` todo quadro,
	# e ele brigaria com o tween que traz o inimigo para perto: a cada quadro um
	# dos dois desmancharia o outro e o bicho chegaria tremendo. Desligar a
	# fisica inteira e' o que deixa o tween mandar sozinho.
	inimigo.set_physics_process(not congelar)
	if congelar and "velocity" in inimigo:
		inimigo.velocity = Vector3.ZERO


func _mover_inimigo(inimigo: Node3D, destino: Vector3, duracao: float) -> void:
	if not is_instance_valid(inimigo):
		return
	var t := inimigo.create_tween()
	t.tween_property(inimigo, "global_position", destino, duracao) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# Encarar o jogador de frente: sem isto o bicho morde de costas.
	var olhar := player.global_position
	olhar.y = destino.y
	if destino.distance_to(olhar) > 0.2:
		var giro := atan2(olhar.x - destino.x, olhar.z - destino.z)
		# quem tem a frente no -Z (criaturas, zumbi/cobalt do enemy.gd, shadow
		# rock e seraph) declara `frente_no_menos_z`: com o giro dos outros
		# (frente no +Z) eles viravam de costas na hora do agarrão
		if inimigo.get("frente_no_menos_z") == true:
			giro += PI
		# GLOBAL (2026-12-05): o zumbi, o vizinho e as sombras moram dentro de
		# uma raiz que pode vir girada — o ângulo do mundo escrito no giro
		# local deixava o bicho de lado ou de costas
		var atual := inimigo.global_rotation.y
		giro = atual + wrapf(giro - atual, -PI, PI)
		t.parallel().tween_method(func(y: float) -> void:
			if is_instance_valid(inimigo):
				inimigo.global_rotation.y = y, atual, giro, duracao)


func _atacar_inimigo(inimigo: Node3D) -> void:
	if not is_instance_valid(inimigo):
		return
	# Inimigo sem AnimationTree (a Dona Nice da igreja, que toca clipes por
	# AnimationPlayer) faz o proprio ataque — e o que mais vier com ele.
	if inimigo.has_method("agarrao_atacar"):
		inimigo.agarrao_atacar()
		return
	var arvore = inimigo.get("animation_tree")
	if arvore is AnimationTree:
		GlobalUtils.safe_travel(arvore, &"attack")


## O GRITO DO AGARRÃO (2026-12-06: "todo inimigo que agarrar deve gritar"):
## na hora em que pega, o bicho berra. Quem tem `gritar_no_agarrao()` manda
## o próprio grito; as criaturas usam a voz delas (na mordida o `_ramo_mordida`
## já grita, então aqui não repete); o resto berra com um dos gritos de
## monstro do jogo. Sem posição: a câmera está colada na cara dele.
const GRITOS_DE_MONSTRO := ["res://assets/sounds/enemies/seco_scream.mp3",
	"res://assets/sounds/enemies/inimigo_1_voice_attack.mp3",
	"res://assets/sounds/enemies/zombies/zombie_1_attack.mp3",
	"res://assets/sounds/enemies/zombies/zombie_2_attack.mp3",
	"res://assets/sounds/enemies/zombies/zombie_girl_attack.mp3",
	"res://assets/sounds/enemies/the_cobalt_husker/growl_1.mp3"]
var _ultimo_grito := -1

func _gritar_no_agarrao(inimigo: Node3D, tipo: String) -> void:
	if not is_instance_valid(inimigo):
		return
	if inimigo.has_method("gritar_no_agarrao"):
		inimigo.call("gritar_no_agarrao")
		return
	# (2026-12-09) `frente_no_menos_z` sozinho não diz que é criatura: o
	# `enemy.gd` também o tem, e o Husk da oficina saía mudo daqui
	if _eh_criatura(inimigo):
		if tipo != "mordida":
			_voz_do_bicho(inimigo, "grito")
		return
	var n := randi() % GRITOS_DE_MONSTRO.size()
	if n == _ultimo_grito:
		n = (n + 1) % GRITOS_DE_MONSTRO.size()
	_ultimo_grito = n
	_som_da_cena(String(GRITOS_DE_MONSTRO[n]), 0.0, randf_range(0.82, 1.0))


func _rosnar(inimigo: Node3D) -> void:
	if not is_instance_valid(inimigo):
		return
	var som = inimigo.get_node_or_null("growl_attack")
	if som is AudioStreamPlayer3D and not som.playing:
		som.play()


# ------------------------------------------------------------------ tempo

## Percorre um caminho de camera quadro a quadro. Nao e' tween de transform de
## proposito: interpolar uma Basis em linha reta entorta a imagem no meio do
## caminho, e aqui a camera gira MUITO (o arremesso passa de -0,95 rad de
## rolagem). Posicao, ponto de olhar e rolagem viajam separados.
func _viajar(fp: Node3D, pos_ini: Vector3, pos_fim: Vector3,
		olhar_ini: Vector3, olhar_fim: Vector3, duracao: float,
		rol_ini: float = 0.0, rol_fim: float = 0.0,
		curva: Tween.TransitionType = Tween.TRANS_SINE,
		suave: Tween.EaseType = Tween.EASE_IN_OUT) -> void:
	var t := 0.0
	while t < duracao:
		if not is_instance_valid(fp) or get_tree() == null:
			return
		await get_tree().process_frame
		t += get_process_delta_time()
		if not is_instance_valid(fp):
			return
		var k: float = Tween.interpolate_value(0.0, 1.0, minf(t, duracao), duracao, curva, suave)
		fp.plantar(pos_ini.lerp(pos_fim, k), olhar_ini.lerp(olhar_fim, k),
				lerpf(rol_ini, rol_fim, k))


func _esperar(segundos: float) -> void:
	if get_tree() == null:
		return
	await get_tree().create_timer(segundos, true, false, true).timeout


func _vale_continuar(fp: Node3D) -> bool:
	return is_instance_valid(fp) and is_instance_valid(player) \
			and player.is_inside_tree() and player.current_health > 0
