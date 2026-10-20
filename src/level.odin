package main

import rl "vendor:raylib"

LEVEL_DOOR :: rl.Rectangle{1120, 300, 40, 100}

all_enemies_eliminated :: proc(game: ^Game) -> bool {
	for enemy in game.enemies {
		if enemy.alive do return false
	}
	return true
}

draw_level_door :: proc(game: ^Game) {
	door_color := rl.Color{190, 55, 55, 255}
	if all_enemies_eliminated(game) {
		door_color = rl.Color{55, 220, 145, 255}
	}

	tunnel := rl.Rectangle{
		LEVEL_DOOR.x - 18,
		LEVEL_DOOR.y - 18,
		LEVEL_DOOR.width + 36,
		LEVEL_DOOR.height + 36,
	}
	inner_tunnel := rl.Rectangle{
		tunnel.x + 10,
		tunnel.y + 10,
		tunnel.width - 20,
		tunnel.height - 20,
	}
	entrance := rl.Rectangle{
		LEVEL_DOOR.x + 5,
		LEVEL_DOOR.y + 5,
		LEVEL_DOOR.width - 10,
		LEVEL_DOOR.height - 10,
	}

	rl.DrawRectangleRec(tunnel, rl.Color{18, 25, 40, 255})
	rl.DrawRectangleLinesEx(tunnel, 4, rl.Color{65, 90, 125, 255})
	rl.DrawRectangleLinesEx(inner_tunnel, 3, door_color)
	rl.DrawRectangleRec(entrance, rl.Color{4, 8, 18, 255})
	rl.DrawRectangleLinesEx(entrance, 2, door_color)

	for offset: f32 = 12; offset <= 42; offset += 12 {
		glow := rl.Color{door_color.r, door_color.g, door_color.b, 150}
		rl.DrawLineEx(
			rl.Vector2{entrance.x + offset / 2, entrance.y + 4},
			rl.Vector2{entrance.x + entrance.width - offset / 2, entrance.y + 4},
			2,
			glow,
		)
		rl.DrawLineEx(
			rl.Vector2{entrance.x + offset / 2, entrance.y + entrance.height - 4},
			rl.Vector2{entrance.x + entrance.width - offset / 2, entrance.y + entrance.height - 4},
			2,
			glow,
		)
	}

	rl.DrawCircle(
		i32(LEVEL_DOOR.x + LEVEL_DOOR.width / 2),
		i32(LEVEL_DOOR.y + LEVEL_DOOR.height / 2),
		6,
		rl.Color{230, 240, 255, 255},
	)
}

player_reached_level_door :: proc(game: ^Game) -> bool {
	return all_enemies_eliminated(game) &&
		rl.CheckCollisionCircleRec(game.player.position, game.player.radius, LEVEL_DOOR)
}

show_level_two_placeholder :: proc() {
	for !rl.WindowShouldClose() {
		rl.BeginDrawing()
		rl.ClearBackground(rl.Color{8, 12, 24, 255})

		title :: "LEVEL 2"
		title_size :: i32(72)
		rl.DrawText(
			title,
			(SCREEN_W - rl.MeasureText(title, title_size)) / 2,
			220,
			title_size,
			rl.RAYWHITE,
		)

		message :: "New level coming soon"
		message_size :: i32(28)
		rl.DrawText(
			message,
			(SCREEN_W - rl.MeasureText(message, message_size)) / 2,
			330,
			message_size,
			rl.Color{160, 170, 190, 255},
		)

		rl.EndDrawing()
	}
}
