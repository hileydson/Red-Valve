## GERADO por tools/blender/lekrosos/cortar.py — nao editar a mao.
##
## As pecas removiveis do lekroso_5. Espaco do Skeleton3D (metros, frente +Z).
## pedaco: some da carne e cai uma lasca (o corpo continua andando).
## membro: o membro inteiro cai (`pai` = quem esta' acima dele).

const PECAS := {
	"antebraco_l": {"tipo": "membro", "zona": "antebraco_l", "osso": "forearm.L", "centro": Vector3(0.2299, 1.0714, -0.0202), "normal": Vector3(0.1503, -0.9867, 0.0625), "raio": 0.0664, "massa": 1447, "pai": "braco_l", "junta": Vector3(0.2275, 1.1891, -0.037)},
	"antebraco_r": {"tipo": "membro", "zona": "antebraco_r", "osso": "forearm.R", "centro": Vector3(-0.2336, 1.0649, -0.0182), "normal": Vector3(-0.1647, -0.9861, 0.0218), "raio": 0.0620, "massa": 1292, "pai": "braco_r", "junta": Vector3(-0.2264, 1.1872, -0.0317)},
	"barriga": {"tipo": "pedaco", "zona": "tronco", "osso": "spine", "centro": Vector3(0.037, 1.1397, 0.1324), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0850, "massa": 294},
	"braco_l": {"tipo": "membro", "zona": "braco_l", "osso": "upper_arm.L", "centro": Vector3(0.1938, 1.3234, -0.0343), "normal": Vector3(0.9902, -0.1262, -0.0599), "raio": 0.1506, "massa": 2112, "pai": "", "junta": Vector3(0.1566, 1.3539, -0.0418)},
	"braco_r": {"tipo": "membro", "zona": "braco_r", "osso": "upper_arm.R", "centro": Vector3(-0.2076, 1.3172, -0.0388), "normal": Vector3(-0.9918, -0.1202, -0.0437), "raio": 0.1553, "massa": 2453, "pai": "", "junta": Vector3(-0.1515, 1.3386, -0.043)},
	"cabeca_nuca": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(0.0012, 1.7454, -0.0941), "normal": Vector3(0.0, 0.1483, -0.9889), "raio": 0.0600, "massa": 117},
	"cabeca_rosto_l": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(0.0462, 1.7244, 0.1029), "normal": Vector3(0.6541, 0.0503, 0.7547), "raio": 0.0500, "massa": 94},
	"cabeca_rosto_r": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(-0.0498, 1.7265, 0.1095), "normal": Vector3(-0.6541, 0.0503, 0.7547), "raio": 0.0500, "massa": 86},
	"cabeca_topo": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(0.0229, 1.8656, 0.012), "normal": Vector3(0.2357, 0.9428, -0.2357), "raio": 0.0580, "massa": 159},
	"canela_l_frente": {"tipo": "pedaco", "zona": "canela_l", "osso": "shin.L", "centro": Vector3(0.1432, 0.387, -0.0093), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0620, "massa": 95},
	"canela_r_frente": {"tipo": "pedaco", "zona": "canela_r", "osso": "shin.R", "centro": Vector3(-0.1698, 0.3818, 0.0075), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0620, "massa": 225},
	"costas_l": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(0.0656, 1.412, -0.1629), "normal": Vector3(0.4104, 0.0, -0.9119), "raio": 0.0900, "massa": 193},
	"costas_r": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(-0.0767, 1.413, -0.1643), "normal": Vector3(-0.4104, 0.0, -0.9119), "raio": 0.0900, "massa": 130},
	"coxa_l_fora": {"tipo": "pedaco", "zona": "coxa_l", "osso": "thigh.L", "centro": Vector3(0.1879, 0.7665, -0.0321), "normal": Vector3(1.0, 0.0, 0.0), "raio": 0.0780, "massa": 345},
	"coxa_l_frente": {"tipo": "pedaco", "zona": "coxa_l", "osso": "thigh.L", "centro": Vector3(0.125, 0.7017, 0.0664), "normal": Vector3(0.0995, 0.0, 0.995), "raio": 0.0800, "massa": 465},
	"coxa_l_tras": {"tipo": "pedaco", "zona": "coxa_l", "osso": "thigh.L", "centro": Vector3(0.0927, 0.6376, -0.0777), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0780, "massa": 303},
	"coxa_r_fora": {"tipo": "pedaco", "zona": "coxa_r", "osso": "thigh.R", "centro": Vector3(-0.196, 0.7724, -0.0317), "normal": Vector3(-1.0, 0.0, 0.0), "raio": 0.0780, "massa": 331},
	"coxa_r_frente": {"tipo": "pedaco", "zona": "coxa_r", "osso": "thigh.R", "centro": Vector3(-0.1297, 0.6934, 0.0659), "normal": Vector3(-0.0995, 0.0, 0.995), "raio": 0.0800, "massa": 461},
	"coxa_r_tras": {"tipo": "pedaco", "zona": "coxa_r", "osso": "thigh.R", "centro": Vector3(-0.1115, 0.6391, -0.0796), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0780, "massa": 223},
	"lombar": {"tipo": "pedaco", "zona": "tronco", "osso": "spine", "centro": Vector3(0.0061, 1.1164, -0.1412), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0850, "massa": 231},
	"mao_l": {"tipo": "membro", "zona": "mao_l", "osso": "hand.L", "centro": Vector3(0.2894, 0.9067, -0.0043), "normal": Vector3(0.0845, -0.9953, 0.0467), "raio": 0.0502, "massa": 954, "pai": "antebraco_l", "junta": Vector3(0.2799, 0.9791, -0.0094)},
	"mao_r": {"tipo": "membro", "zona": "mao_r", "osso": "hand.R", "centro": Vector3(-0.2931, 0.9079, -0.003), "normal": Vector3(-0.0967, -0.993, 0.0671), "raio": 0.0488, "massa": 983, "pai": "antebraco_r", "junta": Vector3(-0.2872, 0.9779, -0.0086)},
	"nadega_l": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(0.0458, 0.8552, -0.1103), "normal": Vector3(0.3909, -0.3041, -0.8687), "raio": 0.0780, "massa": 152},
	"nadega_r": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(-0.0546, 0.8523, -0.1068), "normal": Vector3(-0.3909, -0.3041, -0.8687), "raio": 0.0780, "massa": 119},
	"ombro_l": {"tipo": "pedaco", "zona": "tronco", "osso": "shoulder.L", "centro": Vector3(0.1439, 1.5535, -0.0158), "normal": Vector3(0.2414, 0.9656, 0.0966), "raio": 0.0650, "massa": 364},
	"ombro_r": {"tipo": "pedaco", "zona": "tronco", "osso": "shoulder.R", "centro": Vector3(-0.1443, 1.5544, -0.014), "normal": Vector3(-0.2414, 0.9656, 0.0966), "raio": 0.0650, "massa": 333},
	"panturrilha_l": {"tipo": "pedaco", "zona": "canela_l", "osso": "shin.L", "centro": Vector3(0.1439, 0.3981, -0.1156), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0660, "massa": 12},
	"panturrilha_r": {"tipo": "pedaco", "zona": "canela_r", "osso": "shin.R", "centro": Vector3(-0.141, 0.3923, -0.1046), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0660, "massa": 29},
	"peito_l": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(0.0576, 1.4125, 0.1099), "normal": Vector3(0.4104, 0.0, 0.9119), "raio": 0.0850, "massa": 672},
	"peito_r": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(-0.0677, 1.4157, 0.1115), "normal": Vector3(-0.4104, 0.0, 0.9119), "raio": 0.0850, "massa": 675},
	"quadril_l": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(0.1441, 0.9572, 0.0735), "normal": Vector3(0.8838, 0.0, 0.4679), "raio": 0.0750, "massa": 398},
	"quadril_r": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(-0.1605, 0.9414, 0.0757), "normal": Vector3(-0.8838, 0.0, 0.4679), "raio": 0.0750, "massa": 406},
}

## Metros por ciclo de cada clipe de andar (animar.py).
const PASSADA := {"andar": 0.321, "vagar": 0.693}
