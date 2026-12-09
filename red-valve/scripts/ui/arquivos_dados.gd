extends RefCounted
class_name ArquivosDados

## Catalogo dos arquivos de texto que o Maycow vai juntando pelo jogo e que
## aparecem na aba ARQUIVOS do menu.
##
## Cada arquivo e uma lista de PARAGRAFOS, e cada paragrafo e uma lista de
## chaves de traducao. Essa forma nao e enfeite: e exatamente o formato que as
## cutscenes ja usavam pra exibir texto (a do prologo chama de "chunks", uma
## leva de falas por tomada de camera). Assim o arquivo e a cutscene leem a
## MESMA lista — mexer no texto num lugar so ja arruma os dois, e nao existe o
## risco de o arquivo do menu ficar contando uma versao velha da cena.
##
## Quem desbloqueia:
##   apos_um_dia_de_trabalho  -> the_house.gd, ao entrar na casa
##   telefonema_dona_nice     -> the_house.gd, ao terminar a ligacao
##   caderno_do_jimmy         -> stage_1.gd, quando o Capitulo 1 comeca
##   diario_do_jimmy          -> diario_jimmy.gd, ao ler o diario na casa do Jimmy
##   carta_da_dona_nice       -> carta_nice.gd, ao ler a carta na casa da Dona Nice
##   carta_da_enfermeira      -> carta_enfermeira.gd, ao ler a carta no balcao do hospital
##   inimigo_* / chefe_*      -> arquivos_de_inimigos.gd, a 1a vez que o inimigo e' visto
##
## O que o jogador ja abriu mora em SaveManager.arquivos_desbloqueados; aqui so
## existe o conteudo.

