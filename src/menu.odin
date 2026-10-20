package main

import rl "vendor:raylib"

Menu_State :: enum {
	Title,
	Playing,
}

draw_menu :: proc() -> Menu_State {
	for !rl.WindowShouldClose() {

		mouse := rl.GetMousePosition()
		button_width := i32(200)
		button_height := i32(60)
		button_x := (SCREEN_W - button_width) / 2
		play_button := rl.Rectangle{
			f32(button_x),
			380,
			f32(button_width),
			f32(button_height),
		}

		quit_button := rl.Rectangle{
			f32(button_x),
			470,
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

		// -----------------------------------------
		// Button Input
		// -----------------------------------------

		if play_hovered && rl.IsMouseButtonPressed(.LEFT) {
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
		title_size :: i32(80)
		rl.DrawText(
			title,
			(SCREEN_W - rl.MeasureText(title, title_size)) / 2,
			150,
			title_size,
			rl.RAYWHITE,
		)

		subtitle :: "Three Lives. One Escape."
		subtitle_size :: i32(24)
		rl.DrawText(
			subtitle,
			(SCREEN_W - rl.MeasureText(subtitle, subtitle_size)) / 2,
			245,
			subtitle_size,
			rl.Color{
				160,
				170,
				190,
				255,
			},
		)

		if play_hovered {
			rl.DrawRectangle(
				button_x,
				380,
				button_width,
				button_height,
				rl.Color{
					60,
					110,
					190,
					255,
				},
			)
		} else {
			rl.DrawRectangle(
				button_x,
				380,
				button_width,
				button_height,
				rl.Color{
					40,
					80,
					140,
					255,
				},
			)
		}

		button_text_size :: i32(28)
		play_text :: "PLAY"
		rl.DrawText(
			play_text,
			button_x + (button_width - rl.MeasureText(play_text, button_text_size)) / 2,
			397,
			button_text_size,
			rl.RAYWHITE,
		)
		if quit_hovered {
			rl.DrawRectangle(
				button_x,
				470,
				button_width,
				button_height,
				rl.Color{
					80,
					85,
					100,
					255,
				},
			)
		} else {
			rl.DrawRectangle(
				button_x,
				470,
				button_width,
				button_height,
				rl.Color{
					55,
					60,
					75,
					255,
				},
			)
		}
		quit_text :: "QUIT"
		rl.DrawText(
			quit_text,
			button_x + (button_width - rl.MeasureText(quit_text, button_text_size)) / 2,
			487,
			button_text_size,
			rl.RAYWHITE,
		)

		rl.EndDrawing()
	}

	return Menu_State.Title
}