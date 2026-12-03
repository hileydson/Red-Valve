extends RefCounted

## Animações dos menus (pause e inventário), no jeito do Resident Evil:
## o fundo escurece, o painel cresce um pouco com um repique, os itens entram em
## cascata e a seleção dá um pulso. Tudo por Tween criado pelo DONO do menu —
## o menu roda com a árvore pausada, e o Tween herda o process_mode de quem o
## criou (PROCESS_MODE_ALWAYS nos dois menus).
##
##     const MenuAnima := preload("res://scripts/ui/menu_anima.gd")

const ENTRADA := 0.22
const CASCATA := 0.045
const SAIDA := 0.13


## Fundo aparecendo e cada bloco subindo/crescendo, um depois do outro.
## `deslocamentos` (opcional) diz de onde cada bloco vem, em pixels.
static func entrar(dono: Node, fundo: CanvasItem, blocos: Array, deslocamentos: Array = []) -> Tween:
	var ultimo: Tween = null
	if fundo != null:
		_matar(fundo)
		fundo.modulate.a = 0.0
		ultimo = dono.create_tween()
		fundo.set_meta("anima_tween", ultimo)
		ultimo.tween_property(fundo, "modulate:a", 1.0, ENTRADA * 0.8)
	for i in blocos.size():
		var c := blocos[i] as CanvasItem
		if c == null or not is_instance_valid(c):
			continue
		# um Tween por bloco, e o anterior DESTE bloco morre: uma troca de aba
		# no meio da animação de abertura não pode congelar os outros blocos
		_matar(c)
		var tw := dono.create_tween().set_parallel(true)
		c.set_meta("anima_tween", tw)
		var atraso := 0.04 + i * CASCATA
		c.modulate.a = 0.0
		tw.tween_property(c, "modulate:a", 1.0, ENTRADA).set_delay(atraso)
		ultimo = tw
		var ctrl := c as Control
		if ctrl == null:
			continue
		var de: Vector2 = deslocamentos[i] if i < deslocamentos.size() else Vector2(0, 18)
		# filho de Container: quem manda na posição é o Container (passe ZERO)
		if de == Vector2.ZERO:
			continue
		# a posição de casa fica guardada na 1ª vez: começando no meio de outra
		# animação, a posição "atual" é a do caminho e o bloco pararia fora
		if not ctrl.has_meta("anima_casa"):
			ctrl.set_meta("anima_casa", ctrl.position)
		var final: Vector2 = ctrl.get_meta("anima_casa")
		ctrl.position = final + de
		tw.tween_property(ctrl, "position", final, ENTRADA + 0.06).set_delay(atraso) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return ultimo


## Painel crescendo de 92% com um leve repique (TRANS_BACK).
static func crescer(dono: Node, painel: Control, de: float = 0.92) -> Tween:
	painel.pivot_offset = painel.size * 0.5
	painel.scale = Vector2(de, de)
	var tw := dono.create_tween()
	tw.tween_property(painel, "scale", Vector2.ONE, ENTRADA + 0.08) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tw


## Itens de uma grade/lista "pipocando" em sequência (escala 0,7 -> 1).
static func pipocar(dono: Node, itens: Array, atraso_inicial: float = 0.08, passo: float = 0.018) -> void:
	for i in itens.size():
		var c := itens[i] as Control
		if c == null:
			continue
		c.pivot_offset = c.size * 0.5
		c.scale = Vector2(0.7, 0.7)
		c.modulate.a = 0.0
		_matar(c)
		var tw := dono.create_tween().set_parallel(true)
		c.set_meta("anima_tween", tw)
		var atraso := atraso_inicial + i * passo
		tw.tween_property(c, "scale", Vector2.ONE, 0.2).set_delay(atraso) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "modulate:a", 1.0, 0.14).set_delay(atraso)


## Pulso de seleção: cresce, volta, e acende um instante.
static func pulso(dono: Node, c: Control, escala: float = 1.1) -> void:
	if c == null or not is_instance_valid(c):
		return
	c.pivot_offset = c.size * 0.5
	var tw := dono.create_tween()
	tw.tween_property(c, "scale", Vector2(escala, escala), 0.06) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE, 0.16) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var brilho := dono.create_tween()
	c.self_modulate = Color(1.6, 1.45, 1.45)
	brilho.tween_property(c, "self_modulate", Color.WHITE, 0.22)


## Tudo some junto, rápido. Devolve o Tween para quem quiser esperar o fim.
static func sair(dono: Node, itens: Array) -> Tween:
	var tw := dono.create_tween().set_parallel(true)
	for it in itens:
		var c := it as CanvasItem
		if c != null and is_instance_valid(c):
			_matar(c)
			c.set_meta("anima_tween", tw)
			tw.tween_property(c, "modulate:a", 0.0, SAIDA)
	return tw


## Mata a animação que ainda estiver rodando neste item (entrada x saída).
static func _matar(c: Object) -> void:
	if c.has_meta("anima_tween"):
		var velho = c.get_meta("anima_tween")
		if velho is Tween and (velho as Tween).is_valid():
			(velho as Tween).kill()
