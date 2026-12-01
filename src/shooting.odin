package main

import "core:math"
import "../data"
import rl "vendor:raylib"

Enemy_Bullet :: struct {
	position: rl.Vector2,
	velocity: rl.Vector2,
	damage: i32,
	active: bool,
}

Player_Bullet :: struct {
	position: rl.Vector2,
	velocity: rl.Vector2,
	damage: i32,
	active: bool,
}

spawn_player_bullet :: proc(game: ^Game) {
	for &bullet in game.player_bullets {
		if bullet.active do continue

		angle := f64(game.player.rotation) * math.PI / 180.0
		direction := rl.Vector2{
			f32(math.cos(angle)),
			f32(math.sin(angle)),
		}
		bullet = Player_Bullet{
			position = game.player.position + direction * (game.player.radius + data.Player_Shooting.Spawn_Offset),
			velocity = direction * data.Player_Shooting.Speed,
			damage = data.Player_Shooting.Damage,
			active = true,
		}
		return
	}
}

update_player_bullets :: proc(game: ^Game, campaign: ^Campaign_State, dt: f32) {
	game.player.shoot_timer -= dt
	if rl.IsKeyDown(.SPACE) && game.player.shoot_timer <= 0 && campaign.ammo > 0 {
		spawn_player_bullet(game)
		play_shot_sound()
		campaign.ammo -= 1
		game.player.shoot_timer = data.Player_Shooting.Cooldown
	}

	for &bullet in game.player_bullets {
		if !bullet.active do continue

		bullet.position += bullet.velocity * dt
		if bullet.position.x < 0 || bullet.position.x > f32(SCREEN_W) ||
			bullet.position.y < 0 || bullet.position.y > f32(SCREEN_H) {
			bullet.active = false
			continue
		}

		hit_wall := false
		for &wall in game.walls {
			if !wall.active || !point_in_rect(bullet.position, wall.rect) do continue
			wall.health -= 10 // same wall damage as enemy bullets; bullet.damage is for enemies
			if wall.health <= 0 {
				wall.health = 0
				wall.active = false
			}
			bullet.active = false
			hit_wall = true
			break
		}
		if hit_wall do continue

		for &enemy in game.enemies {
			if !enemy.alive do continue
			if length(bullet.position - enemy.position) > enemy.radius + data.Player_Shooting.Radius do continue

			enemy.health -= bullet.damage
			if enemy.health <= 0 {
				enemy.health = 0
				enemy.alive = false
				campaign.score += 10
			}
			bullet.active = false
			break
		}
	}
}

draw_player_bullets :: proc(game: ^Game) {
	for bullet in game.player_bullets {
		if !bullet.active do continue
		rl.DrawCircleV(bullet.position, data.Player_Shooting.Radius, rl.Color{110, 220, 255, 255})
	}
}

spawn_enemy_bullet :: proc(game: ^Game, position, target: rl.Vector2) {
	direction := normalize(target - position)
	if length(direction) <= 0.001 do return

	for &bullet in game.enemy_bullets {
		if bullet.active do continue
		bullet = Enemy_Bullet{
			position = position,
			velocity = direction * data.Enemy.Bullet_Speed,
			damage = data.Enemy.Bullet_Damage,
			active = true,
		}
		return
	}
}

point_in_rect :: proc(point: rl.Vector2, rect: rl.Rectangle) -> bool {
	return point.x >= rect.x &&
		point.x <= rect.x + rect.width &&
		point.y >= rect.y &&
		point.y <= rect.y + rect.height
}

enemy_column_eliminated :: proc(game: ^Game, column: i32) -> bool {
	found_enemy := false
	for enemy in game.enemies {
		if enemy.formation_column != column do continue
		found_enemy = true
		if enemy.alive do return false
	}
	return found_enemy
}

enemy_row_front_pair_eliminated :: proc(game: ^Game, row: i32) -> bool {
	first_enemy_alive := false
	second_enemy_alive := false
	for enemy in game.enemies {
		if enemy.formation_row != row do continue
		if enemy.formation_column == 0 {
			first_enemy_alive = enemy.alive
		} else if enemy.formation_column == 1 {
			second_enemy_alive = enemy.alive
		}
	}
	return !first_enemy_alive && !second_enemy_alive
}

enemy_can_fire :: proc(game: ^Game, enemy: ^data.Enemy_Entity) -> bool {
	if !enemy.beginner do return false

	return enemy_row_front_pair_eliminated(game, enemy.formation_row)
}

update_enemy_bullets :: proc(game: ^Game, dt: f32) {
	for &enemy in game.enemies {
		if !enemy.alive || !enemy_can_fire(game, &enemy) do continue
		enemy.fire_timer -= dt
		if enemy.fire_timer <= 0 {
			spawn_enemy_bullet(game, enemy.position, game.player.position)
			play_shot_sound()
			enemy.fire_timer = data.Enemy.Fire_Interval
		}
	}

	for &bullet in game.enemy_bullets {
		if !bullet.active do continue

		bullet.position += bullet.velocity * dt
		if bullet.position.x < 0 || bullet.position.x > f32(SCREEN_W) ||
			bullet.position.y < 0 || bullet.position.y > f32(SCREEN_H) {
			bullet.active = false
			continue
		}

		hit_wall := false
		for &wall in game.walls {
			if !wall.active || !point_in_rect(bullet.position, wall.rect) do continue
			wall.health -= 10 // same wall damage as enemy bullets; bullet.damage is for enemies
			if wall.health <= 0 {
				wall.health = 0
				wall.active = false
			}
			bullet.active = false
			hit_wall = true
			break
		}
		if hit_wall do continue

		if length(bullet.position - game.player.position) <= game.player.radius + data.Enemy.Bullet_Radius {
			game.player.health -= bullet.damage
			if game.player.health < 0 {
				game.player.health = 0
			}
			bullet.active = false
		}
	}
}

draw_enemy_bullets :: proc(game: ^Game) {
	for bullet in game.enemy_bullets {
		if !bullet.active do continue
		rl.DrawCircleV(bullet.position, data.Enemy.Bullet_Radius, rl.Color{255, 100, 70, 255})
	}
}
