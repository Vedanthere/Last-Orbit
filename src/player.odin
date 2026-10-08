package main

import rl "vendor:raylib"

Player :: struct {
	position: rl.Vector2,
	radius: f32,
	speed: f32,
	health: i32,
	texture: rl.Texture2D,
}