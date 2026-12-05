extends RefCounted

## O QUE O HOSPITAL ESCURO TEM ESPALHADO: lekrosos, caixas de bala, seringas e
## a carta da enfermeira no balcão do hall.
##
## Só no ESCURO, do fim da Drizzi em diante (Capítulo 2 e todos os capítulos
## seguintes). No claro — a chegada com o Jonny no colo e o reencontro do
## Capítulo 5 — o hospital está funcionando, com gente: nada disto existe.
##
## Quem chama: `hospital.gd` no `_ready` (quando a cena já abre escura) e
## `capitulo_2_hospital.gd` logo depois da Drizzi (quando o escuro começa ali).
##
## É o mesmo esquema da escola escura (`capitulo_1_escola.gd`): os lekrosos de
## `lekrosos_postos.gd` (morto não volta, ferido volta como ficou) e os itens
## de `municao_espalhada.gd` (pega uma vez, some pra sempre).
##
## Os itens vão com a altura EXATA (piso ou tampo): o hospital tem a mesma
## `colisao_mobilia` da escola (caixas de 1,6 m em volta de cada móvel), então
## raio nenhum acha o tampo de verdade. Nada vai em cima de móvel com física
## (cadeira, banqueta, carrinho, caixa): esses se empurram, e o item ficaria
## no ar. Pisos: 0 no 1º andar, 4,2 no 2º.

const Municao := preload("res://scripts/stages/escola/municao_espalhada.gd")
const LekrososPostos := preload("res://scripts/enemies/lekrosos/lekrosos_postos.gd")
const CriaturasPostos := preload("res://scripts/enemies/criaturas/criaturas_postos.gd")
## A criatura do Capítulo 2 (2026-12-05): dois Rukist no hospital escuro, um
## em cada andar, no meio dos corredores compridos (o pé-direito aguenta as
## asas dele).
const RUKIST_HOSPITAL := [
	["hospital_rukist_corredor_norte", "rukist", Vector3(36.0, 2.0, 12.8)],
	["hospital_rukist_corredor2_central", "rukist", Vector3(18.0, 6.0, 31.0)],
]
const CartaEnfermeira := preload("res://scripts/stages/hospital/carta_enfermeira.gd")

const ANDAR_2 := 4.2

## A carta da enfermeira, sozinha no balcão do hall: na face que dá pra porta
## (270 graus, onde ficavam as balas da pistola), no tampo de 1,12 m, de frente
## pra quem chega.
const CARTA_NO_BALCAO := Vector3(11.98, 1.12, 34.18)
const CARTA_GIRO := PI * 0.5

## Caixas de 5 balas da pistola e de 18 da MK3 (um pente). [id, lugar (altura
## exata), quantidade, (tipo)]
const MUNICAO := [
	# 1º andar
	["hospital_municao_101", Vector3(9.67, 0.68, 9.55), 5],          # criado-mudo do lado da porta
	["hospital_municao_108", Vector3(9.67, 0.68, 58.8), 5],          # criado-mudo do lado da porta
	["hospital_municao_106", Vector3(8.79, 0.68, 52.2), 5],          # criado-mudo do lado da porta
	["hospital_municao_farmacia", Vector3(23.0, 0.0, 63.4), 5],      # no chão, junto das caixas caídas
	["hospital_mk3_municao_necroterio", Vector3(45.5, 0.94, 49.6), 18, "mk3_municao"],  # mesa de autópsia
	# 2º andar
	["hospital_mk3_municao_arquivo", Vector3(13.25, ANDAR_2, 4.4), 18, "mk3_municao"],  # chão, boca de um corredor de estantes (a MK3 está na mesa ali)
	["hospital_municao_202", Vector3(24.04, 4.88, 27.55), 5],        # criado-mudo do lado da porta
	["hospital_mk3_municao_204", Vector3(9.67, 4.88, 54.45), 18, "mk3_municao"],  # criado-mudo do lado da porta
]

## Seringas de sangue. [id, lugar (altura exata), quantidade, "seringa"]
const SERINGAS := [
	["hospital_seringa_pronto_socorro", Vector3(35.9, 1.05, 26.35), 1, "seringa"],  # balcão da triagem, longe dos papéis
	["hospital_seringa_terapia", Vector3(27.7, 4.99, 34.75), 1, "seringa"],        # mesa da terapia
]

