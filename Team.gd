class_name Team
extends RefCounted

const PLAYER: int = 1
const ENEMY: int = 2

const PLAYER_COLOR: Color = Color(0.22, 0.58, 0.95)
const ENEMY_COLOR: Color = Color(0.9, 0.27, 0.24)

static func color_of(team: int) -> Color:
	return PLAYER_COLOR if team == PLAYER else ENEMY_COLOR
