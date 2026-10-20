package main

import "core:fmt"
import "core:math"
import "core:strings"
import rl "vendor:raylib"

SCREEN_W :: 1200
SCREEN_H :: 700
MAX_ENEMIES :: 25
ENEMY_SIZE :: f32(50)
ENEMY_FORMATION_SPACING :: f32(65)

Game :: struct {
	player:       Player,
	enemies:      [MAX_ENEMIES]Enemy,
	enemy_texture: rl.Texture2D,
	enemy_begin_texture: rl.Texture2D,
	enemy_vertical_direction: f32,
	enemy_bullets: [MAX_ENEMY_BULLETS]Enemy_Bullet,
	smoke:        Smoke_Effect,
	walls:        [dynamic]Wall,
}

load_texture_asset :: proc(name: string) -> rl.Texture2D {
	candidates := [?]string{
		fmt.tprintf("assets/%s", name),
		fmt.tprintf("../assets/%s", name),
		name,
	}

	for path in candidates {
		cstr := strings.clone_to_cstring(path, context.temp_allocator)
		if rl.FileExists(cstr) {
			return rl.LoadTexture(cstr)
		}
	}

	fallback := strings.clone_to_cstring(fmt.tprintf("../assets/%s", name), context.temp_allocator)
	return rl.LoadTexture(fallback)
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

spawn_level_one_enemies :: proc(game: ^Game) {
	player_starts_left := game.player.position.x < f32(SCREEN_W) / 2
	formation_center_x := f32(SCREEN_W) * 3 / 4
	if player_starts_left {
		formation_center_x = f32(SCREEN_W) * 3 / 4
	} else {
		formation_center_x = f32(SCREEN_W) / 4
	}

	enemy_index := 0
	for row := 0; row < 5; row += 1 {
		for column := 0; column < 5; column += 1 {
			enemy := &game.enemies[enemy_index]
			enemy.position = rl.Vector2{
				formation_center_x + (f32(column) - 2) * ENEMY_FORMATION_SPACING,
				f32(SCREEN_H) / 2 + (f32(row) - 2) * ENEMY_FORMATION_SPACING,
			}
			enemy.speed = 100
			enemy.radius = 20
			enemy.health = 100
			enemy.damage = 10
			enemy.beginner = column >= 2
			enemy.formation_column = i32(column)
			enemy.fire_timer = f32(enemy_index) * 0.04
			enemy.alive = true
			enemy_index += 1
		}
	}
}

update_enemies :: proc(game: ^Game, dt: f32) {
	vertical_delta := game.enemies[0].speed * game.enemy_vertical_direction * dt
	min_y := ENEMY_SIZE / 2
	max_y := f32(SCREEN_H) - ENEMY_SIZE / 2

	for &enemy in game.enemies {
		if !enemy.alive do continue
		enemy.position.y += vertical_delta
	}

	hit_boundary := false
	for &enemy in game.enemies {
		if !enemy.alive do continue
		if enemy.position.y < min_y {
			enemy.position.y = min_y
			hit_boundary = true
		} else if enemy.position.y > max_y {
			enemy.position.y = max_y
			hit_boundary = true
		}
	}

	if hit_boundary {
		game.enemy_vertical_direction *= -1
	}
}

draw_enemies :: proc(game: ^Game) {
	for enemy in game.enemies {
		if !enemy.alive do continue

		texture := game.enemy_texture
		if enemy.beginner {
			texture = game.enemy_begin_texture
		}

		source := rl.Rectangle{
			0,
			0,
			f32(texture.width),
			f32(texture.height),
		}
		destination := rl.Rectangle{
			enemy.position.x,
			enemy.position.y,
			ENEMY_SIZE,
			ENEMY_SIZE,
		}
		origin := rl.Vector2{
			ENEMY_SIZE / 2,
			ENEMY_SIZE / 2,
		}

		rl.DrawTexturePro(
			texture,
			source,
			destination,
			origin,
			0,
			rl.WHITE,
		)
	}
}

// Player

update_player :: proc(game: ^Game, dt: f32) {
	turn_speed :: f32(180)
	move := rl.Vector2{}

	if rl.IsKeyDown(.A) do game.player.rotation -= turn_speed * dt
	if rl.IsKeyDown(.D) do game.player.rotation += turn_speed * dt

	angle := f64(game.player.rotation) * math.PI / 180.0
	forward := rl.Vector2{
		f32(math.cos(angle)),
		f32(math.sin(angle)),
	}

	if rl.IsKeyDown(.W) do move += forward
	if rl.IsKeyDown(.S) do move -= forward

	game.player.moving = length(move) > 0
	move = normalize(move)

	// Move X and resolve wall collisions
	game.player.position.x += move.x * game.player.speed * dt
	resolve_wall_collisions(&game.player.position, game.player.radius, game.walls[:])

	// Move Y and resolve wall collisions
	game.player.position.y += move.y * game.player.speed * dt
	resolve_wall_collisions(&game.player.position, game.player.radius, game.walls[:])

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
		player.rotation,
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

	player_texture := load_texture_asset("spaceship.png")
	enemy_texture := load_texture_asset("alien.png")
	enemy_begin_texture := load_texture_asset("alien-begin.png")
	defer rl.UnloadTexture(player_texture)
	defer rl.UnloadTexture(enemy_texture)
	defer rl.UnloadTexture(enemy_begin_texture)

	// Create Game & Load Walls (from walls.txt)

	walls, player_spawn, _ := load_walls_from_file("walls.txt")

	game := Game{
		player = Player{
			position = player_spawn,
			rotation = 0,
			moving   = false,
			radius   = 20,
			speed    = 300,
			health   = 100,
			texture  = player_texture,
		},
		enemy_texture = enemy_texture,
		enemy_begin_texture = enemy_begin_texture,
		enemy_vertical_direction = 1,
		walls = walls,
	}
	defer delete(game.walls)

	// Spawn Enemies

	spawn_level_one_enemies(&game)

	// Main Game Loop

	for !rl.WindowShouldClose() {
		dt := rl.GetFrameTime()

		update_player(&game, dt)
		update_smoke(&game.smoke, &game.player, dt)
		update_enemies(&game, dt)
		update_enemy_bullets(&game, dt)

		if player_reached_level_door(&game) {
			show_level_two_placeholder()
			return
		}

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

		draw_walls(game.walls[:])
		draw_enemies(&game)
		draw_enemy_bullets(&game)
		draw_level_door(&game)

		draw_smoke(&game.smoke)
		draw_player(&game.player)

		rl.DrawText(
			"WASD - Move",
			20,
			20,
			24,
			rl.RAYWHITE,
		)

		health_text := strings.clone_to_cstring(
			fmt.tprintf("Health: %d", game.player.health),
			context.temp_allocator,
		)
		rl.DrawText(
			health_text,
			20,
			50,
			20,
			rl.RAYWHITE,
		)

		rl.EndDrawing()
	}
}