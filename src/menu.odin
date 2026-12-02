package main

import "core:math"
import rl "vendor:raylib"

Menu_State :: enum {
	Title,
	Playing,
}
// show_intro_splash displays the initial splash screen with a fade-in and fade-out effect.
show_intro_splash :: proc() {
	duration := f32(2.6)
	start_time := rl.GetTime()

	for !rl.WindowShouldClose() {
		elapsed := f32(rl.GetTime() - start_time)
		if elapsed >= duration do break
		if rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.SPACE) || rl.IsKeyPressed(.ESCAPE) || rl.IsMouseButtonPressed(.LEFT) do break

		fade_in := math.min(elapsed / 0.45, 1.0)
		fade_out := math.min((duration - elapsed) / 0.55, 1.0)
		alpha := u8(255.0 * math.max(0.0, math.min(fade_in, fade_out)))

		rl.BeginDrawing()
		rl.ClearBackground(rl.Color{5, 8, 18, 255})
		rl.DrawCircle(140, 130, 2, rl.Color{140, 190, 255, alpha})
		rl.DrawCircle(340, 540, 1, rl.Color{140, 190, 255, alpha})
		rl.DrawCircle(620, 100, 2, rl.Color{140, 190, 255, alpha})
		rl.DrawCircle(860, 570, 1, rl.Color{140, 190, 255, alpha})
		rl.DrawCircle(1080, 160, 2, rl.Color{140, 190, 255, alpha})

		credit :: "VEDANT VAIDYA"
		font_size :: i32(40)
		credit_y :: (SCREEN_H - font_size) / 2

		rl.DrawText(
			credit,
			(SCREEN_W - rl.MeasureText(credit, font_size)) / 2,
			credit_y,
			font_size,
			rl.Color{255, 215, 0, alpha},
		)

		gap :: i32(20) // spacing between the two lines of text
		presents :: "PRESENTS"
		presents_size :: i32(32)

		rl.DrawText(
			presents,
			(SCREEN_W - rl.MeasureText(presents, presents_size)) / 2,
			credit_y + font_size + gap,
			presents_size,
			rl.Color{210, 225, 245, alpha},
		)
		rl.EndDrawing()
	}
}	
// draw_menu displays the main menu and handles user interactions.
draw_menu :: proc() -> Menu_State {
	for !rl.WindowShouldClose() {

		mouse := rl.GetMousePosition()
		button_width := i32(280)
		button_height := i32(50)
		button_x := (SCREEN_W - button_width) / 2
		play_button := rl.Rectangle{
			f32(button_x),
			320,
			f32(button_width),
			f32(button_height),
		}

		quit_button := rl.Rectangle{
			f32(button_x),
			400,
			f32(button_width),
			f32(button_height),
		}

		mute_button := rl.Rectangle{
			f32(SCREEN_W - 140),
			20,
			120,
			36,
		}
		
		mute_hovered := rl.CheckCollisionPointRec(mouse, mute_button)
		play_hovered := rl.CheckCollisionPointRec(mouse, play_button)
		quit_hovered := rl.CheckCollisionPointRec(mouse, quit_button)

		if (play_hovered && rl.IsMouseButtonPressed(.LEFT)) || rl.IsKeyPressed(.ONE) {
			return Menu_State.Playing
		}


		if quit_hovered && rl.IsMouseButtonPressed(.LEFT) {
			rl.CloseWindow()
			return Menu_State.Title
		}
		
		if (mute_hovered && rl.IsMouseButtonPressed(.LEFT)) || rl.IsKeyPressed(.M) {
			toggle_mute()
		}

		// Inside BeginDrawing() in draw_menu:
		mute_bg := is_muted ? rl.Color{90, 35, 45, 255} : rl.Color{30, 55, 95, 255}
		if mute_hovered {
			mute_bg = is_muted ? rl.Color{120, 45, 55, 255} : rl.Color{55, 95, 160, 255}
		}
		mute_border := is_muted ? rl.Color{180, 70, 85, 255} : rl.Color{70, 110, 170, 255}

		rl.DrawRectangleRec(mute_button, mute_bg)
		rl.DrawRectangleLinesEx(mute_button, 1.5, mute_border)

		mute_text: cstring = is_muted ? "MUTED [M]" : "SOUND [M]"
		mute_font_size :: i32(14)
		rl.DrawText(
			mute_text,
			i32(mute_button.x) + (i32(mute_button.width) - rl.MeasureText(mute_text, mute_font_size)) / 2,
			i32(mute_button.y) + (i32(mute_button.height) - mute_font_size) / 2,
			mute_font_size,
			rl.RAYWHITE,
		)

		rl.BeginDrawing()
		rl.ClearBackground(rl.Color{8, 12, 24, 255})
		//stars
		rl.DrawCircle(100, 100, 3, rl.Color{200, 225, 255, 240}) // Bright blue-white
		rl.DrawCircle(250, 150, 3, rl.Color{160, 175, 200, 140}) // Dim blue
		rl.DrawCircle(400, 80, 3, rl.Color{255, 240, 200, 230})  // Warm yellow-white
		rl.DrawCircle(600, 130, 3, rl.Color{180, 180, 195, 130}) // Silver
		rl.DrawCircle(800, 80, 3, rl.Color{180, 215, 255, 245})  // Ice blue
		rl.DrawCircle(1000, 150, 3, rl.Color{220, 195, 170, 150})// Dim warm white
		rl.DrawCircle(1150, 100, 3, rl.Color{255, 210, 175, 230})// Soft orange giant
		rl.DrawCircle(150, 550, 3, rl.Color{170, 190, 220, 140}) // Faint cool blue
		rl.DrawCircle(350, 620, 3, rl.Color{230, 215, 255, 235}) // Violet-white
		rl.DrawCircle(750, 600, 3, rl.Color{200, 200, 210, 135}) // Distant white
		rl.DrawCircle(1050, 550, 3, rl.Color{255, 248, 225, 250})// Bright starlight

		title :: "LAST ORBIT"
		title_size :: i32(48)
		rl.DrawText(
			title,
			(SCREEN_W - rl.MeasureText(title, title_size)) / 2,
			160,
			title_size,
			rl.SKYBLUE,
		)

		subtitle :: "Three Lives. One Escape."
		subtitle_size :: i32(18)
		rl.DrawText(
			subtitle,
			(SCREEN_W - rl.MeasureText(subtitle, subtitle_size)) / 2,
			225,
			subtitle_size,
			rl.Color{210, 225, 240, 255},
		)

		btn_text_size :: i32(24)

		// 1. PLAY BUTTON
		play_color := play_hovered ? rl.Color{55, 95, 160, 255} : rl.Color{30, 55, 95, 255}
		rl.DrawRectangleRec(play_button, play_color)
		rl.DrawRectangleLinesEx(play_button, 1.5, rl.Color{70, 110, 170, 255})
		play_text :: "PLAY"
		rl.DrawText(
			play_text,
			button_x + (button_width - rl.MeasureText(play_text, btn_text_size)) / 2,
			i32(play_button.y) + 14,
			btn_text_size,
			rl.RAYWHITE,
		)

		// 2. QUIT BUTTON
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

		rl.DrawText("WASD: Move    SPACE: Shoot    L: Laser Cannon      E: Shop    P: Pause", 380, 550, 15, rl.Color{180, 200, 225, 255})

		rl.EndDrawing()
	}

	return Menu_State.Title
}

