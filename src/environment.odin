package main

import "core:fmt"
import "core:math"
import "core:strings"
import rl "vendor:raylib"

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
draw_level2_spaceship :: proc(spaceship_texture: rl.Texture2D, x, y: f32, landed: bool, time_val: f32) {
	source := rl.Rectangle{0, 0, f32(spaceship_texture.width), f32(spaceship_texture.height)}
	dest := rl.Rectangle{x, y, 110, 75}
	rl.DrawTexturePro(spaceship_texture, source, dest, rl.Vector2{}, 0, rl.WHITE)

	rl.DrawCircleGradient(rl.Vector2{x - 5, y + 38}, 16, rl.Color{0, 190, 255, 160}, rl.Color{0, 50, 180, 0})

	if !landed {
		flame_len := 18.0 + f32(math.sin(f64(time_val * 28.0))) * 6.0
		rl.DrawTriangle(
			rl.Vector2{x + 28, y + 73},
			rl.Vector2{x + 42, y + 73},
			rl.Vector2{x + 35, y + 73 + flame_len},
			rl.Color{255, 170, 40, 230},
		)
		rl.DrawTriangle(
			rl.Vector2{x + 68, y + 73},
			rl.Vector2{x + 82, y + 73},
			rl.Vector2{x + 75, y + 73 + flame_len},
			rl.Color{80, 220, 255, 230},
		)
	} else {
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

	pulse := u8(160 + int(math.sin(f64(time_val * 4.0)) * 90.0))
	rl.DrawCircle(i32(x + 25), i32(y + 18), 4, rl.Color{50, 240, 180, pulse})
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

// Final Extraction Outpost at the far right of the map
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

// =========================================================================
// LEVEL 5: OPEN SPACE, PLANET, RADAR CIRCLE, OBSTACLES & BOSS
// =========================================================================

draw_level5_space_background :: proc(cam_x, cam_y, total_time: f32) {
	// Deep space background with subtle nebulae
	nebulae := [?]struct {
		pos:   rl.Vector2,
		rad:   f32,
		color: rl.Color,
	}{
		{rl.Vector2{600, 200}, 380, rl.Color{65, 20, 105, 45}},
		{rl.Vector2{1800, 520}, 420, rl.Color{15, 65, 110, 40}},
		{rl.Vector2{3200, 220}, 460, rl.Color{90, 25, 75, 40}},
		{rl.Vector2{4600, 420}, 500, rl.Color{20, 85, 120, 50}},
	}
	for n in nebulae {
		rl.DrawCircleGradient(n.pos, n.rad, n.color, rl.Color{0, 0, 0, 0})
	}

	// Layer 1: Distant faint stars
	for i in 0 ..< 70 {
		sx := f32((i * 179 + 31) % 6000)
		sy := f32((i * 97 + 13) % 700)
		parallax_x := sx - cam_x * 0.1
		rl.DrawCircle(i32(parallax_x), i32(sy), 1.0, rl.Color{160, 180, 220, 130})
	}
	// Layer 2: Medium stars
	for i in 0 ..< 50 {
		sx := f32((i * 241 + 67) % 6000)
		sy := f32((i * 131 + 47) % 700)
		twinkle := u8(180 + ((i * 17 + int(total_time * 6)) % 75))
		parallax_x := sx - cam_x * 0.25
		rl.DrawCircle(i32(parallax_x), i32(sy), 1.8, rl.Color{210, 230, 255, twinkle})
	}
	// Layer 3: Foreground bright stars
	for i in 0 ..< 30 {
		sx := f32((i * 367 + 109) % 6000)
		sy := f32((i * 173 + 89) % 700)
		parallax_x := sx - cam_x * 0.45
		rl.DrawCircle(i32(parallax_x), i32(sy), 2.5, rl.Color{255, 245, 210, 220})
	}

	// High-speed cosmic streaks (Subway Surfer space motion)
	for i in 0 ..< 18 {
		seed_y := f32((i * 41 + 23) % 680) + 10
		drift := math.mod(f32(i * 350) - total_time * 500.0, 6000.0)
		if drift < 0 do drift += 6000.0
		rl.DrawLineEx(
			rl.Vector2{drift, seed_y},
			rl.Vector2{drift + 45, seed_y},
			1.5,
			rl.Color{100, 200, 255, 60},
		)
	}
}

draw_level5_planet :: proc(planet_pos: rl.Vector2, total_time: f32) {
	radius: f32 = 190.0

	// 1. Atmosphere Glow Rings
	for i: f32 = 5; i >= 1; i -= 1 {
		alpha := u8(10 + i * 8)
		rl.DrawCircle(
			i32(planet_pos.x),
			i32(planet_pos.y),
			radius + i * 16.0,
			rl.Color{50, 160, 255, alpha},
		)
	}

	// 2. Planet Body & Ocean Gradient
	rl.DrawCircle(i32(planet_pos.x), i32(planet_pos.y), radius, rl.Color{20, 55, 110, 255})
	rl.DrawCircleGradient(
		rl.Vector2{planet_pos.x - radius * 0.3, planet_pos.y - radius * 0.3},
		radius * 1.2,
		rl.Color{40, 120, 220, 255},
		rl.Color{10, 30, 70, 255},
	)

	// 3. Continents & Atmosphere Swirls
	continents := [?]rl.Rectangle{
		{planet_pos.x - 70, planet_pos.y - 80, 75, 55},
		{planet_pos.x + 20, planet_pos.y - 40, 95, 70},
		{planet_pos.x - 110, planet_pos.y + 10, 85, 60},
		{planet_pos.x - 20, planet_pos.y + 60, 80, 50},
	}
	for c in continents {
		rl.DrawCircle(i32(c.x), i32(c.y), c.width / 2.0, rl.Color{45, 140, 85, 210})
	}

	// 4. Rotating Orbital Docking Ring & Sanctuary Station
	ring_radius: f32 = radius + 40.0
	for i in 0 ..< 12 {
		ang := f32(i) * (2.0 * math.PI / 12.0) + total_time * 0.4
		px := planet_pos.x + math.cos(ang) * ring_radius
		py := planet_pos.y + math.sin(ang) * (ring_radius * 0.45)
		dock_color := (i % 2 == 0) ? rl.Color{60, 240, 190, 255} : rl.Color{255, 210, 80, 255}
		rl.DrawCircle(i32(px), i32(py), 4.5, dock_color)
	}

	// 5. Docking Beacon Banner
	dock_sign_w := i32(280)
	dock_sign_h := i32(38)
	rl.DrawRectangle(
		i32(planet_pos.x - 140),
		i32(planet_pos.y - radius - 55),
		dock_sign_w,
		dock_sign_h,
		rl.Color{12, 28, 48, 230},
	)
	rl.DrawRectangleLinesEx(
		rl.Rectangle{planet_pos.x - 140, planet_pos.y - radius - 55, 280, 38},
		1.5,
		rl.Color{70, 220, 190, 255},
	)
	rl.DrawText(
		"DOCKING ORBIT",
		i32(planet_pos.x - 130),
		i32(planet_pos.y - radius - 44),
		14,
		rl.Color{100, 255, 220, 255},
	)
}

// Holographic sensor & protective radar circle centered on the player spaceship
draw_level5_player_circle :: proc(player_pos: rl.Vector2, total_time, hit_flash: f32) {
	radar_radius: f32 = 62.0

	// 1. Rotating Reticle Ring
	num_segments := 4
	for i in 0 ..< num_segments {
		start_ang := f32(i) * 90.0 + total_time * 90.0
		sweep := f32(50.0)
		for step in 0 ..< 6 {
			a := (start_ang + f32(step) * (sweep / 5.0)) * (math.PI / 180.0)
			px := player_pos.x + math.cos(a) * radar_radius
			py := player_pos.y + math.sin(a) * radar_radius
			rl.DrawCircle(i32(px), i32(py), 1.6, rl.Color{80, 220, 255, 180})
		}
	}

	// 2. Pulsing Inner Radar Scanner
	pulse_rad := 24.0 + f32(math.sin(f64(total_time * 4.0))) * 16.0
	rl.DrawCircleLines(i32(player_pos.x), i32(player_pos.y), pulse_rad, rl.Color{50, 190, 240, 80})

	// 3. Cardinal Compass Notches
	ticks := [?]f32{0, math.PI / 2.0, math.PI, 3.0 * math.PI / 2.0}
	for t in ticks {
		t_ang := t + total_time * 0.5
		p1 := player_pos + rl.Vector2{math.cos(t_ang) * (radar_radius - 6), math.sin(t_ang) * (radar_radius - 6)}
		p2 := player_pos + rl.Vector2{math.cos(t_ang) * (radar_radius + 6), math.sin(t_ang) * (radar_radius + 6)}
		rl.DrawLineEx(p1, p2, 1.5, rl.Color{120, 240, 255, 200})
	}

	// 4. Shield Impact Flash
	if hit_flash > 0 {
		rl.DrawCircleLines(i32(player_pos.x), i32(player_pos.y), radar_radius + 4, rl.Color{255, 100, 110, 240})
		rl.DrawCircleLines(i32(player_pos.x), i32(player_pos.y), radar_radius + 8, rl.Color{255, 180, 80, 180})
	} else {
		rl.DrawCircleLines(i32(player_pos.x), i32(player_pos.y), radar_radius, rl.Color{60, 200, 255, 110})
	}

	// 5. Thruster Engine Flame Trail
	flame_len := 22.0 + f32(math.sin(f64(total_time * 35.0))) * 8.0
	left_flame := player_pos + rl.Vector2{-32, -9}
	right_flame := player_pos + rl.Vector2{-32, 9}
	rl.DrawLineEx(left_flame, left_flame - rl.Vector2{flame_len, 0}, 4.0, rl.Color{255, 140, 40, 230})
	rl.DrawLineEx(left_flame, left_flame - rl.Vector2{flame_len * 0.6, 0}, 2.0, rl.WHITE)
	rl.DrawLineEx(right_flame, right_flame - rl.Vector2{flame_len, 0}, 4.0, rl.Color{60, 200, 255, 230})
	rl.DrawLineEx(right_flame, right_flame - rl.Vector2{flame_len * 0.6, 0}, 2.0, rl.WHITE)
}

// "arrow will point towards the planet (basically end) before defeating the final boss"
draw_level5_direction_arrow :: proc(player_pos, planet_pos: rl.Vector2, total_time: f32) {
	dx := planet_pos.x - player_pos.x
	dy := planet_pos.y - player_pos.y
	angle := math.atan2(dy, dx)

	// In-world orbiting navigation arrow right around player perimeter
	arrow_radius: f32 = 86.0
	tip := player_pos + rl.Vector2{math.cos(angle) * (arrow_radius + 14.0), math.sin(angle) * (arrow_radius + 14.0)}
	base_l := player_pos + rl.Vector2{math.cos(angle - 0.32) * arrow_radius, math.sin(angle - 0.32) * arrow_radius}
	base_r := player_pos + rl.Vector2{math.cos(angle + 0.32) * arrow_radius, math.sin(angle + 0.32) * arrow_radius}

	glow_color := rl.Color{255, 215, 80, 240}
	rl.DrawTriangle(tip, base_r, base_l, glow_color)
	rl.DrawTriangleLines(tip, base_r, base_l, rl.Color{255, 255, 200, 255})

	// Secondary chevron trailing pulse
	pulse := f32(math.sin(f64(total_time * 8.0))) * 6.0
	chev_tip := player_pos + rl.Vector2{math.cos(angle) * (arrow_radius + 24.0 + pulse), math.sin(angle) * (arrow_radius + 24.0 + pulse)}
	chev_l := player_pos + rl.Vector2{math.cos(angle - 0.22) * (arrow_radius + 16.0 + pulse), math.sin(angle - 0.22) * (arrow_radius + 16.0 + pulse)}
	chev_r := player_pos + rl.Vector2{math.cos(angle + 0.22) * (arrow_radius + 16.0 + pulse), math.sin(angle + 0.22) * (arrow_radius + 16.0 + pulse)}
	rl.DrawLineEx(chev_l, chev_tip, 2.5, rl.Color{80, 240, 255, 200})
	rl.DrawLineEx(chev_r, chev_tip, 2.5, rl.Color{80, 240, 255, 200})
}

draw_level5_asteroid :: proc(pos: rl.Vector2, radius, rotation: f32) {
	// Rocky crag silhouette
	points: [8]rl.Vector2
	for i in 0 ..< 8 {
		a := f32(i) * (math.PI / 4.0) + rotation
		r_mod := radius + f32((i * 13) % 9) - 4.0
		points[i] = pos + rl.Vector2{math.cos(a) * r_mod, math.sin(a) * r_mod}
	}
	rl.DrawCircle(i32(pos.x), i32(pos.y), radius, rl.Color{75, 78, 88, 255})
	for i in 0 ..< 8 {
		next := (i + 1) % 8
		rl.DrawTriangle(pos, points[next], points[i], rl.Color{95, 98, 110, 255})
		rl.DrawLineEx(points[i], points[next], 2.0, rl.Color{135, 140, 155, 255})
	}

	// Craters
	rl.DrawCircle(i32(pos.x - radius * 0.25), i32(pos.y - radius * 0.2), radius * 0.28, rl.Color{55, 58, 68, 240})
	rl.DrawCircle(i32(pos.x + radius * 0.3), i32(pos.y + radius * 0.25), radius * 0.2, rl.Color{50, 52, 60, 240})
}

draw_level5_space_mine :: proc(pos: rl.Vector2, total_time: f32) {
	// Central spiked metallic core
	rad: f32 = 22.0
	for i in 0 ..< 8 {
		a := f32(i) * (math.PI / 4.0) + total_time * 1.5
		tip := pos + rl.Vector2{math.cos(a) * (rad + 12), math.sin(a) * (rad + 12)}
		rl.DrawLineEx(pos, tip, 3.0, rl.Color{160, 45, 60, 255})
		rl.DrawCircle(i32(tip.x), i32(tip.y), 3.0, rl.Color{255, 90, 80, 255})
	}
	rl.DrawCircle(i32(pos.x), i32(pos.y), rad, rl.Color{45, 20, 30, 255})
	rl.DrawCircleLines(i32(pos.x), i32(pos.y), rad, rl.Color{220, 50, 70, 255})

	// Pulsing Core
	pulse := u8(160 + math.sin(f64(total_time * 8.0)) * 90.0)
	rl.DrawCircle(i32(pos.x), i32(pos.y), 8.0, rl.Color{255, pulse, 50, 255})
}

draw_level5_laser_gate :: proc(pos: rl.Vector2, height, total_time: f32) {
	half_h := height / 2.0
	pylon_top := rl.Rectangle{pos.x - 12, pos.y - half_h - 16, 24, 16}
	pylon_bot := rl.Rectangle{pos.x - 12, pos.y + half_h, 24, 16}

	rl.DrawRectangleRec(pylon_top, rl.Color{40, 50, 75, 255})
	rl.DrawRectangleLinesEx(pylon_top, 1.5, rl.Color{80, 200, 255, 255})
	rl.DrawRectangleRec(pylon_bot, rl.Color{40, 50, 75, 255})
	rl.DrawRectangleLinesEx(pylon_bot, 1.5, rl.Color{80, 200, 255, 255})

	// Crackling laser barrier
	laser_w: f32 = 6.0 + f32(math.sin(f64(total_time * 14.0))) * 2.0
	rl.DrawLineEx(
		rl.Vector2{pos.x, pos.y - half_h},
		rl.Vector2{pos.x, pos.y + half_h},
		laser_w + 4,
		rl.Color{255, 60, 80, 100},
	)
	rl.DrawLineEx(
		rl.Vector2{pos.x, pos.y - half_h},
		rl.Vector2{pos.x, pos.y + half_h},
		laser_w,
		rl.Color{255, 210, 100, 240},
	)
	rl.DrawLineEx(
		rl.Vector2{pos.x, pos.y - half_h},
		rl.Vector2{pos.x, pos.y + half_h},
		2.0,
		rl.WHITE,
	)
}

draw_level5_final_boss :: proc(
	boss_pos: rl.Vector2,
	boss_tex: rl.Texture2D,
	health, max_hp: i32,
	hit_flash, total_time: f32,
	is_charging: bool,
) {
	// Menacing Dark Energy Halo
	halo_rad: f32 = 88.0 + f32(math.sin(f64(total_time * 4.0))) * 8.0
	aura_color := is_charging ? rl.Color{255, 50, 60, 180} : rl.Color{160, 35, 220, 140}
	rl.DrawCircleGradient(boss_pos, halo_rad + 20, aura_color, rl.Color{0, 0, 0, 0})
	rl.DrawCircleLines(i32(boss_pos.x), i32(boss_pos.y), halo_rad, aura_color)

	// Draw Boss Sprite (final-alien.png)
	bob_y := f32(math.sin(f64(total_time * 3.0))) * 8.0
	dest_pos := boss_pos + rl.Vector2{0, bob_y}
	boss_size: f32 = 145.0
	source := rl.Rectangle{0, 0, f32(boss_tex.width), f32(boss_tex.height)}
	dest := rl.Rectangle{dest_pos.x, dest_pos.y, boss_size, boss_size}
	tint := hit_flash > 0 ? rl.Color{255, 120, 120, 255} : rl.WHITE
	if is_charging do tint = rl.Color{255, 180, 80, 255}

	rl.DrawTexturePro(boss_tex, source, dest, rl.Vector2{boss_size / 2.0, boss_size / 2.0}, 0, tint)

	// Floating mini-health indicator above boss
	bar_w := i32(110)
	bar_h := i32(8)
	hp_pct := math.max(0.0, f32(health) / f32(max_hp))
	bx := i32(boss_pos.x - 55)
	by := i32(dest_pos.y - 85)
	rl.DrawRectangle(bx, by, bar_w, bar_h, rl.Color{15, 20, 32, 220})
	fill_w := i32(f32(bar_w) * hp_pct)
	fill_col := is_charging ? rl.Color{255, 60, 60, 255} : rl.Color{190, 60, 240, 255}
	if fill_w > 0 do rl.DrawRectangle(bx, by, fill_w, bar_h, fill_col)
	rl.DrawRectangleLinesEx(rl.Rectangle{f32(bx), f32(by), f32(bar_w), f32(bar_h)}, 1.0, rl.Color{180, 120, 255, 200})
}

draw_level5_boss_hud :: proc(health, max_hp: i32) {
	box_w := i32(560)
	box_h := i32(48)
	box_x := (SCREEN_W - box_w) / 2
	box_y := i32(22)

	rl.DrawRectangle(box_x, box_y, box_w, box_h, rl.Color{12, 16, 28, 230})
	rl.DrawRectangleLinesEx(rl.Rectangle{f32(box_x), f32(box_y), f32(box_w), f32(box_h)}, 2, rl.Color{170, 60, 240, 255})

	rl.DrawText("FINAL BOSS: THE SWARM EMPEROR", box_x + 18, box_y + 6, 15, rl.Color{255, 215, 90, 255})

	pct := math.max(0.0, f32(health) / f32(max_hp))
	bar_x := box_x + 18
	bar_y := box_y + 26
	bar_w := box_w - 36
	bar_h := i32(14)
	rl.DrawRectangle(bar_x, bar_y, bar_w, bar_h, rl.Color{25, 30, 45, 255})
	fill_w := i32(f32(bar_w) * pct)
	bar_col := pct > 0.5 ? rl.Color{170, 50, 240, 255} : (pct > 0.25 ? rl.Color{240, 130, 40, 255} : rl.Color{245, 50, 60, 255})
	if fill_w > 0 do rl.DrawRectangle(bar_x, bar_y, fill_w, bar_h, bar_col)

	hp_str := strings.clone_to_cstring(fmt.tprintf("%d / %d", health, max_hp), context.temp_allocator)
	rl.DrawText(hp_str, box_x + box_w - 110, box_y + 6, 14, rl.Color{220, 230, 255, 220})
}

draw_level5_victory_screen :: proc(campaign: ^Campaign_State, total_time: f32) {
	rl.DrawRectangle(0, 0, SCREEN_W, SCREEN_H, rl.Color{5, 10, 22, 230})

	panel_w := i32(760)
	panel_h := i32(420)
	panel_x := (SCREEN_W - panel_w) / 2
	panel_y := (SCREEN_H - panel_h) / 2

	rl.DrawRectangle(panel_x, panel_y, panel_w, panel_h, rl.Color{15, 26, 46, 250})
	rl.DrawRectangleLinesEx(rl.Rectangle{f32(panel_x), f32(panel_y), f32(panel_w), f32(panel_h)}, 3, rl.Color{70, 230, 190, 255})

	win_title :: "MISSION ACCOMPLISHED!"
	rl.DrawText(win_title, panel_x + (panel_w - rl.MeasureText(win_title, 36)) / 2, panel_y + 35, 36, rl.Color{90, 255, 210, 255})

	sub :: "YOU ESCAPED THE LAST ORBIT & REACHED THE PLANET"
	rl.DrawText(sub, panel_x + (panel_w - rl.MeasureText(sub, 18)) / 2, panel_y + 90, 18, rl.Color{200, 225, 245, 255})

	lore :: "Alien Emperor has been vanquished."
	rl.DrawText(lore, panel_x + (panel_w - rl.MeasureText(lore, 15)) / 2, panel_y + 130, 15, rl.Color{160, 200, 230, 220})

	// Stats
	score_str := strings.clone_to_cstring(fmt.tprintf("FINAL CAMPAIGN SCORE: %d", campaign.score), context.temp_allocator)
	rl.DrawText(score_str, panel_x + (panel_w - rl.MeasureText(score_str, 24)) / 2, panel_y + 185, 24, rl.Color{255, 225, 90, 255})

	lives_str := strings.clone_to_cstring(fmt.tprintf("LIVES REMAINING: %d / 3", campaign.lives), context.temp_allocator)
	rl.DrawText(lives_str, panel_x + (panel_w - rl.MeasureText(lives_str, 20)) / 2, panel_y + 225, 20, rl.Color{100, 240, 255, 255})

	boss_str :: "FINAL BOSS DEFEATED"
	rl.DrawText(boss_str, panel_x + (panel_w - rl.MeasureText(boss_str, 18)) / 2, panel_y + 265, 18, rl.Color{180, 120, 255, 255})

	// Return button prompt
	pulse := u8(200 + math.sin(f64(total_time * 5.0)) * 55.0)
	exit_prompt :: "[ENTER] or [ESC] RETURN TO MAIN MENU"
	rl.DrawText(exit_prompt, panel_x + (panel_w - rl.MeasureText(exit_prompt, 20)) / 2, panel_y + 340, 20, rl.Color{255, 255, pulse, 255})
}

// =========================================================================
// STANDARDIZED HUD & SHARED UI OVERLAYS
// =========================================================================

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

	cy := f32(y + 10)
	rl.DrawCircle(x + 10, y + 10, 3.5, rl.Color{255, 220, 60, 255})
	rl.DrawLineEx(rl.Vector2{f32(x + 11), cy}, rl.Vector2{f32(x + 28), cy}, 4.0, rl.Color{255, 210, 50, 230})
	rl.DrawLineEx(rl.Vector2{f32(x + 11), cy}, rl.Vector2{f32(x + 28), cy}, 1.5, rl.WHITE)

	laser_str := strings.clone_to_cstring(fmt.tprintf("[L] x%d", lasers), context.temp_allocator)
	rl.DrawText(laser_str, x + 33, y + 4, 13, rl.Color{255, 230, 90, 255})
}

// Standard campaign HUD shared across all levels (Health, Fuel, Ammo, Lives, Score, Laser, Disc).
draw_campaign_hud :: proc(
	campaign: ^Campaign_State,
	show_fuel := true,
	show_disc := false,
	disc_activated := false,
	health_override: i32 = -1,
) {
	hp := health_override >= 0 ? health_override : campaign.health

	// Health Bar
	rl.DrawRectangle(20, 20, 160, 20, rl.Color{15, 22, 35, 220})
	rl.DrawRectangleLines(20, 20, 160, 20, rl.Color{45, 65, 95, 255})
	hp_ratio := math.max(0.0, f32(hp) / 100.0)
	rl.DrawRectangle(22, 22, i32(156.0 * hp_ratio), 16, rl.Color{210, 50, 60, 255})
	health_str := strings.clone_to_cstring(fmt.tprintf("HEALTH: %d", hp), context.temp_allocator)
	rl.DrawText(health_str, 28, 24, 14, rl.WHITE)

	x_cursor: i32 = 190

	// Fuel Bar
	if show_fuel {
		rl.DrawRectangle(x_cursor, 20, 140, 20, rl.Color{15, 22, 35, 220})
		rl.DrawRectangleLines(x_cursor, 20, 140, 20, rl.Color{45, 65, 95, 255})
		fuel_ratio := math.max(0.0, campaign.fuel / 100.0)
		rl.DrawRectangle(x_cursor + 2, 22, i32(136.0 * fuel_ratio), 16, rl.Color{230, 150, 30, 255})
		fuel_str := strings.clone_to_cstring(fmt.tprintf("FUEL: %d%%", i32(campaign.fuel)), context.temp_allocator)
		rl.DrawText(fuel_str, x_cursor + 8, 24, 14, rl.WHITE)
		x_cursor += 150
	}

	// Ammo Counter
	rl.DrawRectangle(x_cursor, 20, 120, 20, rl.Color{15, 22, 35, 220})
	rl.DrawRectangleLines(x_cursor, 20, 120, 20, rl.Color{45, 65, 95, 255})
	ammo_str := strings.clone_to_cstring(fmt.tprintf("AMMO: %d", campaign.ammo), context.temp_allocator)
	rl.DrawText(ammo_str, x_cursor + 8, 24, 14, rl.Color{120, 200, 255, 255})
	x_cursor += 130

	// Lives
	lives_str := strings.clone_to_cstring(fmt.tprintf("LIVES: %d/3", campaign.lives), context.temp_allocator)
	rl.DrawText(lives_str, x_cursor, 24, 14, rl.Color{255, 210, 100, 255})
	x_cursor += 100

	// Score Box
	rl.DrawRectangle(x_cursor, 20, 180, 20, rl.Color{15, 22, 35, 220})
	rl.DrawRectangleLines(x_cursor, 20, 180, 20, rl.Color{45, 65, 95, 255})
	score_str := strings.clone_to_cstring(fmt.tprintf("SCORE: %d", campaign.score), context.temp_allocator)
	rl.DrawText(score_str, x_cursor + 8, 24, 14, rl.Color{255, 220, 100, 255})

	// Laser Symbol beside Score (shown if player holds at least 1 charge)
	draw_laser_hud_symbol(x_cursor + 190, 20, campaign.lasers)

	if show_disc {
		draw_disc_status(disc_activated)
	}
}

draw_mission_failed_overlay :: proc(
	campaign: ^Campaign_State,
	respawn_prompt := "Press [R] to Respawn",
	show_score := false,
) {
	if campaign.health > 0 do return

	rl.DrawRectangle(0, 0, SCREEN_W, SCREEN_H, rl.Color{10, 14, 24, 200})
	if campaign.lives <= 0 {
		message := strings.clone_to_cstring("Couldn't survive before the Last Orbit", context.temp_allocator)
		rl.DrawText(message, (SCREEN_W - rl.MeasureText(message, 28)) / 2, 280, 28, rl.Color{255, 70, 80, 255})
	} else {
		rl.DrawText("MISSION FAILED", (SCREEN_W - rl.MeasureText("MISSION FAILED", 32)) / 2, 280, 32, rl.Color{255, 70, 80, 255})
		r_cstr := strings.clone_to_cstring(respawn_prompt, context.temp_allocator)
		rl.DrawText(r_cstr, (SCREEN_W - rl.MeasureText(r_cstr, 18)) / 2, 325, 18, rl.RAYWHITE)
	}
	if show_score {
		s_cstr := strings.clone_to_cstring(fmt.tprintf("SCORE: %d", campaign.score), context.temp_allocator)
		rl.DrawText(s_cstr, (SCREEN_W - rl.MeasureText(s_cstr, 18)) / 2, 355, 18, rl.Color{255, 220, 100, 255})
		rl.DrawText("Press [ESC] to Exit", (SCREEN_W - rl.MeasureText("Press [ESC] to Exit", 16)) / 2, 385, 16, rl.Color{160, 175, 200, 255})
	} else {
		rl.DrawText("Press [ESC] to Exit", (SCREEN_W - rl.MeasureText("Press [ESC] to Exit", 16)) / 2, 360, 16, rl.Color{160, 175, 200, 255})
	}
}

draw_level_shop_overlay :: proc(
	campaign: ^Campaign_State,
	title, subtitle, shop_message: string,
) {
	mouse := rl.GetMousePosition()
	rl.DrawRectangle(0, 0, SCREEN_W, SCREEN_H, rl.Color{5, 8, 18, 220})
	rl.DrawRectangle(230, 125, 740, 410, rl.Color{18, 28, 48, 255})
	rl.DrawRectangleLinesEx(rl.Rectangle{230, 125, 740, 410}, 3, rl.Color{70, 220, 190, 255})

	title_c := strings.clone_to_cstring(title, context.temp_allocator)
	sub_c := strings.clone_to_cstring(subtitle, context.temp_allocator)
	rl.DrawText(title_c, (SCREEN_W - rl.MeasureText(title_c, 32)) / 2, 155, 32, rl.Color{90, 255, 210, 255})
	rl.DrawText(sub_c, (SCREEN_W - rl.MeasureText(sub_c, 18)) / 2, 198, 18, rl.Color{190, 210, 230, 255})

	score_text := strings.clone_to_cstring(fmt.tprintf("SCORE: %d", campaign.score), context.temp_allocator)
	rl.DrawText(score_text, (SCREEN_W - rl.MeasureText(score_text, 22)) / 2, 236, 22, rl.Color{255, 220, 100, 255})

	buttons := get_shop_buttons()
	costs := SHOP_COSTS
	shop_labels := [4]string{"AMMO", "FUEL", "HEALTH", "LASER"}
	shop_rewards := [4]string{"+100 AMMO", "+100% FUEL", "+100 HP", "+1 CHARGE"}

	for index := 0; index < len(buttons); index += 1 {
		button := buttons[index]
		item := Level2_Shop_Item(index)
		maxed := is_shop_item_maxed(campaign, item)
		hovered := rl.CheckCollisionPointRec(mouse, button)
		available := !maxed && campaign.score >= costs[index]

		button_color := available ? rl.Color{35, 105, 105, 255} : rl.Color{50, 56, 70, 255}
		if hovered && available do button_color = rl.Color{50, 160, 135, 255}
		border_color := available ? rl.Color{100, 255, 220, 255} : rl.Color{100, 110, 130, 255}

		rl.DrawRectangleRec(button, button_color)
		rl.DrawRectangleLinesEx(button, 2, border_color)

		bx := i32(button.x)
		by := i32(button.y)
		bw := i32(button.width)

		label_c := strings.clone_to_cstring(shop_labels[index], context.temp_allocator)
		label_col := maxed ? rl.Color{150, 160, 175, 255} : rl.WHITE
		rl.DrawText(label_c, bx + (bw - rl.MeasureText(label_c, 20)) / 2, by + 18, 20, label_col)

		reward_c := strings.clone_to_cstring(shop_rewards[index], context.temp_allocator)
		reward_col := maxed ? rl.Color{130, 140, 155, 255} : rl.Color{130, 245, 220, 255}
		rl.DrawText(reward_c, bx + (bw - rl.MeasureText(reward_c, 15)) / 2, by + 48, 15, reward_col)

		status_str := maxed ? "FULL (100)" : fmt.tprintf("%d SCORE", costs[index])
		status_c := strings.clone_to_cstring(status_str, context.temp_allocator)
		status_col := maxed ? rl.Color{170, 175, 190, 255} : (available ? rl.Color{255, 220, 100, 255} : rl.Color{210, 110, 110, 255})
		rl.DrawText(status_c, bx + (bw - rl.MeasureText(status_c, 15)) / 2, by + 84, 15, status_col)
	}

	if shop_message != "" {
		message := strings.clone_to_cstring(shop_message, context.temp_allocator)
		rl.DrawText(message, (SCREEN_W - rl.MeasureText(message, 18)) / 2, 432, 18, rl.Color{255, 230, 120, 255})
	}

	close_rect := rl.Rectangle{475, 472, 250, 38}
	close_hovered := rl.CheckCollisionPointRec(mouse, close_rect)
	rl.DrawRectangleRec(close_rect, close_hovered ? rl.Color{65, 95, 120, 255} : rl.Color{45, 70, 90, 255})
	rl.DrawRectangleLinesEx(close_rect, 1.5, rl.Color{130, 170, 190, 255})
	close_txt :: "E: CLOSE SHOP"
	rl.DrawText(close_txt, 475 + (250 - rl.MeasureText(close_txt, 16)) / 2, 483, 16, rl.WHITE)
}

draw_laser_beam :: proc(x, y: f32, half_width: f32 = 1200.0) {
	rl.DrawLineEx(
		rl.Vector2{x - half_width, y},
		rl.Vector2{x + half_width, y},
		6,
		rl.Color{255, 245, 180, 230},
	)
	rl.DrawLineEx(
		rl.Vector2{x - half_width, y},
		rl.Vector2{x + half_width, y},
		2,
		rl.WHITE,
	)
}

// =========================================================================
// LEVEL 1 & LEVEL 3 & LEVEL 5 DRAWING HELPERS
// =========================================================================

draw_level_transition_line :: proc(game: ^Game) {
	if !all_enemies_eliminated(game) do return

	line_x := i32(SCREEN_W - 22)
	rl.DrawRectangle(line_x - 8, 0, 16, SCREEN_H, rl.Color{50, 220, 255, 65})
	rl.DrawRectangle(line_x - 2, 0, 5, SCREEN_H, rl.Color{120, 245, 255, 235})

	for y: i32 = 25; y < SCREEN_H - 40; y += 64 {
		rl.DrawRectangle(line_x - 6, y, 12, 24, rl.Color{255, 255, 255, 160})
	}

	draw_level1_transition_sign(game)
}

draw_level1_transition_sign :: proc(game: ^Game) {
	sign_x := i32(SCREEN_W - 110)
	sign_y := i32(SCREEN_H / 2 - 26)
	rl.DrawRectangle(sign_x, sign_y, 76, 55, rl.Color{14, 24, 42, 230})
	rl.DrawRectangleLines(sign_x, sign_y, 86, 52, rl.Color{90, 235, 255, 255})
	rl.DrawText("LEVEL 2", sign_x + 12, sign_y + 8, 16, rl.Color{170, 245, 255, 255})
	rl.DrawTriangle(
		rl.Vector2{f32(sign_x + 62), f32(sign_y + 34)},
		rl.Vector2{f32(sign_x + 42), f32(sign_y + 24)},
		rl.Vector2{f32(sign_x + 42), f32(sign_y + 44)},
		rl.Color{100, 245, 255, 255},
	)
	rl.DrawRectangle(sign_x + 16, sign_y + 31, 26, 6, rl.Color{100, 245, 255, 255})
}

draw_level3_laser_drop :: proc(drop: ^Level3_Laser_Drop, total_time: f32) {
	if drop.collected || !drop.active do return

	pos := drop.position
	pulse := f32(math.sin(f64(total_time * 5.0))) * 4.0

	chute_x := pos.x
	chute_y := pos.y - 36
	chute_w: f32 = 48.0
	rl.DrawCircleSector(rl.Vector2{chute_x, chute_y + 10}, chute_w / 2, 180, 360, 16, rl.Color{245, 180, 30, 255})
	rl.DrawCircleSector(rl.Vector2{chute_x, chute_y + 10}, chute_w / 3.2, 195, 345, 12, rl.Color{255, 240, 200, 255})
	rl.DrawLineEx(rl.Vector2{chute_x - 22, chute_y + 10}, rl.Vector2{pos.x - 8, pos.y}, 1.5, rl.Color{230, 210, 150, 200})
	rl.DrawLineEx(rl.Vector2{chute_x + 22, chute_y + 10}, rl.Vector2{pos.x + 8, pos.y}, 1.5, rl.Color{230, 210, 150, 200})

	rl.DrawCircleLines(i32(pos.x), i32(pos.y + 14), 24.0 + pulse, rl.Color{255, 215, 60, 120})
	rl.DrawCircleLines(i32(pos.x), i32(pos.y + 14), 28.0 + pulse, rl.Color{50, 230, 255, 80})

	crate_rect := rl.Rectangle{pos.x - 16, pos.y, 32, 32}
	rl.DrawRectangleRec(crate_rect, rl.Color{30, 45, 75, 255})
	rl.DrawRectangleLinesEx(crate_rect, 2, rl.Color{255, 210, 60, 255})

	rl.DrawText("L", i32(pos.x - 5), i32(pos.y + 7), 20, rl.Color{255, 230, 80, 255})
	rl.DrawText("LASER DROP [L]", i32(pos.x - 48), i32(pos.y - 48), 13, rl.Color{255, 220, 80, 255})
}

draw_l5_particles :: proc(particles: ^[256]Level5_Particle) {
	for p in particles {
		if !p.active do continue
		alpha := u8(255.0 * math.max(0.0, p.life_time / p.max_life))
		col := rl.Color{p.color.r, p.color.g, p.color.b, alpha}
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
			rl.DrawLineEx(b.position, b.position + rl.Vector2{18, 0}, 3.5, rl.Color{80, 220, 255, 255})
		}
	}
}