const CATALOGO := [
	{
		"id": "apos_um_dia_de_trabalho",
		"titulo": "FILE_APOS_DIA_TRABALHO_TITLE",
		# a introducao do jogo, narrada na stage_1_cutscene_prologo
		"paragrafos": [
			["PROLOG_BEGIN_1_1", "PROLOG_BEGIN_1_2", "PROLOG_BEGIN_1_3"],
			["PROLOG_BEGIN_1_4", "PROLOG_BEGIN_1_5", "PROLOG_BEGIN_2_1"],
			["PROLOG_BEGIN_3_1", "PROLOG_BEGIN_3_2", "PROLOG_BEGIN_4_1", "PROLOG_BEGIN_4_2"],
			["PROLOG_BEGIN_4_3", "PROLOG_BEGIN_4_4"],
		],
	},
	{
		"id": "telefonema_dona_nice",
		"titulo": "FILE_TELEFONEMA_NICE_TITLE",
		# a ligacao inteira, do "alo" ate o "eu vou la verificar". Enxugada em
		# 2026-12-09: so' a essencia da conversa (as frases de narracao do meio —
		# "talvez a policia", "endireita a postura"... — sairam; as chaves
		# continuam no CSV).
		"paragrafos": [
			["PROLOG_PHONE_1_1", "PROLOG_PHONE_1_6"],
			["PROLOG_PHONE_2_1", "PROLOG_PHONE_2_4", "PROLOG_PHONE_2_5", "PROLOG_PHONE_2_6"],
			["PROLOG_PHONE_3_2", "PROLOG_PHONE_3_3"],
		],
	},
	{
		"id": "caderno_do_jimmy",
		"titulo": "FILE_CADERNO_JIMMY_TITLE",
		# o fim do prologo narrado na cutscene_fight_with_power: a arena, o golpe
		# final, o despertar na oficina e o que o caderno de Jimmy contava
		"paragrafos": [
			["WITH_POWER_1_1", "WITH_POWER_1_2", "WITH_POWER_1_3", "WITH_POWER_1_4"],
			["WITH_POWER_2_1", "WITH_POWER_2_2", "WITH_POWER_2_3"],
			["WITH_POWER_3_1", "WITH_POWER_3_2", "WITH_POWER_3_3"],
			["WITH_POWER_4_1", "WITH_POWER_4_2", "WITH_POWER_4_3", "WITH_POWER_4_4"],
		],
	},
	{
		"id": "diario_do_jimmy",
		"titulo": "FILE_DIARIO_JIMMY_TITLE",
		# o diario largado na mesa da sala da casa do Jimmy (Capitulo 1): cada
		# paragrafo e' uma pagina na tela de leitura (leitura_diario.gd)
		"paragrafos": [
			["DIARIO_JIMMY_1_1", "DIARIO_JIMMY_1_2", "DIARIO_JIMMY_1_3"],
			["DIARIO_JIMMY_2_1", "DIARIO_JIMMY_2_2", "DIARIO_JIMMY_2_3"],
			["DIARIO_JIMMY_3_1", "DIARIO_JIMMY_3_2", "DIARIO_JIMMY_3_3"],
			["DIARIO_JIMMY_4_1", "DIARIO_JIMMY_4_2", "DIARIO_JIMMY_4_3"],
		],
	},
	{
		"id": "carta_da_dona_nice",
		"titulo": "FILE_CARTA_NICE_TITLE",
		# a carta em cima da laje do ritual, na casa dela (Capitulo 2): ela e' a
		# quinta dos Anti-Lopes e vai sacrificar um inocente pra atravessar
		"paragrafos": [
			["CARTA_NICE_1_1", "CARTA_NICE_1_2", "CARTA_NICE_1_3"],
			["CARTA_NICE_2_1", "CARTA_NICE_2_2", "CARTA_NICE_2_3"],
			["CARTA_NICE_3_1", "CARTA_NICE_3_2", "CARTA_NICE_3_3"],
		],
	},
	{
		"id": "carta_da_enfermeira",
		"titulo": "FILE_CARTA_ENFERMEIRA_TITLE",
		# a carta sozinha no balcao do hall do hospital escuro (Capitulo 2 em
		# diante): uma enfermeira que ficou ate' o fim conta o que viu andar
		# pelos corredores, sem saber o nome daquilo
		"paragrafos": [
			["CARTA_ENFERMEIRA_1_1", "CARTA_ENFERMEIRA_1_2", "CARTA_ENFERMEIRA_1_3"],
			["CARTA_ENFERMEIRA_2_1", "CARTA_ENFERMEIRA_2_2", "CARTA_ENFERMEIRA_2_3"],
			["CARTA_ENFERMEIRA_3_1", "CARTA_ENFERMEIRA_3_2", "CARTA_ENFERMEIRA_3_3"],
			["CARTA_ENFERMEIRA_4_1", "CARTA_ENFERMEIRA_4_2", "CARTA_ENFERMEIRA_4_3"],
			["CARTA_ENFERMEIRA_5_1", "CARTA_ENFERMEIRA_5_2", "CARTA_ENFERMEIRA_5_3", "CARTA_ENFERMEIRA_5_4"],
		],
	},
	# --- OS INIMIGOS: um arquivo por tipo, a primeira vez que o Maycow o vê
	# (arquivos_de_inimigos.gd). "imagem" é a foto no painel; as fotos saem de
	# tools/menu/gerar_fotos_inimigos.tscn.
	{
		"id": "inimigo_lekroso",
		"titulo": "FILE_LEKROSO_TITLE",
		"imagem": "res://assets/images/arquivos/inimigos/inimigo_lekroso.png",
		"paragrafos": [["FILE_LEKROSO_1"], ["FILE_LEKROSO_2"], ["FILE_LEKROSO_3"]],
	},
	{
		"id": "inimigo_zumbi",
		"titulo": "FILE_ZUMBI_TITLE",
		"imagem": "res://assets/images/arquivos/inimigos/inimigo_zumbi.png",
		"paragrafos": [["FILE_ZUMBI_1"], ["FILE_ZUMBI_2"], ["FILE_ZUMBI_3"]],
	},
	{
		"id": "inimigo_cobalt_husker",
		"titulo": "FILE_COBALT_TITLE",
		"imagem": "res://assets/images/arquivos/inimigos/inimigo_cobalt_husker.png",
		"paragrafos": [["FILE_COBALT_1"], ["FILE_COBALT_2"], ["FILE_COBALT_3"]],
	},
	{
		"id": "inimigo_vizinho",
		"titulo": "FILE_VIZINHO_TITLE",
		"imagem": "res://assets/images/arquivos/inimigos/inimigo_vizinho.png",
		"paragrafos": [["FILE_VIZINHO_1"], ["FILE_VIZINHO_2"], ["FILE_VIZINHO_3"]],
	},
	{
		"id": "inimigo_shadow_seraph",
		"titulo": "FILE_SERAPH_TITLE",
		"imagem": "res://assets/images/arquivos/inimigos/inimigo_shadow_seraph.png",
		"paragrafos": [["FILE_SERAPH_1"], ["FILE_SERAPH_2"], ["FILE_SERAPH_3"]],
	},
	{
		"id": "inimigo_shadow_rock",
		"titulo": "FILE_ROCK_TITLE",
		"imagem": "res://assets/images/arquivos/inimigos/inimigo_shadow_rock.png",
		"paragrafos": [["FILE_ROCK_1"], ["FILE_ROCK_2"], ["FILE_ROCK_3"]],
	},
	{
		"id": "inimigo_bizentty",
		"titulo": "FILE_BIZENTTY_TITLE",
		"imagem": "res://assets/images/arquivos/inimigos/inimigo_bizentty.png",
		"paragrafos": [["FILE_BIZENTTY_1"], ["FILE_BIZENTTY_2"], ["FILE_BIZENTTY_3"]],
	},
	{
		"id": "inimigo_rukist",
		"titulo": "FILE_RUKIST_TITLE",
		"imagem": "res://assets/images/arquivos/inimigos/inimigo_rukist.png",
		"paragrafos": [["FILE_RUKIST_1"], ["FILE_RUKIST_2"], ["FILE_RUKIST_3"]],
	},
	{
		"id": "inimigo_barat",
		"titulo": "FILE_BARAT_TITLE",
		"imagem": "res://assets/images/arquivos/inimigos/inimigo_barat.png",
		"paragrafos": [["FILE_BARAT_1"], ["FILE_BARAT_2"], ["FILE_BARAT_3"]],
	},
	{
		"id": "inimigo_brutoy",
		"titulo": "FILE_BRUTOY_TITLE",
		"imagem": "res://assets/images/arquivos/inimigos/inimigo_brutoy.png",
		"paragrafos": [["FILE_BRUTOY_1"], ["FILE_BRUTOY_2"], ["FILE_BRUTOY_3"]],
	},
	{
		"id": "inimigo_taran",
		"titulo": "FILE_TARAN_TITLE",
		"imagem": "res://assets/images/arquivos/inimigos/inimigo_taran.png",
		"paragrafos": [["FILE_TARAN_1"], ["FILE_TARAN_2"], ["FILE_TARAN_3"]],
	},
	{
		"id": "chefe_grizzolito",
		"titulo": "FILE_GRIZZOLITO_TITLE",
		"imagem": "res://assets/images/arquivos/inimigos/chefe_grizzolito.png",
		"paragrafos": [["FILE_GRIZZOLITO_1"], ["FILE_GRIZZOLITO_2"], ["FILE_GRIZZOLITO_3"]],
	},
	{
		"id": "chefe_dona_nice",
		"titulo": "FILE_DONA_NICE_TITLE",
		"imagem": "res://assets/images/arquivos/inimigos/chefe_dona_nice.png",
		"paragrafos": [["FILE_DONA_NICE_1"], ["FILE_DONA_NICE_2"], ["FILE_DONA_NICE_3"]],
	},
	{
		"id": "chefe_drizzi",
		"titulo": "FILE_DRIZZI_TITLE",
		"imagem": "res://assets/images/arquivos/inimigos/chefe_drizzi.png",
		"paragrafos": [["FILE_DRIZZI_1"], ["FILE_DRIZZI_2"], ["FILE_DRIZZI_3"]],
	},
	{
		"id": "chefe_pastor",
		"titulo": "FILE_PASTOR_TITLE",
		"imagem": "res://assets/images/arquivos/inimigos/chefe_pastor.png",
		"paragrafos": [["FILE_PASTOR_1"], ["FILE_PASTOR_2"], ["FILE_PASTOR_3"]],
	},
	{
		"id": "chefe_leo",
		"titulo": "FILE_LEO_TITLE",
		"imagem": "res://assets/images/arquivos/inimigos/chefe_leo.png",
		"paragrafos": [["FILE_LEO_1"], ["FILE_LEO_2"], ["FILE_LEO_3"]],
	},
]


