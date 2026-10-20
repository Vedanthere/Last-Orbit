package main

import rl "vendor:raylib"

MAX_ENEMY_BULLETS :: 100
ENEMY_BULLET_SPEED :: f32(200)

Enemy_Bullet :: struct {
	position: rl.Vector2,
	velocity: rl.Vector2,
	damage: i32,
	active: bool,
}

spawn_enemy_bullet :: proc(game: ^Game, position, target: rl.Vector2) {
	direction := normalize(target - position)
	if length(direction) <= 0.001 do return

	for &bullet in game.enemy_bullets {
		if bullet.active do continue
		bullet = Enemy_Bullet{
			position = position,
			velocity = direction * ENEMY_BULLET_SPEED,
			damage = 10,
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

enemy_can_fire :: proc(game: ^Game, enemy: ^Enemy) -> bool {
	if !enemy.beginner do return false

	switch enemy.formation_column {
	case 2:
		return enemy_column_eliminated(game, 0)
	case 3, 4:
		return enemy_column_eliminated(game, 0) &&
			enemy_column_eliminated(game, 1)
	}

	return false
}

update_enemy_bullets :: proc(game: ^Game, dt: f32) {
	for &enemy in game.enemies {
		if !enemy.alive || !enemy_can_fire(game, &enemy) do continue
		enemy.fire_timer -= dt
		if enemy.fire_timer <= 0 {
			spawn_enemy_bullet(game, enemy.position, game.player.position)
			enemy.fire_timer = 1.5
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
			wall.health -= bullet.damage
			if wall.health <= 0 {
				wall.health = 0
				wall.active = false
			}
			bullet.active = false
			hit_wall = true
			break
		}
		if hit_wall do continue

		if length(bullet.position - game.player.position) <= game.player.radius + 5 {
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
		rl.DrawCircleV(bullet.position, 5, rl.Color{255, 100, 70, 255})
	}
}
