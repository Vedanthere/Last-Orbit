package main

import "core:math"
import rl "vendor:raylib"

MAX_SMOKE_PARTICLES :: 80

Smoke_Particle :: struct {
	position: rl.Vector2,
	velocity: rl.Vector2,
	radius: f32,
	lifetime: f32,
	max_lifetime: f32,
	active: bool,
}

Smoke_Effect :: struct {
	particles: [MAX_SMOKE_PARTICLES]Smoke_Particle,
	spawn_timer: f32,
}

spawn_smoke_particle :: proc(effect: ^Smoke_Effect, player: ^Player) {
	angle := f64(player.rotation) * math.PI / 180.0
	forward := rl.Vector2{
		f32(math.cos(angle)),
		f32(math.sin(angle)),
	}
	rear := player.position - forward * 34

	for &particle in effect.particles {
		if particle.active do continue

		particle = Smoke_Particle{
			position = rear + rl.Vector2{
				f32(rl.GetRandomValue(-5, 5)),
				f32(rl.GetRandomValue(-5, 5)),
			},
			velocity = -forward * f32(rl.GetRandomValue(15, 35)) + rl.Vector2{
				f32(rl.GetRandomValue(-12, 12)),
				f32(rl.GetRandomValue(-12, 12)),
			},
			radius = f32(rl.GetRandomValue(4, 8)),
			lifetime = 0.65,
			max_lifetime = 0.65,
			active = true,
		}

		return
	}
}

update_smoke :: proc(effect: ^Smoke_Effect, player: ^Player, dt: f32) {
	if player.moving {
		effect.spawn_timer -= dt
		for effect.spawn_timer <= 0 {
			spawn_smoke_particle(effect, player)
			effect.spawn_timer += 0.045
		}
	} else {
		effect.spawn_timer = 0
	}

	for &particle in effect.particles {
		if !particle.active do continue

		particle.position += particle.velocity * dt
		particle.velocity *= 0.96
		particle.radius += 8 * dt
		particle.lifetime -= dt

		if particle.lifetime <= 0 {
			particle.active = false
		}
	}
}

draw_smoke :: proc(effect: ^Smoke_Effect) {
	for particle in effect.particles {
		if !particle.active do continue

		alpha := u8(110 * particle.lifetime / particle.max_lifetime)
		rl.DrawCircleV(
			particle.position,
			particle.radius,
			rl.Color{145, 155, 170, alpha},
		)
	}
}
