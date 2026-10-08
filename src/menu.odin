package main

import rl "vendor:raylib"

Menu_State :: enum {
	Title,
	Playing,
}

draw_menu :: proc() -> Menu_State {
	for !rl.WindowShouldClose() {

		mouse := rl.GetMousePosition()
		play_button := rl.Rectangle{
			500,
			380,
			200,
			60,
		}

		quit_button := rl.Rectangle{
			500,
			470,
			200,
			60,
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
		rl.DrawText(
			"LAST ORBIT",
			390,
			150,
			80,
			rl.RAYWHITE,
		)

		rl.DrawText(
			"Three lives. One Escape. Can you survive the Last Orbit?",
			350,
			245,
			24,
			rl.Color{
				160,
				170,
				190,
				255,
			},
		)

		if play_hovered {
			rl.DrawRectangle(
				500,
				380,
				200,
				60,
				rl.Color{
					60,
					110,
					190,
					255,
				},
			)
		} else {
			rl.DrawRectangle(
				500,
				380,
				200,
				60,
				rl.Color{
					40,
					80,
					140,
					255,
				},
			)
		}

		rl.DrawText(
			"PLAY",
			565,
			397,
			28,
			rl.RAYWHITE,
		)
		if quit_hovered {
			rl.DrawRectangle(
				500,
				470,
				200,
				60,
				rl.Color{
					80,
					85,
					100,
					255,
				},
			)
		} else {
			rl.DrawRectangle(
				500,
				470,
				200,
				60,
				rl.Color{
					55,
					60,
					75,
					255,
				},
			)
		}
		rl.DrawText(
			"QUIT",
			568,
			487,
			28,
			rl.RAYWHITE,
		)

		rl.EndDrawing()
	}

	return Menu_State.Title
}