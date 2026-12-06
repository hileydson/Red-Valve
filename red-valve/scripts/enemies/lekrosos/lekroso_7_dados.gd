## GERADO por tools/blender/lekrosos/cortar.py — nao editar a mao.
##
## As pecas removiveis do lekroso_7. Espaco do Skeleton3D (metros, frente +Z).
## pedaco: some da carne e cai uma lasca (o corpo continua andando).
## membro: o membro inteiro cai (`pai` = quem esta' acima dele).

const PECAS := {
	"antebraco_l": {"tipo": "membro", "zona": "antebraco_l", "osso": "forearm.L", "centro": Vector3(0.2478, 1.0632, -0.0397), "normal": Vector3(0.1213, -0.991, 0.0563), "raio": 0.0640, "massa": 1203, "pai": "braco_l", "junta": Vector3(0.2378, 1.1792, -0.0672)},
	"antebraco_r": {"tipo": "membro", "zona": "antebraco_r", "osso": "forearm.R", "centro": Vector3(-0.2518, 1.0407, -0.0333), "normal": Vector3(-0.2002, -0.9791, 0.0349), "raio": 0.0651, "massa": 1760, "pai": "braco_r", "junta": Vector3(-0.2456, 1.1772, -0.0665)},
	"barriga": {"tipo": "pedaco", "zona": "tronco", "osso": "spine", "centro": Vector3(-0.0013, 1.1324, 0.1467), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0850, "massa": 156},
	"braco_l": {"tipo": "membro", "zona": "braco_l", "osso": "upper_arm.L", "centro": Vector3(0.2205, 1.3221, -0.0409), "normal": Vector3(0.7901, -0.5935, -0.1536), "raio": 0.0566, "massa": 1042, "pai": "", "junta": Vector3(0.1943, 1.4848, -0.0183)},
	"braco_r": {"tipo": "membro", "zona": "braco_r", "osso": "upper_arm.R", "centro": Vector3(-0.2296, 1.3287, -0.0426), "normal": Vector3(-0.7291, -0.6717, -0.1312), "raio": 0.0533, "massa": 1339, "pai": "", "junta": Vector3(-0.2053, 1.4987, -0.0123)},
	"cabeca_nuca": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(0.0013, 1.7408, -0.1001), "normal": Vector3(0.0, 0.1483, -0.9889), "raio": 0.0600, "massa": 921},
	"cabeca_rosto_l": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(0.0509, 1.7234, 0.0793), "normal": Vector3(0.6541, 0.0503, 0.7547), "raio": 0.0500, "massa": 293},
	"cabeca_rosto_r": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(-0.0626, 1.7182, 0.093), "normal": Vector3(-0.6541, 0.0503, 0.7547), "raio": 0.0500, "massa": 291},
	"cabeca_topo": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(0.0158, 1.8614, 0.0023), "normal": Vector3(0.2357, 0.9428, -0.2357), "raio": 0.0580, "massa": 842},
	"canela_l_frente": {"tipo": "pedaco", "zona": "canela_l", "osso": "shin.L", "centro": Vector3(0.1567, 0.357, 0.0338), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0620, "massa": 185},
	"canela_r_frente": {"tipo": "pedaco", "zona": "canela_r", "osso": "shin.R", "centro": Vector3(-0.16, 0.3727, 0.0366), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0620, "massa": 203},
	"costas_l": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(0.0836, 1.4299, -0.1735), "normal": Vector3(0.4104, 0.0, -0.9119), "raio": 0.0900, "massa": 98},
	"costas_r": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(-0.0836, 1.4447, -0.1736), "normal": Vector3(-0.4104, 0.0, -0.9119), "raio": 0.0900, "massa": 56},
	"coxa_l_fora": {"tipo": "pedaco", "zona": "coxa_l", "osso": "thigh.L", "centro": Vector3(0.1859, 0.7456, -0.0156), "normal": Vector3(1.0, 0.0, 0.0), "raio": 0.0780, "massa": 89},
	"coxa_l_frente": {"tipo": "pedaco", "zona": "coxa_l", "osso": "thigh.L", "centro": Vector3(0.1472, 0.69, 0.0908), "normal": Vector3(0.0995, 0.0, 0.995), "raio": 0.0800, "massa": 196},
	"coxa_l_tras": {"tipo": "pedaco", "zona": "coxa_l", "osso": "thigh.L", "centro": Vector3(0.1341, 0.6627, -0.0921), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0780, "massa": 102},
	"coxa_r_fora": {"tipo": "pedaco", "zona": "coxa_r", "osso": "thigh.R", "centro": Vector3(-0.2042, 0.7464, -0.0063), "normal": Vector3(-1.0, 0.0, 0.0), "raio": 0.0780, "massa": 88},
	"coxa_r_frente": {"tipo": "pedaco", "zona": "coxa_r", "osso": "thigh.R", "centro": Vector3(-0.1396, 0.7167, 0.0942), "normal": Vector3(-0.0995, 0.0, 0.995), "raio": 0.0800, "massa": 112},
	"coxa_r_tras": {"tipo": "pedaco", "zona": "coxa_r", "osso": "thigh.R", "centro": Vector3(-0.1025, 0.6629, -0.097), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0780, "massa": 56},
	"lombar": {"tipo": "pedaco", "zona": "tronco", "osso": "spine", "centro": Vector3(-0.0004, 1.1374, -0.1762), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0850, "massa": 80},
	"mao_l": {"tipo": "membro", "zona": "mao_l", "osso": "hand.L", "centro": Vector3(0.2912, 0.8523, 0.0091), "normal": Vector3(0.2841, -0.9576, 0.0476), "raio": 0.0571, "massa": 1810, "pai": "antebraco_l", "junta": Vector3(0.2702, 0.9451, -0.0032)},
	"mao_r": {"tipo": "membro", "zona": "mao_r", "osso": "hand.R", "centro": Vector3(-0.2904, 0.854, 0.0093), "normal": Vector3(-0.7127, -0.6891, 0.1311), "raio": 0.0666, "massa": 1845, "pai": "antebraco_r", "junta": Vector3(-0.2552, 0.9252, 0.0006)},
	"nadega_l": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(0.0755, 0.8676, -0.1373), "normal": Vector3(0.3909, -0.3041, -0.8687), "raio": 0.0780, "massa": 155},
	"nadega_r": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(-0.0794, 0.8678, -0.1455), "normal": Vector3(-0.3909, -0.3041, -0.8687), "raio": 0.0780, "massa": 169},
	"ombro_l": {"tipo": "pedaco", "zona": "tronco", "osso": "shoulder.L", "centro": Vector3(0.1582, 1.5447, -0.0101), "normal": Vector3(0.2414, 0.9656, 0.0966), "raio": 0.0650, "massa": 291},
	"ombro_r": {"tipo": "pedaco", "zona": "tronco", "osso": "shoulder.R", "centro": Vector3(-0.1598, 1.5506, -0.0076), "normal": Vector3(-0.2414, 0.9656, 0.0966), "raio": 0.0650, "massa": 235},
	"panturrilha_l": {"tipo": "pedaco", "zona": "canela_l", "osso": "shin.L", "centro": Vector3(0.1329, 0.3758, -0.1166), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0660, "massa": 60},
	"panturrilha_r": {"tipo": "pedaco", "zona": "canela_r", "osso": "shin.R", "centro": Vector3(-0.1361, 0.3731, -0.12), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0660, "massa": 60},
	"peito_l": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(0.0746, 1.4242, 0.1131), "normal": Vector3(0.4104, 0.0, 0.9119), "raio": 0.0850, "massa": 521},
	"peito_r": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(-0.0719, 1.432, 0.1123), "normal": Vector3(-0.4104, 0.0, 0.9119), "raio": 0.0850, "massa": 552},
	"quadril_l": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(0.163, 0.8826, 0.0967), "normal": Vector3(0.8838, 0.0, 0.4679), "raio": 0.0750, "massa": 189},
	"quadril_r": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(-0.1692, 0.9018, 0.1098), "normal": Vector3(-0.8838, 0.0, 0.4679), "raio": 0.0750, "massa": 121},
}

## Metros por ciclo de cada clipe de andar (animar.py).
const PASSADA := {"andar": 0.324, "vagar": 0.692}
