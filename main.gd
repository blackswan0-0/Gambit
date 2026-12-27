extends Control

const Sounds = preload("res://sound.gd")
const Dialogs = preload("res://dialogs.gd")
@onready var board = $Board
@onready var sidebar = $Sidebar
@onready var overlay = $Overlay
@onready var sounds := [Sounds.knock(710), Sounds.knock(388), Sounds.knock(1020)]

var game: ChessMatch
var status: Label
var indicator: Panel
var history_panel: Panel
var undo_button: Button
var sound_button: Button
var sound_on := true
var clocks := {}
var pending := Vector3i.ZERO

# Фоновый поток получает только снимок позиции. Интерфейс меняет главный поток.
var worker := Thread.new()
var opponent := Opponent.new()
var generation := 0
var thinking_for := -1
var earliest := 0
var reply := Vector3i.ZERO

func _ready():
	# Окно должно помещаться и на небольшом экране ноутбука.
	if DisplayServer.get_name() != "headless" and not get_window().is_embedded():
		var area := DisplayServer.screen_get_usable_rect(get_window().current_screen)
		if area.size.y < 815 or area.size.x < 1120:
			var scale_factor := minf((area.size.y-56)/840.0,(area.size.x-30)/1220.0)
			get_window().size = Vector2i(Vector2(1220,840)*scale_factor)
			get_window().position = area.position + (area.size-get_window().size)/2
	overlay.start_game.connect(start_game)
	overlay.promotion.connect(promote)
	overlay.dismissed.connect(deselect)
	build_sidebar()
	start_game(-1,1,0)

func build_sidebar():
	UI.image(sidebar,preload("res://art/icon.svg"),0,33,60,60)
	UI.label(sidebar,"Гамбит",72,33,190,60,36,UI.TEXT,false,true)
	sound_button = UI.button(sidebar,"",276,40,46,46,toggle_sound,"sound")
	sound_button.tooltip_text = "Звук"
	UI.button(sidebar,"",332,40,46,46,change_palette,"theme").tooltip_text = "Цвет доски"
	var pane := UI.panel(sidebar,0,124,378,506,UI.PANEL,16,UI.LINE)
	indicator = UI.panel(pane,24,32,18,18,UI.TEXT,9)
	status = UI.label(pane,"",56,14,305,54,22)
	UI.panel(pane,22,82,334,1,UI.LINE,0)
	UI.image(pane,UI.icon("history"),24,105,21,21,UI.GOLD)
	UI.label(pane,"История ходов",56,95,280,40,18,UI.DIM)
	history_panel = UI.panel(pane,12,149,354,343,Color.TRANSPARENT)
	undo_button = UI.button(sidebar,"Отменить",0,650,181,54,undo,"undo")
	undo_button.tooltip_text = "Вернуть ход (Ctrl+Z)"
	UI.button(sidebar,"Развернуть",193,650,185,54,flip,"flip")
	UI.button(sidebar,"Новая партия",0,720,378,64,func(): overlay.new_game(game),"plus",true,21)

func toggle_sound():
	sound_on = not sound_on
	sound_button.icon = UI.icon("sound" if sound_on else "mute")
	if sound_on: play_sound(0)

func play_sound(n: int):
	if sound_on:
		$Sound.stream = sounds[n]
		$Sound.play()

func change_palette():
	board.palette = (board.palette+1) % board.THEMES.size()
	board.queue_redraw()

func flip():
	board.flipped = not board.flipped
	board.stop_animation()
	draw_players()

func draw_players():
	UI.clear($Players)
	for side in [1,-1]:
		var y := 13 if (side == 1) == board.flipped else 779
		var active: bool = side == game.state.side and game.result.is_empty()
		var person := "Белые" if side == 1 else "Чёрные"
		if game.computer: person = "Компьютер" if side == game.computer else "Вы"
		var avatar := UI.panel($Players,53,y,48,48,Color("e8dfc8") if side < 0 else UI.SOFT,10)
		UI.image(avatar,UI.piece(6*side),3,3,42,42)
		var title := UI.label($Players,person,114,y,0,48,20,UI.TEXT)
		var x := 128 + title.get_minimum_size().x
		if side == game.computer:
			UI.label($Players,Dialogs.LEVELS[game.level],x,y+2,0,46,16,UI.DIM)
			x += 90
		var taken := []
		for record in game.history:
			if record.capture*side < 0: taken.append(absi(record.capture))
		taken.sort()
		if taken.size():
			var strip := UI.panel($Players,x,y+9,15*taken.size()+16,30,Color("9eafa6") if side == 1 else UI.SOFT,7)
			for k in taken.size():
				UI.image(strip,UI.piece(-side*taken[k]),3+15*k,2,26,26)
		var clock := UI.panel($Players,607,y+3,132,42,UI.SOFT,10,UI.GOLD if active else UI.SOFT)
		var color := UI.GOLD if active else UI.DIM
		UI.image(clock,UI.icon("clock"),12,11,20,20,color)
		clocks[side] = UI.label(clock,"",36,0,88,42,20,color,true)
		clock.tooltip_text = "Время на обдумывание" if game.limit else "Потрачено времени · без лимита"
	show_time()

