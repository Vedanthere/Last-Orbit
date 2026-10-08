package main

import rl "vendor:raylib"

Enemy :: struct {
	position: rl.Vector2,
	speed: f32,
	radius: f32,
	health: i32,
	damage: i32,
	alive: bool,
}


//different state main menu add on top of this (add effect-starfield effect) 