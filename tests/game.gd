extends SceneTree

var game_ui
var failures := 0

func _initialize():
	run.call_deferred()

func expect(ok: bool, name: String):
	if not ok:
		failures += 1
		printerr("FAIL ",name)
	else: print("OK ",name)

func click(x: int,y: int):
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.pressed = pressed
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = Vector2(x,y)
		root.push_input(event,true)

func move(code: String):
	game_ui.select_square(Position.square(code))
	game_ui.select_square(Position.square(code.substr(2)))

func run():
	game_ui = load("res://main.tscn").instantiate()
	root.add_child(game_ui)
	await process_frame
	# Посылаем события в систему ввода Godot в координатах сцены.
	click(436,620)
	expect(game_ui.board.focus == 85 and 65 in game_ui.board.targets,"click e2")
	click(436,460)
	await create_timer(1.3).timeout
	expect(game_ui.game.history.size() == 2,"medium AI responded")
	click(874,681)
	expect(game_ui.game.history.is_empty(),"undo full turn")
	click(966,752)
	await process_frame
	expect(game_ui.overlay.visible,"new game menu")
	click(436,620)
	expect(game_ui.board.focus == 0,"modal blocks board")
	click(720,269)
	click(610,652)
	await process_frame
	expect(game_ui.game.computer == 0 and not game_ui.overlay.visible,"local mode")
	for code in ["f2f3","e7e5","g2g4","d8h4"]: move(code)
	expect(game_ui.overlay.mode == "end" and game_ui.game.result.begins_with("Мат"),"mate overlay")
	game_ui.overlay.close()
	game_ui.undo()
	expect(game_ui.game.history.size() == 3 and not game_ui.game.result,"undo mate")
	game_ui.start_game(0,0,3)
	for n in 2:
		for code in ["g1f3","g8f6","f3g1","f6g8"]: move(code)
	expect(game_ui.game.result.contains("повторение"),"repetition")
	game_ui.start_game(0,0,3)
	game_ui.game.tick(181)
	expect(game_ui.game.result.contains("Время"),"timeout")
	game_ui.start_game(0,0,0)
	var match_data: ChessMatch = game_ui.game
	match_data.state = Position.load_fen("4k3/P7/8/8/8/8/8/4K3 w - - 0 1")
	match_data.moves = match_data.state.legal()
	game_ui.refresh()
	move("a7a8")
	expect(game_ui.overlay.mode == "promotion","promotion dialog")
	await process_frame
	click(435,448)
	expect(match_data.state.cells[21] == 5,"promote to queen")
	game_ui.start_game(-1,2,0)
	move("e2e4")
	await process_frame
	await process_frame
	game_ui.start_game(0,0,0)
	await create_timer(2.1).timeout
	expect(game_ui.game.history.is_empty(),"discard outdated AI result")
	var p := Position.load_fen("7k/8/5KQ1/8/8/8/8/8 w - - 0 1")
	for strength in [0,1,2]:
		var m := Opponent.new().choose(p,strength,[])
		expect(m in p.legal(),"AI level "+str(strength))
		if strength > 0:
			var next := p.after(m)
			expect(next.check() and next.legal().is_empty(),"mate in one")
	game_ui.start_game(1,0,0)
	await create_timer(.65).timeout
	expect(game_ui.game.history.size()==1 and not game_ui.game.can_undo() and game_ui.board.flipped,"play black")
	quit(failures)
