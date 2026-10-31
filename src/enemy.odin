package main

import rl "vendor:raylib"

Enemy :: struct {
	position: rl.Vector2,
	speed: f32,
	radius: f32,
	health: i32,
	damage: i32,
	beginner: bool,
	formation_column: i32,
	formation_row: i32,
	fire_timer: f32,
	alive: bool,
}