draw_pause_screen :: proc(is_paused: ^bool) {
	// Full-screen dark translucent backdrop
	rl.DrawRectangle(0, 0, SCREEN_W, SCREEN_H, rl.Color{6, 10, 20, 215})

	mouse := rl.GetMousePosition()

	panel_w: f32 = 420.0
	panel_h: f32 = 320.0
	panel_x: f32 = (f32(SCREEN_W) - panel_w) / 2.0
	panel_y: f32 = (f32(SCREEN_H) - panel_h) / 2.0
	panel_rect := rl.Rectangle{panel_x, panel_y, panel_w, panel_h}

	// Panel base with glowing border
	rl.DrawRectangleRec(panel_rect, rl.Color{16, 24, 40, 250})
	rl.DrawRectangleLinesEx(panel_rect, 2.0, rl.Color{50, 110, 180, 255})

	// Tech corner accents
	corner_len: f32 = 18.0
	c_color := rl.Color{90, 200, 255, 255}
	// Top-left
	rl.DrawLineEx(rl.Vector2{panel_x, panel_y}, rl.Vector2{panel_x + corner_len, panel_y}, 3.0, c_color)
	rl.DrawLineEx(rl.Vector2{panel_x, panel_y}, rl.Vector2{panel_x, panel_y + corner_len}, 3.0, c_color)
	// Top-right
	rl.DrawLineEx(rl.Vector2{panel_x + panel_w, panel_y}, rl.Vector2{panel_x + panel_w - corner_len, panel_y}, 3.0, c_color)
	rl.DrawLineEx(rl.Vector2{panel_x + panel_w, panel_y}, rl.Vector2{panel_x + panel_w, panel_y + corner_len}, 3.0, c_color)
	// Bottom-left
	rl.DrawLineEx(rl.Vector2{panel_x, panel_y + panel_h}, rl.Vector2{panel_x + corner_len, panel_y + panel_h}, 3.0, c_color)
	rl.DrawLineEx(rl.Vector2{panel_x, panel_y + panel_h}, rl.Vector2{panel_x, panel_y + panel_h - corner_len}, 3.0, c_color)
	// Bottom-right
	rl.DrawLineEx(rl.Vector2{panel_x + panel_w, panel_y + panel_h}, rl.Vector2{panel_x + panel_w - corner_len, panel_y + panel_h}, 3.0, c_color)
	rl.DrawLineEx(rl.Vector2{panel_x + panel_w, panel_y + panel_h}, rl.Vector2{panel_x + panel_w, panel_y + panel_h - corner_len}, 3.0, c_color)

	// "GAME PAUSED"
	title :: "GAME PAUSED"
	title_size :: i32(32)
	title_w := rl.MeasureText(title, title_size)
	rl.DrawText(title, i32(panel_x) + (i32(panel_w) - title_w) / 2, i32(panel_y) + 26, title_size, rl.Color{90, 210, 255, 255})

	// Subtle divider line
	rl.DrawLineEx(rl.Vector2{panel_x + 30, panel_y + 70}, rl.Vector2{panel_x + panel_w - 30, panel_y + 70}, 1.5, rl.Color{40, 80, 130, 200})

	// Button dimensions
	btn_w: f32 = 280.0
	btn_h: f32 = 42.0
	btn_x: f32 = panel_x + (panel_w - btn_w) / 2.0

	// 1. RESUME BUTTON
	resume_rect := rl.Rectangle{btn_x, panel_y + 92, btn_w, btn_h}
	resume_hover := rl.CheckCollisionPointRec(mouse, resume_rect)
	resume_bg := resume_hover ? rl.Color{45, 95, 160, 255} : rl.Color{25, 55, 95, 255}
	rl.DrawRectangleRec(resume_rect, resume_bg)
	rl.DrawRectangleLinesEx(resume_rect, 1.5, rl.Color{70, 140, 220, 255})
	resume_txt :: "RESUME [P]"
	resume_txt_w := rl.MeasureText(resume_txt, 18)
	rl.DrawText(resume_txt, i32(btn_x) + (i32(btn_w) - resume_txt_w) / 2, i32(resume_rect.y) + 12, 18, rl.WHITE)

	// 2. MUTE BUTTON
	mute_rect := rl.Rectangle{btn_x, panel_y + 148, btn_w, btn_h}
	mute_hover := rl.CheckCollisionPointRec(mouse, mute_rect)
	mute_bg := mute_hover ? (is_muted ? rl.Color{130, 45, 55, 255} : rl.Color{45, 95, 160, 255}) : (is_muted ? rl.Color{90, 35, 45, 255} : rl.Color{25, 55, 95, 255})
	rl.DrawRectangleRec(mute_rect, mute_bg)
	rl.DrawRectangleLinesEx(mute_rect, 1.5, is_muted ? rl.Color{190, 70, 85, 255} : rl.Color{70, 140, 220, 255})
	mute_txt: cstring = is_muted ? "SOUND: MUTED [M]" : "SOUND: ON [M]"
	mute_txt_w := rl.MeasureText(mute_txt, 18)
	rl.DrawText(mute_txt, i32(btn_x) + (i32(btn_w) - mute_txt_w) / 2, i32(mute_rect.y) + 12, 18, rl.WHITE)

	// 3. QUIT HINT BUTTON
	quit_rect := rl.Rectangle{btn_x, panel_y + 204, btn_w, btn_h}
	quit_hover := rl.CheckCollisionPointRec(mouse, quit_rect)
	quit_bg := quit_hover ? rl.Color{70, 75, 88, 255} : rl.Color{35, 40, 50, 255}
	rl.DrawRectangleRec(quit_rect, quit_bg)
	rl.DrawRectangleLinesEx(quit_rect, 1.5, rl.Color{75, 80, 95, 255})
	quit_txt :: "QUIT GAME [ESC]"
	quit_txt_w := rl.MeasureText(quit_txt, 18)
	rl.DrawText(quit_txt, i32(btn_x) + (i32(btn_w) - quit_txt_w) / 2, i32(quit_rect.y) + 12, 18, rl.Color{200, 210, 225, 255})

	// Footer prompt
	hint :: "Press [P] to Resume Mission"
	hint_w := rl.MeasureText(hint, 13)
	rl.DrawText(hint, i32(panel_x) + (i32(panel_w) - hint_w) / 2, i32(panel_y + panel_h) - 28, 13, rl.Color{130, 160, 195, 255})

	// Mouse click handling
	if resume_hover && rl.IsMouseButtonPressed(.LEFT) {
		is_paused^ = false
	}
	if (mute_hover && rl.IsMouseButtonPressed(.LEFT)) || rl.IsKeyPressed(.M) {
		toggle_mute()
	}
	if quit_hover && rl.IsMouseButtonPressed(.LEFT) {
		rl.CloseWindow()
	}
}