extends Control

signal selected(index: int)

const PIECES = preload("res://art/pieces.svg")
const FONT = preload("res://art/ui.ttf")
const THEMES = [
	["#efe6cc","#73968b"],
	["#e6ebef","#728ba9"],
	["#f6dfc1","#ad795c"]
]
const TILE = 80
var state: Position
var flipped := false
var palette := 0
var focus := 0
var previous := Vector3i.ZERO
var targets: Array[int] = []
var moving := Vector3i.ZERO
var progress := 1.0
var tween: Tween

func index(x: int, y: int) -> int:
	var i := 21+x+y*10
	return 119-i if flipped else i

func center(i: int) -> Vector2:
	if flipped: i = 119-i
	return Vector2(i%10-0.5, floori(i/10.0)-1.5)*TILE

func _gui_input(event: InputEvent):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		selected.emit(index(floori(event.position.x/TILE),floori(event.position.y/TILE)))

static func region(piece: int) -> Rect2:
	return Rect2(240*(absi(piece)-1),0 if piece > 0 else 240,240,240)

func piece_at(piece: int, at: Vector2):
	var dest := Rect2(at-Vector2(38,38),Vector2(76,76))
	draw_texture_rect_region(PIECES,Rect2(dest.position+Vector2(0,3),dest.size),region(piece),Color(0,0,0,.19))
	draw_texture_rect_region(PIECES,dest,region(piece))

func _draw():
	if not state: return
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("243335")
	frame.border_color = Color("4a5553")
	frame.set_border_width_all(1)
	frame.set_corner_radius_all(13)
	frame.shadow_size = 16
	frame.shadow_color = Color(0,0,0,0.18)
	draw_style_box(frame,Rect2(-26,-26,692,692))
	var danger := state.king(state.side) if state.check() else 0
	for y in 8:
		for x in 8:
			var i := index(x,y)
			var at := center(i)
			var rect := Rect2(at-Vector2(40,40),Vector2(80,80))
			draw_rect(rect,Color(THEMES[palette][(x+y)%2]))
			if i == previous.x or i == previous.y: draw_rect(rect,Color(1,.83,.23,.47))
			if i == focus: draw_rect(rect,Color("e5b85f"))
			if i == danger: draw_rect(rect,Color("e77c64"))
			if i in targets:
				if state.cells[i]:
					draw_arc(at,36,0,TAU,64,Color("#b95a42"),5,true)
				else:
					draw_circle(at,10,Color(0.07,0.18,0.17,.36),true,-1,true)
			if state.cells[i] and i != moving.y:
				piece_at(state.cells[i],at)
		var tint := Color("cccec0")
		for col in [-26,640]:
			draw_string(FONT,Vector2(col,y*80+45),Position.coord(index(0,y))[1],HORIZONTAL_ALIGNMENT_CENTER,26,14,tint)
		for row in [-8,658]:
			draw_string(FONT,Vector2(y*80,row),Position.coord(index(y,0))[0],HORIZONTAL_ALIGNMENT_CENTER,80,14,tint)
	if moving.y:
		piece_at(state.cells[moving.y],center(moving.x).lerp(center(moving.y),progress))

func stop_animation():
	if tween: tween.kill()
	moving = Vector3i.ZERO
	queue_redraw()

func animate(m: Vector3i):
	stop_animation()
	moving = m
	tween = create_tween()
	tween.tween_method(update_progress,0.0,1.0,0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func(): moving = Vector3i.ZERO; queue_redraw())

func update_progress(t: float):
	progress = t
	queue_redraw()
