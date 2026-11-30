package main
import "core:fmt"
import "core:math"
import "core:os"
import "core:strconv"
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
	sign := rl.Rectangle{930, 95, 220, 52}
	if all_enemies_eliminated(game) {
		rl.DrawRectangleRec(sign, rl.Color{12, 35, 48, 240})
		rl.DrawRectangleLinesEx(sign, 2, rl.Color{65, 240, 180, 255})
		rl.DrawText("ALL CLEAR", 950, 104, 13, rl.Color{160, 220, 230, 255})
		rl.DrawText("GO RIGHT  >>>", 950, 122, 16, rl.Color{65, 255, 180, 255})
		rl.DrawCircleV(rl.Vector2{1125, 110}, 5, rl.Color{65, 255, 180, 255})
	} else {
		rl.DrawRectangleRec(sign, rl.Color{48, 18, 30, 240})
		rl.DrawRectangleLinesEx(sign, 2, rl.Color{245, 90, 100, 255})
		rl.DrawText("GATE LOCKED", 950, 104, 13, rl.Color{240, 100, 110, 255})
		rl.DrawText("ELIMINATE REMAINING ENEMIES", 942, 122, 12, rl.Color{255, 180, 180, 255})
	}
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

level_previous_enemies_cleared :: proc(enemies: []Level2_Enemy, checkpoint_x: f32) -> bool {
	for enemy in enemies {
		if enemy.alive && enemy.position.x < checkpoint_x do return false
	}
	return true
}

level_previous_vehicle_enemies_cleared :: proc(vehicles: []Vehicle_Enemy, checkpoint_x: f32) -> bool {
	for vehicle in vehicles {
		if vehicle.alive && vehicle.position.x < checkpoint_x do return false
	}
	return true
}

activate_checkpoint :: proc(
	disc_activated: ^bool,
	checkpoint_spawn: ^rl.Vector2,
	checkpoint_pos: rl.Vector2,
	particles: ^[128]Level2_Particle,
) -> bool {
	if disc_activated^ do return false
	disc_activated^ = true
	checkpoint_spawn^ = checkpoint_pos
	spawn_level2_particles(particles, checkpoint_pos, 35, rl.Color{55, 255, 215, 255}, 200)
	return true
}

draw_disc_status :: proc(disc_activated: bool) {
	if disc_activated {
		rl.DrawText("DISC: ON", 855, 24, 14, rl.Color{65, 240, 180, 255})
	} else {
		rl.DrawText("DISC: OFF", 855, 24, 14, rl.Color{240, 90, 100, 255})
	}
}

