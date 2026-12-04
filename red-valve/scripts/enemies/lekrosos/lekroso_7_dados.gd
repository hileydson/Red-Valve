## GERADO por tools/blender/lekrosos/cortar.py — nao editar a mao.
##
## As pecas removiveis do lekroso_7. Espaco do Skeleton3D (metros, frente +Z).
## pedaco: some da carne e cai uma lasca (o corpo continua andando).
## membro: o membro inteiro cai (`pai` = quem esta' acima dele).

const PECAS := {
	"antebraco_l": {"tipo": "membro", "zona": "antebraco_l", "osso": "forearm.L", "centro": Vector3(0.2386, 1.0664, -0.041), "normal": Vector3(0.1249, -0.9901, 0.0641), "raio": 0.0648, "massa": 1388, "pai": "braco_l", "junta": Vector3(0.2351, 1.1782, -0.0685)},
	"antebraco_r": {"tipo": "membro", "zona": "antebraco_r", "osso": "forearm.R", "centro": Vector3(-0.2515, 1.052, -0.0381), "normal": Vector3(-0.2003, -0.9773, 0.0692), "raio": 0.0625, "massa": 1736, "pai": "braco_r", "junta": Vector3(-0.2465, 1.1781, -0.0691)},
	"barriga": {"tipo": "pedaco", "zona": "tronco", "osso": "spine", "centro": Vector3(-0.0013, 1.1324, 0.1467), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0850, "massa": 156},
	"braco_l": {"tipo": "membro", "zona": "braco_l", "osso": "upper_arm.L", "centro": Vector3(0.2046, 1.3216, -0.0472), "normal": Vector3(0.9685, -0.144, -0.203), "raio": 0.1399, "massa": 1441, "pai": "", "junta": Vector3(0.1623, 1.3903, -0.034)},
	"braco_r": {"tipo": "membro", "zona": "braco_r", "osso": "upper_arm.R", "centro": Vector3(-0.2145, 1.3298, -0.0312), "normal": Vector3(-0.9843, -0.1503, -0.0926), "raio": 0.1535, "massa": 1678, "pai": "", "junta": Vector3(-0.1643, 1.3853, -0.0135)},
	"cabeca_nuca": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(0.0013, 1.7408, -0.1001), "normal": Vector3(0.0, 0.1483, -0.9889), "raio": 0.0600, "massa": 921},
	"cabeca_rosto_l": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(0.0509, 1.7234, 0.0793), "normal": Vector3(0.6541, 0.0503, 0.7547), "raio": 0.0500, "massa": 293},
	"cabeca_rosto_r": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(-0.0626, 1.7182, 0.093), "normal": Vector3(-0.6541, 0.0503, 0.7547), "raio": 0.0500, "massa": 291},
	"cabeca_topo": {"tipo": "pedaco", "zona": "cabeca", "osso": "head", "centro": Vector3(0.0158, 1.8614, 0.0023), "normal": Vector3(0.2357, 0.9428, -0.2357), "raio": 0.0580, "massa": 842},
	"canela_l_frente": {"tipo": "pedaco", "zona": "canela_l", "osso": "shin.L", "centro": Vector3(0.1567, 0.357, 0.0338), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0620, "massa": 185},
	"canela_r_frente": {"tipo": "pedaco", "zona": "canela_r", "osso": "shin.R", "centro": Vector3(-0.16, 0.3727, 0.0366), "normal": Vector3(0.0, 0.0, 1.0), "raio": 0.0620, "massa": 203},
	"costas_l": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(0.069, 1.4459, -0.1734), "normal": Vector3(0.4104, 0.0, -0.9119), "raio": 0.0900, "massa": 60},
	"costas_r": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(0.0766, 1.4623, 0.0875), "normal": Vector3(-0.4104, 0.0, -0.9119), "raio": 0.0900, "massa": 143},
	"coxa_l_fora": {"tipo": "pedaco", "zona": "coxa_l", "osso": "thigh.L", "centro": Vector3(0.1859, 0.7456, -0.0156), "normal": Vector3(1.0, 0.0, 0.0), "raio": 0.0780, "massa": 89},
	"coxa_l_frente": {"tipo": "pedaco", "zona": "coxa_l", "osso": "thigh.L", "centro": Vector3(0.1472, 0.69, 0.0908), "normal": Vector3(0.0995, 0.0, 0.995), "raio": 0.0800, "massa": 196},
	"coxa_l_tras": {"tipo": "pedaco", "zona": "coxa_l", "osso": "thigh.L", "centro": Vector3(0.1341, 0.6627, -0.0921), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0780, "massa": 102},
	"coxa_r_fora": {"tipo": "pedaco", "zona": "coxa_r", "osso": "thigh.R", "centro": Vector3(-0.2052, 0.7417, -0.0054), "normal": Vector3(-1.0, 0.0, 0.0), "raio": 0.0780, "massa": 88},
	"coxa_r_frente": {"tipo": "pedaco", "zona": "coxa_r", "osso": "thigh.R", "centro": Vector3(-0.1396, 0.7167, 0.0942), "normal": Vector3(-0.0995, 0.0, 0.995), "raio": 0.0800, "massa": 112},
	"coxa_r_tras": {"tipo": "pedaco", "zona": "coxa_r", "osso": "thigh.R", "centro": Vector3(-0.1025, 0.6629, -0.097), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0780, "massa": 56},
	"lombar": {"tipo": "pedaco", "zona": "tronco", "osso": "spine", "centro": Vector3(-0.0004, 1.1374, -0.1762), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0850, "massa": 80},
	"mao_l": {"tipo": "membro", "zona": "mao_l", "osso": "hand.L", "centro": Vector3(0.2966, 0.8502, 0.0075), "normal": Vector3(0.1676, -0.9673, 0.1906), "raio": 0.0539, "massa": 1712, "pai": "antebraco_l", "junta": Vector3(0.2887, 0.9514, -0.0116)},
	"mao_r": {"tipo": "membro", "zona": "mao_r", "osso": "hand.R", "centro": Vector3(-0.3001, 0.8516, 0.0069), "normal": Vector3(-0.1469, -0.9694, 0.1969), "raio": 0.0519, "massa": 1656, "pai": "antebraco_r", "junta": Vector3(-0.2813, 0.9499, -0.0108)},
	"nadega_l": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(0.0755, 0.8676, -0.1373), "normal": Vector3(0.3909, -0.3041, -0.8687), "raio": 0.0780, "massa": 155},
	"nadega_r": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(-0.0794, 0.8678, -0.1455), "normal": Vector3(-0.3909, -0.3041, -0.8687), "raio": 0.0780, "massa": 169},
	"ombro_l": {"tipo": "pedaco", "zona": "tronco", "osso": "shoulder.L", "centro": Vector3(0.1582, 1.5447, -0.0101), "normal": Vector3(0.2414, 0.9656, 0.0966), "raio": 0.0650, "massa": 291},
	"ombro_r": {"tipo": "pedaco", "zona": "tronco", "osso": "shoulder.R", "centro": Vector3(-0.1598, 1.5506, -0.0076), "normal": Vector3(-0.2414, 0.9656, 0.0966), "raio": 0.0650, "massa": 235},
	"panturrilha_l": {"tipo": "pedaco", "zona": "canela_l", "osso": "shin.L", "centro": Vector3(0.1329, 0.3758, -0.1166), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0660, "massa": 60},
	"panturrilha_r": {"tipo": "pedaco", "zona": "canela_r", "osso": "shin.R", "centro": Vector3(-0.1361, 0.3731, -0.12), "normal": Vector3(0.0, 0.0, -1.0), "raio": 0.0660, "massa": 60},
	"peito_l": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(0.0746, 1.4242, 0.1131), "normal": Vector3(0.4104, 0.0, 0.9119), "raio": 0.0850, "massa": 521},
	"peito_r": {"tipo": "pedaco", "zona": "tronco", "osso": "upper_chest", "centro": Vector3(-0.0701, 1.4332, 0.1124), "normal": Vector3(-0.4104, 0.0, 0.9119), "raio": 0.0850, "massa": 531},
	"quadril_l": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(0.1687, 0.8858, 0.0912), "normal": Vector3(0.8838, 0.0, 0.4679), "raio": 0.0750, "massa": 210},
	"quadril_r": {"tipo": "pedaco", "zona": "cintura", "osso": "hips", "centro": Vector3(-0.1825, 0.8982, 0.0961), "normal": Vector3(-0.8838, 0.0, 0.4679), "raio": 0.0750, "massa": 181},
}

## Metros por ciclo de cada clipe de andar (animar.py).
const PASSADA := {"andar": 0.324, "vagar": 0.692}
