package main

import "core:math"
import rl "vendor:raylib"

SCREEN_W :: 1200
SCREEN_H :: 700
MAX_ENEMIES :: 20

Game :: struct {
	player: Player,
	enemies: [MAX_ENEMIES]Enemy,
}

// Utility
//keeps player within the range of the screen
clamp :: proc(value, low, high: f32) -> f32 {
	return math.max(low, math.min(value, high))
}

length :: proc(v: rl.Vector2) -> f32 {
	return f32(math.sqrt(f64(v.x*v.x + v.y*v.y)))
}

normalize :: proc(v: rl.Vector2) -> rl.Vector2 {
	v_length := length(v)

	if v_length <= 0.001 {
		return rl.Vector2{}
	}

	return rl.Vector2{
		v.x / v_length,
		v.y / v_length,
	}
}

// Enemy

spawn_enemy :: proc(game: ^Game) {
	for &enemy in game.enemies {
		if !enemy.alive {
			enemy = Enemy{
				position = rl.Vector2{
					f32(rl.GetRandomValue(50, SCREEN_W - 50)),
					f32(rl.GetRandomValue(50, SCREEN_H - 50)),
				},
				speed = 100,
				radius = 20,
				health = 100,
				damage = 10,
				alive = true,
			}

			return
		}
	}
}

update_enemies :: proc(game: ^Game, dt: f32) {
	for &enemy in game.enemies {
		if !enemy.alive do continue

		direction := normalize(
			game.player.position - enemy.position,
		)

		enemy.position += direction * enemy.speed * dt
	}
}

draw_enemies :: proc(game: ^Game) {
	for enemy in game.enemies {
		if !enemy.alive do continue

		rl.DrawCircleV(
			enemy.position,
			enemy.radius,
			rl.Color{244, 87, 83, 255},
		)
	}
}

// Player

update_player :: proc(game: ^Game, dt: f32) {
	move := rl.Vector2{}

	if rl.IsKeyDown(.W) do move.y -= 1
	if rl.IsKeyDown(.S) do move.y += 1
	if rl.IsKeyDown(.A) do move.x -= 1
	if rl.IsKeyDown(.D) do move.x += 1

	move = normalize(move)

	game.player.position += move * game.player.speed * dt

	// Keep player inside screen
	game.player.position.x = clamp(
		game.player.position.x,
		game.player.radius,
		f32(SCREEN_W) - game.player.radius,
	)

	game.player.position.y = clamp(
		game.player.position.y,
		game.player.radius,
		f32(SCREEN_H) - game.player.radius,
	)
}

draw_player :: proc(player: ^Player) {
	source := rl.Rectangle{
		0,
		0,
		f32(player.texture.width),
		f32(player.texture.height),
	}

	destination := rl.Rectangle{
		player.position.x,
		player.position.y,
		80,
		80,
	}

	origin := rl.Vector2{
		40,
		40,
	}

	rl.DrawTexturePro(
		player.texture,
		source,
		destination,
		origin,
		0,
		rl.WHITE,
	)
}


main :: proc() {

	rl.InitWindow(
		SCREEN_W,
		SCREEN_H,
		"Last Orbit",
	)

	defer rl.CloseWindow()

	rl.SetTargetFPS(60)

	// Title Screen

	menu_state := draw_menu()

	if menu_state != Menu_State.Playing {
		return
	}

	// Load Assets


	player_texture := rl.LoadTexture(
		"../assets/spaceship.png",
	)

	defer rl.UnloadTexture(player_texture)

	// Create Game

	game := Game{
		player = Player{
			position = rl.Vector2{
				f32(SCREEN_W) / 2,
				f32(SCREEN_H) / 2,
			},

			radius = 20,
			speed = 300,
			health = 100,

			texture = player_texture,
		},
	}

	// Spawn Initial Enemies

	for i := 0; i < 5; i += 1 {
		spawn_enemy(&game)
	}

	// Main Game Loop

	for !rl.WindowShouldClose() {
		dt := rl.GetFrameTime()


		update_player(&game, dt)
		update_enemies(&game, dt)


		rl.BeginDrawing()

		rl.ClearBackground(
			rl.Color{12, 18, 31, 255},
		)


		for x: i32 = 0; x <= SCREEN_W; x += 50 {
			rl.DrawLine(
				x,
				0,
				x,
				SCREEN_H,
				rl.Color{30, 40, 55, 255},
			)
		}

		for y: i32 = 0; y <= SCREEN_H; y += 50 {
			rl.DrawLine(
				0,
				y,
				SCREEN_W,
				y,
				rl.Color{30, 40, 55, 255},
			)
		}

		draw_enemies(&game)

		draw_player(&game.player)

		rl.DrawText(
			"WASD - Move",
			20,
			20,
			24,
			rl.RAYWHITE,
		)

		rl.DrawText(
			"Health: 100",
			20,
			50,
			20,
			rl.RAYWHITE,
		)

		rl.EndDrawing()
	}
}