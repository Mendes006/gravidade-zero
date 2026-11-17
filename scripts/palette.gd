extends RefCounted
## Paleta de cores do Gravidade Zero.
##
## Cada cor tem uma função fixa em todo o jogo (consistência):
##   CYAN   -> interface, interativos e o jogador
##   GREEN  -> oxigênio, sucesso, saída liberada
##   RED    -> perigo (laser, drone, radiação, erro)
##   YELLOW -> objetivo atual, energia, atenção
##   PURPLE -> código de escape / itens raros
##   ORANGE -> gravidade e reator

const BG := Color("#040714")
const BG_DEEP := Color("#02030a")
const HULL := Color("#0b1326")
const FLOOR := Color("#121c33")
const FLOOR_ALT := Color("#17243f")
const FLOOR_LINE := Color(0.25, 0.5, 0.72, 0.14)
const WALL := Color("#c9e4f7")
const WALL_SHADE := Color("#6f93b5")
const PANEL := Color(0.015, 0.03, 0.075, 0.94)
const PANEL_SOFT := Color(0.015, 0.03, 0.075, 0.78)
const METAL := Color("#25344f")
const METAL_LIGHT := Color("#8fb3df")
const METAL_DARK := Color("#07101e")

const CYAN := Color("#28d7ff")
const CYAN_DARK := Color("#06455d")
const CYAN_SOFT := Color("#9de9ff")
const GREEN := Color("#3be07a")
const RED := Color("#ff3b63")
const RED_SOFT := Color("#ff9aac")
const YELLOW := Color("#ffd84a")
const PURPLE := Color("#b97aff")
const ORANGE := Color("#ff9a4d")

const TEXT := Color("#f2f7ff")
const TEXT_SOFT := Color("#c4d6f0")
const TEXT_DIM := Color("#7f9bbd")
const INACTIVE := Color("#526174")


static func alpha(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)