draw_laser_hud_symbol :: proc(x, y, lasers: i32) {
	if lasers <= 0 do return
	rl.DrawRectangle(x, y, 86, 20, rl.Color{20, 28, 48, 230})
	rl.DrawRectangleLines(x, y, 86, 20, rl.Color{255, 215, 60, 255})

	// Laser beam symbol
	cy := f32(y + 10)
	rl.DrawCircle(x + 10, y + 10, 3.5, rl.Color{255, 220, 60, 255})
	rl.DrawLineEx(rl.Vector2{f32(x + 11), cy}, rl.Vector2{f32(x + 28), cy}, 4.0, rl.Color{255, 210, 50, 230})
	rl.DrawLineEx(rl.Vector2{f32(x + 11), cy}, rl.Vector2{f32(x + 28), cy}, 1.5, rl.WHITE)

	laser_str := strings.clone_to_cstring(fmt.tprintf("[L] x%d", lasers), context.temp_allocator)
	rl.DrawText(laser_str, x + 33, y + 4, 13, rl.Color{255, 230, 90, 255})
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

player_on_drop_platform :: proc(
	player_pos: rl.Vector2,
	player_is_grounded: bool,
	platforms: []Level2_Platform,
	drop_x, drop_bottom: f32,
) -> bool {
	if !player_is_grounded do return false
	player_feet_y := player_pos.y + 28.0
	for platform in platforms {
		if math.abs(player_feet_y - platform.rect.y) > 10.0 do continue
		if math.abs(drop_bottom - platform.rect.y) > 12.0 do continue
		if player_pos.x < platform.rect.x || player_pos.x > platform.rect.x + platform.rect.width do continue
		if drop_x < platform.rect.x || drop_x > platform.rect.x + platform.rect.width do continue
		return true
	}
	return false
}

Level2_Bullet :: struct {
	position:   rl.Vector2,
	velocity:   rl.Vector2,
	damage:     i32,
	is_enemy:   bool,
	is_vehicle: bool,
	active:     bool,
	life_time:  f32,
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
	Laser,
}

Level2_Shop_Item :: enum {
	Shop_Ammo,
	Shop_Fuel,
	Shop_Health,
	Shop_Laser,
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

create_level4_supply_drops :: proc(platforms: []Level2_Platform) -> [4]Level2_Supply_Drop {
	drops: [4]Level2_Supply_Drop
	candidates: [24]i32
	candidate_count: i32 = 0

	for platform, index in platforms {
		if platform.is_pillar do continue
		candidates[candidate_count] = i32(index)
		candidate_count += 1
	}
	if candidate_count == 0 do return drops

	selected := [4]i32{-1, -1, -1, -1}
	for drop_index: i32 = 0; drop_index < 4; drop_index += 1 {
		platform_index := candidates[drop_index % candidate_count]
		for attempt: i32 = 0; attempt < 30; attempt += 1 {
			candidate_index := rl.GetRandomValue(0, candidate_count - 1)
			candidate := candidates[candidate_index]
			already_selected := false
			for previous in selected {
				if previous == candidate do already_selected = true
			}
			if !already_selected {
				platform_index = candidate
				break
			}
		}
		selected[drop_index] = platform_index

		platform := platforms[platform_index]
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
		switch rl.GetRandomValue(0, 3) {
		case 1:
			reward = Level2_Supply_Reward.Fuel
		case 2:
			reward = Level2_Supply_Reward.Health
		case 3:
			reward = Level2_Supply_Reward.Laser
		}

		drops[drop_index] = Level2_Supply_Drop{
			position = rl.Vector2{x, target_y - f32(rl.GetRandomValue(120, 220))},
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
// LEVEL 2 ASCII MAP LOADER  (reads data/level2.txt at runtime)
// =========================================================================

Level2_Map_Data :: struct {
	platforms:      [16]Level2_Platform,
	enemies:        [12]Level2_Enemy,
	player_spawn:   rl.Vector2,
	checkpoint_pos: rl.Vector2,
	extraction_pos: rl.Vector2,
}

// load_level2_map reads the ASCII grid in data/level2.txt and initializes:
//   '#' = ground platforms (merged into continuous stepped cliffs)
//   '=' = elevated pillar platforms
//   'P' = player spawn position
//   'E' = walkable alien enemy (alive)
//   'X' = tutorial corpse enemy (dead)
//   'C' = checkpoint communication disk
//   'G' = final extraction outpost beacon
load_level2_map :: proc() -> Level2_Map_Data {
	path := locate_data_file("level2.txt")
	raw, read_err := os.read_entire_file_from_path(path, context.allocator)
	if read_err != nil {
		fmt.panicf("FATAL: could not read level map '%s': %v", path, read_err)
	}
	defer delete(raw)

	grid: [14]string
	row_count := 0
	text := string(raw)
	for line in strings.split_lines_iterator(&text) {
		trimmed := strings.trim_space(line)
		if len(trimmed) == 0 do continue
		if row_count < 14 {
			grid[row_count] = trimmed
			row_count += 1
		}
	}

	result: Level2_Map_Data
	result.player_spawn = rl.Vector2{155, 410}
	result.checkpoint_pos = rl.Vector2{1115, 372}
	result.extraction_pos = rl.Vector2{2450, 420}

	// 1. Scan Markers: P, C, G
	for r in 0 ..< row_count {
		for c in 0 ..< len(grid[r]) {
			ch := grid[r][c]
			pos := rl.Vector2{f32(c) * 50.0 + 25.0, f32(r) * 50.0 + 25.0}
			switch ch {
			case 'P':
				result.player_spawn = rl.Vector2{f32(c) * 50.0 + 5.0, 410.0}
			case 'C':
				result.checkpoint_pos = rl.Vector2{pos.x, 372.0}
			case 'G':
				result.extraction_pos = rl.Vector2{pos.x, 420.0}
			}
		}
	}

	// 2. Build platforms from ASCII grid
	plat_count := 0

	// Elevated Pillars ('=')
	for r in 0 ..< row_count {
		c := 0
		for c < len(grid[r]) {
			if grid[r][c] == '=' {
				start_c := c
				for c < len(grid[r]) && grid[r][c] == '=' {
					c += 1
				}
				end_c := c - 1
				p_x := f32(start_c) * 50.0
				width := f32(end_c - start_c + 1) * 50.0
				p_y := f32(365.0)
				shaft_w := f32(40.0)
				shaft_x := p_x + (width - shaft_w) / 2.0
				shaft_y := p_y + 28.0
				shaft_h := 540.0 - shaft_y
				if plat_count < 16 {
					result.platforms[plat_count] = Level2_Platform{
						rect         = rl.Rectangle{p_x, p_y, width, 28.0},
						is_pillar    = true,
						pillar_shaft = rl.Rectangle{shaft_x, shaft_y, shaft_w, shaft_h},
					}
					plat_count += 1
				}
			} else {
				c += 1
			}
		}
	}

	// Ground platforms ('#')
	top_rows: [51]int
	for c in 0 ..< 51 {
		top := -1
		for r in 0 ..< row_count {
			if c < len(grid[r]) && grid[r][c] == '#' {
				top = r
				break
			}
		}
		top_rows[c] = top
	}

	gc := 0
	for gc < 51 {
		tr := top_rows[gc]
		start_c := gc
		for gc < 51 && top_rows[gc] == tr {
			gc += 1
		}
		end_c := gc - 1
		p_x := f32(start_c) * 50.0
		width := f32(end_c - start_c + 1) * 50.0
		p_y := f32(440.0)
		if tr == 10 {
			p_y = 490.0
		} else if tr == 11 {
			p_y = 540.0
		} else if tr <= 9 {
			if start_c == 21 {
				p_y = 430.0
			} else if start_c == 34 {
				p_y = 450.0
			} else {
				p_y = 440.0
			}
		}
		height := 700.0 - p_y
		if plat_count < 16 {
			result.platforms[plat_count] = Level2_Platform{
				rect      = rl.Rectangle{p_x, p_y, width, height},
				is_pillar = false,
			}
			plat_count += 1
		}
	}
	// Snap checkpoint disk base (y + 40) onto the ground platform beneath it
	for i in 0 ..< plat_count {
		p := result.platforms[i]
		if !p.is_pillar &&
			result.checkpoint_pos.x >= p.rect.x &&
			result.checkpoint_pos.x <= p.rect.x + p.rect.width {
			result.checkpoint_pos.y = p.rect.y - 62.0
			break
		}
	}

	// 3. Enemies ('E' = alive enemy, 'X' = defeated tutorial alien)
	Enemy_Entry :: struct {
		col:   int,
		row:   int,
		alive: bool,
	}
	enemy_raw: [12]Enemy_Entry
	enemy_count := 0

	for c in 0 ..< 51 {
		for r in 0 ..< row_count {
			if c < len(grid[r]) {
				ch := grid[r][c]
				if (ch == 'E' || ch == 'X') && enemy_count < 12 {
					enemy_raw[enemy_count] = Enemy_Entry{
						col   = c,
						row   = r,
						alive = (ch == 'E'),
					}
					enemy_count += 1
				}
			}
		}
	}

	for i in 0 ..< enemy_count {
		er := enemy_raw[i]
		ex := f32(er.col) * 50.0 + 25.0
		ey := f32(460.0)
		p_min := ex - 55.0
		p_max := ex + 55.0

		// Match platform under enemy
		if er.row <= 7 {
			for p in result.platforms {
				if p.is_pillar && ex >= p.rect.x && ex <= p.rect.x + p.rect.width {
					ey = p.rect.y - 30.0
					p_min = math.max(p.rect.x + 15.0, ex - 55.0)
					p_max = math.min(p.rect.x + p.rect.width - 15.0, ex + 55.0)
					break
				}
			}
		} else {
			for p in result.platforms {
				if !p.is_pillar && ex >= p.rect.x && ex <= p.rect.x + p.rect.width {
					ey = p.rect.y - 30.0
					p_min = math.max(p.rect.x + 15.0, ex - 55.0)
					p_max = math.min(p.rect.x + p.rect.width - 15.0, ex + 55.0)
					break
				}
			}
		}

		result.enemies[i] = Level2_Enemy{
			position      = rl.Vector2{ex, ey},
			patrol_min_x  = p_min,
			patrol_max_x  = p_max,
			facing_left   = (i % 2 == 1),
			speed         = 50.0 + f32((i * 5) % 25),
			health        = er.alive ? 20 : 0,
			alive         = er.alive,
			fire_timer    = 0.5 + f32((i * 7) % 17) * 0.1,
			fire_interval = 2.0 + f32((i * 3) % 7) * 0.1,
		}
	}

	return result
}

// =========================================================================
// LEVEL 3 ASCII MAP LOADER  (reads data/level3.txt at runtime)
// =========================================================================

Level3_Map_Data :: struct {
	platforms:      [16]Level2_Platform,
	platform_count: int,
	enemies:        [8]Level2_Enemy,
	enemy_count:    int,
	vehicles:       [5]Vehicle_Enemy,
	vehicle_count:  int,
	player_spawn:   rl.Vector2,
	laser_drop_pos: rl.Vector2,
	checkpoint_pos: rl.Vector2,
	extraction_pos: rl.Vector2,
}

load_level3_map :: proc() -> Level3_Map_Data {
	path := locate_data_file("level3.txt")
	raw, read_err := os.read_entire_file_from_path(path, context.allocator)
	if read_err != nil {
		fmt.panicf("FATAL: could not read level3 map '%s': %v", path, read_err)
	}
	defer delete(raw)

	grid: [14]string
	row_count := 0
	text := string(raw)
	for line in strings.split_lines_iterator(&text) {
		trimmed := strings.trim_space(line)
		if len(trimmed) == 0 do continue
		if row_count < 14 {
			grid[row_count] = trimmed
			row_count += 1
		}
	}

	result: Level3_Map_Data
	result.player_spawn = rl.Vector2{125, 410}
	result.laser_drop_pos = rl.Vector2{900, 300}
	result.checkpoint_pos = rl.Vector2{1200, 400}
	result.extraction_pos = rl.Vector2{2350, 410}

	// 1. Scan Markers: P, L, C, G
	for r in 0 ..< row_count {
		for c in 0 ..< len(grid[r]) {
			ch := grid[r][c]
			switch ch {
			case 'P':
				result.player_spawn = rl.Vector2{f32(c) * 50.0 + 25.0, 410.0}
			case 'L':
				result.laser_drop_pos = rl.Vector2{f32(c) * 50.0 + 25.0, f32(r) * 50.0 + 20.0}
			case 'C':
				result.checkpoint_pos = rl.Vector2{f32(c) * 50.0 + 25.0, f32(r) * 50.0 + 35.0}
			case 'G':
				result.extraction_pos = rl.Vector2{f32(c) * 50.0 + 25.0, f32(r) * 50.0 + 25.0}
			}
		}
	}

	// 2. Parse Elevated Bridges / Platforms ('=')
	plat_count := 0
	for r in 0 ..< row_count {
		c := 0
		for c < len(grid[r]) {
			if grid[r][c] == '=' {
				start_c := c
				for c < len(grid[r]) && grid[r][c] == '=' {
					c += 1
				}
				end_c := c - 1
				p_x := f32(start_c) * 50.0
				width := f32(end_c - start_c + 1) * 50.0
				p_y := f32(r) * 50.0 + 15.0
				shaft_w := f32(40.0)
				shaft_x := p_x + (width - shaft_w) / 2.0
				shaft_y := p_y + 28.0
				shaft_h := 540.0 - shaft_y
				if shaft_h < 20 do shaft_h = 20

				if plat_count < 16 {
					result.platforms[plat_count] = Level2_Platform{
						rect         = rl.Rectangle{p_x, p_y, width, 28.0},
						is_pillar    = true,
						pillar_shaft = rl.Rectangle{shaft_x, shaft_y, shaft_w, shaft_h},
					}
					plat_count += 1
				}
			} else {
				c += 1
			}
		}
	}

	// 3. Parse Ground Stepped Platforms ('#')
	top_rows: [51]int
	for c in 0 ..< 51 {
		top := -1
		for r in 0 ..< row_count {
			if c < len(grid[r]) && grid[r][c] == '#' {
				top = r
				break
			}
		}
		top_rows[c] = top
	}

	gc := 0
	for gc < 51 {
		tr := top_rows[gc]
		start_c := gc
		for gc < 51 && top_rows[gc] == tr {
			gc += 1
		}
		end_c := gc - 1
		p_x := f32(start_c) * 50.0
		width := f32(end_c - start_c + 1) * 50.0
		p_y := f32(440.0)
		if tr == 10 {
			p_y = 490.0
		} else if tr == 11 {
			p_y = 540.0
		} else if tr <= 9 && tr >= 0 {
			p_y = f32(tr) * 50.0
		}
		height := 700.0 - p_y
		if height < 40 do height = 40

		if plat_count < 16 {
			result.platforms[plat_count] = Level2_Platform{
				rect      = rl.Rectangle{p_x, p_y, width, height},
				is_pillar = false,
			}
			plat_count += 1
		}
	}
	result.platform_count = plat_count

	// 4. Parse Vehicle Enemies ('V') descending from spaceship
	v_count := 0
	for r in 0 ..< row_count {
		for c in 0 ..< len(grid[r]) {
			if grid[r][c] == 'V' && v_count < 5 {
				vx := f32(c) * 50.0 + 25.0
				vy_target := f32(r) * 50.0 + 25.0
				result.vehicles[v_count] = Vehicle_Enemy{
					position      = rl.Vector2{vx, -80.0 - f32(v_count) * 45.0},
					target_y      = vy_target,
					patrol_min_x  = math.max(30.0, vx - 140.0),
					patrol_max_x  = math.min(LEVEL2_WORLD_WIDTH - 30.0, vx + 140.0),
					facing_left   = (v_count % 2 == 1),
					speed         = 55.0 + f32(v_count * 10),
					health        = 30,
					alive         = true,
					fire_timer    = 1.5 + f32(v_count) * 0.6,
					fire_interval = 2.4 + f32(v_count % 3) * 0.3,
					hover_anim    = f32(v_count) * 1.2,
					descended     = false,
				}
				v_count += 1
			}
		}
	}
	result.vehicle_count = v_count

	// 5. Parse Ground Walkable Alien Enemies ('E')
	e_count := 0
	for c in 0 ..< 51 {
		for r in 0 ..< row_count {
			if c < len(grid[r]) && grid[r][c] == 'E' && e_count < 8 {
				ex := f32(c) * 50.0 + 25.0
				ey := f32(460.0)
				p_min := ex - 60.0
				p_max := ex + 60.0

				for i in 0 ..< plat_count {
					p := result.platforms[i]
					if ex >= p.rect.x && ex <= p.rect.x + p.rect.width {
						if p.is_pillar && r <= 7 {
							ey = p.rect.y - 28.0
							p_min = math.max(p.rect.x + 15.0, ex - 60.0)
							p_max = math.min(p.rect.x + p.rect.width - 15.0, ex + 60.0)
							break
						} else if !p.is_pillar && r > 7 {
							ey = p.rect.y - 28.0
							p_min = math.max(p.rect.x + 15.0, ex - 60.0)
							p_max = math.min(p.rect.x + p.rect.width - 15.0, ex + 60.0)
							break
						}
					}
				}

				result.enemies[e_count] = Level2_Enemy{
					position      = rl.Vector2{ex, ey},
					patrol_min_x  = p_min,
					patrol_max_x  = p_max,
					facing_left   = (e_count % 2 == 1),
					speed         = 55.0 + f32((e_count * 7) % 20),
					health        = 20,
					alive         = true,
					fire_timer    = 1.0 + f32((e_count * 5) % 13) * 0.1,
					fire_interval = 2.2 + f32((e_count * 3) % 5) * 0.15,
				}
				e_count += 1
			}
		}
	}
	result.enemy_count = e_count

	return result
}

// =========================================================================
// MAIN LEVEL 2 ENTRY POINT
// =========================================================================

show_level_two_animation :: proc(
	campaign: ^Campaign_State,
	spaceship_texture, player_texture, shooting_texture, environment_texture, alien_texture: rl.Texture2D,
	vehicle_enemies_texture: rl.Texture2D = rl.Texture2D{},
) {
	veh_tex := vehicle_enemies_texture.id != 0 ? vehicle_enemies_texture : load_texture_asset("vehicle-enemies.png")
	level_data := load_level2_map()
	platforms := level_data.platforms
	crates := create_level2_crates()

	// Generate two drops on distinct non-pillar platforms.
	supply_drops := create_level2_supply_drops(platforms[:])

	// 12 Walkable Alien Enemies initialized from level2.txt
	enemies := level_data.enemies

	// Player State initialized from P in level2.txt
	player_pos := level_data.player_spawn
	checkpoint_spawn := player_pos
	player_vel := rl.Vector2{0, 0}
	player_facing_left := false
	player_is_grounded := false
	player_hit_flash: f32 = 0

	shoot_sprite_timer: f32 = 0
	shoot_cooldown: f32 = 0

	// Checkpoint Disc State: LIGHTS OFF initially!
	disc_activated := false
	disc_turn_on_timer: f32 = 0.0

	// Final Mission State
	mission_complete := false
	mission_complete_timer: f32 = 0.0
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
	touchdown_done := false
	player_jump_landed := false
	is_paused := false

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

		if rl.IsKeyPressed(.P) && campaign.health > 0 {
			is_paused = !is_paused
		}

		// Respawn only after death.
		if rl.IsKeyPressed(.R) && campaign.health <= 0 && campaign.lives > 0 {
			player_pos = checkpoint_spawn
			player_vel = rl.Vector2{0, 0}
			intro_time = intro_duration
			touchdown_done = true
			player_jump_landed = true
			is_paused = false
			mission_complete = false
			mission_complete_timer = 0
			campaign.health = 100
			campaign.life_lost = false
			for &b in bullets {
				b.active = false
			}
		}

		if rl.IsKeyPressed(.ESCAPE) {
			return
		}

		intro_active := intro_time < intro_duration
		ship_landed := intro_time >= ship_landing_duration

		if !is_paused {
			total_time += dt
			intro_time = math.min(intro_time + dt, intro_duration)
			intro_active = intro_time < intro_duration
			ship_landed = intro_time >= ship_landing_duration

			// Intro animation effects: spaceship descent exhaust and touchdown
			if intro_active {
				if !ship_landed {
					ship_progress := intro_time / ship_landing_duration
					ship_smooth := ship_progress * ship_progress * (3.0 - 2.0 * ship_progress)
					cur_ship_x := -40.0 + (15.0 - (-40.0)) * ship_smooth
					cur_ship_y := -100.0 + (365.0 - (-100.0)) * ship_smooth
					if int(total_time * 60) % 2 == 0 {
						spawn_level2_particles(&particles, rl.Vector2{cur_ship_x + 32, cur_ship_y + 76}, 2, rl.Color{255, 160, 40, 220}, 75)
						spawn_level2_particles(&particles, rl.Vector2{cur_ship_x + 76, cur_ship_y + 76}, 2, rl.Color{80, 220, 255, 220}, 75)
					}
				} else if !touchdown_done {
					touchdown_done = true
					spawn_level2_particles(&particles, rl.Vector2{15 + 32, 440}, 22, rl.Color{180, 205, 230, 230}, 160)
					spawn_level2_particles(&particles, rl.Vector2{15 + 76, 440}, 22, rl.Color{180, 205, 230, 230}, 160)
				}
			}

			if campaign.health <= 0 && !campaign.life_lost {
				campaign.lives -= 1
				campaign.life_lost = true
			}

		// -------------------------------------------------------------
		// PLAYER UPDATE
		// -------------------------------------------------------------
		if campaign.health > 0 && !intro_active && !mission_complete {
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

			// Security Barrier: Player cannot pass into Sector 2 until Disc lights are ON!
			barrier_x := level_data.checkpoint_pos.x + 115.0
			if !disc_activated && player_pos.x > barrier_x {
				player_pos.x = barrier_x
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
				play_shot_sound()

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
					on_drop_platform := player_on_drop_platform(
						player_pos,
						player_is_grounded,
						platforms[:],
						drop.position.x,
						drop.position.y + 28.0,
					)
					if on_drop_platform && rl.CheckCollisionRecs(crate_rect, player_rect) {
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
						case .Laser:
							campaign.lasers += 1
							reward_text = "+1 LASER CHARGE"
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
				disc_trigger := rl.Rectangle{level_data.checkpoint_pos.x - 35, level_data.checkpoint_pos.y - 32, 70, 95}
				player_rect := rl.Rectangle{player_pos.x - 18, player_pos.y - 28, 36, 56}
				if rl.CheckCollisionRecs(disc_trigger, player_rect) {
					activate_checkpoint(
						&disc_activated,
						&checkpoint_spawn,
						rl.Vector2{level_data.checkpoint_pos.x, level_data.checkpoint_pos.y + 30.0},
						&particles,
					)
					disc_turn_on_timer = 0.0
					// Energy burst when disc lights power on!
					spawn_level2_particles(&particles, level_data.checkpoint_pos, 45, rl.Color{55, 255, 215, 255}, 240)

					floating_text = Level2_Floating_Text{
						text      = "DISC LIGHTS ON! SECTOR 2 UNLOCKED!",
						position  = rl.Vector2{level_data.checkpoint_pos.x - 115, level_data.checkpoint_pos.y - 62},
						color     = rl.Color{65, 255, 200, 255},
						life_time = 2.5,
						active    = true,
					}
				}
			}

			// Final Extraction Checkpoint at far right (x >= extraction_pos.x - 30)
			extract_trigger_x := level_data.extraction_pos.x - 30.0
			if player_pos.x >= extract_trigger_x && level2_all_enemies_eliminated(enemies) && !mission_complete {
				spawn_level2_particles(&particles, level_data.extraction_pos, 50, rl.Color{80, 255, 160, 255}, 260)
				show_level_three_animation(
					campaign,
					spaceship_texture,
					player_texture,
					shooting_texture,
					environment_texture,
					alien_texture,
					veh_tex,
				)
				return
			} else if player_pos.x >= extract_trigger_x && !level2_all_enemies_eliminated(enemies) {
				floating_text = Level2_Floating_Text{
					text      = "GATE LOCKED: ELIMINATE REMAINING ENEMIES",
					position  = rl.Vector2{player_pos.x - 170, player_pos.y - 70},
					color     = rl.Color{255, 100, 110, 255},
					life_time = 1.5,
					active    = true,
				}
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
		if !intro_active && !mission_complete {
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
					play_shot_sound()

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
		if !intro_active && !mission_complete {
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
							campaign.score += 10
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
		} // end if !is_paused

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
		ship_x: f32 = 15.0
		ship_y: f32 = 365.0
		if intro_time < ship_landing_duration {
			ship_progress := intro_time / ship_landing_duration
			ship_smooth := ship_progress * ship_progress * (3.0 - 2.0 * ship_progress)
			ship_x = -40.0 + (15.0 - (-40.0)) * ship_smooth
			ship_y = -100.0 + (365.0 - (-100.0)) * ship_smooth
		}
		draw_level2_spaceship(spaceship_texture, ship_x, ship_y, ship_landed, total_time)

		// 8. Communication Disk (Checkpoint 4): Lights turn on when reached!
		draw_level2_communication_disk(level_data.checkpoint_pos.x, level_data.checkpoint_pos.y, total_time, disc_activated)

		// 9. Sector 2 Energy Barrier at x = 1240 (Locked until disc lights ON)
		draw_level2_energy_barrier(level_data.checkpoint_pos.x + 125, total_time, disc_activated)
		draw_level2_direction_sign(level_data.checkpoint_pos.x + 45, level_data.checkpoint_pos.y - 87, disc_activated)

		// 10. Final Extraction Outpost Beacon (Far right)
		draw_level2_extraction_beacon(level_data.extraction_pos.x, level_data.extraction_pos.y, total_time)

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
				exit_time := intro_time - ship_landing_duration
				progress := math.min(exit_time / player_exit_duration, f32(1.0))
				jump_arc := f32(math.sin(f64(progress * math.PI))) * 45.0
				display_pos = rl.Vector2{
					100.0 + (player_pos.x - 100.0) * progress,
					390.0 + (player_pos.y - 390.0) * progress - jump_arc,
				}
				if !player_jump_landed && progress >= 0.95 {
					player_jump_landed = true
					spawn_level2_particles(&particles, rl.Vector2{player_pos.x, player_pos.y + 26}, 16, rl.Color{180, 210, 235, 220}, 90)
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

		rl.DrawRectangle(570, 20, 180, 20, rl.Color{15, 22, 35, 220})
		rl.DrawRectangleLines(570, 20, 180, 20, rl.Color{45, 65, 95, 255})
		score_str := strings.clone_to_cstring(fmt.tprintf("SCORE: %d", campaign.score), context.temp_allocator)
		rl.DrawText(score_str, 578, 24, 14, rl.Color{255, 220, 100, 255})
		draw_laser_hud_symbol(760, 20, campaign.lasers)

		// Disc Status Indicator
		draw_disc_status(disc_activated)

		// Intro Banner
		if intro_active {
			fade := f32(1.0)
			if intro_time > ship_landing_duration + 0.8 {
				fade = math.max(0.0, (intro_duration - intro_time) / (intro_duration - (ship_landing_duration + 0.8)))
			}
			alpha := u8(255.0 * fade)
			if alpha > 0 {
				title_text :: "LEVEL 2: SURFACE RECON"
				title_w := rl.MeasureText(title_text, 30)
				rl.DrawRectangle((SCREEN_W - title_w) / 2 - 20, 110, title_w + 40, 50, rl.Color{10, 15, 25, u8(180 * fade)})
				rl.DrawRectangleLines((SCREEN_W - title_w) / 2 - 20, 110, title_w + 40, 50, rl.Color{60, 180, 255, alpha})
				rl.DrawText(title_text, (SCREEN_W - title_w) / 2, 122, 30, rl.Color{100, 230, 255, alpha})
			}
		}

		// Game Over Screen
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

		if is_paused {
			draw_pause_screen(&is_paused)
		}

		rl.EndDrawing()
	}
}

// =========================================================================
// LEVEL 3: ORBITAL SIEGE  (Reuses shared platformer engine & vehicle.odin)
// =========================================================================

Level3_Laser_Drop :: struct {
	position:  rl.Vector2,
	target_y:  f32,
	collected: bool,
	active:    bool,
}

draw_level3_laser_drop :: proc(drop: ^Level3_Laser_Drop, total_time: f32) {
	if drop.collected || !drop.active do return

	pos := drop.position
	pulse := f32(math.sin(f64(total_time * 5.0))) * 4.0

	// Parachute
	chute_x := pos.x
	chute_y := pos.y - 36
	chute_w: f32 = 48.0
	rl.DrawCircleSector(
		rl.Vector2{chute_x, chute_y + 10},
		chute_w / 2,
		180,
		360,
		16,
		rl.Color{245, 180, 30, 255},
	)
	rl.DrawCircleSector(
		rl.Vector2{chute_x, chute_y + 10},
		chute_w / 3.2,
		195,
		345,
		12,
		rl.Color{255, 240, 200, 255},
	)
	// Cords
	rl.DrawLineEx(rl.Vector2{chute_x - 22, chute_y + 10}, rl.Vector2{pos.x - 8, pos.y}, 1.5, rl.Color{230, 210, 150, 200})
	rl.DrawLineEx(rl.Vector2{chute_x + 22, chute_y + 10}, rl.Vector2{pos.x + 8, pos.y}, 1.5, rl.Color{230, 210, 150, 200})

	// Glowing Aura Rings
	rl.DrawCircleLines(i32(pos.x), i32(pos.y + 14), 24.0 + pulse, rl.Color{255, 215, 60, 120})
	rl.DrawCircleLines(i32(pos.x), i32(pos.y + 14), 28.0 + pulse, rl.Color{50, 230, 255, 80})

	// Crate Body
	crate_rect := rl.Rectangle{pos.x - 16, pos.y, 32, 32}
	rl.DrawRectangleRec(crate_rect, rl.Color{30, 45, 75, 255})
	rl.DrawRectangleLinesEx(crate_rect, 2, rl.Color{255, 210, 60, 255})

	// Laser Icon / "L" Symbol on Crate
	rl.DrawText("L", i32(pos.x - 5), i32(pos.y + 7), 20, rl.Color{255, 230, 80, 255})
	rl.DrawText("LASER DROP [L]", i32(pos.x - 48), i32(pos.y - 48), 13, rl.Color{255, 220, 80, 255})
}

show_level_three_animation :: proc(
	campaign: ^Campaign_State,
	spaceship_texture, player_texture, shooting_texture, environment_texture, alien_texture, vehicle_enemies_texture: rl.Texture2D,
) 
{
	map_data := load_level3_map()
	platforms := map_data.platforms
	enemies := map_data.enemies
	vehicles := map_data.vehicles

	laser_drop := Level3_Laser_Drop{
		position  = map_data.laser_drop_pos,
		target_y  = map_data.laser_drop_pos.y + 15.0,
		collected = false,
		active    = true,
	}

	player_pos := map_data.player_spawn
	checkpoint_spawn := player_pos
	player_vel := rl.Vector2{0, 0}
	player_facing_left := false
	player_is_grounded := false
	player_hit_flash: f32 = 0

	shoot_sprite_timer: f32 = 0
	shoot_cooldown: f32 = 0

	laser_flash_timer: f32 = 0.0
	laser_beam_y: f32 = 0.0

	disc_activated := false
	shop_open := false
	shop_message := ""
	mission_complete := false
	mission_complete_timer: f32 = 0.0

	bullets: [96]Level2_Bullet
	particles: [128]Level2_Particle
	floating_text: Level2_Floating_Text

	total_time: f32 = 0.0
	intro_time: f32 = 0.0
	intro_duration :: f32(3.5)

	camera := rl.Camera2D{
		offset   = rl.Vector2{f32(SCREEN_W) / 2.0, f32(SCREEN_H) / 2.0},
		target   = rl.Vector2{f32(SCREEN_W) / 2.0, f32(SCREEN_H) / 2.0},
		rotation = 0.0,
		zoom     = 1.0,
	}

	for !rl.WindowShouldClose() {
		dt := rl.GetFrameTime()
		if dt > 0.05 do dt = 0.05
		total_time += dt
		intro_time = math.min(intro_time + dt, intro_duration)
		laser_flash_timer = math.max(laser_flash_timer - dt, 0.0)

		if rl.IsKeyPressed(.R) && campaign.health <= 0 && campaign.lives > 0 {
			player_pos = checkpoint_spawn
			player_vel = rl.Vector2{0, 0}
			mission_complete = false
			mission_complete_timer = 0
			campaign.health = 100
			campaign.life_lost = false
			for &b in bullets do b.active = false
		}

		if rl.IsKeyPressed(.ESCAPE) do return

		if campaign.health <= 0 && !campaign.life_lost {
			campaign.lives -= 1
			campaign.life_lost = true
		}

		shop_zone := rl.Rectangle{map_data.checkpoint_pos.x - 120.0, 270.0, 240.0, 180.0}
		shop_player_rect := rl.Rectangle{
			player_pos.x - 18.0,
			player_pos.y - 28.0,
			36.0,
			56.0,
		}
		if rl.IsKeyPressed(.E) {
			if shop_open {
				shop_open = false
			} else if rl.CheckCollisionRecs(shop_zone, shop_player_rect) &&
				campaign.health > 0 && !mission_complete {
				shop_open = true
				player_vel = rl.Vector2{}
				for &b in bullets do b.active = false
			}
		}

		if shop_open {
			mouse := rl.GetMousePosition()
			buttons := [?]rl.Rectangle{
				{250, 275, 160, 125},
				{430, 275, 160, 125},
				{610, 275, 160, 125},
				{790, 275, 160, 125},
			}
			costs := [?]i32{50, 50, 50, 100}
			if rl.IsMouseButtonPressed(.LEFT) {
				if rl.CheckCollisionPointRec(mouse, rl.Rectangle{475, 480, 250, 38}) {
					shop_open = false
				}
				for index := 0; index < len(buttons); index += 1 {
					if !rl.CheckCollisionPointRec(mouse, buttons[index]) do continue
					if campaign.score < costs[index] {
						shop_message = "NOT ENOUGH SCORE"
						continue
					}
					campaign.score -= costs[index]
					#partial switch Level2_Shop_Item(index) {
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
						campaign.lasers += 1
						shop_message = "+1 LASER CHARGE"
					}
					break
				}
			}
		}

		// PLAYER UPDATE
		if campaign.health > 0 && !shop_open && !mission_complete {
			move_dir: f32 = 0.0
			if rl.IsKeyDown(.A) || rl.IsKeyDown(.LEFT) do move_dir -= 1.0
			if rl.IsKeyDown(.D) || rl.IsKeyDown(.RIGHT) do move_dir += 1.0

			if rl.IsKeyPressed(.A) || rl.IsKeyPressed(.LEFT) do player_facing_left = true
			if rl.IsKeyPressed(.D) || rl.IsKeyPressed(.RIGHT) do player_facing_left = false

			if move_dir != 0.0 && campaign.fuel > 0 {
				if rl.IsKeyPressed(.A) || rl.IsKeyPressed(.D) || rl.IsKeyPressed(.LEFT) || rl.IsKeyPressed(.RIGHT) {
					campaign.fuel = math.max(campaign.fuel - 1.0, 0.0)
				}
				player_facing_left = move_dir < 0.0
			}

			walk_speed: f32 = 240.0
			old_x := player_pos.x
			player_pos.x += move_dir * walk_speed * dt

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

			player_vel.y += 980.0 * dt
			player_half_width :: f32(18.0)
			player_half_height :: f32(28.0)
			was_grounded := player_is_grounded
			old_bottom := player_pos.y + 28.0
			player_pos.y += player_vel.y * dt

			player_is_grounded = false
			player_left := player_pos.x - player_half_width
			player_right := player_pos.x + player_half_width
			new_bottom := player_pos.y + player_half_height

			best_landing_y := f32(9999.0)
			for p in platforms {
				support_left := math.max(player_left, p.rect.x)
				support_right := math.min(player_right, p.rect.x + p.rect.width)
				support_width := math.max(0.0, support_right - support_left)
				standing_on_platform := player_left >= p.rect.x && player_right <= p.rect.x + p.rect.width
				falling_onto_platform := !was_grounded && support_width >= 8.0

				if standing_on_platform || falling_onto_platform {
					if old_bottom <= p.rect.y + 22.0 && new_bottom >= p.rect.y - 2.0 && player_vel.y >= 0 {
						if p.rect.y < best_landing_y do best_landing_y = p.rect.y
					}
				}
			}

			if best_landing_y < 9000.0 {
				player_pos.y = best_landing_y - player_half_height
				player_vel.y = 0
				player_is_grounded = true
			}

			if player_pos.y > 540.0 - 28.0 {
				player_pos.y = 540.0 - 28.0
				player_vel.y = 0
				player_is_grounded = true
			}

			player_pos.x = clamp(player_pos.x, 24.0, LEVEL2_WORLD_WIDTH - 24.0)

			shoot_sprite_timer = math.max(shoot_sprite_timer - dt, 0.0)
			shoot_cooldown = math.max(shoot_cooldown - dt, 0.0)
			player_hit_flash = math.max(player_hit_flash - dt, 0.0)
			laser_flash_timer = math.max(laser_flash_timer - dt, 0.0)

			// STANDARD SHOOTING: SPACE / Left Click
			if (rl.IsKeyDown(.SPACE) || rl.IsMouseButtonDown(.LEFT)) && shoot_cooldown <= 0 && campaign.ammo > 0 {
				campaign.ammo -= 1
				shoot_cooldown = 0.2
				shoot_sprite_timer = 0.18
				play_shot_sound()
				spawn_x := player_pos.x + (player_facing_left ? -28.0 : 28.0)
				spawn_y := player_pos.y - 3.0
				bullet_speed: f32 = player_facing_left ? -650.0 : 650.0

				for &b in bullets {
					if !b.active {
						b = Level2_Bullet{
							position   = rl.Vector2{spawn_x, spawn_y},
							velocity   = rl.Vector2{bullet_speed, 0},
							damage     = 10,
							is_enemy   = false,
							is_vehicle = false,
							active     = true,
							life_time  = 0,
						}
						break
					}
				}
				spawn_level2_particles(&particles, rl.Vector2{spawn_x, spawn_y}, 5, rl.Color{100, 230, 255, 255}, 140)
			}

			// ORBITAL LASER: KEY "L"
			if rl.IsKeyPressed(.L) {
				if campaign.lasers > 0 {
					campaign.lasers -= 1
					laser_flash_timer = 0.35
					laser_beam_y = player_pos.y
					kills := 0

					// Vaporize ground aliens along laser line
					for &e in enemies {
						if e.alive && math.abs(e.position.y - laser_beam_y) < 45.0 {
							e.alive = false
							e.health = 0
							campaign.score += 10
							kills += 1
							spawn_level2_particles(&particles, e.position, 28, rl.Color{255, 60, 140, 255}, 220)
						}
					}

					// Vaporize vehicles along laser line
					for &v in vehicles {
						if v.alive && math.abs(v.position.y - laser_beam_y) < 55.0 {
							v.alive = false
							v.health = 0
							campaign.score += 50
							kills += 1
							spawn_level2_particles(&particles, v.position, 45, rl.Color{255, 180, 50, 255}, 280)
						}
					}

					floating_text = Level2_Floating_Text{
						text      = fmt.tprintf("ORBITAL LASER! %d ENEMIES VAPORIZED!", kills),
						position  = rl.Vector2{player_pos.x - 120, player_pos.y - 40},
						color     = rl.Color{255, 235, 90, 255},
						life_time = 2.2,
						active    = true,
					}
					spawn_level2_particles(&particles, player_pos, 25, rl.Color{255, 240, 100, 255}, 200)
				} else {
					floating_text = Level2_Floating_Text{
						text      = "NO LASER CHARGES! Collect the [L] Drop!",
						position  = rl.Vector2{player_pos.x - 130, player_pos.y - 40},
						color     = rl.Color{255, 80, 80, 255},
						life_time = 1.5,
						active    = true,
					}
				}
			}

			// Checkpoint
			if !disc_activated && player_pos.x >= map_data.checkpoint_pos.x - 40.0 {
				if level_previous_vehicle_enemies_cleared(vehicles[:], map_data.checkpoint_pos.x) &&
					level_previous_enemies_cleared(enemies[:], map_data.checkpoint_pos.x) {
					activated := activate_checkpoint(
						&disc_activated,
						&checkpoint_spawn,
						map_data.checkpoint_pos,
						&particles,
					)
					if activated {
					floating_text = Level2_Floating_Text{
						text      = "CHECKPOINT SECURED!",
						position  = map_data.checkpoint_pos + rl.Vector2{-70, -40},
						color     = rl.Color{65, 255, 200, 255},
						life_time = 2.0,
						active    = true,
					}
					}
				} else {
					floating_text = Level2_Floating_Text{
						text      = "CHECKPOINT LOCKED: ELIMINATE REMAINING ENEMIES",
						position  = map_data.checkpoint_pos + rl.Vector2{-170, -40},
						color     = rl.Color{255, 100, 110, 255},
						life_time = 1.5,
						active    = true,
					}
				}
			}

			// Laser Drop Collection
			if laser_drop.active && !laser_drop.collected {
				drop_rect := rl.Rectangle{laser_drop.position.x - 16, laser_drop.position.y, 32, 32}
				player_rect := rl.Rectangle{player_pos.x - 18, player_pos.y - 28, 36, 56}
				on_drop_platform := player_on_drop_platform(
					player_pos,
					player_is_grounded,
					platforms[:],
					laser_drop.position.x,
					laser_drop.position.y + 32.0,
				)
				if on_drop_platform && rl.CheckCollisionRecs(drop_rect, player_rect) {
					laser_drop.collected = true
					campaign.lasers += 1
					floating_text = Level2_Floating_Text{
						text      = "+1 ORBITAL LASER! [PRESS 'L' TO VAPORIZE]",
						position  = laser_drop.position + rl.Vector2{-130, -30},
						color     = rl.Color{255, 230, 80, 255},
						life_time = 2.8,
						active    = true,
					}
					spawn_level2_particles(&particles, laser_drop.position + rl.Vector2{0, 16}, 35, rl.Color{255, 220, 60, 255}, 220)
				}
			}

			// Victory Check
			all_vehicles_cleared := true
			for v in vehicles do if v.alive do all_vehicles_cleared = false
			all_aliens_cleared := true
			for e in enemies do if e.alive do all_aliens_cleared = false

			if player_pos.x >= 2320.0 && all_vehicles_cleared && all_aliens_cleared && !mission_complete {
				spawn_level2_particles(&particles, rl.Vector2{2380, 420}, 50, rl.Color{80, 255, 160, 255}, 260)
				show_level_four_animation(
					campaign,
					spaceship_texture,
					player_texture,
					shooting_texture,
					environment_texture,
					alien_texture,
					vehicle_enemies_texture,
				)
				return
			} else if player_pos.x >= 2320.0 && (!all_vehicles_cleared || !all_aliens_cleared) {
				floating_text = Level2_Floating_Text{
					text      = "GATE LOCKED: ELIMINATE REMAINING ENEMIES",
					position  = rl.Vector2{player_pos.x - 170, player_pos.y - 70},
					color     = rl.Color{255, 100, 110, 255},
					life_time = 1.5,
					active    = true,
				}
			}
		}

		if mission_complete do mission_complete_timer += dt

		// Camera Tracking
		cam_target_x := player_pos.x + (player_facing_left ? -80.0 : 80.0)
		cam_target_x = clamp(cam_target_x, f32(SCREEN_W) / 2.0, LEVEL2_WORLD_WIDTH - f32(SCREEN_W) / 2.0)
		camera.target.x += (cam_target_x - camera.target.x) * 5.0 * dt
		camera.target.y = f32(SCREEN_H) / 2.0

		if laser_drop.active && !laser_drop.collected && laser_drop.position.y < laser_drop.target_y {
			laser_drop.position.y += 45.0 * dt
		}

		if floating_text.active {
			floating_text.position.y -= 25.0 * dt
			floating_text.life_time -= dt
			if floating_text.life_time <= 0 do floating_text.active = false
		}

		// VEHICLES UPDATE (from vehicle.odin)
		if !shop_open {
			update_vehicle_enemies(&vehicles, &bullets, &particles, player_pos, camera.target.x, dt)
		}

		// GROUND ALIENS UPDATE
		if !shop_open {
			for &e in enemies {
			if !e.alive do continue
			e.hit_flash = math.max(e.hit_flash - dt, 0.0)
			e.walk_anim += dt * 6.0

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

			in_cam_view := math.abs(e.position.x - camera.target.x) <= f32(SCREEN_W) / 2.0
			if in_cam_view {
				e.fire_timer -= dt
				if e.fire_timer <= 0.0 {
					e.fire_timer = e.fire_interval
					play_shot_sound()
					bullet_dir: f32 = e.facing_left ? -1.0 : 1.0
					if math.abs(player_pos.x - e.position.x) < 550.0 {
						bullet_dir = player_pos.x < e.position.x ? -1.0 : 1.0
						e.facing_left = bullet_dir < 0.0
					}
					bullet_spawn := e.position + rl.Vector2{bullet_dir * 22.0, -4.0}
					for &b in bullets {
						if !b.active {
							b = Level2_Bullet{
								position   = bullet_spawn,
								velocity   = rl.Vector2{bullet_dir * 320.0, 0},
								damage     = 10,
								is_enemy   = true,
								is_vehicle = false,
								active     = true,
								life_time  = 0,
							}
							break
						}
					}
					spawn_level2_particles(&particles, bullet_spawn, 4, rl.Color{255, 60, 120, 240}, 100)
				}
			}
		}
		}

		// BULLETS UPDATE & COLLISIONS
		for &b in bullets {
			if !b.active do continue
			b.position += b.velocity * dt
			b.life_time += dt

			if b.position.x < -30 || b.position.x > LEVEL2_WORLD_WIDTH + 30 || b.position.y > 650 || b.life_time > 3.5 {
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
				spawn_level2_particles(&particles, b.position, 4, rl.Color{80, 220, 255, 200}, 80)
				continue
			}

			if !b.is_enemy {
				// Player bullet vs Ground Aliens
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
							campaign.score += 10
							spawn_level2_particles(&particles, e.position, 22, rl.Color{255, 60, 140, 255}, 180)
						}
						break
					}
				}

				// Player bullet vs Vehicles
				for &v in vehicles {
					if !v.alive do continue
					v_rect := rl.Rectangle{v.position.x - 36, v.position.y - 28, 72, 56}
					if rl.CheckCollisionCircleRec(b.position, 8.0, v_rect) {
						b.active = false
						v.health -= b.damage
						v.hit_flash = 0.18
						spawn_level2_particles(&particles, b.position, 10, rl.Color{255, 180, 40, 255}, 140)
						if v.health <= 0 {
							v.alive = false
							campaign.score += 50
							floating_text = Level2_Floating_Text{
								text      = "+50 VEHICLE DESTROYED!",
								position  = v.position + rl.Vector2{-60, -30},
								color     = rl.Color{255, 210, 60, 255},
								life_time = 1.8,
								active    = true,
							}
							spawn_level2_particles(&particles, v.position, 38, rl.Color{255, 140, 30, 255}, 240)
						}
						break
					}
				}
			} else {
				// Enemy/Vehicle bullet vs Player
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

		// Particles
		for &p in particles {
			if !p.active do continue
			p.position += p.velocity * dt
			p.velocity.y += 180.0 * dt
			p.life_time += dt
			if p.life_time >= p.max_life do p.active = false
		}

		// DRAWING
		rl.BeginDrawing()
		rl.DrawRectangleGradientV(0, 0, SCREEN_W, SCREEN_H, rl.Color{8, 5, 20, 255}, rl.Color{130, 25, 45, 255})

		stars := [?]rl.Vector2{
			{70, 60}, {160, 95}, {240, 50}, {330, 85}, {450, 40},
			{560, 75}, {680, 55}, {790, 80}, {910, 45}, {1040, 90},
			{1130, 65}, {200, 140}, {410, 130}, {620, 125}, {850, 135},
		}
		for s, idx in stars {
			twinkle := u8(160 + int(math.sin(f64(total_time * 3.5 + f32(idx))) * 90.0))
			rl.DrawCircle(i32(s.x), i32(s.y), 1.5, rl.Color{255, 245, 210, twinkle})
		}

		moon_x := 720.0 - (camera.target.x - f32(SCREEN_W) / 2.0) * 0.08
		draw_level2_moon(moon_x, 130, 92)
		draw_level2_skyline(camera.target.x)

		rl.BeginMode2D(camera)

		draw_level2_platforms(platforms[:], environment_texture)
		draw_level2_communication_disk(map_data.checkpoint_pos.x, map_data.checkpoint_pos.y, total_time, disc_activated)
		draw_level2_extraction_beacon(map_data.extraction_pos.x, map_data.extraction_pos.y, total_time)
		draw_level3_laser_drop(&laser_drop, total_time)
		rl.DrawRectangle(i32(map_data.checkpoint_pos.x - 70), 270, 140, 36, rl.Color{18, 28, 48, 235})
		rl.DrawRectangleLinesEx(
			rl.Rectangle{map_data.checkpoint_pos.x - 70, 270, 140, 36},
			2,
			rl.Color{70, 220, 190, 255},
		)
		rl.DrawText("SHOP [E]", i32(map_data.checkpoint_pos.x - 38), 278, 16, rl.Color{100, 255, 220, 255})

		// Draw Vehicles (from vehicle.odin)
		draw_vehicle_enemies(vehicles[:], vehicle_enemies_texture)

		// Draw Ground Aliens
		for e in enemies {
			if !e.alive do continue
			wobble_y := f32(math.sin(f64(e.walk_anim))) * 2.0
			dest_pos := e.position + rl.Vector2{0, wobble_y}

			alien_source := rl.Rectangle{0, 0, f32(alien_texture.width), f32(alien_texture.height)}
			if e.facing_left do alien_source.width = -alien_source.width

			dest_rect := rl.Rectangle{dest_pos.x, dest_pos.y, 60, 60}
			tint := e.hit_flash > 0 ? rl.Color{255, 140, 140, 255} : rl.WHITE

			rl.DrawTexturePro(alien_texture, alien_source, dest_rect, rl.Vector2{30, 30}, 0, tint)

			rl.DrawRectangle(i32(e.position.x - 16), i32(e.position.y - 36), 32, 4, rl.Color{20, 20, 30, 200})
			health_w := i32(32.0 * (f32(e.health) / 20.0))
			if health_w > 0 do rl.DrawRectangle(i32(e.position.x - 16), i32(e.position.y - 36), health_w, 4, rl.Color{240, 60, 110, 255})
		}

		// Draw Bullets
		for b in bullets {
			if !b.active do continue
			if b.is_enemy {
				if b.is_vehicle {
					rl.DrawCircle(i32(b.position.x), i32(b.position.y), 7, rl.Color{255, 160, 30, 255})
					rl.DrawCircle(i32(b.position.x), i32(b.position.y), 3, rl.WHITE)
				} else {
					rl.DrawRectangleV(b.position - rl.Vector2{7, 3}, rl.Vector2{14, 6}, rl.Color{255, 60, 130, 255})
				}
			} else {
				rl.DrawRectangleV(b.position - rl.Vector2{8, 3}, rl.Vector2{16, 6}, rl.Color{70, 220, 255, 255})
				rl.DrawRectangleLinesEx(rl.Rectangle{b.position.x - 8, b.position.y - 3, 16, 6}, 1, rl.WHITE)
			}
		}

		// Draw Particles
		for p in particles {
			if !p.active do continue
			alpha := u8(255.0 * (1.0 - p.life_time / p.max_life))
			rl.DrawCircle(i32(p.position.x), i32(p.position.y), p.size, rl.Color{p.color.r, p.color.g, p.color.b, alpha})
		}

		if laser_flash_timer > 0 {
			rl.DrawLineEx(
				rl.Vector2{player_pos.x - 1200, laser_beam_y},
				rl.Vector2{player_pos.x + 1200, laser_beam_y},
				6,
				rl.Color{255, 245, 180, 230},
			)
			rl.DrawLineEx(
				rl.Vector2{player_pos.x - 1200, laser_beam_y},
				rl.Vector2{player_pos.x + 1200, laser_beam_y},
				2,
				rl.WHITE,
			)
		}

		// Draw Player
		if campaign.health > 0 {
			active_player_tex := player_texture
			if shoot_sprite_timer > 0 do active_player_tex = shooting_texture

			p_source := rl.Rectangle{0, 0, f32(active_player_tex.width), f32(active_player_tex.height)}
			if player_facing_left do p_source.width = -p_source.width
			p_dest := rl.Rectangle{player_pos.x, player_pos.y, 64, 64}
			p_tint := player_hit_flash > 0 ? rl.Color{255, 120, 120, 255} : rl.WHITE
			rl.DrawTexturePro(active_player_tex, p_source, p_dest, rl.Vector2{32, 32}, 0, p_tint)
		}

		if floating_text.active {
			c_str := strings.clone_to_cstring(floating_text.text, context.temp_allocator)
			rl.DrawText(c_str, i32(floating_text.position.x), i32(floating_text.position.y), 18, floating_text.color)
		}

		rl.EndMode2D()

		// SCREEN SPACE HUD
		rl.DrawRectangle(20, 20, 160, 20, rl.Color{15, 22, 35, 220})
		rl.DrawRectangleLines(20, 20, 160, 20, rl.Color{45, 65, 95, 255})
		hp_ratio := math.max(0.0, f32(campaign.health) / 100.0)
		rl.DrawRectangle(22, 22, i32(156.0 * hp_ratio), 16, rl.Color{210, 50, 60, 255})
		health_str := strings.clone_to_cstring(fmt.tprintf("HEALTH: %d", campaign.health), context.temp_allocator)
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
		draw_laser_hud_symbol(760, 20, campaign.lasers)
		draw_disc_status(disc_activated)

		if shop_open {
			mouse := rl.GetMousePosition()
			rl.DrawRectangle(0, 0, SCREEN_W, SCREEN_H, rl.Color{5, 8, 18, 220})
			rl.DrawRectangle(230, 125, 740, 410, rl.Color{18, 28, 48, 255})
			rl.DrawRectangleLinesEx(rl.Rectangle{230, 125, 740, 410}, 3, rl.Color{70, 220, 190, 255})
			rl.DrawText("ORBITAL SHOP", 470, 160, 32, rl.Color{90, 255, 210, 255})
			rl.DrawText("Spend score safely at the checkpoint", 405, 205, 18, rl.Color{190, 210, 230, 255})
			score_text := strings.clone_to_cstring(fmt.tprintf("SCORE: %d", campaign.score), context.temp_allocator)
			rl.DrawText(score_text, 520, 245, 22, rl.Color{255, 220, 100, 255})

			shop_buttons := [?]rl.Rectangle{
				{250, 275, 160, 125},
				{430, 275, 160, 125},
				{610, 275, 160, 125},
				{790, 275, 160, 125},
			}
			shop_labels := [?]string{"AMMO", "FUEL", "HEALTH", "LASER"}
			shop_costs := [?]i32{50, 50, 50, 100}
			for index := 0; index < len(shop_buttons); index += 1 {
				button := shop_buttons[index]
				hovered := rl.CheckCollisionPointRec(mouse, button)
				available := campaign.score >= shop_costs[index]
				button_color := available ? rl.Color{35, 105, 105, 255} : rl.Color{55, 60, 75, 255}
				if hovered && available do button_color = rl.Color{50, 160, 135, 255}
				rl.DrawRectangleRec(button, button_color)
				rl.DrawRectangleLinesEx(button, 2, available ? rl.Color{100, 255, 220, 255} : rl.Color{110, 120, 140, 255})
				label := strings.clone_to_cstring(shop_labels[index], context.temp_allocator)
				cost := strings.clone_to_cstring(fmt.tprintf("%d SCORE", shop_costs[index]), context.temp_allocator)
				rl.DrawText(label, i32(button.x) + 42, i32(button.y) + 24, 20, rl.WHITE)
				rl.DrawText(cost, i32(button.x) + 32, i32(button.y) + 58, 16, rl.Color{255, 220, 100, 255})
			}

			if shop_message != "" {
				message := strings.clone_to_cstring(shop_message, context.temp_allocator)
				rl.DrawText(message, (SCREEN_W - rl.MeasureText(message, 18)) / 2, 450, 18, rl.Color{255, 230, 120, 255})
			}
			rl.DrawRectangle(475, 480, 250, 38, rl.Color{45, 70, 90, 255})
			rl.DrawRectangleLines(475, 480, 250, 38, rl.Color{130, 170, 190, 255})
			rl.DrawText("E: CLOSE SHOP", 525, 491, 16, rl.WHITE)
		}

		// LEVEL 3 INTRO BANNER
		if intro_time < intro_duration {
			alpha_f := math.min(1.0, (intro_duration - intro_time) * 1.5)
			banner_alpha := u8(alpha_f * 240.0)

			rl.DrawRectangle(0, 180, SCREEN_W, 140, rl.Color{10, 15, 28, banner_alpha})
			rl.DrawRectangleLines(0, 180, SCREEN_W, 140, rl.Color{255, 165, 45, banner_alpha})

			lvl3_title :: "LEVEL 3: ORBITAL SIEGE"
			rl.DrawText(lvl3_title, (SCREEN_W - rl.MeasureText(lvl3_title, 34)) / 2, 200, 34, rl.Color{255, 215, 60, banner_alpha})

			lvl3_sub :: "Alien Gunships Descending! Destroy All Vehicles & Ground Forces!"
			rl.DrawText(lvl3_sub, (SCREEN_W - rl.MeasureText(lvl3_sub, 18)) / 2, 245, 18, rl.Color{210, 230, 255, banner_alpha})

			lvl3_hint :: "Collect the [L] Laser Drop and press [L] to vaporize enemies in a straight line!"
			rl.DrawText(lvl3_hint, (SCREEN_W - rl.MeasureText(lvl3_hint, 15)) / 2, 280, 15, rl.Color{255, 230, 120, banner_alpha})
		}

		// Game Over Screen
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

		rl.EndDrawing()
	}
}

// =========================================================================
// LEVEL 4: THE CLIFF SANCTUARY & SPACESHIP RECLAIM
// =========================================================================

Level4_Map_Data :: struct {
	platforms:      [24]Level2_Platform,
	platform_count: int,
	enemies:        [10]Level2_Enemy,
	enemy_count:    int,
	vehicles:       [5]Vehicle_Enemy,
	vehicle_count:  int,
	player_spawn:   rl.Vector2,
	checkpoint_pos: rl.Vector2,
	shop_pos:       rl.Vector2,
	spaceship_pos:  rl.Vector2,
}

Small_Alien :: struct {
	position:      rl.Vector2,
	velocity_y:    f32,
	facing_left:   bool,
	speed:         f32,
	health:        i32,
	alive:         bool,
	is_grounded:   bool,
	walk_anim:     f32,
	hit_flash:     f32,
	bite_cooldown: f32,
	fire_timer:    f32,
	fire_interval: f32,
	ground_y:      f32,
}

load_level4_map :: proc() -> Level4_Map_Data {
	path := locate_data_file("level4.txt")
	raw, read_err := os.read_entire_file_from_path(path, context.allocator)
	if read_err != nil {
		fmt.panicf("FATAL: could not read level4 map '%s': %v", path, read_err)
	}
	defer delete(raw)

	grid: [14]string
	row_count := 0
	text := string(raw)
	for line in strings.split_lines_iterator(&text) {
		trimmed := strings.trim_space(line)
		if len(trimmed) == 0 do continue
		if row_count < 14 {
			grid[row_count] = trimmed
			row_count += 1
		}
	}

	result: Level4_Map_Data
	result.player_spawn = rl.Vector2{155, 490}
	result.checkpoint_pos = rl.Vector2{1225, 385}
	result.shop_pos = rl.Vector2{650, 490}
	result.spaceship_pos = rl.Vector2{2420, 350}

	// 1. Scan Markers: P, L, C, G, S, N
	for r in 0 ..< row_count {
		for c in 0 ..< len(grid[r]) {
			ch := grid[r][c]
			pos := rl.Vector2{f32(c) * 50.0 + 25.0, f32(r) * 50.0 + 25.0}
			switch ch {
			case 'P':
				result.player_spawn = rl.Vector2{pos.x, 490.0}
			case 'C':
				result.checkpoint_pos = rl.Vector2{pos.x, f32(r) * 50.0 + 35.0}
			case 'S':
				result.spaceship_pos = rl.Vector2{pos.x, 350.0}
			}
		}
	}

	// 2. Parse Elevated Bridges ('=')
	plat_count := 0
	for r in 0 ..< row_count {
		c := 0
		for c < len(grid[r]) {
			if grid[r][c] == '=' {
				start_c := c
				for c < len(grid[r]) && grid[r][c] == '=' {
					c += 1
				}
				end_c := c - 1
				p_x := f32(start_c) * 50.0
				width := f32(end_c - start_c + 1) * 50.0
				p_y := f32(r) * 50.0 + 15.0
				shaft_w := f32(36.0)
				shaft_x := p_x + (width - shaft_w) / 2.0
				shaft_y := p_y + 28.0
				shaft_h := 560.0 - shaft_y
				if shaft_h < 20 do shaft_h = 20

				if plat_count < 24 {
					result.platforms[plat_count] = Level2_Platform{
						rect         = rl.Rectangle{p_x, p_y, width, 28.0},
						is_pillar    = true,
						pillar_shaft = rl.Rectangle{shaft_x, shaft_y, shaft_w, shaft_h},
					}
					plat_count += 1
				}
			} else {
				c += 1
			}
		}
	}

	// 3. Parse Ground Stepped Cliff Platforms ('#')
	top_rows: [51]int
	for c in 0 ..< 51 {
		top := -1
		for r in 0 ..< row_count {
			if c < len(grid[r]) && grid[r][c] == '#' {
				top = r
				break
			}
		}
		top_rows[c] = top
	}

	gc := 0
	for gc < 51 {
		tr := top_rows[gc]
		if tr == -1 {
			gc += 1
			continue
		}
		start_c := gc
		for gc < 51 && top_rows[gc] == tr {
			gc += 1
		}
		end_c := gc - 1
		p_x := f32(start_c) * 50.0
		width := f32(end_c - start_c + 1) * 50.0
		p_y := f32(tr) * 50.0
		height := 700.0 - p_y
		if height < 40 do height = 40

		if plat_count < 24 {
			result.platforms[plat_count] = Level2_Platform{
				rect      = rl.Rectangle{p_x, p_y, width, height},
				is_pillar = false,
			}
			plat_count += 1
		}
	}
	result.platform_count = plat_count

	// 4. Parse Vehicle Aliens ('V' / 'v')
	v_count := 0
	for r in 0 ..< row_count {
		for c in 0 ..< len(grid[r]) {
			ch := grid[r][c]
			if (ch == 'V' || ch == 'v') && v_count < 5 {
				vx := f32(c) * 50.0 + 25.0
				vy_target := f32(r) * 50.0 + 25.0
				result.vehicles[v_count] = Vehicle_Enemy{
					position      = rl.Vector2{vx, -80.0 - f32(v_count) * 45.0},
					target_y      = vy_target,
					patrol_min_x  = math.max(30.0, vx - 140.0),
					patrol_max_x  = math.min(LEVEL2_WORLD_WIDTH - 30.0, vx + 140.0),
					facing_left   = (v_count % 2 == 1),
					speed         = 55.0 + f32(v_count * 10),
					health        = 30,
					alive         = true,
					fire_timer    = 1.5 + f32(v_count) * 0.6,
					fire_interval = 2.4 + f32(v_count % 3) * 0.3,
					hover_anim    = f32(v_count) * 1.2,
					descended     = false,
				}
				v_count += 1
			}
		}
	}
	result.vehicle_count = v_count

	// 4. Parse Stationed Cliff Aliens ('E')
	e_count := 0
	for c in 0 ..< 51 {
		for r in 0 ..< row_count {
			if c < len(grid[r]) && grid[r][c] == 'E' && e_count < 10 {
				ex := f32(c) * 50.0 + 25.0
				ey := f32(460.0)
				p_min := ex - 60.0
				p_max := ex + 60.0

				for i in 0 ..< plat_count {
					p := result.platforms[i]
					if ex >= p.rect.x && ex <= p.rect.x + p.rect.width {
						if p.is_pillar && r <= 7 {
							ey = p.rect.y - 28.0
							p_min = math.max(p.rect.x + 15.0, ex - 60.0)
							p_max = math.min(p.rect.x + p.rect.width - 15.0, ex + 60.0)
							break
						} else if !p.is_pillar && r >= 7 {
							ey = p.rect.y - 28.0
							p_min = math.max(p.rect.x + 15.0, ex - 60.0)
							p_max = math.min(p.rect.x + p.rect.width - 15.0, ex + 60.0)
							break
						}
					}
				}

				result.enemies[e_count] = Level2_Enemy{
					position      = rl.Vector2{ex, ey},
					patrol_min_x  = p_min,
					patrol_max_x  = p_max,
					facing_left   = (e_count % 2 == 1),
					speed         = 50.0 + f32((e_count * 9) % 25),
					health        = 25,
					alive         = true,
					fire_timer    = 1.0 + f32(e_count) * 0.35,
					fire_interval = 2.0 + f32((e_count * 3) % 4) * 0.2,
				}
				e_count += 1
			}
		}
	}
	result.enemy_count = e_count

	return result
}

// Main Level 4 Entry Point
show_level_four_animation :: proc(
	campaign: ^Campaign_State,
	spaceship_texture, player_texture, shooting_texture, environment_texture, alien_texture: rl.Texture2D,
	vehicle_enemies_texture: rl.Texture2D = rl.Texture2D{},
) {
	map_data := load_level4_map()
	platforms := map_data.platforms
	enemies := map_data.enemies
	vehicles := map_data.vehicles
	supply_drops := create_level4_supply_drops(platforms[:])

	small_aliens: [24]Small_Alien

	player_pos := map_data.player_spawn
	checkpoint_spawn := player_pos
	player_vel := rl.Vector2{0, 0}
	player_facing_left := false
	player_is_grounded := false
	player_hit_flash: f32 = 0

	shoot_sprite_timer: f32 = 0
	shoot_cooldown: f32 = 0

	disc_activated := false
	shop_open := false
	shop_message := ""
	laser_flash_timer: f32 = 0.0
	laser_beam_y: f32 = 0.0

	// Spaceship Reclaiming State
	spaceship_pos := map_data.spaceship_pos
	spaceship_reclaimed := false
	spaceship_boarded := false
	spaceship_takeoff_timer: f32 = 0.0
	spaceship_velocity := rl.Vector2{0, 0}
	mission_complete := false
	mission_complete_timer: f32 = 0.0

	bullets: [96]Level2_Bullet
	particles: [128]Level2_Particle
	floating_text: Level2_Floating_Text

	camera := rl.Camera2D{
		offset = rl.Vector2{f32(SCREEN_W) / 2.0, f32(SCREEN_H) / 2.0},
		target = player_pos,
		zoom   = 1.0,
	}

	total_time: f32 = 0.0
	intro_time: f32 = 0.0
	intro_duration: f32 = 1.5

	for !rl.WindowShouldClose() {
		dt := rl.GetFrameTime()
		if dt > 0.05 do dt = 0.05
		total_time += dt
		intro_time = math.min(intro_time + dt, intro_duration)
		laser_flash_timer = math.max(laser_flash_timer - dt, 0.0)

		// Respawn after death
		if rl.IsKeyPressed(.R) && campaign.health <= 0 && campaign.lives > 0 {
			player_pos = checkpoint_spawn
			player_vel = rl.Vector2{0, 0}
			campaign.health = 100
			campaign.life_lost = false
			for &b in bullets do b.active = false
		}

		if rl.IsKeyPressed(.ESCAPE) {
			return
		}

		if campaign.health <= 0 && !campaign.life_lost {
			campaign.lives -= 1
			campaign.life_lost = true
		}

		shop_zone := rl.Rectangle{
			map_data.shop_pos.x - 120.0,
			map_data.shop_pos.y - 100.0,
			240.0,
			170.0,
		}
		shop_player_rect := rl.Rectangle{
			player_pos.x - 18.0,
			player_pos.y - 28.0,
			36.0,
			56.0,
		}
		if rl.IsKeyPressed(.E) {
			if shop_open {
				shop_open = false
			} else if rl.CheckCollisionRecs(shop_zone, shop_player_rect) &&
				campaign.health > 0 && !spaceship_boarded && !mission_complete {
				shop_open = true
				player_vel = rl.Vector2{}
				for &b in bullets do b.active = false
			}
		}

		if shop_open {
			mouse := rl.GetMousePosition()
			buttons := [?]rl.Rectangle{
				{250, 275, 160, 125},
				{430, 275, 160, 125},
				{610, 275, 160, 125},
				{790, 275, 160, 125},
			}
			costs := [?]i32{50, 50, 50, 100}
			if rl.IsMouseButtonPressed(.LEFT) {
				if rl.CheckCollisionPointRec(mouse, rl.Rectangle{475, 480, 250, 38}) {
					shop_open = false
				}
				for index := 0; index < len(buttons); index += 1 {
					if !rl.CheckCollisionPointRec(mouse, buttons[index]) do continue
					if campaign.score < costs[index] {
						shop_message = "NOT ENOUGH SCORE"
						continue
					}

					campaign.score -= costs[index]
					#partial switch Level2_Shop_Item(index) {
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
						campaign.lasers += 1
						shop_message = "+1 LASER CHARGE"
					}
					break
				}
			}
		}

		// PLAYER UPDATE
		if campaign.health > 0 && !shop_open && !spaceship_boarded && !mission_complete {
			move_dir: f32 = 0.0
			if rl.IsKeyDown(.A) || rl.IsKeyDown(.LEFT) do move_dir -= 1.0
			if rl.IsKeyDown(.D) || rl.IsKeyDown(.RIGHT) do move_dir += 1.0

			if rl.IsKeyPressed(.A) || rl.IsKeyPressed(.LEFT) do player_facing_left = true
			if rl.IsKeyPressed(.D) || rl.IsKeyPressed(.RIGHT) do player_facing_left = false

			if move_dir != 0.0 && campaign.fuel > 0 {
				if rl.IsKeyPressed(.A) || rl.IsKeyPressed(.D) ||
					rl.IsKeyPressed(.LEFT) || rl.IsKeyPressed(.RIGHT) {
					campaign.fuel = math.max(campaign.fuel - 1.0, 0.0)
				}
				player_facing_left = move_dir < 0.0
			}

			walk_speed: f32 = 240.0
			old_x := player_pos.x
			player_pos.x += move_dir * walk_speed * dt

			// Solid cliff wall collision resolution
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

			// Jumping & Jetpack
			if (rl.IsKeyPressed(.W) || rl.IsKeyPressed(.UP)) && player_is_grounded {
				player_vel.y = -500.0
				player_is_grounded = false
				spawn_level2_particles(&particles, player_pos + rl.Vector2{0, 26}, 6, rl.Color{100, 200, 255, 220}, 120)
			} else if (rl.IsKeyDown(.W) || rl.IsKeyDown(.UP)) && !player_is_grounded && campaign.fuel > 0 {
				player_vel.y -= 780.0 * dt
				if player_vel.y < -320.0 do player_vel.y = -320.0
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

			player_is_grounded = false
			player_left := player_pos.x - player_half_width
			player_right := player_pos.x + player_half_width
			new_bottom := player_pos.y + player_half_height

			best_landing_y := f32(9999.0)
			for p in platforms {
				support_left := math.max(player_left, p.rect.x)
				support_right := math.min(player_right, p.rect.x + p.rect.width)
				support_width := math.max(0.0, support_right - support_left)
				standing_on_platform := player_left >= p.rect.x && player_right <= p.rect.x + p.rect.width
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

			player_pos.x = clamp(player_pos.x, 24.0, LEVEL2_WORLD_WIDTH - 24.0)

			shoot_sprite_timer = math.max(shoot_sprite_timer - dt, 0.0)
			shoot_cooldown = math.max(shoot_cooldown - dt, 0.0)
			player_hit_flash = math.max(player_hit_flash - dt, 0.0)

			// Shooting action: SPACE or Left Click
			if (rl.IsKeyDown(.SPACE) || rl.IsMouseButtonDown(.LEFT)) && shoot_cooldown <= 0 && campaign.ammo > 0 {
				campaign.ammo -= 1
				shoot_cooldown = 0.2
				shoot_sprite_timer = 0.18
				play_shot_sound()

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

			// ORBITAL LASER: KEY "L"
			if rl.IsKeyPressed(.L) {
				if campaign.lasers > 0 {
					campaign.lasers -= 1
					laser_flash_timer = 0.35
					laser_beam_y = player_pos.y
					kills := 0

					for &e in enemies {
						if e.alive && math.abs(e.position.y - laser_beam_y) < 45.0 {
							e.alive = false
							e.health = 0
							campaign.score += 10
							kills += 1
							spawn_level2_particles(&particles, e.position, 28, rl.Color{255, 60, 140, 255}, 220)
						}
					}

					for &v in vehicles {
						if v.alive && math.abs(v.position.y - laser_beam_y) < 55.0 {
							v.alive = false
							v.health = 0
							campaign.score += 50
							kills += 1
							spawn_level2_particles(&particles, v.position, 45, rl.Color{255, 180, 50, 255}, 280)
						}
					}

					for &sa in small_aliens {
						if sa.alive && math.abs(sa.position.y - laser_beam_y) < 45.0 {
							sa.alive = false
							sa.health = 0
							campaign.score += 10
							kills += 1
							spawn_level2_particles(&particles, sa.position, 18, rl.Color{140, 255, 70, 255}, 180)
						}
					}

					floating_text = Level2_Floating_Text{
						text      = fmt.tprintf("ORBITAL LASER! %d ENEMIES VAPORIZED!", kills),
						position  = rl.Vector2{player_pos.x - 120, player_pos.y - 40},
						color     = rl.Color{255, 235, 90, 255},
						life_time = 2.2,
						active    = true,
					}
					spawn_level2_particles(&particles, player_pos, 25, rl.Color{255, 240, 100, 255}, 200)
				} else {
					floating_text = Level2_Floating_Text{
						text      = "NO LASER CHARGES!",
						position  = rl.Vector2{player_pos.x - 90, player_pos.y - 40},
						color     = rl.Color{255, 80, 80, 255},
						life_time = 1.5,
						active    = true,
					}
				}
			}

			// Checkpoint Activation
			if !disc_activated && math.abs(player_pos.x - map_data.checkpoint_pos.x) < 45.0 &&
				math.abs(player_pos.y - map_data.checkpoint_pos.y) < 55.0 {
				if level_previous_vehicle_enemies_cleared(vehicles[:], map_data.checkpoint_pos.x) &&
					level_previous_enemies_cleared(enemies[:], map_data.checkpoint_pos.x) {
					checkpoint_pos := map_data.checkpoint_pos + rl.Vector2{0, -15}
					activated := activate_checkpoint(
						&disc_activated,
						&checkpoint_spawn,
						checkpoint_pos,
						&particles,
					)
					if activated {
						floating_text = Level2_Floating_Text{
							text      = "CLIFF CHECKPOINT ACTIVATED!",
							position  = map_data.checkpoint_pos + rl.Vector2{-100, -40},
							color     = rl.Color{65, 255, 200, 255},
							life_time = 2.5,
							active    = true,
						}
					}
				} else {
					floating_text = Level2_Floating_Text{
						text      = "CHECKPOINT LOCKED: ELIMINATE REMAINING ENEMIES",
						position  = map_data.checkpoint_pos + rl.Vector2{-170, -40},
						color     = rl.Color{255, 100, 110, 255},
						life_time = 1.5,
						active    = true,
					}
				}
			}

			// Random supply drop collection
			for &drop in supply_drops {
				if drop.collected do continue
				crate_rect := rl.Rectangle{drop.position.x - 16, drop.position.y, 32, 32}
				player_rect := rl.Rectangle{player_pos.x - 18, player_pos.y - 28, 36, 56}
				on_drop_platform := player_on_drop_platform(
					player_pos,
					player_is_grounded,
					platforms[:],
					drop.position.x,
					drop.position.y + 28.0,
				)
				if on_drop_platform && rl.CheckCollisionRecs(crate_rect, player_rect) {
					drop.collected = true
					reward_text := "+100 AMMO"
					reward_color := rl.Color{120, 200, 255, 255}
					switch drop.reward {
					case .Ammo:
						campaign.ammo += 100
					case .Fuel:
						campaign.fuel = math.min(campaign.fuel + 100.0, 100.0)
						reward_text = "+100 FUEL"
						reward_color = rl.Color{240, 180, 60, 255}
					case .Health:
						campaign.health = math.min(campaign.health + 100, 100)
						reward_text = "+100 HEALTH"
						reward_color = rl.Color{80, 240, 160, 255}
					case .Laser:
						campaign.lasers += 1
						reward_text = "+1 LASER CHARGE"
						reward_color = rl.Color{255, 220, 80, 255}
					}
					floating_text = Level2_Floating_Text{
						text      = reward_text,
						position  = drop.position + rl.Vector2{-75, -20},
						color     = reward_color,
						life_time = 2.0,
						active    = true,
					}
					spawn_level2_particles(&particles, drop.position + rl.Vector2{0, 14}, 24, reward_color, 180)
				}
			}

			// Spaceship Reclaim Interaction
			dist_to_ship := math.abs(player_pos.x - spaceship_pos.x)
			if dist_to_ship < 90.0 && math.abs(player_pos.y - spaceship_pos.y) < 80.0 {
				level4_enemies_remaining := false
				for enemy in enemies do if enemy.alive do level4_enemies_remaining = true
				for vehicle in vehicles do if vehicle.alive do level4_enemies_remaining = true
				for alien in small_aliens do if alien.alive do level4_enemies_remaining = true

				if level4_enemies_remaining {
					if rl.IsKeyPressed(.E) {
						floating_text = Level2_Floating_Text{
							text      = "GATE LOCKED: ELIMINATE REMAINING ENEMIES",
							position  = spaceship_pos + rl.Vector2{-180, -70},
							color     = rl.Color{255, 100, 110, 255},
							life_time = 2.0,
							active    = true,
						}
					}
				} else if rl.IsKeyPressed(.E) || dist_to_ship < 40.0 {
					spaceship_reclaimed = true
					spaceship_boarded = true
					spaceship_takeoff_timer = 0.0
					floating_text = Level2_Floating_Text{
						text      = "SPACESHIP RECLAIMED! ENGAGING ENGINES!",
						position  = spaceship_pos + rl.Vector2{-140, -60},
						color     = rl.Color{80, 255, 180, 255},
						life_time = 3.0,
						active    = true,
					}
					spawn_level2_particles(&particles, spaceship_pos, 45, rl.Color{80, 240, 255, 255}, 240)
				}
			}
		}

		// -------------------------------------------------------------
		// SPACESHIP BOARDED & TAKEOFF ESCAPE SEQUENCE
		// -------------------------------------------------------------
		if spaceship_boarded {
			spaceship_takeoff_timer += dt
			if spaceship_takeoff_timer > 0.8 {
				// Ship elevates and launches diagonally into orbit
				spaceship_velocity.x += 240.0 * dt
				spaceship_velocity.y -= 300.0 * dt
				spaceship_pos += spaceship_velocity * dt

				// Thruster particles
				thruster_left := spaceship_pos + rl.Vector2{-28, 18}
				thruster_right := spaceship_pos + rl.Vector2{28, 18}
				spawn_level2_particles(&particles, thruster_left, 3, rl.Color{255, 160, 40, 240}, 90)
				spawn_level2_particles(&particles, thruster_right, 3, rl.Color{80, 220, 255, 240}, 90)
			}

			if spaceship_takeoff_timer > 2.5 && !mission_complete {
				final_tex := load_texture_asset("final-alien.png")
				defer rl.UnloadTexture(final_tex)
				show_level_five_animation(
					campaign,
					spaceship_texture,
					player_texture,
					shooting_texture,
					environment_texture,
					alien_texture,
					vehicle_enemies_texture,
					final_tex,
				)
				return
			}
		}

		if mission_complete do mission_complete_timer += dt

		// Camera Tracking
		target_focus_x := player_pos.x
		if spaceship_boarded do target_focus_x = spaceship_pos.x
		cam_target_x := target_focus_x + (player_facing_left ? -80.0 : 80.0)
		cam_target_x = clamp(cam_target_x, f32(SCREEN_W) / 2.0, LEVEL2_WORLD_WIDTH - f32(SCREEN_W) / 2.0)
		camera.target.x += (cam_target_x - camera.target.x) * 5.0 * dt
		camera.target.y = f32(SCREEN_H) / 2.0

		for &drop in supply_drops {
			if !drop.collected && drop.position.y < drop.target_y {
				drop.position.y += 45.0 * dt
			}
		}

		if floating_text.active {
			floating_text.position.y -= 25.0 * dt
			floating_text.life_time -= dt
			if floating_text.life_time <= 0 do floating_text.active = false
		}

		if !shop_open {
			update_vehicle_enemies(&vehicles, &bullets, &particles, player_pos, camera.target.x, dt)
		}

		// -------------------------------------------------------------
		// SMALL ALIENS AI: HUNT & PURSUE PLAYER DOWN THE CLIFFS
		// -------------------------------------------------------------
		if !shop_open {
			for &sa in small_aliens {
			if !sa.alive do continue

			sa.hit_flash = math.max(sa.hit_flash - dt, 0.0)
			sa.bite_cooldown = math.max(sa.bite_cooldown - dt, 0.0)
			sa.walk_anim += dt * 10.0

			// Target player X position
			dir_x: f32 = player_pos.x < sa.position.x ? -1.0 : 1.0
			sa.facing_left = dir_x < 0.0
			sa.position.x += dir_x * sa.speed * dt

			sa.position.y = sa.ground_y
			sa.is_grounded = true

			// Stay on the platform beneath the spawn point.
			for platform in platforms {
				if math.abs(platform.rect.y - (sa.ground_y + 16.0)) > 2.0 do continue
				sa.position.x = clamp(
					sa.position.x,
					platform.rect.x + 18.0,
					platform.rect.x + platform.rect.width - 18.0,
				)
				break
			}

			// Shoot at the player while within the screen/camera range.
			dist_to_p := length(player_pos - sa.position)
			if dist_to_p < 600.0 && campaign.health > 0 && !spaceship_boarded {
				sa.fire_timer -= dt
				if sa.fire_timer <= 0.0 {
					sa.fire_timer = sa.fire_interval
					play_shot_sound()
					aim_dir := normalize(player_pos - sa.position)
					bullet_spawn := sa.position + rl.Vector2{aim_dir.x * 18.0, aim_dir.y * 8.0}
					for &b in bullets {
						if b.active do continue
						b = Level2_Bullet{
							position   = bullet_spawn,
							velocity   = aim_dir * 260.0,
							damage     = 8,
							is_enemy   = true,
							is_vehicle = false,
							active     = true,
							life_time  = 0,
						}
						break
					}
					spawn_level2_particles(&particles, bullet_spawn, 4, rl.Color{255, 80, 140, 240}, 90)
				}
			}

			// Melee bite attack on contact with player
			if campaign.health > 0 && !spaceship_boarded {
				p_dist := length(sa.position - player_pos)
				if p_dist < 28.0 && sa.bite_cooldown <= 0.0 {
					sa.bite_cooldown = 1.0
					campaign.health = math.max(0, campaign.health - 8)
					player_hit_flash = 0.25
					spawn_level2_particles(&particles, sa.position, 10, rl.Color{255, 60, 60, 255}, 120)
					sa.position.x -= dir_x * 20.0
				}
			}
		}
		}

		// -------------------------------------------------------------
		// CLIFF ALIENS UPDATE & ANGLED SNIPING
		// -------------------------------------------------------------
		if !shop_open {
			for &e in enemies {
			if !e.alive do continue
			e.hit_flash = math.max(e.hit_flash - dt, 0.0)
			e.walk_anim += dt * 6.0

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

			// Angled cliff shooting AI
			in_view := math.abs(e.position.x - camera.target.x) <= f32(SCREEN_W) / 2.0 + 50.0
			if in_view && campaign.health > 0 && !spaceship_boarded {
				e.fire_timer -= dt
				if e.fire_timer <= 0.0 {
					e.fire_timer = e.fire_interval
					play_shot_sound()

					aim_vec := normalize(player_pos - e.position)
					bullet_spawn := e.position + rl.Vector2{aim_vec.x * 22.0, aim_vec.y * 10.0}

					for &b in bullets {
						if !b.active {
							b = Level2_Bullet{
								position  = bullet_spawn,
								velocity  = aim_vec * 300.0,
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
		// BULLETS UPDATE & MULTI-TARGET HIT RESOLUTION
		// -------------------------------------------------------------
		for &b in bullets {
			if !b.active do continue
			b.position += b.velocity * dt
			b.life_time += dt

			if b.position.x < -30 || b.position.x > LEVEL2_WORLD_WIDTH + 30 || b.life_time > 3.5 {
				b.active = false
				continue
			}

			// Wall collision
			hit_platform := false
			for p in platforms {
				if rl.CheckCollisionPointRec(b.position, p.rect) {
					hit_platform = true
					break
				}
			}
			if hit_platform {
				b.active = false
				spawn_level2_particles(&particles, b.position, 4, rl.Color{80, 220, 255, 200}, 80)
				continue
			}

			// Player bullet collisions
			if !b.is_enemy {
				// vs Cliff Enemies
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
							campaign.score += 10
							spawn_level2_particles(&particles, e.position, 22, rl.Color{255, 60, 140, 255}, 180)
						}
						break
					}
				}
				if !b.active do continue

				// vs Small Aliens
				for &sa in small_aliens {
					if !sa.alive do continue
					sa_rect := rl.Rectangle{sa.position.x - 16, sa.position.y - 16, 32, 32}
					if rl.CheckCollisionCircleRec(b.position, 6.0, sa_rect) {
						b.active = false
						sa.health -= b.damage
						sa.hit_flash = 0.15
						spawn_level2_particles(&particles, b.position, 6, rl.Color{130, 255, 60, 255}, 110)
						if sa.health <= 0 {
							sa.alive = false
							campaign.score += 10
							spawn_level2_particles(&particles, sa.position, 16, rl.Color{140, 255, 70, 255}, 160)
						}
						break
					}
				}
				if !b.active do continue

				// vs Vehicle Aliens
				for &v in vehicles {
					if !v.alive do continue
					v_rect := rl.Rectangle{v.position.x - 36, v.position.y - 28, 72, 56}
					if rl.CheckCollisionCircleRec(b.position, 8.0, v_rect) {
						b.active = false
						v.health -= b.damage
						v.hit_flash = 0.18
						spawn_level2_particles(&particles, b.position, 10, rl.Color{255, 180, 40, 255}, 140)
						if v.health <= 0 {
							v.alive = false
							campaign.score += 50
							spawn_level2_particles(&particles, v.position, 38, rl.Color{255, 140, 30, 255}, 280)
						}
						break
					}
				}
				if !b.active do continue

			} else {
				// Enemy bullet vs Player
				if campaign.health > 0 && !spaceship_boarded {
					player_rect := rl.Rectangle{player_pos.x - 16, player_pos.y - 26, 32, 52}
					if rl.CheckCollisionCircleRec(b.position, 5.0, player_rect) {
						b.active = false
						campaign.health = math.max(0, campaign.health - b.damage)
						player_hit_flash = 0.22
						spawn_level2_particles(&particles, b.position, 10, rl.Color{255, 70, 70, 255}, 140)
					}
				}
			}
		}

		// Particles update
		for &p in particles {
			if !p.active do continue
			p.position += p.velocity * dt
			p.life_time += dt
			if p.life_time >= p.max_life do p.active = false
		}

		// =============================================================
		// RENDERING
		// =============================================================
		rl.BeginDrawing()
		rl.ClearBackground(rl.Color{10, 14, 26, 255})

		// Background: Blood Moon and Mountain Skyline
		moon_x := 720.0 - (camera.target.x - f32(SCREEN_W) / 2.0) * 0.08
		draw_level2_moon(moon_x, 130, 92)
		draw_level2_skyline(camera.target.x)

		rl.BeginMode2D(camera)

		// Platforms & Cliffs
		draw_level2_platforms(platforms[:], environment_texture)
		draw_level2_communication_disk(map_data.checkpoint_pos.x, map_data.checkpoint_pos.y, total_time, disc_activated)
		for &drop in supply_drops do draw_level2_supply_drop(&drop, total_time, 4)
		rl.DrawRectangle(i32(map_data.shop_pos.x - 70), i32(map_data.shop_pos.y - 90), 140, 36, rl.Color{18, 28, 48, 235})
		rl.DrawRectangleLinesEx(
			rl.Rectangle{map_data.shop_pos.x - 70, map_data.shop_pos.y - 90, 140, 36},
			2,
			rl.Color{70, 220, 190, 255},
		)
		rl.DrawText("SHOP [E]", i32(map_data.shop_pos.x - 38), i32(map_data.shop_pos.y - 82), 16, rl.Color{100, 255, 220, 255})

		// Draw Stationed Cliff Aliens
		for e in enemies {
			if !e.alive do continue
			wobble_y := f32(math.sin(f64(e.walk_anim))) * 2.0
			dest_pos := e.position + rl.Vector2{0, wobble_y}

			alien_source := rl.Rectangle{0, 0, f32(alien_texture.width), f32(alien_texture.height)}
			if e.facing_left do alien_source.width = -alien_source.width
			dest_rect := rl.Rectangle{dest_pos.x, dest_pos.y, 60, 60}
			tint := e.hit_flash > 0 ? rl.Color{255, 140, 140, 255} : rl.WHITE

			rl.DrawTexturePro(alien_texture, alien_source, dest_rect, rl.Vector2{30, 30}, 0, tint)

			rl.DrawRectangle(i32(e.position.x - 16), i32(e.position.y - 36), 32, 4, rl.Color{20, 20, 30, 200})
			health_w := i32(32.0 * (f32(e.health) / 25.0))
			if health_w > 0 do rl.DrawRectangle(i32(e.position.x - 16), i32(e.position.y - 36), health_w, 4, rl.Color{240, 60, 110, 255})
		}

		draw_vehicle_enemies(vehicles[:], vehicle_enemies_texture)

		// Draw Small Swarming Aliens
		for sa in small_aliens {
			if !sa.alive do continue
			sa_source := rl.Rectangle{0, 0, f32(alien_texture.width), f32(alien_texture.height)}
			if sa.facing_left do sa_source.width = -sa_source.width
			sa_dest := rl.Rectangle{sa.position.x, sa.position.y, 34, 34}
			sa_tint := sa.hit_flash > 0 ? rl.Color{255, 120, 120, 255} : rl.Color{255, 160, 80, 255}
			rl.DrawTexturePro(alien_texture, sa_source, sa_dest, rl.Vector2{17, 17}, 0, sa_tint)
		}

		// Draw Player Spaceship resting on cliff
		ship_source := rl.Rectangle{0, 0, f32(spaceship_texture.width), f32(spaceship_texture.height)}
		ship_rect := rl.Rectangle{spaceship_pos.x, spaceship_pos.y, 86, 86}
		rl.DrawTexturePro(spaceship_texture, ship_source, ship_rect, rl.Vector2{43, 43}, 0, rl.WHITE)

		// Spaceship landing gear & beacon
		if !spaceship_boarded {
			beacon_pulse := u8(180 + i32(math.sin(f64(total_time * 6.0)) * 60.0))
			rl.DrawCircleLines(i32(spaceship_pos.x), i32(spaceship_pos.y), 50, rl.Color{80, 255, 180, beacon_pulse})
			rl.DrawText("[E] RECLAIM SHIP", i32(spaceship_pos.x - 48), i32(spaceship_pos.y - 55), 13, rl.Color{80, 255, 180, 255})
		}

		// Draw Bullets
		for b in bullets {
			if !b.active do continue
			if b.is_enemy {
				if b.is_vehicle {
					// Heavy Plasma Bolt
					rl.DrawCircle(i32(b.position.x), i32(b.position.y), 8, rl.Color{255, 120, 30, 255})
					rl.DrawCircle(i32(b.position.x), i32(b.position.y), 4, rl.WHITE)
				} else {
					rl.DrawRectangleV(b.position - rl.Vector2{7, 3}, rl.Vector2{14, 6}, rl.Color{255, 60, 130, 255})
				}
			} else {
				rl.DrawRectangleV(b.position - rl.Vector2{8, 3}, rl.Vector2{16, 6}, rl.Color{70, 220, 255, 255})
				rl.DrawRectangleLinesEx(rl.Rectangle{b.position.x - 8, b.position.y - 3, 16, 6}, 1, rl.WHITE)
			}
		}

		// Draw Particles
		for p in particles {
			if !p.active do continue
			alpha := u8(255.0 * (1.0 - p.life_time / p.max_life))
			rl.DrawCircle(i32(p.position.x), i32(p.position.y), p.size, rl.Color{p.color.r, p.color.g, p.color.b, alpha})
		}

		if laser_flash_timer > 0 {
			rl.DrawLineEx(
				rl.Vector2{player_pos.x - 1200, laser_beam_y},
				rl.Vector2{player_pos.x + 1200, laser_beam_y},
				6,
				rl.Color{255, 245, 180, 230},
			)
			rl.DrawLineEx(
				rl.Vector2{player_pos.x - 1200, laser_beam_y},
				rl.Vector2{player_pos.x + 1200, laser_beam_y},
				2,
				rl.WHITE,
			)
		}

		// Draw Player
		if campaign.health > 0 && !spaceship_boarded {
			active_player_tex := player_texture
			if shoot_sprite_timer > 0 do active_player_tex = shooting_texture

			p_source := rl.Rectangle{0, 0, f32(active_player_tex.width), f32(active_player_tex.height)}
			if player_facing_left do p_source.width = -p_source.width
			p_dest := rl.Rectangle{player_pos.x, player_pos.y, 64, 64}
			p_tint := player_hit_flash > 0 ? rl.Color{255, 120, 120, 255} : rl.WHITE
			rl.DrawTexturePro(active_player_tex, p_source, p_dest, rl.Vector2{32, 32}, 0, p_tint)
		}

		if floating_text.active {
			c_str := strings.clone_to_cstring(floating_text.text, context.temp_allocator)
			rl.DrawText(c_str, i32(floating_text.position.x), i32(floating_text.position.y), 18, floating_text.color)
		}

		rl.EndMode2D()

		// SCREEN SPACE HUD
		rl.DrawRectangle(20, 20, 160, 20, rl.Color{15, 22, 35, 220})
		rl.DrawRectangleLines(20, 20, 160, 20, rl.Color{45, 65, 95, 255})
		hp_ratio := math.max(0.0, f32(campaign.health) / 100.0)
		rl.DrawRectangle(22, 22, i32(156.0 * hp_ratio), 16, rl.Color{210, 50, 60, 255})
		health_str := strings.clone_to_cstring(fmt.tprintf("HEALTH: %d", campaign.health), context.temp_allocator)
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
		draw_laser_hud_symbol(760, 20, campaign.lasers)
		draw_disc_status(disc_activated)

		// Objective text banner
		rl.DrawText("OBJECTIVE: SCALE THE CLIFFS, PURGE THE SWARM & RECLAIM THE SPACESHIP!", 240, 55, 15, rl.Color{255, 200, 90, 220})

		if shop_open {
			rl.DrawRectangle(0, 0, SCREEN_W, SCREEN_H, rl.Color{5, 8, 18, 220})
			rl.DrawRectangle(230, 125, 740, 410, rl.Color{18, 28, 48, 255})
			rl.DrawRectangleLinesEx(rl.Rectangle{230, 125, 740, 410}, 3, rl.Color{70, 220, 190, 255})
			rl.DrawText("CLIFF SHOP", 495, 160, 32, rl.Color{90, 255, 210, 255})
			rl.DrawText("Spend score safely before the checkpoint", 405, 205, 18, rl.Color{190, 210, 230, 255})
			score_text := strings.clone_to_cstring(fmt.tprintf("SCORE: %d", campaign.score), context.temp_allocator)
			rl.DrawText(score_text, 520, 245, 22, rl.Color{255, 220, 100, 255})

			shop_buttons := [?]rl.Rectangle{
				{250, 280, 150, 95},
				{410, 280, 150, 95},
				{570, 280, 150, 95},
				{730, 280, 150, 95},
			}
			shop_labels := [?]string{"AMMO", "FUEL", "HEALTH", "LASER"}
			shop_costs := [?]i32{50, 50, 50, 100}
			for index := 0; index < len(shop_buttons); index += 1 {
				button := shop_buttons[index]
				hovered := rl.CheckCollisionPointRec(rl.GetMousePosition(), button)
				available := campaign.score >= shop_costs[index]
				button_color := available ? rl.Color{35, 105, 105, 255} : rl.Color{55, 60, 75, 255}
				if hovered && available do button_color = rl.Color{50, 160, 135, 255}
				rl.DrawRectangleRec(button, button_color)
				rl.DrawRectangleLinesEx(button, 2, available ? rl.Color{100, 255, 220, 255} : rl.Color{110, 120, 140, 255})
				label := strings.clone_to_cstring(shop_labels[index], context.temp_allocator)
				cost := strings.clone_to_cstring(fmt.tprintf("%d SCORE", shop_costs[index]), context.temp_allocator)
				rl.DrawText(label, i32(button.x) + 42, i32(button.y) + 24, 20, rl.WHITE)
				rl.DrawText(cost, i32(button.x) + 32, i32(button.y) + 58, 16, rl.Color{255, 220, 100, 255})
			}

			if shop_message != "" {
				message := strings.clone_to_cstring(shop_message, context.temp_allocator)
				rl.DrawText(message, (SCREEN_W - rl.MeasureText(message, 18)) / 2, 450, 18, rl.Color{255, 230, 120, 255})
			}
			rl.DrawRectangle(475, 480, 250, 38, rl.Color{45, 70, 90, 255})
			rl.DrawRectangleLines(475, 480, 250, 38, rl.Color{130, 170, 190, 255})
			rl.DrawText("E: CLOSE SHOP", 525, 491, 16, rl.WHITE)
		}

		// Game Over Screen
		if campaign.health <= 0 {
			rl.DrawRectangle(0, 0, SCREEN_W, SCREEN_H, rl.Color{10, 14, 24, 200})
			if campaign.lives <= 0 {
				message := strings.clone_to_cstring("Couldn't survive before the Last Orbit", context.temp_allocator)
				rl.DrawText(message, (SCREEN_W - rl.MeasureText(message, 28)) / 2, 280, 28, rl.Color{255, 70, 80, 255})
			} else {
				rl.DrawText("MISSION FAILED", (SCREEN_W - rl.MeasureText("MISSION FAILED", 32)) / 2, 280, 32, rl.Color{255, 70, 80, 255})
				rl.DrawText("Press [R] to Respawn at Cliff", (SCREEN_W - rl.MeasureText("Press [R] to Respawn at Cliff", 18)) / 2, 330, 18, rl.RAYWHITE)
			}
			rl.DrawText("Press [ESC] to Exit", (SCREEN_W - rl.MeasureText("Press [ESC] to Exit", 16)) / 2, 365, 16, rl.Color{160, 175, 200, 255})
		}

		rl.EndDrawing()
	}
}


// =========================================================================
// LEVEL 5: OPEN SPACE — SUBWAY SURFER LANES, FINAL BOSS, SANCTUARY PLANET
// =========================================================================

LEVEL5_WORLD_WIDTH  :: f32(5600.0)
LEVEL5_WORLD_HEIGHT :: f32(700.0)
LEVEL5_PLANET_POS   :: rl.Vector2{5100.0, 350.0}
LEVEL5_BOSS_SPAWN   :: rl.Vector2{4350.0, 350.0}
LEVEL5_PLAYER_START :: rl.Vector2{250.0, 350.0}
LEVEL5_BOSS_MAX_HP  :: i32(500)

// 5 horizontal lanes (y positions of their centres)
LEVEL5_LANE_Y0 :: f32(110.0)
LEVEL5_LANE_Y1 :: f32(230.0)
LEVEL5_LANE_Y2 :: f32(350.0)
LEVEL5_LANE_Y3 :: f32(470.0)
LEVEL5_LANE_Y4 :: f32(590.0)
LEVEL5_LANES :: [5]f32{110.0, 230.0, 350.0, 470.0, 590.0}

Level5_Obstacle_Kind :: enum {
	Asteroid,
	Mine,
	LaserGate,
}

Level5_Obstacle :: struct {
	kind:        Level5_Obstacle_Kind,
	position:    rl.Vector2,
	velocity:    rl.Vector2,
	radius:      f32,
	rotation:    f32,
	rot_speed:   f32,
	active:      bool,
}

Level5_Alien :: struct {
	position:      rl.Vector2,
	velocity:      rl.Vector2,
	health:        i32,
	alive:         bool,
	fire_timer:    f32,
	fire_interval: f32,
	walk_anim:     f32,
	hit_flash:     f32,
}

Level5_Boss :: struct {
	position:        rl.Vector2,
	velocity:        rl.Vector2,
	health:          i32,
	max_hp:          i32,
	alive:           bool,
	hit_flash:       f32,
	charge_timer:    f32,
	is_charging:     bool,
	charge_dir:      f32,
	move_timer:      f32,
	bullet_timer:    f32,
	bullet_interval: f32,
	phase:           i32,
}

Level5_Bullet :: struct {
	position:  rl.Vector2,
	velocity:  rl.Vector2,
	damage:    i32,
	is_enemy:  bool,
	active:    bool,
	life_time: f32,
}

Level5_Particle :: struct {
	position:  rl.Vector2,
	velocity:  rl.Vector2,
	color:     rl.Color,
	size:      f32,
	life_time: f32,
	max_life:  f32,
	active:    bool,
}

// -------------------------------------------------------------------------
// Helpers
// -------------------------------------------------------------------------

spawn_l5_particles :: proc(
	particles: ^[256]Level5_Particle,
	pos: rl.Vector2,
	count: int,
	color: rl.Color,
	speed: f32,
) {
	spawned := 0
	for i in 0 ..< 256 {
		if particles[i].active do continue
		if spawned >= count do break
		angle := f32(rl.GetRandomValue(0, 628)) * 0.01
		vel_speed := speed * (0.4 + f32(rl.GetRandomValue(0, 60)) * 0.01)
		particles[i] = Level5_Particle{
			position  = pos,
			velocity  = rl.Vector2{math.cos(angle) * vel_speed, math.sin(angle) * vel_speed},
			color     = color,
			size      = 2.5 + f32(rl.GetRandomValue(0, 30)) * 0.1,
			life_time = 0.6 + f32(rl.GetRandomValue(0, 60)) * 0.01,
			max_life  = 0.6 + f32(rl.GetRandomValue(0, 60)) * 0.01,
			active    = true,
		}
		spawned += 1
	}
}

update_l5_particles :: proc(particles: ^[256]Level5_Particle, dt: f32) {
	for i in 0 ..< 256 {
		p := &particles[i]
		if !p.active do continue
		p.position  += p.velocity * dt
		p.velocity  *= 0.92
		p.life_time -= dt
		if p.life_time <= 0 do p.active = false
	}
}

draw_l5_particles :: proc(particles: ^[256]Level5_Particle) {
	for p in particles {
		if !p.active do continue
		alpha := u8(255.0 * math.max(0.0, p.life_time / p.max_life))
		col   := rl.Color{p.color.r, p.color.g, p.color.b, alpha}
		rl.DrawCircleV(p.position, p.size, col)
	}
}

draw_l5_bullets :: proc(bullets: ^[128]Level5_Bullet) {
	for b in bullets {
		if !b.active do continue
		if b.is_enemy {
			rl.DrawCircleV(b.position, 5.0, rl.Color{255, 80, 80, 255})
			rl.DrawCircleV(b.position, 3.0, rl.Color{255, 200, 100, 255})
		} else {
			rl.DrawLineEx(
				b.position,
				b.position + rl.Vector2{18, 0},
				3.5,
				rl.Color{80, 220, 255, 255},
			)
		}
	}
}

spawn_l5_obstacle_wave :: proc(obstacles: ^[64]Level5_Obstacle, cam_right: f32) {
	// Level 5: rocks, virus mines, and laser gates are disabled.
	for i in 0 ..< 64 do obstacles[i].active = false
}

spawn_l5_alien_enemy :: proc(aliens: ^[32]Level5_Alien, cam_right: f32) {
	lanes := [5]f32{LEVEL5_LANE_Y0, LEVEL5_LANE_Y1, LEVEL5_LANE_Y2, LEVEL5_LANE_Y3, LEVEL5_LANE_Y4}
	lane := rl.GetRandomValue(0, 4)
	y    := lanes[lane]
	for i in 0 ..< 32 {
		if !aliens[i].alive {
			aliens[i] = Level5_Alien{
				position     = rl.Vector2{cam_right + f32(rl.GetRandomValue(100, 350)), y},
				velocity     = rl.Vector2{-55.0 - f32(rl.GetRandomValue(0, 30)), 0},
				health       = 30,
				alive        = true,
				fire_timer   = f32(rl.GetRandomValue(60, 180)) * 0.01,
				fire_interval = 1.5 + f32(rl.GetRandomValue(0, 100)) * 0.01,
				walk_anim    = 0,
				hit_flash    = 0,
			}
			break
		}
	}
}

draw_l5_alien :: proc(pos: rl.Vector2, hit_flash: f32, health: i32, alien_tex: rl.Texture2D) {
	tint := hit_flash > 0 ? rl.Color{255, 120, 120, 255} : rl.WHITE
	src  := rl.Rectangle{0, 0, f32(alien_tex.width), f32(alien_tex.height)}
	dest := rl.Rectangle{pos.x, pos.y, 48, 48}
	rl.DrawTexturePro(alien_tex, src, dest, rl.Vector2{24, 24}, 0, tint)
	bar_w  := i32(40)
	hp_pct := math.max(0.0, f32(health) / 30.0)
	bx := i32(pos.x) - 20
	by := i32(pos.y) - 34
	rl.DrawRectangle(bx, by, bar_w, 4, rl.Color{15, 20, 32, 200})
	rl.DrawRectangle(bx, by, i32(f32(bar_w) * hp_pct), 4, rl.Color{80, 230, 100, 255})
}

draw_l5_obstacle :: proc(obs: Level5_Obstacle, total_time: f32) {
	return
}

fire_l5_bullet :: proc(
	bullets: ^[128]Level5_Bullet,
	pos: rl.Vector2,
	vel: rl.Vector2,
	damage: i32,
	is_enemy: bool,
) {
	for i in 0 ..< 128 {
		if bullets[i].active do continue
		bullets[i] = Level5_Bullet{
			position  = pos,
			velocity  = vel,
			damage    = damage,
			is_enemy  = is_enemy,
			active    = true,
			life_time = 4.0,
		}
		return
	}
}

update_l5_bullets :: proc(bullets: ^[128]Level5_Bullet, dt: f32) {
	for i in 0 ..< 128 {
		b := &bullets[i]
		if !b.active do continue
		b.position  += b.velocity * dt
		b.life_time -= dt
		if b.life_time <= 0 do b.active = false
	}
}

draw_l5_hud :: proc(
	campaign: ^Campaign_State,
	boss_alive, boss_defeated: bool,
	boss_hp, boss_max: i32,
) {
	rl.DrawRectangle(14, 14, 160, 20, rl.Color{15, 22, 35, 220})
	rl.DrawRectangleLinesEx(rl.Rectangle{14, 14, 160, 20}, 1, rl.Color{45, 65, 95, 255})
	hp_ratio := math.max(0.0, f32(campaign.health) / 100.0)
	rl.DrawRectangle(16, 16, i32(156.0 * hp_ratio), 16, rl.Color{210, 50, 60, 255})
	hp_str := strings.clone_to_cstring(fmt.tprintf("HP: %d", campaign.health), context.temp_allocator)
	rl.DrawText(hp_str, 20, 18, 13, rl.WHITE)

	rl.DrawRectangle(184, 14, 130, 20, rl.Color{15, 22, 35, 220})
	rl.DrawRectangleLinesEx(rl.Rectangle{184, 14, 130, 20}, 1, rl.Color{45, 65, 95, 255})
	ammo_str := strings.clone_to_cstring(fmt.tprintf("AMMO: %d", campaign.ammo), context.temp_allocator)
	rl.DrawText(ammo_str, 190, 18, 13, rl.Color{120, 200, 255, 255})

	lives_str := strings.clone_to_cstring(fmt.tprintf("LIVES: %d/3", campaign.lives), context.temp_allocator)
	rl.DrawText(lives_str, 328, 18, 13, rl.Color{255, 210, 100, 255})

	score_str := strings.clone_to_cstring(fmt.tprintf("SCORE: %d", campaign.score), context.temp_allocator)
	rl.DrawText(score_str, 430, 18, 13, rl.Color{255, 220, 100, 255})
	draw_laser_hud_symbol(530, 14, campaign.lasers)
	if boss_defeated {
		rl.DrawText(
			"BOSS DEFEATED — FLY TO THE PLANET!",
			(SCREEN_W - rl.MeasureText("BOSS DEFEATED — FLY TO THE PLANET!", 15)) / 2,
			18, 15, rl.Color{80, 255, 180, 255},
		)
	}
}

// =========================================================================
// MAIN LEVEL 5 ENTRY POINT
// =========================================================================

show_level_five_animation :: proc(
	campaign: ^Campaign_State,
	spaceship_texture, player_texture, shooting_texture, environment_texture, alien_texture: rl.Texture2D,
	vehicle_enemies_texture: rl.Texture2D = rl.Texture2D{},
	final_alien_texture: rl.Texture2D = rl.Texture2D{},
) {
	// --- State ---
	player_pos      := LEVEL5_PLAYER_START
	player_vel      := rl.Vector2{0, 0}
	player_radius   := f32(24.0)
	player_hit_flash  : f32 = 0
	player_invincible : f32 = 0

	total_time      : f32 = 0
	shoot_cooldown  : f32 = 0
	camera_x        : f32 = 0
	laser_flash_timer : f32 = 0
	laser_beam_y      : f32 = 0

	// Boss
	boss := Level5_Boss{
		position        = LEVEL5_BOSS_SPAWN,
		health          = LEVEL5_BOSS_MAX_HP,
		max_hp          = LEVEL5_BOSS_MAX_HP,
		alive           = true,
		bullet_interval = 1.2,
		phase           = 1,
	}
	boss_defeated := false

	// Arrays
	obstacles  : [64]Level5_Obstacle
	aliens     : [32]Level5_Alien
	bullets    : [128]Level5_Bullet
	particles  : [256]Level5_Particle

	// Spawn timers
	obs_wave_timer    : f32 = 0
	obs_wave_interval : f32 = 2.5
	alien_spawn_timer : f32 = 0
	alien_spawn_interval : f32 = 3.5

	// Victory
	victory       := false
	victory_timer : f32 = 0

	PLAYER_SPEED   :: f32(260.0)
	SHOOT_INTERVAL :: f32(0.18)

	for !rl.WindowShouldClose() {
		dt := rl.GetFrameTime()
		total_time += dt

		// --- ESC exits ---
		if rl.IsKeyPressed(.ESCAPE) do return

		// --- Respawn ---
		if campaign.health <= 0 {
			if rl.IsKeyPressed(.R) && campaign.lives > 0 {
				campaign.health    = 100
				campaign.life_lost = false
				player_pos         = LEVEL5_PLAYER_START
				player_vel         = rl.Vector2{0, 0}
				player_invincible  = 2.0
			}
		}

		// --- Victory screen ---
		if victory {
			victory_timer += dt
			rl.BeginDrawing()
			rl.ClearBackground(rl.Color{5, 8, 18, 255})
			draw_level5_space_background(camera_x, 0, total_time)
			draw_level5_victory_screen(campaign, total_time)
			rl.EndDrawing()
			if victory_timer > 1.5 && (rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.ESCAPE)) {
				return
			}
			continue
		}

		// -------------------------------------------------------------------------
		// GAMEPLAY UPDATE
		// -------------------------------------------------------------------------
		if campaign.health > 0 {
			// MOVEMENT — WASD
			move := rl.Vector2{0, 0}
			if rl.IsKeyDown(.W) || rl.IsKeyDown(.UP)    do move.y -= 1
			if rl.IsKeyDown(.S) || rl.IsKeyDown(.DOWN)  do move.y += 1
			if rl.IsKeyDown(.D) || rl.IsKeyDown(.RIGHT) do move.x += 1
			if rl.IsKeyDown(.A) || rl.IsKeyDown(.LEFT)  do move.x -= 1

			move_len := math.sqrt(move.x*move.x + move.y*move.y)
			if move_len > 0.001 {
				move.x /= move_len
				move.y /= move_len
			}

			// Boss proximity gravity/drag field: smoothly slows spaceship when close to final boss
			thrust_scale : f32 = 1.0
			vel_damping  : f32 = 0.85
			if boss.alive {
				BOSS_SLOW_RADIUS :: f32(280.0)
				BOSS_CORE_RADIUS :: f32(92.0) // player_radius (24) + boss radius (68)
				pdx := player_pos.x - boss.position.x
				pdy := player_pos.y - boss.position.y
				pdist := math.sqrt(pdx*pdx + pdy*pdy)
				if pdist < BOSS_SLOW_RADIUS {
					prox := clamp((BOSS_SLOW_RADIUS - pdist) / (BOSS_SLOW_RADIUS - BOSS_CORE_RADIUS), 0.0, 1.0)
					smooth_prox := prox * prox * (3.0 - 2.0 * prox)
					thrust_scale = 1.0 - 0.65 * smooth_prox
					vel_damping  = 0.85 - 0.14 * smooth_prox

					// Soft outward velocity push when very close so ship doesn't clip/glitch into boss
					if pdist < BOSS_CORE_RADIUS + 30.0 && pdist > 0.001 {
						push_strength := (1.0 - clamp((pdist - BOSS_CORE_RADIUS) / 30.0, 0.0, 1.0)) * 520.0
						player_vel.x += (pdx / pdist) * push_strength * dt
						player_vel.y += (pdy / pdist) * push_strength * dt
					}

					if rl.GetRandomValue(0, 100) < 35 {
						spawn_l5_particles(&particles, player_pos, 1, rl.Color{180, 90, 255, 200}, 45)
					}
				}
			}

			player_vel += move * PLAYER_SPEED * thrust_scale * dt * 8.0
			player_vel *= vel_damping
			player_pos += player_vel * dt
			player_pos.x = clamp(player_pos.x, player_radius, LEVEL5_WORLD_WIDTH  - player_radius)
			player_pos.y = clamp(player_pos.y, player_radius, LEVEL5_WORLD_HEIGHT - player_radius)

			// Camera tracking
			desired_cam_x := player_pos.x - f32(SCREEN_W) * 0.3
			desired_cam_x  = clamp(desired_cam_x, 0, LEVEL5_WORLD_WIDTH - f32(SCREEN_W))
			camera_x      += (desired_cam_x - camera_x) * 4.0 * dt

			// SHOOTING
			shoot_cooldown = math.max(0.0, shoot_cooldown - dt)
			laser_flash_timer = math.max(0.0, laser_flash_timer - dt)
			if rl.IsKeyDown(.SPACE) && shoot_cooldown <= 0 && campaign.ammo > 0 {
				shoot_cooldown = SHOOT_INTERVAL
				campaign.ammo -= 1
				play_shot_sound()
				fire_l5_bullet(
					&bullets,
					player_pos + rl.Vector2{player_radius, 0},
					rl.Vector2{600, 0},
					20,
					false,
				)
				campaign.score += 1
			}

			// ORBITAL LASER: KEY "L"
			if rl.IsKeyPressed(.L) && campaign.lasers > 0 {
				campaign.lasers -= 1
				laser_flash_timer = 0.4
				laser_beam_y = player_pos.y
				play_shot_sound()
				spawn_l5_particles(&particles, player_pos, 25, rl.Color{255, 240, 100, 255}, 200)

				for i in 0 ..< 32 {
					al := &aliens[i]
					if al.alive && math.abs(al.position.y - laser_beam_y) < 55.0 {
						al.alive = false
						al.health = 0
						campaign.score += 25
						spawn_l5_particles(&particles, al.position, 24, rl.Color{255, 80, 140, 255}, 180)
					}
				}

				if boss.alive && math.abs(boss.position.y - laser_beam_y) < 85.0 {
					boss.health -= 120
					boss.hit_flash = 0.35
					campaign.score += 50
					spawn_l5_particles(&particles, boss.position, 35, rl.Color{255, 220, 80, 255}, 200)
					if boss.health <= 0 {
						boss.alive = false
						boss_defeated = true
						campaign.score += 500
						spawn_l5_particles(&particles, boss.position, 80, rl.Color{200, 80, 255, 255}, 200)
					}
				}
			}

			// OBSTACLE WAVE SPAWN
			obs_wave_timer += dt
			if obs_wave_timer >= obs_wave_interval {
				obs_wave_timer    = 0
				obs_wave_interval = 2.0 + f32(rl.GetRandomValue(0, 20)) * 0.1
				if player_pos.x < LEVEL5_BOSS_SPAWN.x - 400 {
					spawn_l5_obstacle_wave(&obstacles, camera_x + f32(SCREEN_W))
				}
			}

			// ALIEN SPAWN
			alien_spawn_timer += dt
			if alien_spawn_timer >= alien_spawn_interval {
				alien_spawn_timer    = 0
				alien_spawn_interval = 3.0 + f32(rl.GetRandomValue(0, 20)) * 0.1
				if player_pos.x < LEVEL5_BOSS_SPAWN.x - 300 {
					spawn_l5_alien_enemy(&aliens, camera_x + f32(SCREEN_W))
				}
			}

			// UPDATE OBSTACLES
			for i in 0 ..< 64 {
				obs := &obstacles[i]
				if !obs.active do continue
				obs.position += obs.velocity * dt
				obs.rotation += obs.rot_speed * dt
				if obs.position.x < camera_x - 200 {
					obs.active = false
					continue
				}
				if player_invincible > 0 do continue
				hit_rad := obs.kind == .LaserGate ? f32(30.0) : obs.radius
				dx   := player_pos.x - obs.position.x
				dy   := player_pos.y - obs.position.y
				dist := math.sqrt(dx*dx + dy*dy)
				if dist < player_radius + hit_rad - 6 {
					obs.active       = false
					campaign.health -= 15
					player_hit_flash  = 0.4
					player_invincible = 1.0
					spawn_l5_particles(&particles, player_pos, 20, rl.Color{255, 100, 50, 255}, 120)
				}
			}

			// UPDATE ALIENS
			for i in 0 ..< 32 {
				al := &aliens[i]
				if !al.alive do continue
				al.position  += al.velocity * dt
				al.walk_anim += dt * 8.0
				al.hit_flash  = math.max(0.0, al.hit_flash - dt)
				if al.position.x < camera_x - 200 do al.alive = false

				al.fire_timer += dt
				if al.fire_timer >= al.fire_interval {
					al.fire_timer = 0
					play_shot_sound()
					fdx := player_pos.x - al.position.x
					fdy := player_pos.y - al.position.y
					flen := math.sqrt(fdx*fdx + fdy*fdy)
					if flen > 0.001 {
						spd : f32 = 220
						fire_l5_bullet(&bullets, al.position, rl.Vector2{fdx/flen*spd, fdy/flen*spd}, 10, true)
					}
				}

				if player_invincible <= 0 {
					dx   := player_pos.x - al.position.x
					dy   := player_pos.y - al.position.y
					dist := math.sqrt(dx*dx + dy*dy)
					if dist < player_radius + 22 {
						campaign.health  -= 8
						player_hit_flash  = 0.3
						player_invincible = 0.8
						al.alive = false
						spawn_l5_particles(&particles, al.position, 18, rl.Color{255, 80, 80, 255}, 100)
					}
				}
			}

			// UPDATE BULLETS
			update_l5_bullets(&bullets, dt)

			// PLAYER BULLETS vs ALIENS
			for bi in 0 ..< 128 {
				b := &bullets[bi]
				if !b.active || b.is_enemy do continue
				for ai in 0 ..< 32 {
					al := &aliens[ai]
					if !al.alive do continue
					dx   := b.position.x - al.position.x
					dy   := b.position.y - al.position.y
					dist := math.sqrt(dx*dx + dy*dy)
					if dist < 24 {
						b.active   = false
						al.health -= b.damage
						al.hit_flash = 0.25
						if al.health <= 0 {
							al.alive = false
							campaign.score += 15
							spawn_l5_particles(&particles, al.position, 25, rl.Color{80, 255, 150, 255}, 130)
						}
						break
					}
				}
			}

			// PLAYER BULLETS vs BOSS
			if boss.alive {
				for bi in 0 ..< 128 {
					b := &bullets[bi]
					if !b.active || b.is_enemy do continue
					dx   := b.position.x - boss.position.x
					dy   := b.position.y - boss.position.y
					dist := math.sqrt(dx*dx + dy*dy)
					if dist < 72 {
						b.active      = false
						boss.health  -= b.damage
						boss.hit_flash = 0.25
						campaign.score += 5
						if boss.health <= 0 {
							boss.alive    = false
							boss_defeated = true
							campaign.score += 500
							spawn_l5_particles(&particles, boss.position, 80, rl.Color{200, 80, 255, 255}, 200)
						}
						break
					}
				}
			}

			// ENEMY BULLETS vs PLAYER
			if player_invincible <= 0 {
				for bi in 0 ..< 128 {
					b := &bullets[bi]
					if !b.active || !b.is_enemy do continue
					dx   := b.position.x - player_pos.x
					dy   := b.position.y - player_pos.y
					dist := math.sqrt(dx*dx + dy*dy)
					if dist < player_radius + 5 {
						b.active        = false
						campaign.health -= b.damage
						player_hit_flash  = 0.3
						player_invincible = 0.6
						spawn_l5_particles(&particles, player_pos, 12, rl.Color{255, 80, 80, 255}, 90)
						break
					}
				}
			}

			if boss.alive {
				boss.hit_flash = math.max(0.0, boss.hit_flash - dt)
				bdx := player_pos.x - boss.position.x
				bdy := player_pos.y - boss.position.y
				boss_dist := math.sqrt(bdx*bdx + bdy*bdy)

				if boss_dist < player_radius + 68.0 && player_invincible <= 0 {
					campaign.health = 0
					player_hit_flash = 0.5
				}

				if boss_dist < 1200 { 

					// Float to player Y
					boss.position.y += (player_pos.y - boss.position.y) * 1.2 * dt
					boss.position.y  = clamp(boss.position.y, 60, LEVEL5_WORLD_HEIGHT - 60)

					// Charge lunge (velocity-based, no snap/teleport)
					charge_interval := f32(6.0)
					if !boss.is_charging {
						boss.charge_timer += dt
						if boss.charge_timer >= charge_interval {
							boss.charge_timer = 0
							boss.is_charging  = true
							boss.charge_dir   = player_pos.x < boss.position.x ? -1 : 1
						}
					}

					if boss.is_charging {
						target_vx := boss.charge_dir * 300.0
						boss.velocity.x += (target_vx - boss.velocity.x) * math.min(1.0, 6.0 * dt)

						passed_player := (boss.charge_dir < 0 && boss.position.x <= player_pos.x + 80) ||
						                 (boss.charge_dir > 0 && boss.position.x >= player_pos.x - 80)
						too_far       := math.abs(boss.position.x - LEVEL5_BOSS_SPAWN.x) > 500
						if passed_player || too_far {
							boss.is_charging = false
						}

						if player_invincible <= 0 {
							cb_dx := boss.position.x - player_pos.x
							cb_dy := boss.position.y - player_pos.y
							cb_dist := math.sqrt(cb_dx*cb_dx + cb_dy*cb_dy)
							if cb_dist < player_radius + 68 {
								campaign.health  = 0
								player_hit_flash  = 0.5
								player_invincible = 1.2
								boss.is_charging  = false
								boss.velocity.x   = -boss.charge_dir * 160.0
							}
						}
					} else {
						// Smoothly glide back toward anchor X using velocity instead of snapping
						return_dx := LEVEL5_BOSS_SPAWN.x - boss.position.x
						target_vx := clamp(return_dx * 1.8, -220.0, 220.0)
						boss.velocity.x += (target_vx - boss.velocity.x) * math.min(1.0, 4.0 * dt)
					}

					boss.position.x += boss.velocity.x * dt
					boss.position.x  = clamp(boss.position.x, 120, LEVEL5_WORLD_WIDTH - 120)

					// Bullet spray
					boss.bullet_timer += dt
					if boss.bullet_timer >= boss.bullet_interval {
						boss.bullet_timer = 0
						play_shot_sound()
						spread_count := 3
						for si in 0 ..< spread_count {
							base_angle := math.atan2(player_pos.y - boss.position.y, player_pos.x - boss.position.x)
							offset     := (f32(si) - f32(spread_count) / 2.0) * 0.22
							angle      := base_angle + offset
							spd        : f32 = 200
							fire_l5_bullet(
								&bullets,
								boss.position,
								rl.Vector2{math.cos(angle) * spd, math.sin(angle) * spd},
								18,
								true,
							)
						}
					}
				}
			}

			// TIMER DECAY
			player_hit_flash  = math.max(0.0, player_hit_flash - dt)
			player_invincible = math.max(0.0, player_invincible - dt)

			// LIVES
			if campaign.health <= 0 && !campaign.life_lost {
				campaign.lives    -= 1
				campaign.life_lost = true
			}
			if campaign.health > 0 do campaign.life_lost = false

			update_l5_particles(&particles, dt)

			// VICTORY CHECK
			if boss_defeated {
				vdx  := player_pos.x - LEVEL5_PLANET_POS.x
				vdy  := player_pos.y - LEVEL5_PLANET_POS.y
				vdist := math.sqrt(vdx*vdx + vdy*vdy)
				if vdist < 200 {
					victory = true
				}
			}
		} // end if campaign.health > 0

		// -------------------------------------------------------------------------
		// DRAW
		// -------------------------------------------------------------------------
		rl.BeginDrawing()
		rl.ClearBackground(rl.Color{5, 8, 18, 255})

		cam_offset := rl.Vector2{-camera_x, 0}

		draw_level5_space_background(camera_x, 0, total_time)

		planet_screen := LEVEL5_PLANET_POS + cam_offset
		draw_level5_planet(planet_screen, total_time)

		// Lane guide lines (subtle)
		for lane_y in LEVEL5_LANES {
			rl.DrawLineEx(
				rl.Vector2{0, lane_y},
				rl.Vector2{f32(SCREEN_W), lane_y},
				1.0,
				rl.Color{40, 55, 80, 50},
			)
		}

		// Obstacles (screen-space)
		// Aliens (screen-space)
		for al in aliens {
			if !al.alive do continue
			draw_l5_alien(al.position + cam_offset, al.hit_flash, al.health, alien_texture)
		}

		// Boss (screen-space)
		if boss.alive {
			boss_screen_x := boss.position.x - camera_x
			if boss_screen_x < f32(SCREEN_W) + 300 && boss_screen_x > -300 {
				draw_level5_final_boss(
					boss.position + cam_offset,
					final_alien_texture,
					boss.health,
					boss.max_hp,
					boss.hit_flash,
					total_time,
					boss.is_charging,
				)
			}
		}

		// Bullets (screen-space)
		for b in bullets {
			if !b.active do continue

			screen_pos := b.position + cam_offset

			if b.is_enemy {
				rl.DrawCircleV(screen_pos, 5.0, rl.Color{255, 80, 80, 255})
				rl.DrawCircleV(screen_pos, 3.0, rl.Color{255, 200, 100, 255})
			} else {
				rl.DrawLineEx(
					screen_pos,
					screen_pos + rl.Vector2{18, 0},
					3.5,
					rl.Color{80, 220, 255, 255},
				)
			}
		}


		// Particles (screen-space)
		for pi in 0 ..< 256 {
			p := particles[pi]
			if !p.active do continue
			alpha := u8(255.0 * math.max(0.0, p.life_time / p.max_life))
			rl.DrawCircleV(p.position + cam_offset, p.size, rl.Color{p.color.r, p.color.g, p.color.b, alpha})
		}

		// Laser beam (screen-space)
		if laser_flash_timer > 0 {
			beam_y := laser_beam_y + cam_offset.y
			rl.DrawLineEx(rl.Vector2{0, beam_y}, rl.Vector2{f32(SCREEN_W), beam_y}, 8.0, rl.Color{255, 235, 140, 230})
			rl.DrawLineEx(rl.Vector2{0, beam_y}, rl.Vector2{f32(SCREEN_W), beam_y}, 2.5, rl.WHITE)
		}

		// Player ship + radar circle
		player_screen := player_pos + cam_offset

		src_ship  := rl.Rectangle{0, 0, f32(spaceship_texture.width), f32(spaceship_texture.height)}
		dest_ship := rl.Rectangle{player_screen.x, player_screen.y, 56, 56}
		ship_tint := player_hit_flash > 0 ? rl.Color{255, 150, 150, 255} : rl.WHITE
		rl.DrawTexturePro(spaceship_texture, src_ship, dest_ship, rl.Vector2{28, 28}, 0, ship_tint)

		// Direction arrow — always points to planet
		draw_level5_direction_arrow(player_screen, planet_screen, total_time)

		// "FLY TO PLANET" label after boss defeated
		if boss_defeated {
			msg :: "BOSS DEFEATED — FLY TO THE SANCTUARY PLANET!"
			rl.DrawText(msg, (SCREEN_W - rl.MeasureText(msg, 18)) / 2, SCREEN_H - 55, 18, rl.Color{80, 255, 180, 255})
		}

		// HUD
		draw_l5_hud(campaign, boss.alive, boss_defeated, boss.health, boss.max_hp)

		// GAME OVER overlay
		if campaign.health <= 0 {
			rl.DrawRectangle(0, 0, SCREEN_W, SCREEN_H, rl.Color{10, 14, 24, 200})
			if campaign.lives <= 0 {
				rl.DrawText(
					"LOST IN THE COSMOS",
					(SCREEN_W - rl.MeasureText("LOST IN THE COSMOS", 32)) / 2,
					280, 32, rl.Color{255, 70, 80, 255},
				)
				rl.DrawText(
					"Press [ESC] to Exit",
					(SCREEN_W - rl.MeasureText("Press [ESC] to Exit", 18)) / 2,
					330, 18, rl.RAYWHITE,
				)
			} else {
				rl.DrawText(
					"MISSION FAILED",
					(SCREEN_W - rl.MeasureText("MISSION FAILED", 32)) / 2,
					280, 32, rl.Color{255, 70, 80, 255},
				)
				rl.DrawText(
					"Press [R] to Respawn",
					(SCREEN_W - rl.MeasureText("Press [R] to Respawn", 18)) / 2,
					330, 18, rl.RAYWHITE,
				)
				rl.DrawText(
					"Press [ESC] to Exit",
					(SCREEN_W - rl.MeasureText("Press [ESC] to Exit", 16)) / 2,
					365, 16, rl.Color{160, 175, 200, 255},
				)
			}
		}

		rl.EndDrawing()
	}
}
