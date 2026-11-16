package main
import "core:fmt"
import "core:math"
import "core:strings"
import "../data"
import rl "vendor:raylib"

// =========================================================================
// LEVEL 1 TRANSITION LINE (Preserved for seamless Level 1 progression)
// =========================================================================

LEVEL_TRANSITION_X :: f32(1120)

all_enemies_eliminated :: proc(game: ^Game) -> bool {
	for enemy in game.enemies {
		if enemy.alive do return false
	}
	return true
}

draw_level_transition_line :: proc(game: ^Game) {
	line_color := rl.Color{245, 70, 80, 180}
	if all_enemies_eliminated(game) {
		line_color = rl.Color{55, 220, 145, 255}
	}

	rl.DrawLineEx(
		rl.Vector2{LEVEL_TRANSITION_X - 5, 0},
		rl.Vector2{LEVEL_TRANSITION_X - 5, f32(SCREEN_H)},
		2,
		rl.Color{line_color.r, line_color.g, line_color.b, 55},
	)
	rl.DrawLineEx(
		rl.Vector2{LEVEL_TRANSITION_X, 0},
		rl.Vector2{LEVEL_TRANSITION_X, f32(SCREEN_H)},
		4,
		line_color,
	)
	rl.DrawLineEx(
		rl.Vector2{LEVEL_TRANSITION_X + 5, 0},
		rl.Vector2{LEVEL_TRANSITION_X + 5, f32(SCREEN_H)},
		2,
		rl.Color{line_color.r, line_color.g, line_color.b, 55},
	)
}

draw_level1_transition_sign :: proc(game: ^Game) {
	if !all_enemies_eliminated(game) do return

	sign := rl.Rectangle{930, 95, 220, 52}
	rl.DrawRectangleRec(sign, rl.Color{12, 35, 48, 240})
	rl.DrawRectangleLinesEx(sign, 2, rl.Color{65, 240, 180, 255})
	rl.DrawText("ALL CLEAR", 950, 104, 13, rl.Color{160, 220, 230, 255})
	rl.DrawText("GO RIGHT  >>>", 950, 122, 16, rl.Color{65, 255, 180, 255})
	rl.DrawCircleV(rl.Vector2{1125, 110}, 5, rl.Color{65, 255, 180, 255})
}

player_reached_level_transition :: proc(game: ^Game) -> bool {
	return all_enemies_eliminated(game) &&
		game.player.position.x + game.player.radius >= LEVEL_TRANSITION_X
}

// =========================================================================
// LEVEL 2: SURFACE RECON (Platformer Mode with Camera Moments & 2 Sectors)
// =========================================================================

LEVEL2_WORLD_WIDTH :: 2550.0
LEVEL2_SECTOR2_START_X :: 1250.0

Level2_Platform :: struct {
	rect:         rl.Rectangle,
	is_pillar:    bool,
	pillar_shaft: rl.Rectangle,
}

Level2_Enemy :: struct {
	position:      rl.Vector2,
	patrol_min_x:  f32,
	patrol_max_x:  f32,
	facing_left:   bool,
	speed:         f32,
	health:        i32,
	alive:         bool,
	fire_timer:    f32,
	fire_interval: f32,
	walk_anim:     f32,
	hit_flash:     f32,
}

level2_previous_checkpoint_clear :: proc(enemies: [12]Level2_Enemy) -> bool {
	for enemy in enemies {
		if enemy.position.x < LEVEL2_SECTOR2_START_X && enemy.alive do return false
	}
	return true
}

level2_all_enemies_eliminated :: proc(enemies: [12]Level2_Enemy) -> bool {
	for enemy in enemies {
		if enemy.alive do return false
	}
	return true
}

level2_enemy_on_player_platform :: proc(
	player_pos, enemy_pos: rl.Vector2,
	player_is_grounded: bool,
	platforms: []Level2_Platform,
) -> bool {
	if !player_is_grounded do return false

	player_feet_y := player_pos.y + 28.0
	enemy_feet_y := enemy_pos.y + 30.0
	for platform in platforms {
		if platform.is_pillar do continue
		if math.abs(player_feet_y - platform.rect.y) > 12.0 do continue
		if math.abs(enemy_feet_y - platform.rect.y) > 12.0 do continue

		player_on_platform := player_pos.x >= platform.rect.x &&
			player_pos.x <= platform.rect.x + platform.rect.width
		enemy_on_platform := enemy_pos.x >= platform.rect.x &&
			enemy_pos.x <= platform.rect.x + platform.rect.width
		if player_on_platform && enemy_on_platform do return true
	}

	return false
}

level2_player_enemy_overlap :: proc(player_pos, enemy_pos: rl.Vector2) -> bool {
	player_rect := rl.Rectangle{player_pos.x - 18, player_pos.y - 28, 36, 56}
	enemy_rect := rl.Rectangle{enemy_pos.x - 24, enemy_pos.y - 28, 48, 56}
	return rl.CheckCollisionRecs(player_rect, enemy_rect)
}

Level2_Bullet :: struct {
	position:  rl.Vector2,
	velocity:  rl.Vector2,
	damage:    i32,
	is_enemy:  bool,
	active:    bool,
	life_time: f32,
}

Level2_Particle :: struct {
	position:  rl.Vector2,
	velocity:  rl.Vector2,
	color:     rl.Color,
	size:      f32,
	life_time: f32,
	max_life:  f32,
	active:    bool,
}

Level2_Supply_Drop :: struct {
	position:    rl.Vector2,
	target_y:    f32,
	collected:   bool,
	sway_timer:  f32,
	bounce_anim: f32,
	reward:      Level2_Supply_Reward,
}

Level2_Supply_Reward :: enum {
	Ammo,
	Fuel,
	Health,
}

Level2_Shop_Item :: enum {
	Shop_Ammo,
	Shop_Fuel,
	Shop_Health,
	Shop_Laser,
}

fire_level2_shop_laser :: proc(enemies: ^[12]Level2_Enemy, line_y: f32) -> i32 {
	kills: i32 = 0
	for &enemy in enemies {
		if !enemy.alive do continue
		if math.abs(enemy.position.y - line_y) > 30.0 do continue
		enemy.alive = false
		enemy.health = 0
		kills += 1
	}
	return kills
}

