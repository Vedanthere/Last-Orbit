package main

import "core:fmt"
import "core:math"
import "core:strings"
import "../data"
import rl "vendor:raylib"

SCREEN_W :: 1200
SCREEN_H :: 700
Game :: struct {
	player:       Player,
	enemies:      [data.Enemy.Max_Enemies]Enemy,
	enemy_texture: rl.Texture2D,
	enemy_begin_texture: rl.Texture2D,
	enemy_vertical_direction: f32,
	player_bullets: [data.Player_Shooting.Max_Bullets]Player_Bullet,
	enemy_bullets: [data.Enemy.Max_Bullets]Enemy_Bullet,
	smoke:        Smoke_Effect,
	walls:        [dynamic]Wall,
}

Campaign_State :: struct {
	health:    i32,
	ammo:      i32,
	fuel:      f32,
	lives:     i32,
	score:     i32,
	life_lost: bool,
	lasers:    i32,
}
is_muted: bool = false

toggle_mute :: proc() {
	is_muted = !is_muted
	rl.SetMasterVolume(is_muted ? 0.0 : 1.0)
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

spawn_level_one_enemies :: proc(game: ^Game) {
	player_starts_left := game.player.position.x < f32(SCREEN_W) / 2
	formation_center_x := f32(SCREEN_W) * 3 / 4
	if player_starts_left {
		formation_center_x = f32(SCREEN_W) * 3 / 4
	} else {
		formation_center_x = f32(SCREEN_W) / 4
	}

	enemy_index := 0
	for row: i32 = 0; row < data.Enemy.Formation_Rows; row += 1 {
		for column: i32 = 0; column < data.Enemy.Formation_Columns; column += 1 {
			enemy := &game.enemies[enemy_index]
			enemy.position = rl.Vector2{
				formation_center_x + (f32(column) - 2) * data.Enemy.Formation_Spacing,
				f32(SCREEN_H) / 2 + (f32(row) - 2) * data.Enemy.Formation_Spacing,
			}
			enemy.speed = data.Enemy.Speed
			enemy.radius = data.Enemy.Radius
			enemy.health = data.Enemy.Health
			enemy.damage = data.Enemy.Damage
			enemy.beginner = column >= data.Enemy.Beginner_Column
			enemy.formation_column = i32(column)
			enemy.formation_row = i32(row)
			enemy.fire_timer = f32(enemy_index) * data.Enemy.Fire_Stagger
			enemy.alive = true
			enemy_index += 1
		}
	}
}

update_enemies :: proc(game: ^Game, dt: f32) {
	vertical_delta := game.enemies[0].speed * game.enemy_vertical_direction * dt
	min_y := data.Enemy.Size / 2
	max_y := f32(SCREEN_H) - data.Enemy.Size / 2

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
			data.Enemy.Size,
			data.Enemy.Size,
		}
		origin := rl.Vector2{
			data.Enemy.Size / 2,
			data.Enemy.Size / 2,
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

update_player :: proc(game: ^Game, campaign: ^Campaign_State, dt: f32) {
	turn_speed :: f32(180)
	move := rl.Vector2{}

	if rl.IsKeyPressed(.A) || rl.IsKeyPressed(.D) {
		campaign.fuel = math.max(campaign.fuel - 1.0, 0.0)
	}
	if rl.IsKeyDown(.A) && campaign.fuel > 0 do game.player.rotation -= turn_speed * dt
	if rl.IsKeyDown(.D) && campaign.fuel > 0 do game.player.rotation += turn_speed * dt

	angle := f64(game.player.rotation) * math.PI / 180.0
	forward := rl.Vector2{
		f32(math.cos(angle)),
		f32(math.sin(angle)),
	}

	if rl.IsKeyPressed(.W) || rl.IsKeyPressed(.S) {
		campaign.fuel = math.max(campaign.fuel - 1.0, 0.0)
	}
	if rl.IsKeyDown(.W) && campaign.fuel > 0 do move += forward
	if rl.IsKeyDown(.S) && campaign.fuel > 0 do move -= forward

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


shot_sound: rl.Sound

load_sound_asset :: proc(name: string) -> rl.Sound {
	candidates := [?]string{
		fmt.tprintf("assets/audio/%s", name),
		fmt.tprintf("../assets/audio/%s", name),
		fmt.tprintf("assets/%s", name),
		fmt.tprintf("../assets/%s", name),
		name,
	}

	for path in candidates {
		cstr := strings.clone_to_cstring(path, context.temp_allocator)
		if rl.FileExists(cstr) {
			return rl.LoadSound(cstr)
		}
	}

	fallback := strings.clone_to_cstring(fmt.tprintf("assets/audio/%s", name), context.temp_allocator)
	return rl.LoadSound(fallback)
}

play_shot_sound :: proc() {
	if rl.IsAudioDeviceReady() {
		rl.PlaySound(shot_sound)
	}
}

main :: proc() {

	rl.InitWindow(
		SCREEN_W,
		SCREEN_H,
		"Last Orbit",
	)
	defer rl.CloseWindow()

	rl.InitAudioDevice()
	defer rl.CloseAudioDevice()

	shot_sound = load_sound_asset("shot.wav")
	defer rl.UnloadSound(shot_sound)

	rl.SetTargetFPS(60)

	// Title Screen

	menu_state := draw_menu()

	if menu_state == Menu_State.Title {
		return
	}

	campaign := Campaign_State{
		health = data.Player.Health,
		ammo = 200,
		fuel = 100.0,
		lives = 3,
		lasers = 0,
	}

	// Load Assets

	player_texture := load_texture_asset("spaceship.png")
	level_two_player_texture := load_texture_asset("player.png")
	player_shooting_texture := load_texture_asset("player-shooting.png")
	level_environment_texture := load_texture_asset("level-environment.png")
	walkable_alien_texture := load_texture_asset("walkable-alien.png")
	vehicle_enemies_texture := load_texture_asset("vehicle-enemies.png")
	enemy_texture := load_texture_asset("alien.png")
	enemy_begin_texture := load_texture_asset("alien-begin.png")
	final_alien_texture := load_texture_asset("final-alien.png")
	defer rl.UnloadTexture(player_texture)
	defer rl.UnloadTexture(level_two_player_texture)
	defer rl.UnloadTexture(player_shooting_texture)
	defer rl.UnloadTexture(level_environment_texture)
	defer rl.UnloadTexture(walkable_alien_texture)
	defer rl.UnloadTexture(vehicle_enemies_texture)
	defer rl.UnloadTexture(enemy_texture)
	defer rl.UnloadTexture(enemy_begin_texture)
	defer rl.UnloadTexture(final_alien_texture)

	// Create Game & Generate Level 1 Walls
	walls, player_spawn := generate_level_one_walls()

	game := Game{
		player = Player{
			position = player_spawn,
			rotation = 0,
			moving   = false,
			radius   = data.Player.Radius,
			speed    = data.Player.Speed,
			health   = data.Player.Health,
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

	is_paused := false

	for !rl.WindowShouldClose() {
		dt := rl.GetFrameTime()

		if rl.IsKeyPressed(.P) && campaign.health > 0 {
			is_paused = !is_paused
		}

		if rl.IsKeyPressed(.R) && campaign.health <= 0 && campaign.lives > 0 {
			game.player.position = player_spawn
			game.player.health = data.Player.Health
			campaign.health = game.player.health
			campaign.life_lost = false
			is_paused = false
		}

		if !is_paused && campaign.health > 0 {
			game.player.health = campaign.health
			update_player(&game, &campaign, dt)
			update_player_bullets(&game, &campaign, dt)
			update_smoke(&game.smoke, &game.player, dt)
			update_enemies(&game, dt)
			update_enemy_bullets(&game, dt)
		}

		if !is_paused {
			campaign.health = game.player.health
			if game.player.health <= 0 && !campaign.life_lost {
				campaign.lives -= 1
				campaign.life_lost = true
			}

			if player_reached_level_transition(&game) {
				show_level_two_animation(
					&campaign,
					player_texture,
					level_two_player_texture,
					player_shooting_texture,
					level_environment_texture,
					walkable_alien_texture,
					vehicle_enemies_texture,
				)
				return
			}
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
		draw_player_bullets(&game)
		draw_enemy_bullets(&game)
		draw_level_transition_line(&game)
		draw_level1_transition_sign(&game)

		draw_smoke(&game.smoke)
		draw_player(&game.player)

		rl.DrawRectangle(20, 20, 160, 20, rl.Color{15, 22, 35, 220})
		rl.DrawRectangleLines(20, 20, 160, 20, rl.Color{45, 65, 95, 255})
		hp_ratio := math.max(0.0, f32(game.player.health) / 100.0)
		rl.DrawRectangle(22, 22, i32(156.0 * hp_ratio), 16, rl.Color{210, 50, 60, 255})
		health_str := strings.clone_to_cstring(fmt.tprintf("HEALTH: %d", game.player.health), context.temp_allocator)
		rl.DrawText(health_str, 28, 24, 14, rl.WHITE)

		rl.DrawRectangle(190, 20, 140, 20, rl.Color{15, 22, 35, 220})
		rl.DrawRectangleLines(190, 20, 140, 20, rl.Color{45, 65, 95, 255})
		fuel_ratio := math.max(0.0, campaign.fuel / 100.0)
		rl.DrawRectangle(192, 22, i32(136.0 * fuel_ratio), 16, rl.Color{230, 150, 30, 255})
		fuel_str := strings.clone_to_cstring(fmt.tprintf("FUEL: %d%%", i32(campaign.fuel)), context.temp_allocator)
		rl.DrawText(fuel_str, 198, 24, 14, rl.WHITE)

		rl.DrawRectangle(340, 20, 120, 20, rl.Color{15, 22, 35, 220})
		rl.DrawRectangleLines(340, 20, 120, 20, rl.Color{45, 65, 95, 255})
		ammo_str := strings.clone_to_cstring(fmt.tprintf("AMMO: %d", campaign.ammo), context.temp_allocator)
		rl.DrawText(ammo_str, 348, 24, 14, rl.Color{120, 200, 255, 255})

		lives_str := strings.clone_to_cstring(fmt.tprintf("LIVES: %d/3", campaign.lives), context.temp_allocator)
		rl.DrawText(lives_str, 470, 24, 14, rl.Color{255, 210, 100, 255})

		rl.DrawRectangle(570, 20, 180, 20, rl.Color{15, 22, 35, 220})
		rl.DrawRectangleLines(570, 20, 180, 20, rl.Color{45, 65, 95, 255})
		score_str := strings.clone_to_cstring(fmt.tprintf("SCORE: %d", campaign.score), context.temp_allocator)
		rl.DrawText(score_str, 578, 24, 14, rl.Color{255, 220, 100, 255})
		if campaign.health <= 0 {
			message := strings.clone_to_cstring("Couldn't survive before the Last Orbit", context.temp_allocator)
			rl.DrawRectangle(0, 0, SCREEN_W, SCREEN_H, rl.Color{10, 14, 24, 200})
			if campaign.lives <= 0 {
				rl.DrawText(message, (SCREEN_W - rl.MeasureText(message, 28)) / 2, 300, 28, rl.Color{255, 70, 80, 255})
			} else {
				rl.DrawText("MISSION FAILED", (SCREEN_W - rl.MeasureText("MISSION FAILED", 32)) / 2, 280, 32, rl.Color{255, 70, 80, 255})
				rl.DrawText("Press [R] to Respawn", (SCREEN_W - rl.MeasureText("Press [R] to Respawn", 18)) / 2, 325, 18, rl.RAYWHITE)
			}
			rl.DrawText("Press [ESC] to Exit", (SCREEN_W - rl.MeasureText("Press [ESC] to Exit", 16)) / 2, 350, 16, rl.RAYWHITE)
		}

		if is_paused {
			draw_pause_screen(&is_paused)
		}

		rl.EndDrawing()
	}
}