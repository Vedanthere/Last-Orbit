package main

import "core:fmt"
import "core:math"
import "core:strings"
import rl "vendor:raylib"

// Environment layout for Level 2. Keeping this data here makes the level flow easier to follow.
create_level2_platforms :: proc() -> [16]Level2_Platform {
	return [16]Level2_Platform{
		// --- SECTOR 1 ---
		{rect = rl.Rectangle{0, 440, 220, 260}, is_pillar = false},
		{rect = rl.Rectangle{220, 490, 130, 210}, is_pillar = false},
		{rect = rl.Rectangle{350, 540, 220, 160}, is_pillar = false},
		{rect = rl.Rectangle{570, 490, 150, 210}, is_pillar = false},
		{rect = rl.Rectangle{720, 540, 230, 160}, is_pillar = false},
		{rect = rl.Rectangle{950, 490, 110, 210}, is_pillar = false},
		{rect = rl.Rectangle{1060, 430, 190, 270}, is_pillar = false},
		{rect = rl.Rectangle{450, 370, 120, 28}, is_pillar = true, pillar_shaft = rl.Rectangle{490, 398, 40, 142}},
		{rect = rl.Rectangle{710, 360, 120, 28}, is_pillar = true, pillar_shaft = rl.Rectangle{750, 388, 40, 152}},

		// --- SECTOR 2 ---
		{rect = rl.Rectangle{1250, 490, 170, 210}, is_pillar = false},
		{rect = rl.Rectangle{1420, 540, 300, 160}, is_pillar = false},
		{rect = rl.Rectangle{1540, 360, 120, 28}, is_pillar = true, pillar_shaft = rl.Rectangle{1580, 388, 40, 152}},
		{rect = rl.Rectangle{1720, 450, 200, 250}, is_pillar = false},
		{rect = rl.Rectangle{1920, 540, 240, 160}, is_pillar = false},
		{rect = rl.Rectangle{2020, 370, 120, 28}, is_pillar = true, pillar_shaft = rl.Rectangle{2060, 398, 40, 142}},
		{rect = rl.Rectangle{2160, 440, 390, 260}, is_pillar = false},
	}
}

create_level2_crates :: proc() -> [0]Level2_Decoration_Crate {
	return [0]Level2_Decoration_Crate{}
}

// Background: Red Blood Moon with subtle parallax
draw_level2_moon :: proc(x, y, radius: f32) {
	// Atmospheric glow rings
	for i: f32 = 18; i >= 0; i -= 3 {
		alpha := u8(12 + i * 2)
		rl.DrawCircle(
			i32(x),
			i32(y),
			radius + i * 2.5,
			rl.Color{230, 40, 65, alpha},
		)
	}

	// Main moon body
	rl.DrawCircle(
		i32(x),
		i32(y),
		radius,
		rl.Color{210, 45, 55, 255},
	)

	// Inner shading gradient
	rl.DrawCircleGradient(
		rl.Vector2{x - radius * 0.2, y - radius * 0.2},
		radius * 1.1,
		rl.Color{240, 75, 80, 255},
		rl.Color{130, 20, 35, 255},
	)

	// Craters and moon surface details
	craters := [?]rl.Rectangle{
		{x - 35, y - 25, 26, 26},
		{x + 20, y - 45, 18, 18},
		{x - 10, y + 20, 34, 34},
		{x + 35, y + 15, 22, 22},
		{x - 55, y + 10, 16, 16},
		{x + 15, y + 55, 14, 14},
	}
	for c in craters {
		rl.DrawCircle(
			i32(c.x),
			i32(c.y),
			c.width / 2,
			rl.Color{150, 25, 40, 180},
		)
		rl.DrawCircleLines(
			i32(c.x),
			i32(c.y),
			c.width / 2,
			rl.Color{110, 15, 28, 200},
		)
	}
}