## AS SUB-ABAS (2026-12-09): o que ja' estava na aba, separado em tres —
## ANOTACOES (o que o Maycow foi vivendo), CARTAS (os papeis achados pelo
## jogo: a da Dona Nice, a da enfermeira, o diario na casa do Jimmy) e
## INIMIGOS (os arquivos com foto, inimigo_* e chefe_*).
const SUB_ANOTACOES := "anotacoes"
const SUB_CARTAS := "cartas"
const SUB_INIMIGOS := "inimigos"
const CARTAS := ["diario_do_jimmy", "carta_da_dona_nice", "carta_da_enfermeira"]

static func categoria(id: String) -> String:
	if id.begins_with("inimigo_") or id.begins_with("chefe_"):
		return SUB_INIMIGOS
	if CARTAS.has(id):
		return SUB_CARTAS
	return SUB_ANOTACOES


## Os desbloqueados de uma sub-aba, na ordem do catalogo.
static func desbloqueados_de(sub: String) -> Array:
	return desbloqueados().filter(func(id) -> bool: return categoria(String(id)) == sub)


## O arquivo inteiro, ou um dicionario vazio se o id nao existir.
static func por_id(id: String) -> Dictionary:
	for arq in CATALOGO:
		if arq["id"] == id:
			return arq
	return {}


