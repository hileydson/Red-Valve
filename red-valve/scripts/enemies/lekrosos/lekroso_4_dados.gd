## GERADO por tools/blender/lekrosos/cortar.py — nao editar a mao.
##
## As pecas removiveis do lekroso_4. Espaco do Skeleton3D (metros, frente +Z).
## pedaco: some da carne e cai uma lasca (o corpo continua andando).
## membro: o membro inteiro cai (`pai` = quem esta' acima dele).

const PECAS := {
	"antebraco_l": {"tipo": "membro", "zona": "antebraco_l", "osso": "forearm.L", "centro": Vector3(0.2683, 1.0794, -0.0653), "normal": Vector3(0.3031, -0.9505, -0.0682), "raio": 0.0459, "massa": 1085, "pai": "braco_l", "junta": Vector3(0.2265, 1.1925, -0.0927)},
	"antebraco_r": {"tipo": "membro", "zona": "antebraco_r", "osso": "forearm.R", "centro": Vector3(-0.2858, 1.0823, -0.0636), "normal": Vector3(-0.3028, -0.9518, 0.0484), "raio": 0.0480, "massa": 1072, "pai": "braco_r", "junta": Vector3(-0.2401, 1.1969, -0.0882)},
	"barriga": {"tipo": "pedaco", "zona": "tronco", "osso": "spine", "centro": Vector3(0.0286, 1.1432, 0.1168), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0850, "massa": 321},
	"braco_l": {"tipo": "membro", "zona": "braco_l", "osso": "upper_arm.L", "centro": Vector3(0.1796, 1.3473, -0.0726), "normal": Vector3(0.9445, -0.1607, -0.2866), "raio": 0.1145, "massa": 1551, "pai": "", "junta": Vector3(0.134, 1.419, -0.045)},
	"braco_r": {"tipo": "membro", "zona": "braco_r", "osso": "upper_arm.R", "centro": Vector3(-0.2006, 1.3491, -0.0642), "normal": Vector3(-0.9872, -0.0317, -0.1564), "raio": 0.1531, "massa": 2042, "pai": "", "junta": Vector3(-0.142, 1.3643, -0.0314)},
	"cabeca_nuca": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(-0.0007, 1.7433, -0.1076), "normal": Vector3(0.0, 0.1483, -0.9889), "raio": 0.0600, "massa": 1059},
	"cabeca_rosto_l": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(0.0773, 1.7235, 0.084), "normal": Vector3(0.6541, 0.0503, 0.7547), "raio": 0.0500, "massa": 437},
	"cabeca_rosto_r": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(-0.0859, 1.7357, 0.0937), "normal": Vector3(-0.6541, 0.0503, 0.7547), "raio": 0.0500, "massa": 639},
	"cabeca_topo": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(0.0078, 1.8648, -0.0058), "normal": Vector3(0.2357, 0.9428, -0.2357), "raio": 0.0580, "massa": 200},
	"canela_l_frente": {"tipo": "pedaco", "zona": "canela_l", "osso": "shin.L", "centro": Vector3(0.1371, 0.3473, -0.0364), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0620, "massa": 39},
	"canela_r_frente": {"tipo": "pedaco", "zona": "canela_r", "osso": "shin.R", "centro": Vector3(-0.1572, 0.3495, -0.031), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0620, "massa": 119},
	"costas_l": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(0.0486, 1.4731, -0.141), "normal": Vector3(0.4104, 0.0, -0.9119), "raio": 0.0900, "massa": 13},
	"costas_r": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(0.077, 1.4653, 0.0616), "normal": Vector3(-0.4104, 0.0, -0.9119), "raio": 0.0900, "massa": 80},
	"coxa_l_fora": {"tipo": "pedaco", "zona": "coxa_l", "osso": "thigh.L", "centro": Vector3(0.1637, 0.7546, -0.0447), "normal": Vector3(1.0, 0.0, 0.0), "raio": 0.0780, "massa": 33},
	"coxa_l_frente": {"tipo": "pedaco", "zona": "coxa_l", "osso": "thigh.L", "centro": Vector3(0.1176, 0.7114, 0.0512), "normal": Vector3(0.0995, 0.0, 0.995), "raio": 0.0800, "massa": 223},
	"coxa_l_tras": {"tipo": "pedaco", "zona": "coxa_l", "osso": "thigh.L", "centro": Vector3(0.0983, 0.6461, -0.0889), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0780, "massa": 66},
	"coxa_r_fora": {"tipo": "pedaco", "zona": "coxa_r", "osso": "thigh.R", "centro": Vector3(-0.2009, 0.7494, -0.0304), "normal": Vector3(-1.0, 0.0, 0.0), "raio": 0.0780, "massa": 30},
	"coxa_r_frente": {"tipo": "pedaco", "zona": "coxa_r", "osso": "thigh.R", "centro": Vector3(-0.1251, 0.7214, 0.0531), "normal": Vector3(-0.0995, 0.0, 0.995), "raio": 0.0800, "massa": 230},
	"coxa_r_tras": {"tipo": "pedaco", "zona": "coxa_r", "osso": "thigh.R", "centro": Vector3(-0.1227, 0.6429, -0.0944), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0780, "massa": 63},
	"lombar": {"tipo": "pedaco", "zona": "tronco", "osso": "spine", "centro": Vector3(-0.0089, 1.1617, -0.1052), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0850, "massa": 351},
	"mao_l": {"tipo": "membro", "zona": "mao_l", "osso": "hand.L", "centro": Vector3(0.302, 0.8767, -0.0112), "normal": Vector3(0.2115, -0.9573, 0.1969), "raio": 0.0337, "massa": 1251, "pai": "antebraco_l", "junta": Vector3(0.2827, 0.9763, -0.0301)},
	"mao_r": {"tipo": "membro", "zona": "mao_r", "osso": "hand.R", "centro": Vector3(-0.2984, 0.8777, -0.0115), "normal": Vector3(-0.1375, -0.9562, 0.2585), "raio": 0.0361, "massa": 1300, "pai": "antebraco_r", "junta": Vector3(-0.2971, 0.9821, -0.0305)},
	"nadega_l": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(0.0377, 0.8779, -0.1044), "normal": Vector3(0.3909, -0.3041, -0.8687), "raio": 0.0780, "massa": 132},
	"nadega_r": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(-0.0373, 0.8822, -0.0812), "normal": Vector3(-0.3909, -0.3041, -0.8687), "raio": 0.0780, "massa": 94},
	"ombro_l": {"tipo": "pedaco", "zona": "tronco", "osso": "shoulder.L", "centro": Vector3(0.1236, 1.5266, -0.0022), "normal": Vector3(0.2414, 0.9656, 0.0966), "raio": 0.0650, "massa": 193},
	"ombro_r": {"tipo": "pedaco", "zona": "tronco", "osso": "shoulder.R", "centro": Vector3(-0.1238, 1.542, 0.0009), "normal": Vector3(-0.2414, 0.9656, 0.0966), "raio": 0.0650, "massa": 229},
	"panturrilha_l": {"tipo": "pedaco", "zona": "canela_l", "osso": "shin.L", "centro": Vector3(0.1245, 0.37, -0.1312), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0660, "massa": 67},
	"panturrilha_r": {"tipo": "pedaco", "zona": "canela_r", "osso": "shin.R", "centro": Vector3(-0.1351, 0.3572, -0.1319), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0660, "massa": 40},
	"peito_l": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(0.0417, 1.4168, 0.0981), "normal": Vector3(0.4104, 0.0, 0.9119), "raio": 0.0850, "massa": 766},
	"peito_r": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(-0.0787, 1.4278, 0.0972), "normal": Vector3(-0.4104, 0.0, 0.9119), "raio": 0.0850, "massa": 473},
	"quadril_l": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(0.1509, 0.9114, 0.0623), "normal": Vector3(0.8838, 0.0, 0.4679), "raio": 0.0750, "massa": 113},
	"quadril_r": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(-0.1714, 0.9205, 0.067), "normal": Vector3(-0.8838, 0.0, 0.4679), "raio": 0.0750, "massa": 71},
}

## Metros por ciclo de cada clipe de andar (animar.py).
const PASSADA := {"andar": 0.324, "vagar": 0.693}