// Background: Distant, shadowy, soft-focus alien skyline with parallax scrolling
draw_level2_skyline :: proc(camera_x: f32) {
	parallax := -camera_x * 0.16

	distant_towers := [14]rl.Rectangle{
		{50 + parallax, 220, 90, 360},
		{210 + parallax, 190, 100, 390},
		{390 + parallax, 250, 85, 330},
		{550 + parallax, 170, 80, 410},
		{720 + parallax, 230, 110, 350},
		{900 + parallax, 200, 95, 380},
		{1070 + parallax, 240, 85, 340},
		{1250 + parallax, 185, 90, 395},
		{1440 + parallax, 230, 100, 350},
		{1620 + parallax, 195, 85, 385},
		{1800 + parallax, 245, 95, 335},
		{1980 + parallax, 175, 80, 405},
		{2160 + parallax, 225, 105, 355},
		{2340 + parallax, 205, 90, 375},
	}

	spires := [14]rl.Vector2{
		{95 + parallax, 175},
		{260 + parallax, 145},
		{432 + parallax, 215},
		{590 + parallax, 125},
		{775 + parallax, 190},
		{948 + parallax, 155},
		{1112 + parallax, 195},
		{1295 + parallax, 140},
		{1490 + parallax, 185},
		{1662 + parallax, 150},
		{1848 + parallax, 200},
		{2020 + parallax, 130},
		{2212 + parallax, 180},
		{2385 + parallax, 160},
	}

	// Pass 1: Multi-layer blur halo to soften building edges (optical depth of field)
	for b in distant_towers {
		if b.x + b.width < -50 || b.x > SCREEN_W + 50 do continue
		// Outer soft haze (6px expand)
		rl.DrawRectangle(i32(b.x - 6), i32(b.y - 6), i32(b.width + 12), i32(b.height + 6), rl.Color{36, 16, 50, 35})
		// Mid soft haze (3px expand)
		rl.DrawRectangle(i32(b.x - 3), i32(b.y - 3), i32(b.width + 6), i32(b.height + 3), rl.Color{30, 13, 44, 60})
		// Inner soft halo (1px expand)
		rl.DrawRectangle(i32(b.x - 1), i32(b.y - 1), i32(b.width + 2), i32(b.height + 1), rl.Color{25, 10, 38, 100})
	}

	// Pass 2: Main shadowy silhouettes
	for b, idx in distant_towers {
		if b.x + b.width < -50 || b.x > SCREEN_W + 50 do continue
		rl.DrawRectangleRec(b, rl.Color{20, 8, 30, 195})

		// Distant transmission spire with soft glow
		spire_top := spires[idx]
		spire_base := rl.Vector2{b.x + b.width / 2, b.y}

		rl.DrawLineEx(spire_base, spire_top, 4, rl.Color{38, 16, 52, 60})
		rl.DrawLineEx(spire_base, spire_top, 2, rl.Color{28, 12, 40, 180})

		// Faint beacon light at tip
		rl.DrawCircle(i32(spire_top.x), i32(spire_top.y), 4, rl.Color{240, 50, 70, 50})
		rl.DrawCircle(i32(spire_top.x), i32(spire_top.y), 2, rl.Color{255, 80, 100, 130})

		// Faint distant window slits
		for wy := b.y + 35; wy < b.y + b.height - 80; wy += 38 {
			for wx := b.x + 16; wx < b.x + b.width - 16; wx += 24 {
				dot_color := rl.Color{240, 150, 50, 75}
				if (idx + int(wx) + int(wy)) % 2 == 0 {
					dot_color = rl.Color{225, 55, 75, 70}
				}
				rl.DrawRectangle(i32(wx), i32(wy), 3, 6, dot_color)
			}
		}
	}

	// Pass 3: Atmospheric horizon fog / twilight haze across base
	rl.DrawRectangleGradientV(
		0,
		320,
		SCREEN_W,
		220,
		rl.Color{115, 22, 55, 0},
		rl.Color{95, 18, 50, 165},
	)
}