create_level2_supply_drops :: proc(platforms: []Level2_Platform) -> [2]Level2_Supply_Drop {
	drops: [2]Level2_Supply_Drop
	candidates: [16]i32
	candidate_count: i32 = 0

	for platform, index in platforms {
		if platform.is_pillar do continue
		candidates[candidate_count] = i32(index)
		candidate_count += 1
	}

	selected_platforms := [2]i32{-1, -1}
	for drop_index: i32 = 0; drop_index < 2; drop_index += 1 {
		selected_index: i32 = -1
		for attempt: i32 = 0; attempt < 20; attempt += 1 {
			candidate_index := rl.GetRandomValue(0, candidate_count - 1)
			platform_index := candidates[candidate_index]
			if platform_index != selected_platforms[0] &&
				platform_index != selected_platforms[1] {
				selected_index = platform_index
				break
			}
		}

		if selected_index < 0 do selected_index = candidates[drop_index % candidate_count]
		selected_platforms[drop_index] = selected_index

		platform := platforms[selected_index]
		margin := f32(20)
		x := platform.rect.x + margin
		if platform.rect.width > margin * 2 {
			x = f32(rl.GetRandomValue(
				i32(platform.rect.x + margin),
				i32(platform.rect.x + platform.rect.width - margin),
			))
		}
		target_y := platform.rect.y - 32.0

		reward := Level2_Supply_Reward.Ammo
		switch rl.GetRandomValue(0, 2) {
		case 1:
			reward = Level2_Supply_Reward.Fuel
		case 2:
			reward = Level2_Supply_Reward.Health
		}

		drops[drop_index] = Level2_Supply_Drop{
			position = rl.Vector2{x, target_y - f32(rl.GetRandomValue(120, 240))},
			target_y = target_y,
			collected = false,
			reward = reward,
		}
	}

	return drops
}

Level2_Floating_Text :: struct {
	text:      string,
	position:  rl.Vector2,
	color:     rl.Color,
	life_time: f32,
	active:    bool,
}

Level2_Decoration_Crate :: struct {
	rect:  rl.Rectangle,
	color: rl.Color,
}

spawn_level2_particles :: proc(
	particles: ^[128]Level2_Particle,
	pos: rl.Vector2,
	count: int,
	color: rl.Color,
	speed_range: f32,
) {
	for i in 0 ..< count {
		for &p in particles {
			if !p.active {
				angle := f32(i) * (2.0 * math.PI / f32(count)) + f32(i * 17 % 10) * 0.1
				speed := speed_range * (0.4 + 0.6 * f32(i % 5) / 5.0)
				p.position = pos
				p.velocity = rl.Vector2{math.cos(angle) * speed, math.sin(angle) * speed}
				p.color = color
				p.size = 3.0 + f32(i % 4)
				p.life_time = 0.0
				p.max_life = 0.35 + 0.1 * f32(i % 3)
				p.active = true
				break
			}
		}
	}
}

// =========================================================================
// MAIN LEVEL 2 ENTRY POINT
// =========================================================================

