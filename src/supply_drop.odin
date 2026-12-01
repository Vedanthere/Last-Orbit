package main

import "core:math"
import rl "vendor:raylib"

Level2_Supply_Drop :: struct {
	position:    rl.Vector2,
	target_y:    f32,
	collected:   bool,
	sway_timer:  f32,
	bounce_anim: f32,
	reward:      Level2_Supply_Reward,
}

Level2_Supply_Reward :: enum {
	Ammo,
	Fuel,
	Health,
	Laser,
}

// Creates two supply drops for level 2, ensuring they are on different platforms and not on pillars.
create_level2_supply_drops :: proc(platforms: []Level2_Platform) -> [2]Level2_Supply_Drop {
	drops: [2]Level2_Supply_Drop
	candidates: [16]i32
	candidate_count: i32 = 0

	for platform, index in platforms {
		if platform.is_pillar do continue
		candidates[candidate_count] = i32(index)
		candidate_count += 1
	}

	selected_platforms := [2]i32{-1, -1}
	for drop_index: i32 = 0; drop_index < 2; drop_index += 1 {
		selected_index: i32 = -1
		for attempt: i32 = 0; attempt < 20; attempt += 1 {
			candidate_index := rl.GetRandomValue(0, candidate_count - 1)
			platform_index := candidates[candidate_index]
			if platform_index != selected_platforms[0] &&
				platform_index != selected_platforms[1] {
				selected_index = platform_index
				break
			}
		}

		if selected_index < 0 do selected_index = candidates[drop_index % candidate_count]
		selected_platforms[drop_index] = selected_index

		platform := platforms[selected_index]
		margin := f32(20)
		x := platform.rect.x + margin
		if platform.rect.width > margin * 2 {
			x = f32(rl.GetRandomValue(
				i32(platform.rect.x + margin),
				i32(platform.rect.x + platform.rect.width - margin),
			))
		}
		target_y := platform.rect.y - 32.0

		reward := Level2_Supply_Reward.Ammo
		switch rl.GetRandomValue(0, 2) {
		case 1:
			reward = Level2_Supply_Reward.Fuel
		case 2:
			reward = Level2_Supply_Reward.Health
		}

		drops[drop_index] = Level2_Supply_Drop{
			position = rl.Vector2{x, target_y - f32(rl.GetRandomValue(120, 240))},
			target_y = target_y,
			collected = false,
			reward = reward,
		}
	}

	return drops
}
// Creates four supply drops for level 4, ensuring they are on different platforms and not on pillars.
create_level4_supply_drops :: proc(platforms: []Level2_Platform) -> [4]Level2_Supply_Drop {
	drops: [4]Level2_Supply_Drop
	candidates: [24]i32
	candidate_count: i32 = 0

	for platform, index in platforms {
		if platform.is_pillar do continue
		candidates[candidate_count] = i32(index)
		candidate_count += 1
	}
	if candidate_count == 0 do return drops

	selected := [4]i32{-1, -1, -1, -1}
	for drop_index: i32 = 0; drop_index < 4; drop_index += 1 {
		platform_index := candidates[drop_index % candidate_count]
		for attempt: i32 = 0; attempt < 30; attempt += 1 {
			candidate_index := rl.GetRandomValue(0, candidate_count - 1)
			candidate := candidates[candidate_index]
			already_selected := false
			for previous in selected {
				if previous == candidate do already_selected = true
			}
			if !already_selected {
				platform_index = candidate
				break
			}
		}
		selected[drop_index] = platform_index

		platform := platforms[platform_index]
		margin := f32(20)
		x := platform.rect.x + margin
		if platform.rect.width > margin * 2 {
			x = f32(rl.GetRandomValue(
				i32(platform.rect.x + margin),
				i32(platform.rect.x + platform.rect.width - margin),
			))
		}
		target_y := platform.rect.y - 32.0

		reward := Level2_Supply_Reward.Ammo
		switch rl.GetRandomValue(0, 3) {
		case 1:
			reward = Level2_Supply_Reward.Fuel
		case 2:
			reward = Level2_Supply_Reward.Health
		case 3:
			reward = Level2_Supply_Reward.Laser
		}

		drops[drop_index] = Level2_Supply_Drop{
			position = rl.Vector2{x, target_y - f32(rl.GetRandomValue(120, 220))},
			target_y = target_y,
			collected = false,
			reward = reward,
		}
	}

	return drops
}


// Apply a supply drop reward to Campaign_State and return floating text + color.
apply_supply_reward :: proc(campaign: ^Campaign_State, reward: Level2_Supply_Reward) -> (string, rl.Color) {
	switch reward {
	case .Ammo:
		campaign.ammo += 100
		return "+100 AMMO", rl.Color{80, 220, 255, 255}
	case .Fuel:
		campaign.fuel = math.min(campaign.fuel + 100.0, 100.0)
		return "+100 FUEL", rl.Color{255, 190, 50, 255}
	case .Health:
		campaign.health = math.min(campaign.health + 100, 100)
		return "+100 HEALTH", rl.Color{80, 255, 140, 255}
	case .Laser:
		campaign.lasers += 1
		return "+1 LASER CHARGE", rl.Color{255, 230, 80, 255}
	}
	return "", rl.WHITE
}

// Collect a supply drop at most once, applying its campaign reward.
collect_supply_drop :: proc(
	campaign: ^Campaign_State,
	drop: ^Level2_Supply_Drop,
) -> (string, rl.Color, bool) {
	if drop.collected do return "", rl.WHITE, false
	text, color := apply_supply_reward(campaign, drop.reward)
	drop.collected = true
	return text, color, true
}

// Advance the falling motion of every uncollected supply drop.
update_supply_drops :: proc(drops: []Level2_Supply_Drop, dt: f32) {
	for &drop in drops {
		if !drop.collected && drop.position.y < drop.target_y {
			drop.position.y += 45.0 * dt
		}
	}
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
	// Draw the parachute strings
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

