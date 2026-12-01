package main

import "core:fmt"
import "core:math"
import "core:os"
import "core:strconv"
import "core:strings"
import rl "vendor:raylib"

LEVEL_TRANSITION_X :: f32(SCREEN_W - 22)

all_enemies_eliminated :: proc(game: ^Game) -> bool {
	for enemy in game.enemies {
		if enemy.alive do return false
	}
	return true
}

player_reached_level_transition :: proc(game: ^Game) -> bool {
	return all_enemies_eliminated(game) &&
		game.player.position.x + game.player.radius >= LEVEL_TRANSITION_X
}

// =========================================================================
// LEVEL 2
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

Level2_Shop_Item :: enum {
	Shop_Ammo,
	Shop_Fuel,
	Shop_Health,
	Shop_Laser,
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

Level3_Laser_Drop :: struct {
	position:  rl.Vector2,
	target_y:  f32,
	collected: bool,
	active:    bool,
}

// =========================================================================
// LEVEL 4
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


// =========================================================================
// SHARED DATA LOADERS & GAMEPLAY HELPERS
// =========================================================================

// Locate a data file by trying paths relative to common working directories.
locate_data_file :: proc(name: string) -> string {
	candidates := [?]string{
		fmt.tprintf("data/%s", name),
		fmt.tprintf("../data/%s", name),
		name,
	}
	for path in candidates {
		if os.exists(path) do return path
	}
	return fmt.tprintf("data/%s", name)
}

// Parse one whitespace-separated token as f32. Returns 0 on failure.
parse_f32 :: proc(token: string) -> f32 {
	v, ok := strconv.parse_f32(token)
	if !ok do fmt.printf("[WARN] level data: could not parse '%s' as f32\n", token)
	return v
}

create_level2_platforms :: proc() -> [16]Level2_Platform {
	map_data := load_level2_map()
	return map_data.platforms
}

create_level2_crates :: proc() -> [0]Level2_Decoration_Crate {
	return [0]Level2_Decoration_Crate{}
}

// Universal shop layout & costs shared across all levels
SHOP_COSTS :: [4]i32{50, 50, 50, 100}

get_shop_buttons :: proc() -> [4]rl.Rectangle {
	return [4]rl.Rectangle{
		{260, 280, 155, 125},
		{435, 280, 155, 125},
		{610, 280, 155, 125},
		{785, 280, 155, 125},
	}
}

is_shop_item_maxed :: proc(campaign: ^Campaign_State, item: Level2_Shop_Item) -> bool {
	#partial switch item {
	case .Shop_Fuel:
		return campaign.fuel >= 100.0
	case .Shop_Health:
		return campaign.health >= 100
	}
	return false
}

// Universal shop input handler shared across all levels
update_level_shop :: proc(campaign: ^Campaign_State, shop_open: ^bool, shop_message: ^string) {
	if !shop_open^ do return
	if !rl.IsMouseButtonPressed(.LEFT) do return

	mouse := rl.GetMousePosition()
	if rl.CheckCollisionPointRec(mouse, rl.Rectangle{475, 472, 250, 38}) {
		shop_open^ = false
		return
	}

	buttons := get_shop_buttons()
	costs := SHOP_COSTS
	for index := 0; index < len(buttons); index += 1 {
		if !rl.CheckCollisionPointRec(mouse, buttons[index]) do continue
		item := Level2_Shop_Item(index)
		if is_shop_item_maxed(campaign, item) {
			return
		}
		if campaign.score < costs[index] {
			shop_message^ = "NOT ENOUGH SCORE"
			return
		}
		campaign.score -= costs[index]
		shop_message^ = apply_shop_purchase(campaign, item)
		return
	}
}

// Apply a shop purchase to Campaign_State and return the confirmation message.
apply_shop_purchase :: proc(campaign: ^Campaign_State, item: Level2_Shop_Item) -> string {
	switch item {
	case .Shop_Ammo:
		campaign.ammo += 100
		return "+100 AMMO"
	case .Shop_Fuel:
		campaign.fuel = math.min(campaign.fuel + 100.0, 100.0)
		return "+100 FUEL"
	case .Shop_Health:
		campaign.health = math.min(campaign.health + 100, 100)
		return "+100 HEALTH"
	case .Shop_Laser:
		campaign.lasers += 1
		return "+1 LASER CHARGE"
	}
	return ""
}

// Fire the horizontal orbital laser across ground enemies, vehicles, and optional small aliens.
fire_orbital_laser_ground :: proc(
	campaign: ^Campaign_State,
	player_pos: rl.Vector2,
	enemies: []Level2_Enemy,
	vehicles: []Vehicle_Enemy,
	small_aliens: []Small_Alien,
	particles: ^[128]Level2_Particle,
	floating_text: ^Level2_Floating_Text,
	laser_flash_timer: ^f32,
	laser_beam_y: ^f32,
	empty_msg := "NO LASER CHARGES!",
) {
	if campaign.lasers <= 0 {
		floating_text^ = Level2_Floating_Text{
			text      = empty_msg,
			position  = rl.Vector2{player_pos.x - 110, player_pos.y - 40},
			color     = rl.Color{255, 80, 80, 255},
			life_time = 1.5,
			active    = true,
		}
		return
	}

	campaign.lasers -= 1
	laser_flash_timer^ = 0.35
	laser_beam_y^ = player_pos.y
	kills := 0

	for &e in enemies {
		if e.alive && math.abs(e.position.y - laser_beam_y^) < 45.0 {
			e.alive = false
			e.health = 0
			campaign.score += 10
			kills += 1
			spawn_level2_particles(particles, e.position, 28, rl.Color{255, 60, 140, 255}, 220)
		}
	}

	for &v in vehicles {
		if v.alive && math.abs(v.position.y - laser_beam_y^) < 55.0 {
			v.alive = false
			v.health = 0
			campaign.score += 50
			kills += 1
			spawn_level2_particles(particles, v.position, 45, rl.Color{255, 180, 50, 255}, 280)
		}
	}

	for &sa in small_aliens {
		if sa.alive && math.abs(sa.position.y - laser_beam_y^) < 45.0 {
			sa.alive = false
			sa.health = 0
			campaign.score += 10
			kills += 1
			spawn_level2_particles(particles, sa.position, 18, rl.Color{140, 255, 70, 255}, 180)
		}
	}

	floating_text^ = Level2_Floating_Text{
		text      = fmt.tprintf("ORBITAL LASER! %d ENEMIES VAPORIZED!", kills),
		position  = rl.Vector2{player_pos.x - 120, player_pos.y - 40},
		color     = rl.Color{255, 235, 90, 255},
		life_time = 2.2,
		active    = true,
	}
	spawn_level2_particles(particles, player_pos, 25, rl.Color{255, 240, 100, 255}, 200)
}
