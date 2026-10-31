package main

import rl "vendor:raylib"

Menu_State :: enum {
	Title,
	Playing,
}

draw_menu :: proc() -> Menu_State {
	for !rl.WindowShouldClose() {

		mouse := rl.GetMousePosition()
		button_width := i32(280)
		button_height := i32(50)
		button_x := (SCREEN_W - button_width) / 2
		play_button := rl.Rectangle{
			f32(button_x),
			350,
			f32(button_width),
			f32(button_height),
		}

		quit_button := rl.Rectangle{
			f32(button_x),
			420,
			f32(button_width),
			f32(button_height),
		}

		play_hovered := rl.CheckCollisionPointRec(
			mouse,
			play_button,
		)

		quit_hovered := rl.CheckCollisionPointRec(
			mouse,
			quit_button,
		)

		if (play_hovered && rl.IsMouseButtonPressed(.LEFT)) || rl.IsKeyPressed(.ONE) {
			return Menu_State.Playing
		}

		if quit_hovered && rl.IsMouseButtonPressed(.LEFT) {
			rl.CloseWindow()
			return Menu_State.Title
		}

		rl.BeginDrawing()

		rl.ClearBackground(
			rl.Color{
				8,
				12,
				24,
				255,
			},
		)
		//stars
		rl.DrawCircle(
			100,
			100,
			2,
			rl.RAYWHITE,
		)

		rl.DrawCircle(
			250,
			150,
			1,
			rl.RAYWHITE,
		)

		rl.DrawCircle(
			400,
			80,
			2,
			rl.RAYWHITE,
		)

		rl.DrawCircle(
			600,
			130,
			1,
			rl.RAYWHITE,
		)

		rl.DrawCircle(
			800,
			80,
			2,
			rl.RAYWHITE,
		)

		rl.DrawCircle(
			1000,
			150,
			1,
			rl.RAYWHITE,
		)

		rl.DrawCircle(
			1150,
			100,
			2,
			rl.RAYWHITE,
		)

		rl.DrawCircle(
			150,
			550,
			1,
			rl.RAYWHITE,
		)

		rl.DrawCircle(
			350,
			620,
			2,
			rl.RAYWHITE,
		)

		rl.DrawCircle(
			750,
			600,
			1,
			rl.RAYWHITE,
		)

		rl.DrawCircle(
			1050,
			550,
			2,
			rl.RAYWHITE,
		)
		title :: "LAST ORBIT"
		title_size :: i32(48)
		rl.DrawText(
			title,
			(SCREEN_W - rl.MeasureText(title, title_size)) / 2,
			170,
			title_size,
			rl.RAYWHITE,
		)

		subtitle :: "Three Lives. One Escape."
		subtitle_size :: i32(18)
		rl.DrawText(
			subtitle,
			(SCREEN_W - rl.MeasureText(subtitle, subtitle_size)) / 2,
			235,
			subtitle_size,
			rl.Color{160, 175, 200, 255},
		)

		if play_hovered {
			rl.DrawRectangle(
				button_x,
				340,
				button_width,
				button_height,
				rl.Color{55, 95, 160, 255},
			)
		} else {
			rl.DrawRectangle(
				button_x,
				340,
				button_width,
				button_height,
				rl.Color{30, 55, 95, 255},
			)
		}
		rl.DrawRectangleLines(button_x, 340, button_width, button_height, rl.Color{70, 110, 170, 255})

		btn_text_size :: i32(16)
		play_text :: "PLAY LEVEL 1"
		rl.DrawText(
			play_text,
			button_x + (button_width - rl.MeasureText(play_text, btn_text_size)) / 2,
			356,
			btn_text_size,
			rl.RAYWHITE,
		)

		if quit_hovered {
			rl.DrawRectangle(
				button_x,
				410,
				button_width,
				button_height,
				rl.Color{70, 75, 88, 255},
			)
		} else {
			rl.DrawRectangle(
				button_x,
				410,
				button_width,
				button_height,
				rl.Color{40, 44, 52, 255},
			)
		}
		rl.DrawRectangleLines(button_x, 410, button_width, button_height, rl.Color{75, 80, 95, 255})

		quit_text :: "QUIT"
		rl.DrawText(
			quit_text,
			button_x + (button_width - rl.MeasureText(quit_text, btn_text_size)) / 2,
			426,
			btn_text_size,
			rl.RAYWHITE,
		)

		rl.DrawText("WASD: Move    SPACE: Shoot", 430, 530, 16, rl.Color{180, 200, 225, 255})

		rl.EndDrawing()
	}

	return Menu_State.Title
}