// Platform texturing using level-environment.png + cyan glowing sci-fi rim
draw_level2_platforms :: proc(platforms: []Level2_Platform, env_texture: rl.Texture2D) {
	// Pass 1: Draw pillar shafts first so they anchor seamlessly into the ground
	for p in platforms {
		if p.is_pillar {
			shaft := p.pillar_shaft
			rl.DrawRectangleRec(shaft, rl.Color{16, 22, 36, 255})
			rl.DrawRectangleLinesEx(shaft, 2, rl.Color{35, 52, 78, 255})

			conduit_x := shaft.x + shaft.width / 2
			rl.DrawLineEx(
				rl.Vector2{conduit_x, shaft.y},
				rl.Vector2{conduit_x, shaft.y + shaft.height},
				3,
				rl.Color{30, 190, 220, 150},
			)
			for ry := shaft.y + 25; ry < shaft.y + shaft.height - 10; ry += 35 {
				rl.DrawLineEx(
					rl.Vector2{shaft.x + 4, ry},
					rl.Vector2{shaft.x + shaft.width - 4, ry},
					2,
					rl.Color{50, 80, 115, 220},
				)
			}
		}
	}

	// Pass 2: Draw all platform bodies, surface tiles, and neon rims
	for p in platforms {
		rl.DrawRectangleRec(p.rect, rl.Color{15, 20, 32, 255})

		for y := p.rect.y + 28; y < p.rect.y + p.rect.height; y += 32 {
			for x := p.rect.x; x < p.rect.x + p.rect.width; x += 32 {
				rl.DrawRectangleLinesEx(
					rl.Rectangle{x, y, 32, 32},
					1,
					rl.Color{24, 34, 52, 120},
				)
			}
		}

		source := rl.Rectangle{0, 0, f32(env_texture.width), f32(env_texture.height)}
		tile_size: f32 = 48.0
		x := p.rect.x
		for x < p.rect.x + p.rect.width {
			draw_w := math.min(tile_size, p.rect.x + p.rect.width - x)
			dest := rl.Rectangle{x, p.rect.y, draw_w, 28}
			tile_source := rl.Rectangle{0, 0, f32(env_texture.width) * (draw_w / tile_size), f32(env_texture.height) * 0.58}
			rl.DrawTexturePro(env_texture, tile_source, dest, rl.Vector2{}, 0, rl.WHITE)
			x += tile_size
		}

		// Glowing cyan neon top rim
		rl.DrawLineEx(
			rl.Vector2{p.rect.x, p.rect.y + 1},
			rl.Vector2{p.rect.x + p.rect.width, p.rect.y + 1},
			3,
			rl.Color{55, 235, 215, 255},
		)
		rl.DrawLineEx(
			rl.Vector2{p.rect.x, p.rect.y},
			rl.Vector2{p.rect.x + p.rect.width, p.rect.y},
			1,
			rl.Color{150, 255, 240, 160},
		)

		rl.DrawRectangleLinesEx(p.rect, 2, rl.Color{28, 48, 72, 255})
	}
}

// Spaceship & Exit Ramp on the starting platform (Start Point 1)
draw_level2_spaceship :: proc(spaceship_texture: rl.Texture2D, x, y: f32, landed: bool) {
	source := rl.Rectangle{0, 0, f32(spaceship_texture.width), f32(spaceship_texture.height)}
	dest := rl.Rectangle{x, y, 110, 75}
	rl.DrawTexturePro(spaceship_texture, source, dest, rl.Vector2{}, 0, rl.WHITE)

	rl.DrawCircleGradient(rl.Vector2{x - 5, y + 38}, 16, rl.Color{0, 190, 255, 160}, rl.Color{0, 50, 180, 0})

	if landed {
		ramp_start := rl.Vector2{x + 95, y + 45}
		ramp_end := rl.Vector2{x + 135, y + 75}
		rl.DrawLineEx(ramp_start, ramp_end, 5, rl.Color{120, 140, 165, 255})
		rl.DrawLineEx(
			rl.Vector2{ramp_start.x, ramp_start.y + 2},
			rl.Vector2{ramp_end.x, ramp_end.y + 2},
			2,
			rl.Color{40, 220, 240, 200},
		)
		rl.DrawLineEx(rl.Vector2{x + 35, y + 50}, rl.Vector2{x + 30, y + 78}, 4, rl.Color{70, 85, 110, 255})
		rl.DrawLineEx(rl.Vector2{x + 65, y + 50}, rl.Vector2{x + 65, y + 78}, 4, rl.Color{70, 85, 110, 255})
	}

	rl.DrawText("SPACESHIP", i32(x + 10), i32(y - 20), 14, rl.Color{160, 185, 215, 200})
}

