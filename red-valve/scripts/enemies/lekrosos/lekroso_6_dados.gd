## GERADO por tools/blender/lekrosos/cortar.py — nao editar a mao.
##
## As pecas removiveis do lekroso_6. Espaco do Skeleton3D (metros, frente +Z).
## pedaco: some da carne e cai uma lasca (o corpo continua andando).
## membro: o membro inteiro cai (`pai` = quem esta' acima dele).

const PECAS := {
	"antebraco_l": {"tipo": "membro", "zona": "antebraco_l", "osso": "forearm.L", "centro": Vector3(0.2708, 1.0581, -0.0169), "normal": Vector3(0.1859, -0.9821, -0.0315), "raio": 0.0756, "massa": 1209, "pai": "braco_l", "junta": Vector3(0.2654, 1.1845, -0.0201)},
	"antebraco_r": {"tipo": "membro", "zona": "antebraco_r", "osso": "forearm.R", "centro": Vector3(-0.2748, 1.0631, -0.0171), "normal": Vector3(-0.1527, -0.987, 0.0511), "raio": 0.0748, "massa": 1192, "pai": "braco_r", "junta": Vector3(-0.2704, 1.1854, -0.0365)},
	"barriga": {"tipo": "pedaco", "zona": "tronco", "osso": "spine", "centro": Vector3(0.0162, 1.1145, 0.1715), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0850, "massa": 285},
	"braco_l": {"tipo": "membro", "zona": "braco_l", "osso": "upper_arm.L", "centro": Vector3(0.2457, 1.3268, -0.0405), "normal": Vector3(0.9798, -0.1398, -0.143), "raio": 0.1592, "massa": 2036, "pai": "", "junta": Vector3(0.1941, 1.3799, -0.0242)},
	"braco_r": {"tipo": "membro", "zona": "braco_r", "osso": "upper_arm.R", "centro": Vector3(-0.2504, 1.3275, -0.0347), "normal": Vector3(-0.9876, -0.1302, -0.0878), "raio": 0.1749, "massa": 2210, "pai": "", "junta": Vector3(-0.1877, 1.3715, -0.006)},
	"cabeca_nuca": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(-0.0029, 1.7508, -0.0604), "normal": Vector3(0.0, 0.1483, -0.9889), "raio": 0.0600, "massa": 524},
	"cabeca_rosto_l": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(0.0722, 1.7341, 0.1137), "normal": Vector3(0.6541, 0.0503, 0.7547), "raio": 0.0500, "massa": 197},
	"cabeca_rosto_r": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(-0.075, 1.7294, 0.1124), "normal": Vector3(-0.6541, 0.0503, 0.7547), "raio": 0.0500, "massa": 211},
	"cabeca_topo": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(0.0054, 1.8591, 0.0423), "normal": Vector3(0.2357, 0.9428, -0.2357), "raio": 0.0580, "massa": 552},
	"canela_l_frente": {"tipo": "pedaco", "zona": "canela_l", "osso": "shin.L", "centro": Vector3(0.1748, 0.3527, 0.0375), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0620, "massa": 166},
	"canela_r_frente": {"tipo": "pedaco", "zona": "canela_r", "osso": "shin.R", "centro": Vector3(-0.1632, 0.367, 0.0419), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0620, "massa": 323},
	"costas_l": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(0.0696, 1.4792, -0.1706), "normal": Vector3(0.4104, 0.0, -0.9119), "raio": 0.0900, "massa": 111},
	"costas_r": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(-0.0761, 1.4846, -0.1708), "normal": Vector3(-0.4104, 0.0, -0.9119), "raio": 0.0900, "massa": 86},
	"coxa_l_fora": {"tipo": "pedaco", "zona": "coxa_l", "osso": "thigh.L", "centro": Vector3(0.2148, 0.7348, -0.0093), "normal": Vector3(1.0, 0.0, 0.0), "raio": 0.0780, "massa": 165},
	"coxa_l_frente": {"tipo": "pedaco", "zona": "coxa_l", "osso": "thigh.L", "centro": Vector3(0.1553, 0.7172, 0.1045), "normal": Vector3(0.0995, 0.0, 0.995), "raio": 0.0800, "massa": 371},
	"coxa_l_tras": {"tipo": "pedaco", "zona": "coxa_l", "osso": "thigh.L", "centro": Vector3(0.1358, 0.6774, -0.0964), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0780, "massa": 86},
	"coxa_r_fora": {"tipo": "pedaco", "zona": "coxa_r", "osso": "thigh.R", "centro": Vector3(-0.2193, 0.7501, 0.0016), "normal": Vector3(-1.0, 0.0, 0.0), "raio": 0.0780, "massa": 247},
	"coxa_r_frente": {"tipo": "pedaco", "zona": "coxa_r", "osso": "thigh.R", "centro": Vector3(-0.1437, 0.7011, 0.104), "normal": Vector3(-0.0995, 0.0, 0.995), "raio": 0.0800, "massa": 310},
	"coxa_r_tras": {"tipo": "pedaco", "zona": "coxa_r", "osso": "thigh.R", "centro": Vector3(-0.1304, 0.6738, -0.0967), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0780, "massa": 97},
	"lombar": {"tipo": "pedaco", "zona": "tronco", "osso": "spine", "centro": Vector3(-0.0092, 1.1246, -0.1952), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0850, "massa": 30},
	"mao_l": {"tipo": "membro", "zona": "mao_l", "osso": "hand.L", "centro": Vector3(0.3069, 0.8692, 0.0062), "normal": Vector3(0.026, -0.991, 0.1312), "raio": 0.0471, "massa": 1207, "pai": "antebraco_l", "junta": Vector3(0.2998, 0.9631, -0.0052)},
	"mao_r": {"tipo": "membro", "zona": "mao_r", "osso": "hand.R", "centro": Vector3(-0.311, 0.8687, 0.0064), "normal": Vector3(-0.0108, -0.994, 0.1092), "raio": 0.0454, "massa": 1168, "pai": "antebraco_r", "junta": Vector3(-0.3115, 0.9647, -0.0063)},
	"nadega_l": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(0.0562, 0.8871, -0.1368), "normal": Vector3(0.3909, -0.3041, -0.8687), "raio": 0.0780, "massa": 150},
	"nadega_r": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(-0.0531, 0.8658, -0.13), "normal": Vector3(-0.3909, -0.3041, -0.8687), "raio": 0.0780, "massa": 88},
	"ombro_l": {"tipo": "pedaco", "zona": "tronco", "osso": "shoulder.L", "centro": Vector3(0.1589, 1.5822, 0.0245), "normal": Vector3(0.2414, 0.9656, 0.0966), "raio": 0.0650, "massa": 208},
	"ombro_r": {"tipo": "pedaco", "zona": "tronco", "osso": "shoulder.R", "centro": Vector3(-0.1611, 1.5872, 0.0201), "normal": Vector3(-0.2414, 0.9656, 0.0966), "raio": 0.0650, "massa": 201},
	"panturrilha_l": {"tipo": "pedaco", "zona": "canela_l", "osso": "shin.L", "centro": Vector3(0.1551, 0.3673, -0.1202), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0660, "massa": 37},
	"panturrilha_r": {"tipo": "pedaco", "zona": "canela_r", "osso": "shin.R", "centro": Vector3(-0.1433, 0.3697, -0.1207), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0660, "massa": 40},
	"peito_l": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(0.0633, 1.4317, 0.156), "normal": Vector3(0.4104, 0.0, 0.9119), "raio": 0.0850, "massa": 626},
	"peito_r": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(-0.0791, 1.4278, 0.1583), "normal": Vector3(-0.4104, 0.0, 0.9119), "raio": 0.0850, "massa": 534},
	"quadril_l": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(0.1697, 0.9295, 0.101), "normal": Vector3(0.8838, 0.0, 0.4679), "raio": 0.0750, "massa": 404},
	"quadril_r": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(-0.1759, 0.9217, 0.099), "normal": Vector3(-0.8838, 0.0, 0.4679), "raio": 0.0750, "massa": 433},
}

## Metros por ciclo de cada clipe de andar (animar.py).
const PASSADA := {"andar": 0.320, "vagar": 0.684}