draw_l5_alien :: proc(pos: rl.Vector2, hit_flash: f32, health: i32, alien_tex: rl.Texture2D) {
	tint := hit_flash > 0 ? rl.Color{255, 120, 120, 255} : rl.WHITE
	src := rl.Rectangle{0, 0, f32(alien_tex.width), f32(alien_tex.height)}
	dest := rl.Rectangle{pos.x, pos.y, 48, 48}
	rl.DrawTexturePro(alien_tex, src, dest, rl.Vector2{24, 24}, 0, tint)
	bar_w := i32(40)
	hp_pct := math.max(0.0, f32(health) / 30.0)
	bx := i32(pos.x) - 20
	by := i32(pos.y) - 34
	rl.DrawRectangle(bx, by, bar_w, 4, rl.Color{15, 20, 32, 200})
	rl.DrawRectangle(bx, by, i32(f32(bar_w) * hp_pct), 4, rl.Color{80, 230, 100, 255})
}

draw_l5_obstacle :: proc(obs: Level5_Obstacle, total_time: f32) {
	return
}

draw_l5_hud :: proc(
	campaign: ^Campaign_State,
	boss_alive, boss_defeated: bool,
	boss_hp, boss_max: i32,
) {
	draw_campaign_hud(campaign, show_fuel = true)
	if boss_defeated {
		rl.DrawText(
			"BOSS DEFEATED — FLY TO THE PLANET!",
			(SCREEN_W - rl.MeasureText("BOSS DEFEATED — FLY TO THE PLANET!", 15)) / 2,
			50, 15, rl.Color{80, 255, 180, 255},
		)
	}
}

