package main

import rl "vendor:raylib"

Player :: struct {
	position: rl.Vector2,
	rotation: f32,
	moving: bool,
	radius: f32,
	speed: f32,
	health: i32,
	texture: rl.Texture2D,
	shoot_timer: f32,
}