class_name Opponent
extends RefCounted

const VALUE = [0,100,320,330,500,900,0]
const WIN = 100000
var deadline: int
var expired := false
var best := Vector3i.ZERO
var root_depth: int
var keys: Array

# Счёт с точки зрения того, кто сейчас ходит.
func evaluate(p: Position) -> int:
	var total := 0
	for i in range(21,99):
		var piece := p.cells[i]
		if piece == 0 or piece == Position.EDGE: continue
		var kind := absi(piece)
		var rank := floori(i / 10.0)
		var center := 14 - absi(2*(i%10)-9) - absi(2*rank-11)
		var bonus := 0
		match kind:
			Position.PAWN: bonus = (8-rank if piece > 0 else rank-3)*8 + center
			Position.KNIGHT, Position.BISHOP: bonus = center*4
			Position.KING: bonus = -center*2
		total += signi(piece)*(VALUE[kind]+bonus)
	return total*p.side

# Негамакс — запись минимакса с переменой знака оценки на каждом уровне.
# Если соперник уже может опровергнуть вариант, остаток ветви пропускаем.
func search(p: Position, depth: int, alpha: int, beta: int) -> int:
	if Time.get_ticks_msec() >= deadline:
		expired = true
		return 0
	var moves := p.legal()
	if moves.is_empty(): return -WIN-depth if p.check() else 0
	if p.halfmoves >= 100 or p.insufficient(): return 0
	var key := p.key(moves)
	if keys.count(key) >= 2: return 0
	if depth == 0: return evaluate(p)
	moves.sort_custom(func(a,b): return priority(p,a) > priority(p,b))
	if depth == root_depth and best in moves:
		moves.erase(best)
		moves.push_front(best)
	keys.append(key)
	for m in moves:
		var score := -search(p.after(m),depth-1,-beta,-alpha)
		if expired: break
		if score > alpha:
			alpha = score
			if depth == root_depth: best = m
		if alpha >= beta: break
	keys.pop_back()
	return alpha

func priority(p: Position, m: Vector3i) -> int:
	return VALUE[absi(p.captured(m))]*10 + VALUE[m.z] - absi(p.cells[m.x])

func choose(p: Position, level: int, previous_keys: Array) -> Vector3i:
	# Время ограничено. Возвращаем ход с последней полностью пройденной глубины.
	keys = previous_keys.duplicate()
	expired = false
	var moves := p.legal()
	if moves.is_empty(): return Vector3i.ZERO
	var answer: Vector3i = moves.pick_random()
	if level == 0: return answer
	deadline = Time.get_ticks_msec() + (650 if level == 1 else 1800)
	best = Vector3i.ZERO
	for depth in range(1,level+2):
		root_depth = depth
		search(p,depth,-2*WIN,2*WIN)
		if expired: break
		answer = best
	return answer
