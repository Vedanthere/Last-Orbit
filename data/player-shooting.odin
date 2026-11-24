package data

Player_Shooting_Data :: struct {
	Max_Bullets: i32,
	Speed: f32,
	Damage: i32,
	Cooldown: f32,
	Spawn_Offset: f32,
	Radius: f32,
}

Player_Shooting :: Player_Shooting_Data{
	Max_Bullets = 200,
	Speed = 500,
	Damage = 100,
	Cooldown = 0.2,
	Spawn_Offset = 8,
	Radius = 5,
}