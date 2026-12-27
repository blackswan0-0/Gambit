class_name Position
extends RefCounted

# Номер клетки = 10 * строка + столбец. Вокруг доски две строки и
# по одному столбцу границы. Даже прыжок коня не выходит из массива.
const EDGE = 9
const PAWN = 1
const KNIGHT = 2
const BISHOP = 3
const ROOK = 4
const QUEEN = 5
const KING = 6
const DIAGONALS = [-11,-9,9,11]
const LINES = [-10,-1,1,10]
const AROUND = [-11,-10,-9,-1,1,9,10,11]
const JUMPS = [-21,-19,-12,-8,8,12,19,21]
const STEPS = [[],[],JUMPS,DIAGONALS,LINES,AROUND,AROUND]
const RIGHTS = {91:2, 95:3, 98:1, 21:8, 25:12, 28:4}
const START = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

# Положительные числа — белые, отрицательные — чёрные.
var cells := PackedInt32Array()
var side := 1
var rights := 0
var ep := 0
var halfmoves := 0
var white_king := 95
var black_king := 25

static func square(s: String) -> int:
	return (10 - int(s[1])) * 10 + "abcdefgh".find(s[0]) + 1

static func coord(i: int) -> String:
	return "abcdefgh"[i % 10 - 1] + str(10 - floori(i / 10.0))

# FEN позволяет задать любую тестовую позицию одной строкой.
static func load_fen(fen: String = START) -> Position:
	var p := Position.new()
	p.cells.resize(120)
	p.cells.fill(EDGE)
	var fields := fen.split(" ")
	var i := 21
	for c in fields[0]:
		if c == "/":
			i += 2
		elif c.is_valid_int():
			for n in int(c):
				p.cells[i] = 0
				i += 1
		else:
			p.cells[i] = " pnbrqk".find(c.to_lower()) * (1 if c == c.to_upper() else -1)
			if c == "K": p.white_king = i
			if c == "k": p.black_king = i
			i += 1
	p.side = 1 if fields[1] == "w" else -1
	for n in 4:
		if "KQkq"[n] in fields[2]: p.rights |= 1 << n
	if fields[3] != "-": p.ep = square(fields[3])
	p.halfmoves = int(fields[4])
	return p

func king(color: int) -> int:
	return white_king if color == 1 else black_king

# Ищем нападающих от поля-цели в обратном направлении.
func attacked(i: int, by: int) -> bool:
	if cells[i + by*10 - 1] == by or cells[i + by*10 + 1] == by:
		return true
	for d in JUMPS:
		if cells[i+d] == by*KNIGHT: return true
	for d in AROUND:
		var j: int = i+d
		if cells[j] == by*KING: return true
		while cells[j] == 0: j += d
		var slider := BISHOP if d in DIAGONALS else ROOK
		if cells[j] == by*QUEEN or cells[j] == by*slider: return true
	return false

func check() -> bool:
	return attacked(king(side), -side)

# Ход — тройка (откуда, куда, тип при превращении).
func pawn_move(result: Array, i: int, j: int) -> void:
	if j < 30 or j > 90:
		for kind in [QUEEN, ROOK, BISHOP, KNIGHT]:
			result.append(Vector3i(i,j,kind))
	else:
		result.append(Vector3i(i,j,0))

func candidates() -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	for i in range(21,99):
		var kind := cells[i]*side
		if kind <= 0 or kind == EDGE: continue
		if kind == PAWN:
			var j := i-side*10
			if cells[j] == 0:
				pawn_move(result,i,j)
				var start := (i >= 81 if side == 1 else i <= 38)
				if start and cells[j-side*10] == 0:
					pawn_move(result,i,j-side*10)
			for dest in [j-1,j+1]:
				if cells[dest] != EDGE and (cells[dest]*side < 0 or dest == ep):
					pawn_move(result,i,dest)
			continue
		for d in STEPS[kind]:
			var j: int = i+d
			while cells[j] != EDGE and cells[j]*side <= 0:
				result.append(Vector3i(i,j,0))
				if cells[j] != 0 or kind == KING or kind == KNIGHT: break
				j += d
		if kind == KING and rights and not check():
			for d in [-1,1]:
				var corner: int = i + (3 if d == 1 else -4)
				if not (rights & RIGHTS.get(corner,0)) or cells[corner] != side*ROOK: continue
				if cells[i+d] or cells[i+2*d] or (d == -1 and cells[i-3]): continue
				if not attacked(i+d,-side):
					result.append(Vector3i(i,i+2*d,0))
	return result

func captured(m: Vector3i) -> int:
	if m.y == ep and absi(cells[m.x]) == PAWN: return -side
	return cells[m.y]

# Создаём независимую позицию. Старую сохраняем для отмены и поиска.
func after(m: Vector3i) -> Position:
	var p := Position.new()
	p.cells = cells.duplicate()
	var kind := absi(cells[m.x])
	p.cells[m.x] = 0
	p.cells[m.y] = m.z*side if m.z else cells[m.x]
	p.side = -side
	p.white_king = white_king
	p.black_king = black_king
	p.rights = rights & ~(RIGHTS.get(m.x,0) | RIGHTS.get(m.y,0))
	if kind == KING:
		if side == 1: p.white_king = m.y
		else: p.black_king = m.y
		if absi(m.x-m.y) == 2:
			var d := signi(m.y-m.x)
			p.cells[m.y-d] = ROOK*side
			p.cells[m.x + (3 if d == 1 else -4)] = 0
	elif kind == PAWN:
		if m.y == ep: p.cells[ep+10*side] = 0
		if absi(m.x-m.y) == 20: p.ep = m.x-side*10
	if kind != PAWN and cells[m.y] == 0:
		p.halfmoves = halfmoves+1
	return p

func legal() -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	for m in candidates():
		var p := after(m)
		if not p.attacked(p.king(side),-side):
			result.append(m)
	return result

# При повторении важно только действительно доступное взятие на проходе.
func key(moves: Array) -> String:
	var available := 0
	if ep:
		for m in moves:
			if m.y == ep and absi(cells[m.x]) == PAWN: available = ep
	return str(cells,side,":",rights,":",available)

func insufficient() -> bool:
	var knights := 0
	var colors := 0
	for i in range(21,99):
		match absi(cells[i]):
			PAWN, ROOK, QUEEN: return false
			KNIGHT: knights += 1
			BISHOP: colors |= 1 << ((floori(i/10.0) + i) % 2)
	return (colors == 0 and knights <= 1) or (knights == 0 and colors != 3)

func outcome(moves: Array, repeats: int) -> String:
	if moves.is_empty():
		if not check(): return "Пат · ничья"
		return "Мат · победа чёрных" if side == 1 else "Мат · победа белых"
	if insufficient(): return "Ничья · мало фигур"
	if repeats >= 3: return "Ничья · повторение"
	if halfmoves >= 100: return "Ничья · 50 ходов"
	return ""

func notation(m: Vector3i) -> String:
	var kind := absi(cells[m.x])
	if kind == KING and absi(m.x-m.y) == 2:
		return "O-O" if m.x < m.y else "O-O-O"
	var change := "=" + "  NBRQ"[m.z] if m.z else ""
	return ("  NBRQK"[kind].strip_edges() + coord(m.x)
		+ ("×" if captured(m) else "–") + coord(m.y) + change)
