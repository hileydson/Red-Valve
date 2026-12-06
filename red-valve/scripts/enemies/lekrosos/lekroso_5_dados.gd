## GERADO por tools/blender/lekrosos/cortar.py — nao editar a mao.
##
## As pecas removiveis do lekroso_5. Espaco do Skeleton3D (metros, frente +Z).
## pedaco: some da carne e cai uma lasca (o corpo continua andando).
## membro: o membro inteiro cai (`pai` = quem esta' acima dele).

const PECAS := {
	"antebraco_l": {"tipo": "membro", "zona": "antebraco_l", "osso": "forearm.L", "centro": Vector3(0.2473, 1.0561, -0.0123), "normal": Vector3(0.1246, -0.9893, 0.0761), "raio": 0.0613, "massa": 1244, "pai": "braco_l", "junta": Vector3(0.2438, 1.1923, -0.0393)},
	"antebraco_r": {"tipo": "membro", "zona": "antebraco_r", "osso": "forearm.R", "centro": Vector3(-0.2447, 1.0407, -0.0047), "normal": Vector3(-0.0883, -0.996, 0.0134), "raio": 0.0587, "massa": 1205, "pai": "braco_r", "junta": Vector3(-0.2432, 1.1915, -0.0374)},
	"barriga": {"tipo": "pedaco", "zona": "tronco", "osso": "spine", "centro": Vector3(0.037, 1.1397, 0.1324), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0850, "massa": 294},
	"braco_l": {"tipo": "membro", "zona": "braco_l", "osso": "upper_arm.L", "centro": Vector3(0.2127, 1.3292, -0.0222), "normal": Vector3(0.9721, -0.2235, 0.0705), "raio": 0.0765, "massa": 1434, "pai": "", "junta": Vector3(0.1947, 1.4539, 0.0032)},
	"braco_r": {"tipo": "membro", "zona": "braco_r", "osso": "upper_arm.R", "centro": Vector3(-0.2317, 1.3157, -0.0301), "normal": Vector3(-0.9363, -0.3481, 0.0471), "raio": 0.0820, "massa": 1721, "pai": "", "junta": Vector3(-0.2043, 1.473, -0.0061)},
	"cabeca_nuca": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(0.0012, 1.7454, -0.0941), "normal": Vector3(0.0, 0.1483, -0.9889), "raio": 0.0600, "massa": 117},
	"cabeca_rosto_l": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(0.0462, 1.7244, 0.1029), "normal": Vector3(0.6541, 0.0503, 0.7547), "raio": 0.0500, "massa": 94},
	"cabeca_rosto_r": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(-0.0498, 1.7265, 0.1095), "normal": Vector3(-0.6541, 0.0503, 0.7547), "raio": 0.0500, "massa": 86},
	"cabeca_topo": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(0.0229, 1.8656, 0.012), "normal": Vector3(0.2357, 0.9428, -0.2357), "raio": 0.0580, "massa": 159},
	"canela_l_frente": {"tipo": "pedaco", "zona": "canela_l", "osso": "shin.L", "centro": Vector3(0.1432, 0.387, -0.0093), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0620, "massa": 95},
	"canela_r_frente": {"tipo": "pedaco", "zona": "canela_r", "osso": "shin.R", "centro": Vector3(-0.1698, 0.3818, 0.0075), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0620, "massa": 225},
	"costas_l": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(0.0716, 1.4112, -0.1629), "normal": Vector3(0.4104, 0.0, -0.9119), "raio": 0.0900, "massa": 215},
	"costas_r": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(-0.0889, 1.4053, -0.1638), "normal": Vector3(-0.4104, 0.0, -0.9119), "raio": 0.0900, "massa": 172},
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
	"peito_l": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(0.0588, 1.4121, 0.1099), "normal": Vector3(0.4104, 0.0, 0.9119), "raio": 0.0850, "massa": 684},
	"peito_r": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(-0.0702, 1.4139, 0.1113), "normal": Vector3(-0.4104, 0.0, 0.9119), "raio": 0.0850, "massa": 703},
	"quadril_l": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(0.1335, 0.9602, 0.0847), "normal": Vector3(0.8838, 0.0, 0.4679), "raio": 0.0750, "massa": 328},
	"quadril_r": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(-0.1472, 0.9421, 0.0887), "normal": Vector3(-0.8838, 0.0, 0.4679), "raio": 0.0750, "massa": 271},
}

## Metros por ciclo de cada clipe de andar (animar.py).
const PASSADA := {"andar": 0.321, "vagar": 0.693}
