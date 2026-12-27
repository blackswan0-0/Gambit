extends Control

signal start_game(computer: int, level: int, minutes: int)
signal promotion(kind: int)
signal dismissed

const LEVELS = ["Лёгкий","Средний","Сложный"]
const TIMES = [0,3,5,10]
var settings := {}
var groups := {}
var dialog: Panel
var mode := ""

func close():
	visible = false
	mode = ""
	UI.clear(self)
	dismissed.emit()

func open(title: String, height: int, name_id: String):
	UI.clear(self)
	mode = name_id
	show()
	UI.panel(self,0,0,1220,840,Color(0.025,0.053,0.07,.8),0)
	dialog = UI.panel(self,350,(840-height)/2.0,520,height,UI.PANEL,20,UI.LINE)
	UI.label(dialog,title,32,21,390,48,27,UI.TEXT,false,true)
	UI.button(dialog,"",446,26,42,42,close,"close")

func pick(key: String, index: int):
	settings[key] = index
	for group in groups:
		for i in groups[group].size():
			var b: Button = groups[group][i]
			b.disabled = settings.mode == 1 and group in ["level","color"]
			UI.paint(b,i == settings[group])

func choices(title: String, key: String, options: Array, y: int):
	UI.label(dialog,title,32,y,440,26,16,UI.DIM)
	var w := 464.0/options.size()
	groups[key] = []
	for i in options.size():
		var b := UI.button(dialog,options[i],32+i*w,y+34,w-8,46,pick.bind(key,i),"",false,16)
		groups[key].append(b)

func new_game(game: ChessMatch):
	open("Новая партия",558,"new")
	settings = {"mode":int(game.computer == 0),"level":game.level,
		"color":int(game.computer == 1),"time":TIMES.find(int(game.limit/60.0))}
	groups.clear()
	choices("Соперник","mode",["Компьютер","Вдвоём за доской"],88)
	choices("Сложность","level",LEVELS,187)
	choices("Ваш цвет","color",["Белые","Чёрные","Случайно"],286)
	choices("Время на игрока","time",["Без лимита","3 мин","5 мин","10 мин"],385)
	pick("mode",settings.mode)
	UI.button(dialog,"Начать партию",32,486,456,48,confirm,"",true,19)

func confirm():
	var bot := 0
	if settings.mode == 0: bot = [-1,1,[-1,1].pick_random()][settings.color]
	# При старте контроллер заменит состояние и закроет окно.
	start_game.emit(bot,settings.level,TIMES[settings.time])

func promote(side: int):
	open("Превращение пешки",210,"promotion")
	for i in 4:
		var kind := 5-i
		var b := UI.button(dialog,"",32+i*116,86,106,96,promotion.emit.bind(kind))
		b.icon = UI.piece(kind*side)
		b.add_theme_constant_override("icon_max_width",76)
		b.tooltip_text = ["Ферзь","Ладья","Слон","Конь"][i]
		for key in ["icon_normal_color","icon_hover_color","icon_pressed_color"]:
			b.add_theme_color_override(key,Color.WHITE)
		if side < 0:
			b.add_theme_stylebox_override("normal",UI.box(Color("a9c0b8")))
			b.add_theme_stylebox_override("hover",UI.box(UI.GOLD))
			b.add_theme_stylebox_override("pressed",UI.box(UI.GOLD.darkened(.12)))

func finished(game: ChessMatch):
	open("Партия окончена",224,"end")
	UI.label(dialog,game.result,32,78,456,42,23,UI.GOLD)
	UI.button(dialog,"К доске",32,147,182,50,close)
	UI.button(dialog,"Новая партия",226,147,262,50,new_game.bind(game),"plus",true)
