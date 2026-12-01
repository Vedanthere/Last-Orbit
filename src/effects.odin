package main

import "core:math"
import "../data"
import rl "vendor:raylib"

MAX_SMOKE_PARTICLES :: 80

Smoke_Particle :: struct { // A single smoke particle.
	position: rl.Vector2,
	velocity: rl.Vector2,
	radius: f32,
	lifetime: f32,
	max_lifetime: f32,
	active: bool,
}

Smoke_Effect :: struct { // A smoke effect that spawns smoke particles behind the player.
	particles: [MAX_SMOKE_PARTICLES]Smoke_Particle,
	spawn_timer: f32,
}

spawn_smoke_particle :: proc(effect: ^Smoke_Effect, player: ^data.Player_Entity) { // Spawn a smoke particle behind the player.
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
			velocity = -forward * f32(rl.GetRandomValue(15, 35)) + rl.Vector2{ 	// Add velocity in a random direction.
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

update_smoke :: proc(effect: ^Smoke_Effect, player: ^data.Player_Entity, dt: f32) { // Update the smoke effect, spawning new particles and updating existing ones.
	if player.moving {
		effect.spawn_timer -= dt
		for effect.spawn_timer <= 0 {
			spawn_smoke_particle(effect, player)
			effect.spawn_timer += 0.045
		}
	} else {
		effect.spawn_timer = 0
	}

	for &particle in effect.particles { // Update existing particles.
		if !particle.active do continue

		particle.position += particle.velocity * dt
		particle.velocity *= 0.96
		particle.radius += 8 * dt // Particles grow in size over time.
		particle.lifetime -= dt

		if particle.lifetime <= 0 {
			particle.active = false
		}
	}
}

draw_smoke :: proc(effect: ^Smoke_Effect, offset: rl.Vector2 = rl.Vector2{}) { // Draw the smoke effect, offsetting the position of the particles by the given offset.
	for particle in effect.particles {
		if !particle.active do continue

		alpha := u8(110 * particle.lifetime / particle.max_lifetime)
		rl.DrawCircleV(
			particle.position + offset,
			particle.radius,
			rl.Color{145, 155, 170, alpha},
		)
	}
}