func show_time():
	for side in [1,-1]:
		var t := ceili(game.clocks[side]) if game.limit else floori(game.clocks[side])
		clocks[side].text = "%02d:%02d" % [floori(t/60.0),t%60]

func draw_history():
	UI.clear(history_panel)
	if game.history.is_empty():
		UI.image(history_panel,preload("res://art/empty.svg"),77,35,200,150)
		UI.label(history_panel,"Первый ход за белыми",0,195,354,36,19,UI.TEXT,true)
		UI.label(history_panel,"Выберите фигуру, затем клетку",0,237,354,30,15,UI.DIM,true)
		return
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UI.place(history_panel,scroll,0,0,354,343)
	var rows := VBoxContainer.new()
	scroll.add_child(rows)
	rows.add_theme_constant_override("separation",2)
	for row in ceili(game.history.size()/2.0):
		var line := UI.panel(rows,0,0,334,40,UI.SOFT if row%2 == 0 else Color.TRANSPARENT,7)
		line.custom_minimum_size = Vector2(334,40)
		UI.label(line,str(row+1)+".",4,0,50,40,15,UI.DIM,true)
		for col in 2:
			var i := row*2+col
			if i >= game.history.size(): break
			var last := i == game.history.size()-1
			UI.label(line,game.history[i].note,60+col*134,0,130,40,17,UI.GOLD if last else UI.TEXT,true)
	scroll.set_deferred("scroll_vertical",999999)

func start_game(bot: int, level: int, minutes: int):
	game = ChessMatch.new(bot,level,minutes)
	board.flipped = bot == 1
	overlay.close()
	refresh()

func refresh():
	generation += 1
	reply = Vector3i.ZERO
	earliest = Time.get_ticks_msec()+420
	board.stop_animation()
	board.state = game.state
	board.previous = game.history.back().move if game.history else Vector3i.ZERO
	deselect()
	undo_button.disabled = not game.can_undo()
	var white := game.state.side == 1
	indicator.add_theme_stylebox_override("panel",UI.box(UI.TEXT if white else Color("10191b"),9,UI.DIM))
	status.text = "Ход белых" if white else "Ход чёрных"
	if game.state.side == game.computer: status.text = "Компьютер думает…"
	if game.state.check():
		status.text = "Шах! Компьютер думает…" if game.state.side == game.computer else "Шах! " + status.text
	if game.result:
		status.text = game.result
		overlay.finished(game)
	draw_players()
	draw_history()

func deselect():
	board.focus = 0
	board.targets.clear()
	board.queue_redraw()

func select_square(i: int):
	if overlay.visible or game.result or game.computer == game.state.side: return
	if i in board.targets:
		for m in game.moves:
			if m.x == board.focus and m.y == i:
				if m.z:
					pending = m
					overlay.promote(game.state.side)
				else: play(m)
				return
	var old: int = board.focus
	deselect()
	if old == i or game.state.cells[i]*game.state.side <= 0: return
	board.focus = i
	for m in game.moves:
		if m.x == i: board.targets.append(m.y)

func promote(kind: int):
	pending.z = kind
	overlay.close()
	play(pending)

func play(m: Vector3i):
	var capture := game.state.captured(m)
	game.play(m)
	refresh()
	board.animate(m)
	play_sound(2 if game.state.check() else (1 if capture else 0))

func undo():
	if not game.can_undo(): return
	game.undo()
	refresh()

func _unhandled_key_input(event: InputEvent):
	if not event.is_pressed() or event.is_echo(): return
	if event.keycode == KEY_ESCAPE:
		if overlay.visible: overlay.close()
		else: deselect()
	elif not overlay.visible and event.keycode == KEY_Z and event.ctrl_pressed:
		undo()

func _process(delta: float):
	if worker.is_started() and not worker.is_alive():
		var move = worker.wait_to_finish()
		if thinking_for == generation: reply = move
	if game.result or overlay.mode == "new": return
	game.tick(delta)
	show_time()
	if game.result:
		refresh()
		return
	if game.state.side != game.computer: return
	if reply != Vector3i.ZERO:
		if Time.get_ticks_msec() >= earliest: play(reply)
	elif not worker.is_started():
		thinking_for = generation
		worker.start(opponent.choose.bind(game.state,game.level,game.keys.slice(0,-1)))

func _exit_tree():
	if worker.is_started(): worker.wait_to_finish()