// Communication Disk (Checkpoint 4): LIGHTS OFF until activated, then LIGHTS TURN ON!
draw_level2_communication_disk :: proc(x, y: f32, time_val: f32, activated: bool) {
	pedestal := rl.Rectangle{x - 10, y + 25, 20, 35}
	rl.DrawRectangleRec(pedestal, rl.Color{30, 38, 52, 255})
	rl.DrawRectangleLinesEx(pedestal, 2, activated ? rl.Color{45, 210, 245, 255} : rl.Color{50, 62, 80, 255})

	// Base plate
	rl.DrawRectangle(i32(x - 22), i32(y + 55), 44, 8, rl.Color{22, 28, 40, 255})
	rl.DrawRectangleLines(i32(x - 22), i32(y + 55), 44, 8, rl.Color{40, 52, 70, 255})

	if !activated {
		// --- LIGHTS OFF (DORMANT STATE) ---
		rl.DrawCircle(i32(x), i32(y + 12), 22, rl.Color{18, 22, 32, 255})
		rl.DrawCircleLines(i32(x), i32(y + 12), 22, rl.Color{48, 60, 78, 255})

		// Dark unlit core with faint red standby indicator
		rl.DrawCircle(i32(x), i32(y + 12), 10, rl.Color{12, 16, 24, 255})
		standby_blink := u8(120 + int(math.sin(f64(time_val * 3.0)) * 80.0))
		rl.DrawCircle(i32(x), i32(y + 12), 4, rl.Color{230, 40, 50, standby_blink})

		// Unpowered antenna mast
		rl.DrawLineEx(rl.Vector2{x, y + 12}, rl.Vector2{x, y - 18}, 3, rl.Color{45, 55, 72, 255})
		rl.DrawCircle(i32(x), i32(y - 18), 3.5, rl.Color{80, 90, 110, 255})

		// Clean label above disc
		rl.DrawText("CHECKPOINT [OFF]", i32(x - 60), i32(y - 25), 14, rl.Color{220, 80, 90, 220})
	} else {
		// --- LIGHTS ON (POWERED UP & ACTIVE) ---
		disk_color := rl.Color{45, 235, 215, 255}

		// Bright beacon beam into the sky
		rl.DrawLineEx(rl.Vector2{x, y + 12}, rl.Vector2{x, -80}, 4, rl.Color{40, 220, 255, 120})
		rl.DrawLineEx(rl.Vector2{x, y + 12}, rl.Vector2{x, -80}, 2, rl.Color{220, 255, 255, 220})

		// Pulsing radar wave rings
		pulse := f32(math.sin(f64(time_val * 4.0))) * 4.0
		wave_r := 28.0 + pulse
		rl.DrawCircleLines(i32(x), i32(y + 12), wave_r, rl.Color{disk_color.r, disk_color.g, disk_color.b, 140})
		rl.DrawCircleLines(i32(x), i32(y + 12), wave_r + 12.0, rl.Color{disk_color.r, disk_color.g, disk_color.b, 70})

		// Glowing outer dish
		rl.DrawCircle(i32(x), i32(y + 12), 22, rl.Color{18, 42, 58, 255})
		rl.DrawCircleLines(i32(x), i32(y + 12), 22, disk_color)

		// Inner blazing glowing core
		rl.DrawCircle(i32(x), i32(y + 12), 12, rl.Color{30, 200, 220, 200})
		rl.DrawCircle(i32(x), i32(y + 12), 6, rl.Color{240, 255, 255, 255})

		// Lit antenna mast
		rl.DrawLineEx(rl.Vector2{x, y + 12}, rl.Vector2{x, y - 18}, 3, disk_color)
		rl.DrawCircle(i32(x), i32(y - 18), 4, rl.Color{255, 255, 255, 255})

		// Clean label above disc
		rl.DrawText("CHECKPOINT [ON]", i32(x - 56), i32(y - 25), 14, rl.Color{65, 240, 180, 220})
	}
}

