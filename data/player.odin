package data

import rl "vendor:raylib"

Player_Entity :: struct {
	position: rl.Vector2,
	rotation: f32,
	moving: bool,
	radius: f32,
	speed: f32,
	health: i32,
	texture: rl.Texture2D,
	shoot_timer: f32,
}

Player_Data :: struct {
	Radius: f32,
	Speed: f32,
	Health: i32,
}

Player :: Player_Data{
	Radius = 32,
	Speed = 300,
	Health = 100,
}
