package main

import "core:math"
import rl "vendor:raylib"

// 
// Flying / descending alien gunships introduced in Level 3

Vehicle_Enemy :: struct {
	position:      rl.Vector2,
	target_y:      f32,
	patrol_min_x:  f32,
	patrol_max_x:  f32,
	facing_left:   bool,
	speed:         f32,
	health:        i32,
	alive:         bool,
	fire_timer:    f32,
	fire_interval: f32,
	hover_anim:    f32,
	hit_flash:     f32,
	descended:     bool,
}

update_vehicle_enemies :: proc(
	vehicles: ^[5]Vehicle_Enemy,
	bullets: ^[96]Level2_Bullet,
	particles: ^[128]Level2_Particle,
	player_pos: rl.Vector2,
	camera_x: f32,
	dt: f32,
) {
	for &v in vehicles {
		if !v.alive do continue

		v.hit_flash = math.max(v.hit_flash - dt, 0.0)
		v.hover_anim += dt * 3.5

		// 1. Descend from orbit / spaceship down to patrol altitude
		if v.position.y < v.target_y {
			v.position.y += 85.0 * dt
		} else {
			v.descended = true
		}

		// 2. Horizontal patrol / strafe in the sky
		if v.descended {
			move_step := v.speed * dt
			if v.facing_left {
				v.position.x -= move_step
				if v.position.x <= v.patrol_min_x {
					v.position.x = v.patrol_min_x
					v.facing_left = false
				}
			} else {
				v.position.x += move_step
				if v.position.x >= v.patrol_max_x {
					v.position.x = v.patrol_max_x
					v.facing_left = true
				}
			}

			// 3. Vehicle fires plasma bolts downward toward player when on camera
			in_cam_view := math.abs(v.position.x - camera_x) <= f32(SCREEN_W) / 2.0 + 50.0
			if in_cam_view {
				v.fire_timer -= dt
				if v.fire_timer <= 0.0 {
					v.fire_timer = v.fire_interval
					play_shot_sound()

					bullet_dir := player_pos.x < v.position.x ? f32(-1.0) : f32(1.0)
					bullet_spawn := v.position + rl.Vector2{0, 25}

					for &b in bullets {
						if !b.active {
							b = Level2_Bullet{
								position   = bullet_spawn,
								velocity   = rl.Vector2{bullet_dir * 180.0, 240.0},
								damage     = 15,
								is_enemy   = true,
								is_vehicle = true,
								active     = true,
								life_time  = 0,
							}
							break
						}
					}
					spawn_level2_particles(particles, bullet_spawn, 6, rl.Color{255, 140, 40, 240}, 110)
				}
			}
		}
	}
}
// Draws the vehicle enemies on the screen, including their health bars and thruster glow
draw_vehicle_enemies :: proc(vehicles: []Vehicle_Enemy, texture: rl.Texture2D) {
	for v in vehicles {
		if !v.alive do continue
		// Hovering animation for visual effect
		hover_y := f32(math.sin(f64(v.hover_anim))) * 5.0
		dest_pos := v.position + rl.Vector2{0, hover_y}

		v_source := rl.Rectangle{0, 0, f32(texture.width), f32(texture.height)}
		if v.facing_left do v_source.width = -v_source.width
		// Draw the vehicle sprite with a tint if it was recently hit
		dest_rect := rl.Rectangle{dest_pos.x, dest_pos.y, 76, 76}
		tint := v.hit_flash > 0 ? rl.Color{255, 120, 120, 255} : rl.WHITE

		// Thruster glow underneath vehicle
		rl.DrawCircleGradient(
			rl.Vector2{dest_pos.x, dest_pos.y + 24},
			18,
			rl.Color{255, 150, 40, 180},
			rl.Color{255, 50, 0, 0},
		)

		rl.DrawTexturePro(texture, v_source, dest_rect, rl.Vector2{38, 38}, 0, tint)

		// Vehicle Health Bar
		rl.DrawRectangle(i32(v.position.x - 22), i32(v.position.y - 38), 44, 5, rl.Color{20, 20, 30, 220})
		health_w := i32(44.0 * (f32(v.health) / 30.0))
		if health_w > 0 {
			rl.DrawRectangle(i32(v.position.x - 22), i32(v.position.y - 38), health_w, 5, rl.Color{255, 150, 40, 255})
		}
		rl.DrawText("GUNSHIP", i32(v.position.x - 24), i32(v.position.y - 52), 11, rl.Color{255, 200, 120, 220})
	}
}
