package main

import "core:math"
import "core:os"
import "core:strconv"
import "core:strings"
import rl "vendor:raylib"

DEFAULT_TILE_SIZE :: f32(50)

Wall :: struct {
	rect:   rl.Rectangle,
	health: i32,
	active: bool,
}

load_walls_from_file :: proc(preferred_path: string = "walls.txt") -> (walls: [dynamic]Wall, player_spawn: rl.Vector2, ok: bool) {
	walls = make([dynamic]Wall)
	player_spawn = rl.Vector2{225, f32(SCREEN_H) / 2}
	has_player_spawn := false

	candidate_paths := [?]string{
		preferred_path,
		"walls.txt",
		"../walls.txt",
		"assets/walls.txt",
		"../assets/walls.txt",
	}

	found_path := ""
	for path in candidate_paths {
		if os.exists(path) {
			found_path = path
			break
		}
	}

	if found_path == "" {
		// Fallback default U-shaped barricade on the left side of the screen
		tile_size := DEFAULT_TILE_SIZE

		// Top arm (row 4, cols 2..5)
		for col in 2 ..= 5 {
			append(&walls, Wall{
				rect = rl.Rectangle{f32(col) * tile_size, 4 * tile_size, tile_size, tile_size},
				health = 100,
				active = true,
			})
		}
		// Left back wall (rows 5..7, col 2)
		for row in 5 ..= 7 {
			append(&walls, Wall{
				rect = rl.Rectangle{2 * tile_size, f32(row) * tile_size, tile_size, tile_size},
				health = 100,
				active = true,
			})
		}
		// Bottom arm (row 8, cols 2..5)
		for col in 2 ..= 5 {
			append(&walls, Wall{
				rect = rl.Rectangle{f32(col) * tile_size, 8 * tile_size, tile_size, tile_size},
				health = 100,
				active = true,
			})
		}

		player_spawn = rl.Vector2{4 * tile_size + tile_size / 2, 6 * tile_size + tile_size / 2}
		return walls, player_spawn, false
	}

	data, err := os.read_entire_file_from_path(found_path, context.allocator)
	if err != nil {
		return walls, player_spawn, false
	}
	defer delete(data)

	content := string(data)
	lines := strings.split_lines(content)
	defer delete(lines)

	tile_size := DEFAULT_TILE_SIZE
	row := 0

	for line in lines {
		trimmed := strings.trim_space(line)

		// Parse comments / settings
		if strings.has_prefix(trimmed, "//") || strings.has_prefix(trimmed, ";") {
			if strings.contains(trimmed, "tile_size") {
				parts := strings.split(trimmed, ":")
				defer delete(parts)
				if len(parts) >= 2 {
					val, parsed := strconv.parse_f32(strings.trim_space(parts[1]))
					if parsed && val >= 10 && val <= 200 {
						tile_size = val
					}
				}
			}
			continue
		}

		if len(trimmed) == 0 do continue

		col := 0
		for i := 0; i < len(line); i += 1 {
			ch := line[i]
			if ch == '\r' do continue

			if ch == '#' || ch == 'W' {
				append(&walls, Wall{
					rect = rl.Rectangle{
						f32(col) * tile_size,
						f32(row) * tile_size,
						tile_size,
						tile_size,
					},
					health = 100,
					active = true,
				})
			} else if ch == 'P' {
				player_spawn = rl.Vector2{
					f32(col) * tile_size + tile_size / 2,
					f32(row) * tile_size + tile_size / 2,
				}
				has_player_spawn = true
			}
			col += 1
		}
		row += 1
	}

	if !has_player_spawn {
		player_spawn = rl.Vector2{225, f32(SCREEN_H) / 2}
	}

	return walls, player_spawn, true
}

