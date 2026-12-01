package main
import "core:math"
import "../data"
import rl "vendor:raylib"

LEVEL1_WALL_TILE_SIZE :: f32(50)

Wall :: struct {
	rect:   rl.Rectangle,
	health: i32,
	active: bool,
}
// Appends a new wall tile to the walls array at the specified column and row.
append_level_one_wall :: proc(walls: ^[dynamic]Wall, col, row: i32) {
	append(walls, Wall{
		rect = rl.Rectangle{
			f32(col) * LEVEL1_WALL_TILE_SIZE,
			f32(row) * LEVEL1_WALL_TILE_SIZE,
			LEVEL1_WALL_TILE_SIZE,
			LEVEL1_WALL_TILE_SIZE,
		},
		health = 100,
		active = true,
	})
}
// Checks if a new wall tile can be placed at the specified position without violating the clearance rules.
level_one_wall_has_clearance :: proc(walls: []Wall, tile: rl.Rectangle) -> bool {
	// Two empty tiles must remain between any two generated wall tiles.
	min_center_distance := LEVEL1_WALL_TILE_SIZE * 3.0
	tile_center := rl.Vector2{
		tile.x + tile.width / 2.0,
		tile.y + tile.height / 2.0,
	}

	for wall in walls {
		wall_center := rl.Vector2{
			wall.rect.x + wall.rect.width / 2.0,
			wall.rect.y + wall.rect.height / 2.0,
		}
		if math.abs(wall_center.x - tile_center.x) < min_center_distance &&
			math.abs(wall_center.y - tile_center.y) < min_center_distance {
			return false
		}
	}

	return true
}
// Generates the walls for level one, ensuring they don't overlap with the enemy lane and have proper clearance.
generate_level_one_walls :: proc() -> (walls: [dynamic]Wall, player_spawn: rl.Vector2) {
	walls = make([dynamic]Wall)
	player_spawn = rl.Vector2{LEVEL1_WALL_TILE_SIZE * 1.5, f32(SCREEN_H) / 2}

	formation_center_x := f32(SCREEN_W) * 3 / 4
	enemy_lane := rl.Rectangle{
		formation_center_x -
			2 * data.Enemy.Formation_Spacing -
			data.Enemy.Size / 2 -
			LEVEL1_WALL_TILE_SIZE,
		0,
		4 * data.Enemy.Formation_Spacing +
			data.Enemy.Size +
			2 * LEVEL1_WALL_TILE_SIZE,
		f32(SCREEN_H),
	}

	for col: i32 = 4; col <= 21; col += 1 {
		for row: i32 = 1; row <= 12; row += 1 {
			if rl.GetRandomValue(0, 99) >= 18 do continue

			tile := rl.Rectangle{
				f32(col) * LEVEL1_WALL_TILE_SIZE,
				f32(row) * LEVEL1_WALL_TILE_SIZE,
				LEVEL1_WALL_TILE_SIZE,
				LEVEL1_WALL_TILE_SIZE,
			}
			if rl.CheckCollisionRecs(tile, enemy_lane) do continue
			if !level_one_wall_has_clearance(walls[:], tile) do continue

			append_level_one_wall(&walls, col, row)
		}
	}

	return walls, player_spawn
}
// Draws the walls on the screen, including their health status and visual effects for damage.
draw_wall :: proc(wall: ^Wall) {
	if !wall.active do return

	r := wall.rect
	damage_ratio := clamp(f32(wall.health) / 100.0, 0.0, 1.0)
	damage := 1.0 - damage_ratio
	rl.DrawRectangleRec(r, rl.Color{
		u8(22 + 28 * damage),
		u8(30 - 14 * damage),
		u8(44 - 18 * damage),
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
	rl.DrawRectangleRec(inner_rec, rl.Color{
		u8(34 + 22 * damage),
		u8(46 - 18 * damage),
		u8(64 - 28 * damage),
		255,
	})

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
	rl.DrawRectangleRec(conduit_rec, rl.Color{
		u8(30 + 90 * damage),
		u8(150 - 100 * damage),
		u8(220 - 150 * damage),
		220,
	})
	rl.DrawRectangle(
		i32(conduit_rec.x + 2),
		i32(conduit_rec.y + 1),
		i32(conduit_rec.width - 4),
		i32(conduit_rec.height - 2),
		rl.Color{
			u8(130 + 100 * damage),
			u8(235 - 170 * damage),
			u8(255 - 190 * damage),
			255,
		},
	)

	center := rl.Vector2{r.x + r.width / 2, r.y + r.height / 2}
	rl.DrawCircleV(center, 3, rl.Color{180, 245, 255, 255})
// Draws the bolts at the corners of the wall tile
	bolt_offset :: f32(6)
	bolt_color := rl.Color{65, 85, 115, 255}
	rl.DrawCircle(i32(r.x + bolt_offset), i32(r.y + bolt_offset), 1.5, bolt_color)
	rl.DrawCircle(i32(r.x + r.width - bolt_offset), i32(r.y + bolt_offset), 1.5, bolt_color)
	rl.DrawCircle(i32(r.x + bolt_offset), i32(r.y + r.height - bolt_offset), 1.5, bolt_color)
	rl.DrawCircle(i32(r.x + r.width - bolt_offset), i32(r.y + r.height - bolt_offset), 1.5, bolt_color)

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

	rl.DrawRectangleLinesEx(r, 1, rl.Color{40, 100, 160, 180})

	if wall.health < 100 {
		// Dark impact craters make each hit read as a physical break in the
		// plating instead of a red status line.
		impact_color := rl.Color{8, 12, 18, u8(120 + 100 * damage)}
		impact_radius := 3.0 + 4.0 * damage
		rl.DrawCircleV(
			rl.Vector2{r.x + r.width * 0.28, r.y + r.height * 0.30},
			impact_radius,
			impact_color,
		)
		if damage > 0.35 {
			rl.DrawCircleV(
				rl.Vector2{r.x + r.width * 0.72, r.y + r.height * 0.68},
				2.0 + 3.0 * damage,
				impact_color,
			)
		}

		damage_color := rl.Color{240, 90, 55, u8(150 + 105 * damage)}
		rl.DrawLineEx(
			rl.Vector2{r.x + 10, r.y + 8},
			rl.Vector2{r.x + r.width / 2, r.y + r.height - 10},
			1.0 + 2.0 * damage,
			damage_color,
		)
		rl.DrawLineEx(
			rl.Vector2{r.x + r.width / 2, r.y + r.height - 10},
			rl.Vector2{r.x + r.width - 8, r.y + r.height / 3},
			1.0 + 2.0 * damage,
			damage_color,
		)
		if damage > 0.35 {
			rl.DrawLineEx(
				rl.Vector2{r.x + r.width * 0.28, r.y + r.height * 0.30},
				rl.Vector2{r.x + r.width * 0.12, r.y + r.height * 0.62},
				1.0 + damage,
				damage_color,
			)
		}
		if damage > 0.65 {
			rl.DrawLineEx(
				rl.Vector2{r.x + r.width * 0.72, r.y + r.height * 0.68},
				rl.Vector2{r.x + r.width * 0.88, r.y + r.height * 0.86},
				1.0 + damage,
				damage_color,
			)
		}
	}
}

draw_walls :: proc(walls: []Wall) {
	for &wall in walls {
		draw_wall(&wall)
	}
}
// Resolves the collision between a circle and a wall rectangle, adjusting the circle's position to prevent overlap.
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
// Resolves collisions between a circle and all active walls, adjusting the circle's position to prevent overlap.
resolve_wall_collisions :: proc(pos: ^rl.Vector2, radius: f32, walls: []Wall) {
	for wall in walls {
		if !wall.active do continue
		resolve_circle_wall_collision(pos, radius, wall.rect)
	}
}