// =========================================================================
// SHARED GROUND LEVEL DRAWING HELPERS (Levels 2, 3, 4)
// =========================================================================

draw_ground_level_backdrop :: proc(camera_x, total_time: f32) {
	rl.DrawRectangleGradientV(0, 0, SCREEN_W, SCREEN_H, rl.Color{10, 6, 22, 255}, rl.Color{115, 22, 55, 255})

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

	moon_x := 720.0 - (camera_x - f32(SCREEN_W) / 2.0) * 0.08
	draw_level2_moon(moon_x, 130, 92)
	draw_level2_skyline(camera_x)
}

draw_ground_aliens :: proc(enemies: []Level2_Enemy, alien_texture: rl.Texture2D) {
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
		if health_w > 0 {
			rl.DrawRectangle(i32(e.position.x - 16), i32(e.position.y - 36), health_w, 4, rl.Color{240, 60, 110, 255})
		}
	}
}

draw_ground_bullets_and_particles :: proc(bullets: []Level2_Bullet, particles: []Level2_Particle) {
	for b in bullets {
		if !b.active do continue
		if b.is_enemy {
			if b.is_vehicle {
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

	for p in particles {
		if !p.active do continue
		alpha := u8(255.0 * (1.0 - p.life_time / p.max_life))
		rl.DrawCircle(i32(p.position.x), i32(p.position.y), p.size, rl.Color{p.color.r, p.color.g, p.color.b, alpha})
	}
}