## A foto do arquivo (os dos inimigos), ou null.
static func imagem(id: String) -> Texture2D:
	var caminho := String(por_id(id).get("imagem", ""))
	if caminho == "" or not ResourceLoader.exists(caminho):
		return null
	return load(caminho) as Texture2D


## Titulo ja traduzido.
static func titulo(id: String) -> String:
	var arq := por_id(id)
	if arq.is_empty():
		return id
	return TranslationServer.translate(String(arq["titulo"]))


## Os paragrafos como a cutscene do prologo espera: lista de listas de chaves.
static func paragrafos(id: String) -> Array:
	var arq := por_id(id)
	if arq.is_empty():
		return []
	return arq["paragrafos"]


## As chaves numa lista so, na ordem, como a cutscene do telefone espera.
static func linhas(id: String) -> Array:
	var out: Array = []
	for p in paragrafos(id):
		out.append_array(p)
	return out


## O texto montado pra leitura no menu: uma frase por linha, linha em branco
## entre paragrafos. E como as falas foram escritas — cada chave e uma frase
## curta, exibida sozinha na cutscene —, entao emenda-las num bloco corrido
## deixaria o arquivo pesado de ler.
static func corpo(id: String) -> String:
	var blocos := PackedStringArray()
	for p in paragrafos(id):
		var linhas_p := PackedStringArray()
		for chave in p:
			linhas_p.append(TranslationServer.translate(String(chave)))
		blocos.append("\n".join(linhas_p))
	return "\n\n".join(blocos)


## Os ids que o jogador ja desbloqueou, na ordem do catalogo (que e a ordem em
## que a historia acontece), e nao na ordem em que foram salvos.
static func desbloqueados() -> Array:
	var out: Array = []
	for arq in CATALOGO:
		if SaveManager.tem_arquivo(String(arq["id"])):
			out.append(arq["id"])
	return out