draw_wall :: proc(wall: ^Wall) {
	if !wall.active do return

	r := wall.rect

	// Outer armored hull base (deep space navy / titanium slate)
	damage_ratio := f32(wall.health) / 100
	rl.DrawRectangleRec(r, rl.Color{
		u8(22 + 35 * (1 - damage_ratio)),
		u8(30 - 12 * (1 - damage_ratio)),
		u8(44 - 12 * (1 - damage_ratio)),
		255,
	})

	// Inner beveled armor plating
	inset :: f32(3)
	inner_rec := rl.Rectangle{
		r.x + inset,
		r.y + inset,
		r.width - inset * 2,
		r.height - inset * 2,
	}
	rl.DrawRectangleRec(inner_rec, rl.Color{34, 46, 64, 255})

	// Subtle diagonal reinforcement braces
	rl.DrawLineEx(
		rl.Vector2{inner_rec.x + 3, inner_rec.y + 3},
		rl.Vector2{inner_rec.x + inner_rec.width - 3, inner_rec.y + inner_rec.height - 3},
		1,
		rl.Color{26, 36, 52, 180},
	)
	rl.DrawLineEx(
		rl.Vector2{inner_rec.x + inner_rec.width - 3, inner_rec.y + 3},
		rl.Vector2{inner_rec.x + 3, inner_rec.y + inner_rec.height - 3},
		1,
		rl.Color{26, 36, 52, 180},
	)

	// Central energy conduit cell
	conduit_w := r.width * 0.45
	conduit_h := f32(6)
	conduit_rec := rl.Rectangle{
		r.x + (r.width - conduit_w) / 2,
		r.y + (r.height - conduit_h) / 2,
		conduit_w,
		conduit_h,
	}
	// Glowing energy seam
	rl.DrawRectangleRec(conduit_rec, rl.Color{30, 150, 220, 220})
	rl.DrawRectangle(
		i32(conduit_rec.x + 2),
		i32(conduit_rec.y + 1),
		i32(conduit_rec.width - 4),
		i32(conduit_rec.height - 2),
		rl.Color{130, 235, 255, 255},
	)

	// Center plasma emitter dot
	center := rl.Vector2{r.x + r.width / 2, r.y + r.height / 2}
	rl.DrawCircleV(center, 3, rl.Color{180, 245, 255, 255})

	// 4 Corner armor bolts / rivets
	bolt_offset :: f32(6)
	bolt_color := rl.Color{65, 85, 115, 255}
	rl.DrawCircle(i32(r.x + bolt_offset), i32(r.y + bolt_offset), 1.5, bolt_color)
	rl.DrawCircle(i32(r.x + r.width - bolt_offset), i32(r.y + bolt_offset), 1.5, bolt_color)
	rl.DrawCircle(i32(r.x + bolt_offset), i32(r.y + r.height - bolt_offset), 1.5, bolt_color)
	rl.DrawCircle(i32(r.x + r.width - bolt_offset), i32(r.y + r.height - bolt_offset), 1.5, bolt_color)

	// Top/Left light reflection highlight (gives 3D metallic feel)
	rl.DrawLineEx(
		rl.Vector2{r.x, r.y},
		rl.Vector2{r.x + r.width, r.y},
		1.5,
		rl.Color{75, 145, 210, 200},
	)
	rl.DrawLineEx(
		rl.Vector2{r.x, r.y},
		rl.Vector2{r.x, r.y + r.height},
		1.5,
		rl.Color{75, 145, 210, 200},
	)

	// Bottom/Right shadow
	rl.DrawLineEx(
		rl.Vector2{r.x, r.y + r.height},
		rl.Vector2{r.x + r.width, r.y + r.height},
		1.5,
		rl.Color{14, 20, 30, 220},
	)
	rl.DrawLineEx(
		rl.Vector2{r.x + r.width, r.y},
		rl.Vector2{r.x + r.width, r.y + r.height},
		1.5,
		rl.Color{14, 20, 30, 220},
	)

	// Outer border frame
	rl.DrawRectangleLinesEx(r, 1, rl.Color{40, 100, 160, 180})

	if wall.health < 100 {
		damage_color := rl.Color{240, 90, 55, 220}
		rl.DrawLineEx(
			rl.Vector2{r.x + 10, r.y + 8},
			rl.Vector2{r.x + r.width / 2, r.y + r.height - 10},
			2,
			damage_color,
		)
		rl.DrawLineEx(
			rl.Vector2{r.x + r.width / 2, r.y + r.height - 10},
			rl.Vector2{r.x + r.width - 8, r.y + r.height / 3},
			2,
			damage_color,
		)
	}
}

draw_walls :: proc(walls: []Wall) {
	for &wall in walls {
		draw_wall(&wall)
	}
}

resolve_circle_wall_collision :: proc(pos: ^rl.Vector2, radius: f32, wall: rl.Rectangle) {
	closest_x := clamp(pos.x, wall.x, wall.x + wall.width)
	closest_y := clamp(pos.y, wall.y, wall.y + wall.height)

	dx := pos.x - closest_x
	dy := pos.y - closest_y
	dist_sq := dx * dx + dy * dy

	if dist_sq < radius * radius {
		dist := math.sqrt(dist_sq)
		if dist > 0.001 {
			overlap := radius - dist
			pos.x += (dx / dist) * overlap
			pos.y += (dy / dist) * overlap
		} else {
			dist_left := pos.x - wall.x
			dist_right := (wall.x + wall.width) - pos.x
			dist_top := pos.y - wall.y
			dist_bottom := (wall.y + wall.height) - pos.y

			min_dist := dist_left
			target_x := wall.x - radius
			target_y := pos.y

			if dist_right < min_dist {
				min_dist = dist_right
				target_x = wall.x + wall.width + radius
				target_y = pos.y
			}
			if dist_top < min_dist {
				min_dist = dist_top
				target_x = pos.x
				target_y = wall.y - radius
			}
			if dist_bottom < min_dist {
				target_x = pos.x
				target_y = wall.y + wall.height + radius
			}

			pos.x = target_x
			pos.y = target_y
		}
	}
}

resolve_wall_collisions :: proc(pos: ^rl.Vector2, radius: f32, walls: []Wall) {
	for wall in walls {
		if !wall.active do continue
		resolve_circle_wall_collision(pos, radius, wall.rect)
	}
}
