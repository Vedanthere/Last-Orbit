package main

import rl "vendor:raylib"

Menu_State :: enum {
	Title,
	Playing,
	Level2_Test,
	Level3_Test,
	Level4_Test,
	Level5_Test,
}

draw_menu :: proc() -> Menu_State {
	for !rl.WindowShouldClose() {

		mouse := rl.GetMousePosition()
		button_width := i32(280)
		button_height := i32(40)
		button_x := (SCREEN_W - button_width) / 2
		play_button := rl.Rectangle{
			f32(button_x),
			265,
			f32(button_width),
			f32(button_height),
		}

		level2_button := rl.Rectangle{
			f32(button_x),
			315,
			f32(button_width),
			f32(button_height),
		}

		level3_button := rl.Rectangle{
			f32(button_x),
			365,
			f32(button_width),
			f32(button_height),
		}

		level4_button := rl.Rectangle{
			f32(button_x),
			415,
			f32(button_width),
			f32(button_height),
		}

		level5_button := rl.Rectangle{
			f32(button_x),
			465,
			f32(button_width),
			f32(button_height),
		}

		quit_button := rl.Rectangle{
			f32(button_x),
			518,
			f32(button_width),
			f32(button_height),
		}

		play_hovered := rl.CheckCollisionPointRec(mouse, play_button)
		level2_hovered := rl.CheckCollisionPointRec(mouse, level2_button)
		level3_hovered := rl.CheckCollisionPointRec(mouse, level3_button)
		level4_hovered := rl.CheckCollisionPointRec(mouse, level4_button)
		level5_hovered := rl.CheckCollisionPointRec(mouse, level5_button)
		quit_hovered := rl.CheckCollisionPointRec(mouse, quit_button)

		if (play_hovered && rl.IsMouseButtonPressed(.LEFT)) || rl.IsKeyPressed(.ONE) {
			return Menu_State.Playing
		}

		if (level2_hovered && rl.IsMouseButtonPressed(.LEFT)) || rl.IsKeyPressed(.TWO) {
			return Menu_State.Level2_Test
		}

		if (level3_hovered && rl.IsMouseButtonPressed(.LEFT)) || rl.IsKeyPressed(.THREE) {
			return Menu_State.Level3_Test
		}

		if (level4_hovered && rl.IsMouseButtonPressed(.LEFT)) || rl.IsKeyPressed(.FOUR) {
			return Menu_State.Level4_Test
		}

		if (level5_hovered && rl.IsMouseButtonPressed(.LEFT)) || rl.IsKeyPressed(.FIVE) {
			return Menu_State.Level5_Test
		}

		if quit_hovered && rl.IsMouseButtonPressed(.LEFT) {
			rl.CloseWindow()
			return Menu_State.Title
		}

		rl.BeginDrawing()

		rl.ClearBackground(rl.Color{8, 12, 24, 255})
		//stars
		rl.DrawCircle(100, 100, 2, rl.RAYWHITE)
		rl.DrawCircle(250, 150, 1, rl.RAYWHITE)
		rl.DrawCircle(400, 80, 2, rl.RAYWHITE)
		rl.DrawCircle(600, 130, 1, rl.RAYWHITE)
		rl.DrawCircle(800, 80, 2, rl.RAYWHITE)
		rl.DrawCircle(1000, 150, 1, rl.RAYWHITE)
		rl.DrawCircle(1150, 100, 2, rl.RAYWHITE)
		rl.DrawCircle(150, 550, 1, rl.RAYWHITE)
		rl.DrawCircle(350, 620, 2, rl.RAYWHITE)
		rl.DrawCircle(750, 600, 1, rl.RAYWHITE)
		rl.DrawCircle(1050, 550, 2, rl.RAYWHITE)

		title :: "LAST ORBIT"
		title_size :: i32(48)
		rl.DrawText(
			title,
			(SCREEN_W - rl.MeasureText(title, title_size)) / 2,
			160,
			title_size,
			rl.RAYWHITE,
		)

		subtitle :: "Three Lives. One Escape."
		subtitle_size :: i32(18)
		rl.DrawText(
			subtitle,
			(SCREEN_W - rl.MeasureText(subtitle, subtitle_size)) / 2,
			225,
			subtitle_size,
			rl.Color{160, 175, 200, 255},
		)

		btn_text_size :: i32(16)

		// 1. PLAY BUTTON
		play_color := play_hovered ? rl.Color{55, 95, 160, 255} : rl.Color{30, 55, 95, 255}
		rl.DrawRectangleRec(play_button, play_color)
		rl.DrawRectangleLinesEx(play_button, 1.5, rl.Color{70, 110, 170, 255})
		play_text :: "PLAY [1]"
		rl.DrawText(
			play_text,
			button_x + (button_width - rl.MeasureText(play_text, btn_text_size)) / 2,
			i32(play_button.y) + 14,
			btn_text_size,
			rl.RAYWHITE,
		)

		// 2. LEVEL 2 TEST BUTTON
		lvl2_color := level2_hovered ? rl.Color{55, 125, 115, 255} : rl.Color{30, 80, 75, 255}
		rl.DrawRectangleRec(level2_button, lvl2_color)
		rl.DrawRectangleLinesEx(level2_button, 1.5, rl.Color{70, 160, 145, 255})
		level2_text :: "LEVEL 2 TEST [2]"
		rl.DrawText(
			level2_text,
			button_x + (button_width - rl.MeasureText(level2_text, btn_text_size)) / 2,
			i32(level2_button.y) + 14,
			btn_text_size,
			rl.RAYWHITE,
		)

		// 3. LEVEL 3 TEST BUTTON
		lvl3_color := level3_hovered ? rl.Color{140, 85, 45, 255} : rl.Color{85, 50, 30, 255}
		rl.DrawRectangleRec(level3_button, lvl3_color)
		rl.DrawRectangleLinesEx(level3_button, 1.5, rl.Color{240, 150, 50, 255})
		level3_text :: "LEVEL 3 TEST [3]"
		rl.DrawText(
			level3_text,
			button_x + (button_width - rl.MeasureText(level3_text, btn_text_size)) / 2,
			i32(level3_button.y) + 14,
			btn_text_size,
			rl.Color{255, 220, 120, 255},
		)

		// 4. LEVEL 4 TEST BUTTON
		lvl4_color := level4_hovered ? rl.Color{135, 45, 95, 255} : rl.Color{80, 25, 60, 255}
		rl.DrawRectangleRec(level4_button, lvl4_color)
		rl.DrawRectangleLinesEx(level4_button, 1.5, rl.Color{230, 75, 160, 255})
		level4_text :: "LEVEL 4 TEST [4]"
		rl.DrawText(
			level4_text,
			button_x + (button_width - rl.MeasureText(level4_text, btn_text_size)) / 2,
			i32(level4_button.y) + 12,
			btn_text_size,
			rl.Color{255, 180, 220, 255},
		)

		// 5. LEVEL 5 BOSS TEST BUTTON
		lvl5_color := level5_hovered ? rl.Color{130, 45, 175, 255} : rl.Color{75, 25, 105, 255}
		rl.DrawRectangleRec(level5_button, lvl5_color)
		rl.DrawRectangleLinesEx(level5_button, 1.5, rl.Color{210, 80, 255, 255})
		level5_text :: "LEVEL 5 BOSS [5]"
		rl.DrawText(
			level5_text,
			button_x + (button_width - rl.MeasureText(level5_text, btn_text_size)) / 2,
			i32(level5_button.y) + 12,
			btn_text_size,
			rl.Color{235, 180, 255, 255},
		)

		// 6. QUIT BUTTON
		quit_color := quit_hovered ? rl.Color{70, 75, 88, 255} : rl.Color{40, 44, 52, 255}
		rl.DrawRectangleRec(quit_button, quit_color)
		rl.DrawRectangleLinesEx(quit_button, 1.5, rl.Color{75, 80, 95, 255})
		quit_text :: "QUIT"
		rl.DrawText(
			quit_text,
			button_x + (button_width - rl.MeasureText(quit_text, btn_text_size)) / 2,
			i32(quit_button.y) + 14,
			btn_text_size,
			rl.RAYWHITE,
		)

		rl.DrawText("WASD: Move    SPACE: Shoot    L: Laser Cannon      E: Interact / Shop", 380, 580, 15, rl.Color{180, 200, 225, 255})

		rl.EndDrawing()
	}

	return Menu_State.Title
}