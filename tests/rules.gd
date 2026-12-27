extends SceneTree

var failed := 0

func expect(actual, expected, what: String):
	if actual != expected:
		printerr("FAIL ",what," ",actual," != ",expected)
		failed += 1
	else:
		print("OK ",what," ",expected)

func perft(p: Position, depth: int) -> int:
	var moves := p.legal()
	if depth == 1: return moves.size()
	var n := 0
	for m in moves: n += perft(p.after(m),depth-1)
	return n

func _init():
	var start := Position.load_fen()
	for depth in [1,2,3]:
		expect(perft(start,depth),[0,20,400,8902][depth],"start perft "+str(depth))
	var kiwi := Position.load_fen("r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1")
	expect(perft(kiwi,2),2039,"castling perft")
	var end := Position.load_fen("8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1")
	expect(perft(end,3),2812,"rook endgame perft")
	var p := start
	for code in ["f2f3","e7e5","g2g4","d8h4"]:
		var m := Vector3i(Position.square(code),Position.square(code.substr(2)),0)
		expect(m in p.legal(),true,code)
		p = p.after(m)
	expect(p.outcome(p.legal(),1),"Мат · победа чёрных","mate")
	p = Position.load_fen("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1")
	expect(p.outcome(p.legal(),1),"Пат · ничья","stalemate")
	p = Position.load_fen("4k3/P7/8/8/8/8/8/4K3 w - - 0 1")
	expect(p.legal().filter(func(m): return m.z != 0).size(),4,"promotion")
	p = Position.load_fen("k3r3/8/8/3pP3/8/8/8/4K3 w - d6 0 1")
	expect(Vector3i(55,44,0) in p.legal(),false,"pinned en passant")
	p = Position.load_fen("k7/8/8/3pP3/8/8/8/4K3 w - d6 0 1")
	expect(p.after(Vector3i(55,44,0)).cells[54],0,"en passant")
	expect(start.outcome(start.legal(),3),"Ничья · повторение","3 occurrences")
	quit(failed)
