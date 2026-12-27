class_name ChessMatch
extends RefCounted

var state: Position
var moves: Array[Vector3i]
var history: Array[Dictionary] = []
var keys: Array = []
var result := ""
var computer := -1 # 0 — два человека
var level := 1
var limit := 0
var clocks := {}

func _init(bot := -1, strength := 1, minutes := 0):
	computer = bot
	level = strength
	limit = minutes * 60
	clocks = {1:float(limit),-1:float(limit)}
	state = Position.load_fen()
	moves = state.legal()
	keys.append(state.key(moves))

func tick(delta: float):
	if result: return
	if limit == 0:
		clocks[state.side] += delta
	else:
		clocks[state.side] = maxf(0,clocks[state.side] - delta)
		if clocks[state.side] <= 0:
			result = "Время · победа чёрных" if state.side == 1 else "Время · победа белых"
			var lone_king := true
			for v in state.cells:
				if v != Position.EDGE and v*(-state.side) in [1,2,3,4,5]: lone_king = false
			if lone_king: result = "Время · ничья"

func play(m: Vector3i):
	if result or m not in moves: return
	var record := {"before":state,"move":m,"note":state.notation(m),
		"capture":state.captured(m),"clocks":clocks.duplicate()}
	history.append(record)
	state = state.after(m)
	moves = state.legal()
	var key := state.key(moves)
	keys.append(key)
	result = state.outcome(moves,keys.count(key))
	if state.check(): record.note += "#" if moves.is_empty() else "+"

func can_undo() -> bool:
	return not history.is_empty() and (computer == 0 or history.size() > 1 or computer != 1)

func undo():
	if not can_undo(): return
	# Против компьютера возвращаем управление человеку.
	while true:
		var record: Dictionary = history.pop_back()
		keys.pop_back()
		state = record.before
		clocks = record.clocks
		if state.side != computer or history.is_empty(): break
	moves = state.legal()
	result = ""