## [id do save, modelo, lugar (de onde o raio desce até o piso)]. Vizinhos com
## modelos diferentes.
const LEKROSOS := [
	# 1º andar
	["hospital_lekroso_101", "lekroso_4", Vector3(5.5, 2.0, 7.0)],
	["hospital_lekroso_radiologia", "lekroso_5", Vector3(41.5, 2.0, 7.5)],
	["hospital_lekroso_laboratorio", "lekroso_6", Vector3(51.0, 2.0, 6.5)],
	["hospital_lekroso_corredor_leste", "lekroso_7", Vector3(53.1, 2.0, 22.5)],   # 6-L
	["hospital_lekroso_cirurgia", "lekroso_1", Vector3(27.5, 2.0, 18.0)],
	["hospital_lekroso_pronto_socorro", "lekroso_2", Vector3(40.0, 2.0, 31.5)],
	["hospital_lekroso_109", "lekroso_3", Vector3(16.5, 2.0, 61.5)],
	["hospital_lekroso_corredor_sul", "lekroso_4", Vector3(2.5, 2.0, 55.5)],      # 13-B
	["hospital_lekroso_esterilizacao", "lekroso_5", Vector3(38.5, 2.0, 62.5)],
	# 2º andar
	["hospital_lekroso_arquivo", "lekroso_6", Vector3(14.3, 6.0, 7.5)],
	["hospital_lekroso_corredor2_norte", "lekroso_7", Vector3(52.5, 6.0, 13.5)],  # 4-L
	["hospital_lekroso_psiquiatria", "lekroso_1", Vector3(8.0, 6.0, 39.0)],
	["hospital_lekroso_saguao_sul", "lekroso_2", Vector3(2.5, 6.0, 47.5)],        # 11-B
	["hospital_lekroso_205", "lekroso_3", Vector3(17.0, 6.0, 58.5)],
]


## O hospital está escuro e já passou da Drizzi?
static func vale() -> bool:
	return Eventos.feito(Eventos.CAP2_DRIZZI) and not Eventos.levando_jimmy() \
		and not Eventos.hospital_claro()


## OS QUE VAGAM PELOS CORREDORES (2026-12-05): poucos, cada um numa ronda de
## ponta a ponta de um corredor (ver `lekroso.ronda`). [id, modelo, onde nasce,
## [pontos da ronda]].
const VAGANDO := [
	["hospital_lekroso_ronda_norte", "lekroso_2", Vector3(8.0, 2.0, 12.8),
		[Vector3(8.0, 0.0, 12.8), Vector3(27.0, 0.0, 12.8), Vector3(46.0, 0.0, 12.8)]],
	["hospital_lekroso_ronda_sul", "lekroso_6", Vector3(44.0, 2.0, 55.5),
		[Vector3(44.0, 0.0, 55.5), Vector3(26.0, 0.0, 55.5), Vector3(9.0, 0.0, 55.5)]],
	["hospital_lekroso_ronda_central2", "lekroso_4", Vector3(6.0, 6.0, 31.0),
		[Vector3(6.0, 4.2, 31.0), Vector3(28.0, 4.2, 31.0), Vector3(50.0, 4.2, 31.0)]],
	["hospital_lekroso_ronda_saguao2", "lekroso_7", Vector3(50.0, 6.0, 48.8),
		[Vector3(50.0, 4.2, 48.8), Vector3(30.0, 4.2, 48.8), Vector3(10.0, 4.2, 48.8)]],
]
## Um pacote de bala a cada dois dos que vagam, no chão da boca do corredor.
const MUNICAO_DOS_CORREDORES := [
	["hospital_municao_corredor_norte", Vector3(49.6, 0.0, 10.9), 5],
	["hospital_mk3_municao_corredor2", Vector3(54.8, ANDAR_2, 29.0), 18, "mk3_municao"],
]


static func povoar(hospital: Node3D) -> void:
	if hospital == null or hospital.has_meta("hospital_povoado"):
		return
	hospital.set_meta("hospital_povoado", true)
	Municao.espalhar(hospital, MUNICAO + SERINGAS + MUNICAO_DOS_CORREDORES, true)
	LekrososPostos.espalhar(hospital, LEKROSOS + VAGANDO)
	CriaturasPostos.espalhar(hospital, RUKIST_HOSPITAL, true)
	_por_carta(hospital)


## Lida uma vez, ela é do Maycow (aba ARQUIVOS) e não volta pro balcão.
static func _por_carta(hospital: Node3D) -> void:
	if SaveManager.tem_arquivo(CartaEnfermeira.ARQUIVO):
		return
	var carta := Node3D.new()
	carta.name = "carta_enfermeira"
	carta.set_script(CartaEnfermeira)
	hospital.add_child(carta)
	carta.position = CARTA_NO_BALCAO
	carta.rotation.y = CARTA_GIRO