// Security energy barrier between Sector 1 and Sector 2
draw_level2_energy_barrier :: proc(x: f32, time_val: f32, activated: bool) {
	if activated do return

	pulse := u8(160 + int(math.sin(f64(time_val * 6.0)) * 80.0))
	barrier_top := rl.Vector2{x, 340}
	barrier_bottom := rl.Vector2{x, 540}

	rl.DrawLineEx(barrier_top, barrier_bottom, 4, rl.Color{255, 50, 70, pulse})
	rl.DrawLineEx(barrier_top, barrier_bottom, 1, rl.Color{255, 200, 210, 230})

	rl.DrawRectangle(i32(x - 5), 335, 10, 10, rl.Color{80, 20, 30, 255})
	rl.DrawRectangle(i32(x - 5), 535, 10, 10, rl.Color{80, 20, 30, 255})

	rl.DrawText("SECTOR 2 GATE LOCKED", i32(x - 80), 315, 13, rl.Color{240, 80, 90, 220})
}

// Final Extraction Outpost Beacon at the far right of the map
draw_level2_extraction_beacon :: proc(x, y: f32, time_val: f32) {
	rl.DrawRectangle(i32(x - 40), i32(y + 15), 80, 10, rl.Color{30, 45, 65, 255})
	rl.DrawRectangleLines(i32(x - 40), i32(y + 15), 80, 10, rl.Color{60, 90, 130, 255})

	for lx := x - 35; lx <= x + 35; lx += 18 {
		blink := u8(180 + int(math.sin(f64(time_val * 5.0 + lx * 0.1))) * 70.0)
		rl.DrawCircle(i32(lx), i32(y + 12), 3, rl.Color{50, 255, 120, blink})
	}

	rl.DrawCircle(i32(x), i32(y - 10), 16, rl.Color{20, 60, 40, 200})
	rl.DrawCircleLines(i32(x), i32(y - 10), 16, rl.Color{50, 255, 140, 255})
	rl.DrawCircle(i32(x), i32(y - 10), 5, rl.Color{200, 255, 220, 255})

	pulse := f32(math.sin(f64(time_val * 3.5))) * 6.0
	rl.DrawCircleLines(i32(x), i32(y - 10), 22.0 + pulse, rl.Color{50, 255, 140, 100})

	rl.DrawText("EXTRACTION ZONE", i32(x - 60), i32(y - 30), 14, rl.Color{65, 240, 180, 220})
}

