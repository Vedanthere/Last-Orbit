package main

import "core:fmt"
import "core:math"
import rl "vendor:raylib"

// Advance the active laser flash effect by the frame duration.
update_laser_flash_timer :: proc(timer: ^f32, dt: f32) {
	timer^ = math.max(timer^ - dt, 0.0)
}

// Fire the horizontal orbital laser across ground enemies, vehicles, and optional small aliens.
update_ground_laser_input :: proc(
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
	if !rl.IsKeyPressed(.L) do return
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

// Level 5 laser behavior, final boss not affected.
update_level5_laser_input :: proc(
	campaign: ^Campaign_State,
	player_pos: rl.Vector2,
	aliens: ^[32]Level5_Alien,
	particles: ^[256]Level5_Particle,
	laser_flash_timer: ^f32,
	laser_beam_y: ^f32,
) {
	if !rl.IsKeyPressed(.L) || campaign.lasers <= 0 do return

	campaign.lasers -= 1
	laser_flash_timer^ = 0.4
	laser_beam_y^ = player_pos.y
	play_shot_sound()
	spawn_l5_particles(particles, player_pos, 25, rl.Color{255, 240, 100, 255}, 200)

	for i in 0 ..< 32 {
		al := &aliens[i]
		if al.alive && math.abs(al.position.y - laser_beam_y^) < 55.0 {
			al.alive = false
			al.health = 0
			campaign.score += 10
			spawn_l5_particles(particles, al.position, 24, rl.Color{255, 80, 140, 255}, 180)
		}
	}
}

draw_level5_laser_beam :: proc(y: f32) {
	rl.DrawLineEx(rl.Vector2{0, y}, rl.Vector2{f32(SCREEN_W), y}, 8.0, rl.Color{255, 235, 140, 230})
	rl.DrawLineEx(rl.Vector2{0, y}, rl.Vector2{f32(SCREEN_W), y}, 2.5, rl.WHITE)
}