show_level_two_animation :: proc(
	campaign: ^Campaign_State,
	spaceship_texture, player_texture, shooting_texture, environment_texture, alien_texture: rl.Texture2D,
) {
	platforms := create_level2_platforms()
	crates := create_level2_crates()

	// Generate two drops on distinct non-pillar platforms.
	supply_drops := create_level2_supply_drops(platforms[:])

	// 11 Walkable Alien Enemies (5 in Sector 1, 6 in Sector 2)
	enemies := [12]Level2_Enemy{
		// --- SECTOR 1 ---
		{position = rl.Vector2{280, 460}, patrol_min_x = 235, patrol_max_x = 335, facing_left = false, speed = 60, health = 0, alive = false, fire_timer = 1.0, fire_interval = 2.4},
		{position = rl.Vector2{390, 510}, patrol_min_x = 360, patrol_max_x = 440, facing_left = true, speed = 55, health = 20, alive = true, fire_timer = 2.0, fire_interval = 2.6},
		{position = rl.Vector2{510, 340}, patrol_min_x = 465, patrol_max_x = 555, facing_left = false, speed = 50, health = 20, alive = true, fire_timer = 0.5, fire_interval = 2.2},
		{position = rl.Vector2{645, 460}, patrol_min_x = 585, patrol_max_x = 705, facing_left = true, speed = 65, health = 20, alive = true, fire_timer = 1.5, fire_interval = 2.5},
		{position = rl.Vector2{770, 330}, patrol_min_x = 725, patrol_max_x = 815, facing_left = false, speed = 50, health = 20, alive = true, fire_timer = 0.8, fire_interval = 2.1},
		{position = rl.Vector2{880, 510}, patrol_min_x = 845, patrol_max_x = 935, facing_left = true, speed = 60, health = 20, alive = true, fire_timer = 1.8, fire_interval = 2.3},

		// --- SECTOR 2 (RIGHT SIDE) ---
		{position = rl.Vector2{1340, 460}, patrol_min_x = 1270, patrol_max_x = 1400, facing_left = false, speed = 65, health = 20, alive = true, fire_timer = 1.2, fire_interval = 2.3},
		{position = rl.Vector2{1490, 510}, patrol_min_x = 1440, patrol_max_x = 1530, facing_left = true, speed = 60, health = 20, alive = true, fire_timer = 2.1, fire_interval = 2.5},
		{position = rl.Vector2{1600, 330}, patrol_min_x = 1555, patrol_max_x = 1645, facing_left = false, speed = 50, health = 20, alive = true, fire_timer = 0.6, fire_interval = 2.0},
		{position = rl.Vector2{1820, 420}, patrol_min_x = 1740, patrol_max_x = 1900, facing_left = true, speed = 70, health = 20, alive = true, fire_timer = 1.4, fire_interval = 2.4},
		{position = rl.Vector2{2040, 510}, patrol_min_x = 1940, patrol_max_x = 2140, facing_left = false, speed = 65, health = 20, alive = true, fire_timer = 1.9, fire_interval = 2.2},
		{position = rl.Vector2{2260, 410}, patrol_min_x = 2180, patrol_max_x = 2360, facing_left = true, speed = 60, health = 20, alive = true, fire_timer = 1.0, fire_interval = 2.1},
	}

	// Player State
	player_pos := rl.Vector2{155, 410}
	checkpoint_spawn := player_pos
	player_vel := rl.Vector2{0, 0}
	player_facing_left := false
	player_is_grounded := false
	player_score: i32 = 0
	player_hit_flash: f32 = 0

	shoot_sprite_timer: f32 = 0
	shoot_cooldown: f32 = 0

	// Checkpoint Disc State: LIGHTS OFF initially!
	disc_activated := false
	disc_turn_on_timer: f32 = 0.0

	// Final Mission State
	mission_complete := false
	mission_complete_timer: f32 = 0.0
	shop_open := false
	shop_message := ""
	laser_flash_timer: f32 = 0.0

	// Bullets & Particles & Floating Text
	bullets: [64]Level2_Bullet
	particles: [128]Level2_Particle
	floating_text: Level2_Floating_Text

	total_time: f32 = 0.0
	intro_time: f32 = 0.0
	ship_landing_duration :: f32(2.4)
	player_exit_duration :: f32(1.8)
	intro_duration :: f32(4.2)

	// Camera2D System for dynamic smooth tracking
	camera := rl.Camera2D{
		offset   = rl.Vector2{f32(SCREEN_W) / 2.0, f32(SCREEN_H) / 2.0},
		target   = rl.Vector2{f32(SCREEN_W) / 2.0, f32(SCREEN_H) / 2.0},
		rotation = 0.0,
		zoom     = 1.0,
	}

	// Main Game Loop
	for !rl.WindowShouldClose() {
		dt := rl.GetFrameTime()
		if dt > 0.05 do dt = 0.05
		total_time += dt
		intro_time = math.min(intro_time + dt, intro_duration)
		intro_active := intro_time < intro_duration
		ship_landed := intro_time >= ship_landing_duration

		// Respawn only after death.
		if rl.IsKeyPressed(.R) && campaign.health <= 0 && campaign.lives > 0 {
			player_pos = checkpoint_spawn
			player_vel = rl.Vector2{0, 0}
			intro_time = intro_duration
			mission_complete = false
			mission_complete_timer = 0
			campaign.health = 100
			campaign.life_lost = false
			for &b in bullets {
				b.active = false
			}
		}

		if rl.IsKeyPressed(.ESCAPE) {
			if shop_open {
				shop_open = false
			} else {
				return
			}
		}

		if campaign.health <= 0 && !campaign.life_lost {
			campaign.lives -= 1
			campaign.life_lost = true
		}

		near_extraction_shop := player_pos.x >= 2320.0
		if near_extraction_shop && rl.IsKeyPressed(.E) && !shop_open && !mission_complete && campaign.health > 0 {
			shop_open = true
			player_vel = rl.Vector2{}
		}
		if player_pos.x >= 2420.0 && !shop_open && !mission_complete && campaign.health > 0 {
			shop_open = true
			player_vel = rl.Vector2{}
		}

		if shop_open {
			mouse := rl.GetMousePosition()
			buttons := [?]rl.Rectangle{
				{215, 285, 170, 105},
				{405, 285, 170, 105},
				{595, 285, 170, 105},
				{785, 285, 170, 105},
			}
			costs := [?]i32{50, 50, 50, 100}
			if rl.IsMouseButtonPressed(.LEFT) {
				if rl.CheckCollisionPointRec(mouse, rl.Rectangle{475, 480, 250, 38}) {
					shop_open = false
				}
				for index := 0; index < len(buttons); index += 1 {
					button := buttons[index]
					if !rl.CheckCollisionPointRec(mouse, button) do continue
					cost := costs[index]
					if player_score < cost {
						shop_message = "NOT ENOUGH SCORE"
						continue
					}

					player_score -= cost
					switch Level2_Shop_Item(index) {
					case .Shop_Ammo:
						campaign.ammo += 100
						shop_message = "+100 AMMO"
					case .Shop_Fuel:
						campaign.fuel = math.min(campaign.fuel + 100.0, 100.0)
						shop_message = "+100 FUEL"
					case .Shop_Health:
						campaign.health = math.min(campaign.health + 100, 100)
						shop_message = "+100 HEALTH"
					case .Shop_Laser:
						kills := fire_level2_shop_laser(&enemies, player_pos.y)
						player_score += kills * 10
						laser_flash_timer = 0.25
						shop_message = "LASER FIRED"
					}
					break
				}
			}
		}

		// -------------------------------------------------------------
		// PLAYER UPDATE
		// -------------------------------------------------------------
		if campaign.health > 0 && !intro_active && !shop_open && !mission_complete {
			previous_player_x := player_pos.x
			move_dir: f32 = 0.0
			if rl.IsKeyDown(.A) || rl.IsKeyDown(.LEFT) {
				move_dir -= 1.0
			}
			if rl.IsKeyDown(.D) || rl.IsKeyDown(.RIGHT) {
				move_dir += 1.0
			}

			if rl.IsKeyPressed(.A) || rl.IsKeyPressed(.LEFT) {
				player_facing_left = true
			}
			if rl.IsKeyPressed(.D) || rl.IsKeyPressed(.RIGHT) {
				player_facing_left = false
			}

			if move_dir != 0.0 && campaign.fuel > 0 {
				if (rl.IsKeyPressed(.A) || rl.IsKeyPressed(.D) ||
					rl.IsKeyPressed(.LEFT) || rl.IsKeyPressed(.RIGHT)) {
					campaign.fuel = math.max(campaign.fuel - 1.0, 0.0)
				}
				player_facing_left = move_dir < 0.0
			}

			walk_speed: f32 = 240.0
			old_x := player_pos.x
			player_pos.x += move_dir * walk_speed * dt

			// Cliff wall collision resolution: prevent walking through solid steps
			for p in platforms {
				if !p.is_pillar {
					if player_pos.y + 24.0 > p.rect.y && player_pos.y - 20.0 < p.rect.y + p.rect.height {
						if old_x + 16.0 <= p.rect.x && player_pos.x + 16.0 >= p.rect.x {
							player_pos.x = p.rect.x - 16.0
						}
						if old_x - 16.0 >= p.rect.x + p.rect.width && player_pos.x - 16.0 <= p.rect.x + p.rect.width {
							player_pos.x = p.rect.x + p.rect.width + 16.0
						}
					}
				}
			}

			// Security Barrier at x = 1230: Player cannot pass into Sector 2 until Disc lights are ON!
			if !disc_activated && player_pos.x > 1230.0 {
				player_pos.x = 1230.0
			}

			// Jumping & Jetpack
			if (rl.IsKeyPressed(.W) || rl.IsKeyPressed(.UP)) && player_is_grounded {
				player_vel.y = -490.0
				player_is_grounded = false
				spawn_level2_particles(&particles, player_pos + rl.Vector2{0, 26}, 6, rl.Color{100, 200, 255, 220}, 120)
			} else if (rl.IsKeyDown(.W) || rl.IsKeyDown(.UP)) && !player_is_grounded && campaign.fuel > 0 {
				player_vel.y -= 750.0 * dt
				if player_vel.y < -300.0 do player_vel.y = -300.0
				campaign.fuel -= 22.0 * dt
				if campaign.fuel < 0 do campaign.fuel = 0

				if int(total_time * 60) % 2 == 0 {
					spawn_level2_particles(&particles, player_pos + rl.Vector2{player_facing_left ? 12 : -12, 22}, 2, rl.Color{255, 170, 50, 230}, 70)
				}
			}

			// Gravity
			player_vel.y += 980.0 * dt
			player_half_width :: f32(18.0)
			player_half_height :: f32(28.0)
			minimum_landing_width :: f32(8.0)
			was_grounded := player_is_grounded
			old_bottom := player_pos.y + 28.0
			player_pos.y += player_vel.y * dt

			// Platform landing collision detection
			player_is_grounded = false
			player_left := player_pos.x - player_half_width
			player_right := player_pos.x + player_half_width
			new_bottom := player_pos.y + player_half_height

			best_landing_y := f32(9999.0)
			for p in platforms {
				support_left := math.max(player_left, p.rect.x)
				support_right := math.min(player_right, p.rect.x + p.rect.width)
				support_width := math.max(0.0, support_right - support_left)
				standing_on_platform := player_left >= p.rect.x &&
					player_right <= p.rect.x + p.rect.width
				falling_onto_platform := !was_grounded && support_width >= minimum_landing_width

				if standing_on_platform || falling_onto_platform {
					if old_bottom <= p.rect.y + 22.0 && new_bottom >= p.rect.y - 2.0 && player_vel.y >= 0 {
						if p.rect.y < best_landing_y {
							best_landing_y = p.rect.y
						}
					}
				}
			}

			if best_landing_y < 9000.0 {
				player_pos.y = best_landing_y - player_half_height
				player_vel.y = 0
				player_is_grounded = true
			}

			// Failsafe bottom boundary
			if player_pos.y > 540.0 - 28.0 {
				player_pos.y = 540.0 - 28.0
				player_vel.y = 0
				player_is_grounded = true
			}

			// World boundaries
			player_pos.x = clamp(player_pos.x, 24.0, LEVEL2_WORLD_WIDTH - 24.0)

			// Keep the player from moving through enemies.
			if player_vel.y >= 0 {
				for enemy in enemies {
					if enemy.alive && level2_player_enemy_overlap(player_pos, enemy.position) {
						player_pos.x = previous_player_x
						break
					}
				}
			}

			// Timers
			shoot_sprite_timer = math.max(shoot_sprite_timer - dt, 0.0)
			shoot_cooldown = math.max(shoot_cooldown - dt, 0.0)
			player_hit_flash = math.max(player_hit_flash - dt, 0.0)

			// Shooting action: SPACE or Left Click
			if (rl.IsKeyDown(.SPACE) || rl.IsMouseButtonDown(.LEFT)) && shoot_cooldown <= 0 && campaign.ammo > 0 {
				campaign.ammo -= 1
				shoot_cooldown = 0.2
				shoot_sprite_timer = 0.18

				spawn_x := player_pos.x + (player_facing_left ? -28.0 : 28.0)
				spawn_y := player_pos.y - 3.0
				bullet_speed: f32 = player_facing_left ? -650.0 : 650.0

				for &b in bullets {
					if !b.active {
						b = Level2_Bullet{
							position  = rl.Vector2{spawn_x, spawn_y},
							velocity  = rl.Vector2{bullet_speed, 0},
							damage    = 10,
							is_enemy  = false,
							active    = true,
							life_time = 0,
						}
						break
					}
				}

				spawn_level2_particles(&particles, rl.Vector2{spawn_x, spawn_y}, 5, rl.Color{100, 230, 255, 255}, 140)
			}

			// Check Supply Drops Collection
			for &drop in supply_drops {
				if !drop.collected {
					crate_rect := rl.Rectangle{drop.position.x - 16, drop.position.y, 32, 32}
					player_rect := rl.Rectangle{player_pos.x - 18, player_pos.y - 28, 36, 56}
					if rl.CheckCollisionRecs(crate_rect, player_rect) {
						drop.collected = true
						reward_text := "+100 AMMO"
						switch drop.reward {
						case .Ammo:
							campaign.ammo += 100
						case .Fuel:
							campaign.fuel = math.min(campaign.fuel + 100.0, 100.0)
							reward_text = "+100 FUEL"
						case .Health:
							campaign.health = math.min(campaign.health + 100, 100)
							reward_text = "+100 HEALTH"
						}

						floating_text = Level2_Floating_Text{
							text      = reward_text,
							position  = drop.position + rl.Vector2{-75, -20},
							color     = rl.Color{60, 240, 255, 255},
							life_time = 1.8,
							active    = true,
						}

						spawn_level2_particles(&particles, drop.position + rl.Vector2{0, 14}, 24, rl.Color{80, 220, 255, 255}, 180)
					}
				}
			}

			// -------------------------------------------------------------
			// CHECKPOINT DISC INTERACTION: LIGHTS TURN ON!
			// -------------------------------------------------------------
			if !disc_activated && level2_previous_checkpoint_clear(enemies) {
				disc_trigger := rl.Rectangle{1080, 340, 70, 95}
				player_rect := rl.Rectangle{player_pos.x - 18, player_pos.y - 28, 36, 56}
				if rl.CheckCollisionRecs(disc_trigger, player_rect) {
					disc_activated = true
					checkpoint_spawn = rl.Vector2{1115, 402}
					disc_turn_on_timer = 0.0
					// Energy burst when disc lights power on!
					spawn_level2_particles(&particles, rl.Vector2{1115, 372}, 45, rl.Color{55, 255, 215, 255}, 240)

					floating_text = Level2_Floating_Text{
						text      = "DISC LIGHTS ON! SECTOR 2 UNLOCKED!",
						position  = rl.Vector2{1000, 310},
						color     = rl.Color{65, 255, 200, 255},
						life_time = 2.5,
						active    = true,
					}
				}
			}

			// Final Extraction Checkpoint at far right (x >= 2420)
			if player_pos.x >= 2420.0 && !shop_open && level2_all_enemies_eliminated(enemies) && !mission_complete {
				mission_complete = true
				mission_complete_timer = 0.0
				spawn_level2_particles(&particles, rl.Vector2{2450, 420}, 50, rl.Color{80, 255, 160, 255}, 260)
			}
		}

		if mission_complete {
			mission_complete_timer += dt
		}

		// -------------------------------------------------------------
		// DYNAMIC CAMERA TRACKING (CAMERA MOMENTS)
		// -------------------------------------------------------------
		// Soft look-ahead in facing direction:
		cam_target_x := player_pos.x + (player_facing_left ? -80.0 : 80.0)
		cam_target_x = clamp(cam_target_x, f32(SCREEN_W) / 2.0, LEVEL2_WORLD_WIDTH - f32(SCREEN_W) / 2.0)
		camera.target.x += (cam_target_x - camera.target.x) * 5.0 * dt
		camera.target.y = f32(SCREEN_H) / 2.0

		// Supply drop vertical descent
		for &drop in supply_drops {
			if !drop.collected && drop.position.y < drop.target_y {
				drop.position.y += 45.0 * dt
			}
		}

		// Floating text update
		if floating_text.active {
			floating_text.position.y -= 25.0 * dt
			floating_text.life_time -= dt
			if floating_text.life_time <= 0 do floating_text.active = false
		}

		// -------------------------------------------------------------
		// ENEMIES UPDATE (12 Walkable Aliens)
		// -------------------------------------------------------------
		if !intro_active && !shop_open && !mission_complete {
			for &e in enemies {
			if !e.alive do continue

			e.hit_flash = math.max(e.hit_flash - dt, 0.0)
			e.walk_anim += dt * 6.0
			previous_enemy_pos := e.position

			player_on_same_platform := level2_enemy_on_player_platform(
				player_pos,
				e.position,
				player_is_grounded,
				platforms[:],
			)

			// Stop patrolling when the player is on the same platform.
			if !player_on_same_platform {
				move_step := e.speed * dt
				if e.facing_left {
					e.position.x -= move_step
					if e.position.x <= e.patrol_min_x {
						e.position.x = e.patrol_min_x
						e.facing_left = false
					}
				} else {
					e.position.x += move_step
					if e.position.x >= e.patrol_max_x {
						e.position.x = e.patrol_max_x
						e.facing_left = true
					}
				}
			}

			// Keep enemies from moving through the player.
			if level2_player_enemy_overlap(player_pos, e.position) {
				e.position = previous_enemy_pos
			}

			// Alien Shooting AI
			same_camera_screen := math.abs(player_pos.x - camera.target.x) <= f32(SCREEN_W) / 2.0 &&
				math.abs(e.position.x - camera.target.x) <= f32(SCREEN_W) / 2.0
			previous_checkpoint_clear := disc_activated || e.position.x < LEVEL2_SECTOR2_START_X
			if same_camera_screen && previous_checkpoint_clear {
				fire_interval := e.fire_interval
				if player_on_same_platform {
					fire_interval = 0.6
					if e.fire_timer > fire_interval do e.fire_timer = fire_interval
				}
				e.fire_timer -= dt
				if e.fire_timer <= 0.0 {
					e.fire_timer = fire_interval

					bullet_dir: f32 = e.facing_left ? -1.0 : 1.0
					if player_on_same_platform || math.abs(player_pos.x - e.position.x) < 550.0 {
						bullet_dir = player_pos.x < e.position.x ? -1.0 : 1.0
						e.facing_left = bullet_dir < 0.0
					}

					bullet_spawn := e.position + rl.Vector2{bullet_dir * 22.0, -4.0}
					for &b in bullets {
						if !b.active {
							b = Level2_Bullet{
								position  = bullet_spawn,
								velocity  = rl.Vector2{bullet_dir * 320.0, 0},
								damage    = 10,
								is_enemy  = true,
								active    = true,
								life_time = 0,
							}
							break
						}
					}

					spawn_level2_particles(&particles, bullet_spawn, 4, rl.Color{255, 60, 120, 240}, 100)
				}
			}
		}
		}

		// -------------------------------------------------------------
		// BULLETS UPDATE & COLLISIONS
		// -------------------------------------------------------------
		if !intro_active && !shop_open && !mission_complete {
			for &b in bullets {
			if !b.active do continue
			b.position += b.velocity * dt
			b.life_time += dt

			if b.position.x < -30 || b.position.x > LEVEL2_WORLD_WIDTH + 30 || b.life_time > 3.5 {
				b.active = false
				continue
			}

			hit_platform := false
			for p in platforms {
				if rl.CheckCollisionPointRec(b.position, p.rect) {
					hit_platform = true
					break
				}
			}
			if hit_platform {
				b.active = false
				spawn_level2_particles(
					&particles,
					b.position,
					4,
					b.is_enemy ? rl.Color{255, 70, 130, 200} : rl.Color{80, 220, 255, 200},
					80,
				)
				continue
			}

			// Player bullet vs Alien enemies
			if !b.is_enemy {
				for &e in enemies {
					if !e.alive do continue
					alien_rect := rl.Rectangle{e.position.x - 24, e.position.y - 28, 48, 56}
					if rl.CheckCollisionCircleRec(b.position, 6.0, alien_rect) {
						b.active = false
						e.health -= b.damage
						e.hit_flash = 0.15

						spawn_level2_particles(&particles, b.position, 8, rl.Color{255, 80, 160, 255}, 120)

						if e.health <= 0 {
							e.alive = false
							player_score += 10
							spawn_level2_particles(&particles, e.position, 22, rl.Color{255, 60, 140, 255}, 180)
						}
						break
					}
				}
			} else {
				// Alien bullet vs Player
				if campaign.health > 0 {
					player_rect := rl.Rectangle{player_pos.x - 18, player_pos.y - 28, 36, 56}
					if rl.CheckCollisionCircleRec(b.position, 6.0, player_rect) {
						b.active = false
						campaign.health -= b.damage
						player_hit_flash = 0.18
						if campaign.health < 0 do campaign.health = 0

						spawn_level2_particles(&particles, b.position, 10, rl.Color{255, 70, 70, 255}, 140)
					}
				}
			}
			}
		}

		// Particles Update
		laser_flash_timer = math.max(laser_flash_timer - dt, 0.0)
		for &p in particles {
			if !p.active do continue
			p.position += p.velocity * dt
			p.velocity.y += 180.0 * dt
			p.life_time += dt
			if p.life_time >= p.max_life do p.active = false
		}

		// -------------------------------------------------------------
		// DRAWING PHASE
		// -------------------------------------------------------------
		rl.BeginDrawing()

		// 1. Sky Gradient (Fixed Background)
		rl.DrawRectangleGradientV(0, 0, SCREEN_W, SCREEN_H, rl.Color{10, 6, 22, 255}, rl.Color{115, 22, 55, 255})

		// 2. Stars
		stars := [?]rl.Vector2{
			{80, 70}, {140, 110}, {220, 60}, {310, 95}, {410, 50},
			{520, 85}, {610, 45}, {710, 90}, {840, 60}, {930, 100},
			{1020, 55}, {1120, 80}, {180, 150}, {370, 140}, {570, 130},
			{890, 145}, {1070, 135},
		}
		for s, idx in stars {
			twinkle := u8(160 + int(math.sin(f64(total_time * 3.0 + f32(idx))) * 90.0))
			rl.DrawCircle(i32(s.x), i32(s.y), 1.5, rl.Color{240, 245, 255, twinkle})
		}

		// 3. Blood Moon with subtle Parallax
		moon_x := 720.0 - (camera.target.x - f32(SCREEN_W) / 2.0) * 0.08
		draw_level2_moon(moon_x, 130, 92)

		// 4. Distant shadowy soft-focus skyline with Parallax
		draw_level2_skyline(camera.target.x)

		// =============================================================
		// 2D CAMERA MODE: All World Entities Scroll Smoothly to Right
		// =============================================================
		rl.BeginMode2D(camera)

		// 5. Stepped Platforms & Pillars (covering all 2550px)
		draw_level2_platforms(platforms[:], environment_texture)

		// 6. Crates across the level
		draw_level2_crates(crates[:])

		// 7. Spaceship (Start Point 1)
		ship_y: f32 = 365
		if intro_time < ship_landing_duration {
			ship_progress := intro_time / ship_landing_duration
			ship_progress = ship_progress * ship_progress * (3 - 2 * ship_progress)
			ship_y = 150 + (365 - 150) * ship_progress
		}
		draw_level2_spaceship(spaceship_texture, 15, ship_y, ship_landed)

		// 8. Communication Disk (Checkpoint 4): Lights turn on when reached!
		draw_level2_communication_disk(1115, 372, total_time, disc_activated)

		// 9. Sector 2 Energy Barrier at x = 1240 (Locked until disc lights ON)
		draw_level2_energy_barrier(1240, total_time, disc_activated)
		draw_level2_direction_sign(1160, 285, disc_activated)

		// 10. Final Extraction Outpost Beacon (Far right at x = 2450)
		draw_level2_extraction_beacon(2450, 420, total_time)
		rl.DrawRectangle(2325, 285, 155, 125, rl.Color{25, 45, 65, 255})
		rl.DrawRectangleLines(2325, 285, 155, 125, rl.Color{80, 240, 190, 255})
		rl.DrawRectangle(2340, 305, 125, 45, rl.Color{45, 105, 105, 255})
		rl.DrawText("SHOP", 2370, 317, 24, rl.Color{180, 255, 225, 255})
		if player_pos.x >= 2280 && !shop_open && !mission_complete {
			rl.DrawText("[E] OPEN SHOP", 2300, 440, 14, rl.Color{255, 230, 120, 255})
		}

		// 11. Supply Drops (Sector 1 & Sector 2)
		draw_level2_supply_drop(&supply_drops[0], total_time, 2)
		draw_level2_supply_drop(&supply_drops[1], total_time, 3)

		// 12. Walkable Alien Enemies ("walkable-alien.png")
		for e in enemies {
			if !e.alive do continue

			wobble_y := f32(math.sin(f64(e.walk_anim))) * 2.0
			dest_pos := e.position + rl.Vector2{0, wobble_y}

			alien_source := rl.Rectangle{0, 0, f32(alien_texture.width), f32(alien_texture.height)}
			if e.facing_left do alien_source.width = -alien_source.width

			dest_rect := rl.Rectangle{dest_pos.x, dest_pos.y, 60, 60}
			tint := e.hit_flash > 0 ? rl.Color{255, 140, 140, 255} : rl.WHITE

			rl.DrawTexturePro(alien_texture, alien_source, dest_rect, rl.Vector2{30, 30}, 0, tint)

			// Mini health bar
			rl.DrawRectangle(i32(e.position.x - 16), i32(e.position.y - 36), 32, 4, rl.Color{20, 20, 30, 200})
			health_w := i32(32.0 * (f32(e.health) / 20.0))
			if health_w > 0 {
				rl.DrawRectangle(i32(e.position.x - 16), i32(e.position.y - 36), health_w, 4, rl.Color{240, 60, 110, 255})
			}
		}

		// 13. Bullets
		for b in bullets {
			if !b.active do continue
			if b.is_enemy {
				rl.DrawRectangleV(b.position - rl.Vector2{7, 3}, rl.Vector2{14, 6}, rl.Color{255, 60, 130, 255})
				rl.DrawRectangleLinesEx(rl.Rectangle{b.position.x - 7, b.position.y - 3, 14, 6}, 1, rl.Color{255, 180, 210, 255})
			} else {
				rl.DrawRectangleV(b.position - rl.Vector2{8, 3}, rl.Vector2{16, 6}, rl.Color{70, 220, 255, 255})
				rl.DrawRectangleLinesEx(rl.Rectangle{b.position.x - 8, b.position.y - 3, 16, 6}, 1, rl.WHITE)
			}
		}

		// 14. Particles
		for p in particles {
			if !p.active do continue
			alpha := u8(255.0 * (1.0 - p.life_time / p.max_life))
			p_color := rl.Color{p.color.r, p.color.g, p.color.b, alpha}
			rl.DrawCircle(i32(p.position.x), i32(p.position.y), p.size, p_color)
		}
		if laser_flash_timer > 0 {
			rl.DrawLineEx(
				rl.Vector2{player_pos.x - 1200, player_pos.y},
				rl.Vector2{player_pos.x + 1200, player_pos.y},
				6,
				rl.Color{255, 245, 180, 230},
			)
			rl.DrawLineEx(
				rl.Vector2{player_pos.x - 1200, player_pos.y},
				rl.Vector2{player_pos.x + 1200, player_pos.y},
				2,
				rl.WHITE,
			)
		}

		// 15. Player Character (Switches to player-shooting.png when firing!)
		if campaign.health > 0 && ship_landed {
			active_player_tex := player_texture
			if shoot_sprite_timer > 0 {
				active_player_tex = shooting_texture
			}

			p_source := rl.Rectangle{0, 0, f32(active_player_tex.width), f32(active_player_tex.height)}
			if player_facing_left do p_source.width = -p_source.width

			display_pos := player_pos
			if intro_active {
				progress := math.min((intro_time - ship_landing_duration) / player_exit_duration, f32(1))
				display_pos = rl.Vector2{
					65 + 95 * progress,
					325 + 85 * progress - 280 * progress * (1 - progress),
				}
			}
			p_dest := rl.Rectangle{display_pos.x, display_pos.y, 64, 64}
			p_tint := player_hit_flash > 0 ? rl.Color{255, 120, 120, 255} : rl.WHITE

			rl.DrawTexturePro(active_player_tex, p_source, p_dest, rl.Vector2{32, 32}, 0, p_tint)
		}

		// 16. Floating Pickup Text (World Coordinates)
		if floating_text.active {
			c_str := strings.clone_to_cstring(floating_text.text, context.temp_allocator)
			rl.DrawText(c_str, i32(floating_text.position.x), i32(floating_text.position.y), 18, floating_text.color)
		}

		rl.EndMode2D()

		// =============================================================
		// SCREEN SPACE HUD & OVERLAYS
		// =============================================================

		// Health Bar
		rl.DrawRectangle(20, 20, 160, 20, rl.Color{15, 22, 35, 220})
		rl.DrawRectangleLines(20, 20, 160, 20, rl.Color{45, 65, 95, 255})
		hp_ratio := math.max(0.0, f32(campaign.health) / 100.0)
		rl.DrawRectangle(22, 22, i32(156.0 * hp_ratio), 16, rl.Color{210, 50, 60, 255})
		health_str := strings.clone_to_cstring(fmt.tprintf("HEALTH: %d", campaign.health), context.temp_allocator)
		rl.DrawText(health_str, 28, 24, 14, rl.WHITE)

		// Fuel Meter
		rl.DrawRectangle(190, 20, 140, 20, rl.Color{15, 22, 35, 220})
		rl.DrawRectangleLines(190, 20, 140, 20, rl.Color{45, 65, 95, 255})
		fuel_ratio := math.max(0.0, campaign.fuel / 100.0)
		rl.DrawRectangle(192, 22, i32(136.0 * fuel_ratio), 16, rl.Color{230, 150, 30, 255})
		fuel_str := strings.clone_to_cstring(fmt.tprintf("FUEL: %d%%", i32(campaign.fuel)), context.temp_allocator)
		rl.DrawText(fuel_str, 198, 24, 14, rl.WHITE)

		// Ammo Counter
		rl.DrawRectangle(340, 20, 130, 20, rl.Color{15, 22, 35, 220})
		rl.DrawRectangleLines(340, 20, 130, 20, rl.Color{45, 65, 95, 255})
		ammo_str := strings.clone_to_cstring(fmt.tprintf("AMMO: %d", campaign.ammo), context.temp_allocator)
		rl.DrawText(ammo_str, 348, 24, 14, rl.Color{120, 200, 255, 255})
		lives_str := strings.clone_to_cstring(fmt.tprintf("LIVES: %d/3", campaign.lives), context.temp_allocator)
		rl.DrawText(lives_str, 480, 24, 14, rl.Color{255, 210, 100, 255})

		// Level Progress / Minimap Bar
		rl.DrawRectangle(480, 20, 220, 20, rl.Color{15, 22, 35, 220})
		rl.DrawRectangleLines(480, 20, 220, 20, rl.Color{45, 65, 95, 255})
		disc_marker_x: i32 = 576
		disc_marker_color := disc_activated ? rl.Color{50, 255, 180, 255} : rl.Color{255, 80, 80, 255}
		rl.DrawLine(disc_marker_x, 20, disc_marker_x, 40, disc_marker_color)
		p_bar_x := i32(480) + i32(220.0 * (player_pos.x / f32(LEVEL2_WORLD_WIDTH)))
		rl.DrawCircle(p_bar_x, 30, 4, rl.Color{60, 230, 255, 255})

		// Disc Status Indicator
		if !disc_activated {
			rl.DrawText("DISC: OFF", 715, 24, 14, rl.Color{240, 90, 100, 255})
		} else {
			rl.DrawText("DISC: ON", 715, 24, 14, rl.Color{65, 240, 180, 255})
		}

		// // Objective
		// if !disc_activated {
		// 	rl.DrawText("OBJECTIVE: Reach disc checkpoint", 830, 24, 14, rl.Color{230, 200, 90, 255})
		// } else {
		// 	rl.DrawText("OBJECTIVE: Proceed right to extraction", 830, 24, 14, rl.Color{100, 220, 255, 255})
		// }

		// Game Over Screen
		if shop_open {
			mouse := rl.GetMousePosition()
			rl.DrawRectangle(0, 0, SCREEN_W, SCREEN_H, rl.Color{5, 8, 18, 220})
			rl.DrawRectangle(170, 105, 860, 430, rl.Color{18, 28, 48, 255})
			rl.DrawRectangleLinesEx(rl.Rectangle{170, 105, 860, 430}, 3, rl.Color{70, 220, 190, 255})
			rl.DrawText("EXTRACTION SHOP", 445, 140, 32, rl.Color{90, 255, 210, 255})
			rl.DrawText("Spend enemy score before leaving Level 2", 405, 185, 18, rl.Color{190, 210, 230, 255})
			score_text := strings.clone_to_cstring(fmt.tprintf("SCORE: %d", player_score), context.temp_allocator)
			rl.DrawText(score_text, 520, 225, 22, rl.Color{255, 220, 100, 255})

			shop_buttons := [?]rl.Rectangle{
				{215, 285, 170, 105},
				{405, 285, 170, 105},
				{595, 285, 170, 105},
				{785, 285, 170, 105},
			}
			shop_labels := [?]string{"AMMO", "FUEL", "HEALTH", "LASER"}
			shop_costs := [?]i32{50, 50, 50, 100}
			for index := 0; index < len(shop_buttons); index += 1 {
				button := shop_buttons[index]
				hovered := rl.CheckCollisionPointRec(mouse, button)
				available := player_score >= shop_costs[index]
				button_color := available ? rl.Color{35, 105, 105, 255} : rl.Color{55, 60, 75, 255}
				if hovered && available do button_color = rl.Color{50, 160, 135, 255}
				rl.DrawRectangleRec(button, button_color)
				rl.DrawRectangleLinesEx(button, 2, available ? rl.Color{100, 255, 220, 255} : rl.Color{110, 120, 140, 255})
				label := strings.clone_to_cstring(shop_labels[index], context.temp_allocator)
				cost := strings.clone_to_cstring(fmt.tprintf("%d SCORE", shop_costs[index]), context.temp_allocator)
				rl.DrawText(label, i32(button.x) + 52, i32(button.y) + 28, 20, rl.WHITE)
				rl.DrawText(cost, i32(button.x) + 42, i32(button.y) + 62, 16, rl.Color{255, 220, 100, 255})
			}

			rl.DrawText("Laser instantly clears enemies in your horizontal line.", 350, 415, 16, rl.Color{210, 220, 235, 255})
			if shop_message != "" {
				message := strings.clone_to_cstring(shop_message, context.temp_allocator)
				rl.DrawText(message, (SCREEN_W - rl.MeasureText(message, 18)) / 2, 450, 18, rl.Color{255, 230, 120, 255})
			}
			rl.DrawRectangle(475, 480, 250, 38, rl.Color{45, 70, 90, 255})
			rl.DrawRectangleLines(475, 480, 250, 38, rl.Color{130, 170, 190, 255})
			rl.DrawText("ESC: LEAVE SHOP", 510, 491, 16, rl.WHITE)
		}

		if campaign.health <= 0 {
			rl.DrawRectangle(0, 0, SCREEN_W, SCREEN_H, rl.Color{10, 14, 24, 200})
			if campaign.lives <= 0 {
				message := strings.clone_to_cstring("Couldn't survive before the Last Orbit", context.temp_allocator)
				rl.DrawText(message, (SCREEN_W - rl.MeasureText(message, 28)) / 2, 280, 28, rl.Color{255, 70, 80, 255})
			} else {
				rl.DrawText("MISSION FAILED", (SCREEN_W - rl.MeasureText("MISSION FAILED", 32)) / 2, 280, 32, rl.Color{255, 70, 80, 255})
				rl.DrawText("Press [R] to Respawn", (SCREEN_W - rl.MeasureText("Press [R] to Respawn", 18)) / 2, 330, 18, rl.RAYWHITE)
			}
			rl.DrawText("Press [ESC] to Exit", (SCREEN_W - rl.MeasureText("Press [ESC] to Exit", 16)) / 2, 365, 16, rl.Color{160, 175, 200, 255})
		}

		// Final Victory Screen (when reaching Extraction Beacon)
		if mission_complete {
			banner_alpha := u8(math.min(235.0, mission_complete_timer * 300.0))
			rl.DrawRectangle(0, 220, SCREEN_W, 210, rl.Color{10, 18, 30, banner_alpha})
			rl.DrawRectangleLines(0, 220, SCREEN_W, 210, rl.Color{45, 160, 120, banner_alpha})

			rl.DrawText(
				"MISSION COMPLETE",
				(SCREEN_W - rl.MeasureText("MISSION COMPLETE", 32)) / 2,
				250,
				32,
				rl.Color{65, 240, 180, banner_alpha},
			)
			rl.DrawText(
				"Surface sector cleared. Extraction beacon reached.",
				(SCREEN_W - rl.MeasureText("Surface sector cleared. Extraction beacon reached.", 18)) / 2,
				295,
				18,
				rl.Color{200, 225, 245, banner_alpha},
			)
			score_text := strings.clone_to_cstring(fmt.tprintf("Final Score: %d   Fuel Remaining: %d%%", player_score, i32(campaign.fuel)), context.temp_allocator)
			rl.DrawText(
				score_text,
				(SCREEN_W - rl.MeasureText(score_text, 16)) / 2,
				335,
				16,
				rl.Color{230, 200, 90, banner_alpha},
			)
			rl.DrawText(
				"Press [R] to Play Again   |   Press [ESC] to Menu",
				(SCREEN_W - rl.MeasureText("Press [R] to Play Again   |   Press [ESC] to Menu", 16)) / 2,
				375,
				16,
				rl.Color{160, 180, 210, banner_alpha},
			)
		}

		rl.EndDrawing()
	}
}
