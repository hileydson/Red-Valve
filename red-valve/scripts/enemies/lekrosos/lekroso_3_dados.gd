## GERADO por tools/blender/lekrosos/cortar.py — nao editar a mao.
##
## As pecas removiveis do lekroso_3. Espaco do Skeleton3D (metros, frente +Z).
## pedaco: some da carne e cai uma lasca (o corpo continua andando).
## membro: o membro inteiro cai (`pai` = quem esta' acima dele).

const PECAS := {
	"antebraco_l": {"tipo": "membro", "zona": "antebraco_l", "osso": "forearm.L", "centro": Vector3(0.2704, 1.0681, -0.0601), "normal": Vector3(0.3949, -0.9167, 0.0604), "raio": 0.0634, "massa": 738, "pai": "braco_l", "junta": Vector3(0.2432, 1.1759, -0.0983)},
	"antebraco_r": {"tipo": "membro", "zona": "antebraco_r", "osso": "forearm.R", "centro": Vector3(-0.2824, 1.0805, -0.0692), "normal": Vector3(-0.6524, -0.7336, -0.1902), "raio": 0.0650, "massa": 547, "pai": "braco_r", "junta": Vector3(-0.2454, 1.1671, -0.0918)},
	"barriga": {"tipo": "pedaco", "zona": "tronco", "osso": "spine", "centro": Vector3(-0.0058, 1.1262, 0.1402), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0850, "massa": 39},
	"braco_l": {"tipo": "membro", "zona": "braco_l", "osso": "upper_arm.L", "centro": Vector3(0.2293, 1.3311, -0.0682), "normal": Vector3(0.8621, -0.4692, -0.1914), "raio": 0.0922, "massa": 810, "pai": "", "junta": Vector3(0.1915, 1.4858, -0.0418)},
	"braco_r": {"tipo": "membro", "zona": "braco_r", "osso": "upper_arm.R", "centro": Vector3(-0.2302, 1.3039, -0.0633), "normal": Vector3(-0.7783, -0.6076, -0.1583), "raio": 0.0828, "massa": 949, "pai": "", "junta": Vector3(-0.1947, 1.4964, -0.0521)},
	"cabeca_nuca": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(-0.0026, 1.7484, -0.0881), "normal": Vector3(0.0, 0.1483, -0.9889), "raio": 0.0600, "massa": 836},
	"cabeca_rosto_l": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(0.0817, 1.7278, 0.1248), "normal": Vector3(0.6541, 0.0503, 0.7547), "raio": 0.0500, "massa": 787},
	"cabeca_rosto_r": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(-0.0807, 1.7487, 0.1186), "normal": Vector3(-0.6541, 0.0503, 0.7547), "raio": 0.0500, "massa": 356},
	"cabeca_topo": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(0.0129, 1.8667, 0.0254), "normal": Vector3(0.2357, 0.9428, -0.2357), "raio": 0.0580, "massa": 282},
	"canela_l_frente": {"tipo": "pedaco", "zona": "canela_l", "osso": "shin.L", "centro": Vector3(0.1456, 0.3451, 0.0337), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0620, "massa": 48},
	"canela_r_frente": {"tipo": "pedaco", "zona": "canela_r", "osso": "shin.R", "centro": Vector3(-0.1476, 0.346, 0.03), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0620, "massa": 79},
	"costas_l": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(0.0814, 1.4313, -0.1728), "normal": Vector3(0.4104, 0.0, -0.9119), "raio": 0.0900, "massa": 138},
	"costas_r": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(-0.0888, 1.4281, -0.1676), "normal": Vector3(-0.4104, 0.0, -0.9119), "raio": 0.0900, "massa": 98},
	"coxa_l_fora": {"tipo": "pedaco", "zona": "coxa_l", "osso": "thigh.L", "centro": Vector3(0.1962, 0.7453, -0.021), "normal": Vector3(1.0, 0.0, 0.0), "raio": 0.0780, "massa": 62},
	"coxa_l_frente": {"tipo": "pedaco", "zona": "coxa_l", "osso": "thigh.L", "centro": Vector3(0.1222, 0.7148, 0.0885), "normal": Vector3(0.0995, 0.0, 0.995), "raio": 0.0800, "massa": 81},
	"coxa_l_tras": {"tipo": "pedaco", "zona": "coxa_l", "osso": "thigh.L", "centro": Vector3(0.1328, 0.6539, -0.1057), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0780, "massa": 97},
	"coxa_r_fora": {"tipo": "pedaco", "zona": "coxa_r", "osso": "thigh.R", "centro": Vector3(-0.2044, 0.7304, -0.017), "normal": Vector3(-1.0, 0.0, 0.0), "raio": 0.0780, "massa": 57},
	"coxa_r_frente": {"tipo": "pedaco", "zona": "coxa_r", "osso": "thigh.R", "centro": Vector3(-0.1269, 0.7034, 0.0845), "normal": Vector3(-0.0995, 0.0, 0.995), "raio": 0.0800, "massa": 74},
	"coxa_r_tras": {"tipo": "pedaco", "zona": "coxa_r", "osso": "thigh.R", "centro": Vector3(-0.1358, 0.6574, -0.1075), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0780, "massa": 103},
	"lombar": {"tipo": "pedaco", "zona": "tronco", "osso": "spine", "centro": Vector3(0.0043, 1.1335, -0.1716), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0850, "massa": 38},
	"mao_l": {"tipo": "membro", "zona": "mao_l", "osso": "hand.L", "centro": Vector3(0.3149, 0.8503, -0.0031), "normal": Vector3(0.3867, -0.9042, 0.1813), "raio": 0.0534, "massa": 1320, "pai": "antebraco_l", "junta": Vector3(0.3109, 0.9554, -0.0412)},
	"mao_r": {"tipo": "membro", "zona": "mao_r", "osso": "hand.R", "centro": Vector3(-0.3215, 0.8574, -0.0009), "normal": Vector3(-0.1021, -0.9623, 0.252), "raio": 0.0562, "massa": 1454, "pai": "antebraco_r", "junta": Vector3(-0.3107, 0.952, -0.0397)},
	"nadega_l": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(0.0742, 0.8413, -0.1417), "normal": Vector3(0.3909, -0.3041, -0.8687), "raio": 0.0780, "massa": 127},
	"nadega_r": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(-0.0786, 0.849, -0.1452), "normal": Vector3(-0.3909, -0.3041, -0.8687), "raio": 0.0780, "massa": 205},
	"ombro_l": {"tipo": "pedaco", "zona": "tronco", "osso": "shoulder.L", "centro": Vector3(0.1642, 1.5512, -0.0104), "normal": Vector3(0.2414, 0.9656, 0.0966), "raio": 0.0650, "massa": 125},
	"ombro_r": {"tipo": "pedaco", "zona": "tronco", "osso": "shoulder.R", "centro": Vector3(-0.1499, 1.563, -0.015), "normal": Vector3(-0.2414, 0.9656, 0.0966), "raio": 0.0650, "massa": 68},
	"panturrilha_l": {"tipo": "pedaco", "zona": "canela_l", "osso": "shin.L", "centro": Vector3(0.1419, 0.3774, -0.1209), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0660, "massa": 50},
	"panturrilha_r": {"tipo": "pedaco", "zona": "canela_r", "osso": "shin.R", "centro": Vector3(-0.1444, 0.371, -0.1244), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0660, "massa": 47},
	"peito_l": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(0.0525, 1.4305, 0.1003), "normal": Vector3(0.4104, 0.0, 0.9119), "raio": 0.0850, "massa": 362},
	"peito_r": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(-0.0777, 1.4191, 0.0976), "normal": Vector3(-0.4104, 0.0, 0.9119), "raio": 0.0850, "massa": 236},
	"quadril_l": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(0.1505, 0.9149, 0.0879), "normal": Vector3(0.8838, 0.0, 0.4679), "raio": 0.0750, "massa": 497},
	"quadril_r": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(-0.1615, 0.9054, 0.0923), "normal": Vector3(-0.8838, 0.0, 0.4679), "raio": 0.0750, "massa": 147},
}

## Metros por ciclo de cada clipe de andar (animar.py).
const PASSADA := {"andar": 0.323, "vagar": 0.693}