// Supply Drop with Parachute
draw_level2_supply_drop :: proc(drop: ^Level2_Supply_Drop, time_val: f32, label_num: int) {
	if drop.collected do return

	sway := f32(math.sin(f64(time_val * 2.2))) * 6.0
	pos := drop.position + rl.Vector2{sway, 0}

	chute_x := pos.x
	chute_y := pos.y - 36
	chute_w: f32 = 46.0

	rl.DrawCircleSector(
		rl.Vector2{chute_x, chute_y + 10},
		chute_w / 2,
		180,
		360,
		16,
		rl.Color{235, 60, 60, 255},
	)
	rl.DrawCircleSector(
		rl.Vector2{chute_x, chute_y + 10},
		chute_w / 3.2,
		195,
		345,
		12,
		rl.Color{245, 245, 250, 255},
	)
	rl.DrawCircleSector(
		rl.Vector2{chute_x, chute_y + 10},
		chute_w / 6.0,
		210,
		330,
		8,
		rl.Color{235, 60, 60, 255},
	)

	// Suspension cords
	rl.DrawLineEx(rl.Vector2{chute_x - chute_w / 2 + 2, chute_y + 10}, rl.Vector2{pos.x - 8, pos.y}, 1.5, rl.Color{200, 210, 225, 200})
	rl.DrawLineEx(rl.Vector2{chute_x - chute_w / 4, chute_y + 10}, rl.Vector2{pos.x - 4, pos.y}, 1.5, rl.Color{200, 210, 225, 200})
	rl.DrawLineEx(rl.Vector2{chute_x + chute_w / 4, chute_y + 10}, rl.Vector2{pos.x + 4, pos.y}, 1.5, rl.Color{200, 210, 225, 200})
	rl.DrawLineEx(rl.Vector2{chute_x + chute_w / 2 - 2, chute_y + 10}, rl.Vector2{pos.x + 8, pos.y}, 1.5, rl.Color{200, 210, 225, 200})

	crate_rect := rl.Rectangle{pos.x - 14, pos.y, 28, 28}
	rl.DrawRectangleRec(crate_rect, rl.Color{30, 110, 220, 255})
	rl.DrawRectangleLinesEx(crate_rect, 2, rl.Color{90, 210, 255, 255})

	rl.DrawRectangle(i32(pos.x - 3), i32(pos.y + 6), 6, 16, rl.WHITE)
	rl.DrawRectangle(i32(pos.x - 8), i32(pos.y + 11), 16, 6, rl.WHITE)

	rl.DrawText("SUPPLY DROP", i32(pos.x - 42), i32(pos.y - 48), 14, rl.Color{120, 200, 255, 220})
}

draw_level2_direction_sign :: proc(x, y: f32, checkpoint_clear: bool) {
	sign := rl.Rectangle{x - 92, y - 28, 184, 48}
	status_color := rl.Color{245, 70, 80, 255}
	status_text := "CHECKPOINT LOCKED"
	if checkpoint_clear {
		status_color = rl.Color{65, 240, 180, 255}
		status_text = "CHECKPOINT CLEAR"
	}

	rl.DrawRectangleRec(sign, rl.Color{12, 35, 48, 240})
	rl.DrawRectangleLinesEx(sign, 2, status_color)
	status_cstr := strings.clone_to_cstring(status_text, context.temp_allocator)
	rl.DrawText(status_cstr, i32(x - 78), i32(y - 20), 12, status_color)
	if checkpoint_clear {
		rl.DrawText("GO RIGHT  >>>", i32(x - 62), i32(y - 2), 14, status_color)
	}

	rl.DrawCircleV(
		rl.Vector2{x + 76, y - 14},
		5,
		status_color,
	)
	rl.DrawLineEx(
		rl.Vector2{x - 28, y + 34},
		rl.Vector2{x - 28, y + 20},
		3,
		status_color,
	)
}

// Decorative crates on platforms
draw_level2_crates :: proc(crates: []Level2_Decoration_Crate) {
	for c in crates {
		rl.DrawRectangleRec(c.rect, c.color)
		rl.DrawRectangleLinesEx(c.rect, 1.5, rl.Color{75, 95, 120, 255})
		rl.DrawLineEx(rl.Vector2{c.rect.x, c.rect.y}, rl.Vector2{c.rect.x + c.rect.width, c.rect.y + c.rect.height}, 1, rl.Color{110, 130, 160, 160})
		rl.DrawLineEx(rl.Vector2{c.rect.x + c.rect.width, c.rect.y}, rl.Vector2{c.rect.x, c.rect.y + c.rect.height}, 1, rl.Color{110, 130, 160, 160})
	}
}
