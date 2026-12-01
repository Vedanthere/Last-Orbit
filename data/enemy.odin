package data

import rl "vendor:raylib"

Enemy_Entity :: struct {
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

Enemy_Data :: struct {
	Max_Enemies: i32,
	Max_Bullets: i32,
	Formation_Rows: i32,
	Formation_Columns: i32,
	Formation_Spacing: f32,
	Size: f32,
	Speed: f32,
	Radius: f32,
	Health: i32,
	Damage: i32,
	Beginner_Column: i32,
	Fire_Stagger: f32,
	Fire_Interval: f32,
	Bullet_Speed: f32,
	Bullet_Damage: i32,
	Bullet_Radius: f32,
}

Enemy :: Enemy_Data{
	Max_Enemies = 25,
	Max_Bullets = 100,
	Formation_Rows = 5,
	Formation_Columns = 5,
	Formation_Spacing = 65,
	Size = 50,
	Speed = 100,
	Radius = 20,
	Health = 100,
	Damage = 10,
	Beginner_Column = 2,
	Fire_Stagger = 0.04,
	Fire_Interval = 1.5,
	Bullet_Speed = 200,
	Bullet_Damage = 10,
	Bullet_Radius = 5,
}
