/*  Copyright (C) 1996-2022 id Software LLC
    Copyright (C) 2025-2026 Justin Keller

    This program is free software; you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation; either version 3 of the License, or
    (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with this program; if not, write to the Free Software
    Foundation, Inc., 59 Temple Place, Suite 330, Boston, MA 02111-1307 USA

    See file, 'docs/gpl-3.0.txt', for details.
*/

#define MENU_BG [38 / 255, 15 / 255, 38 / 255]
#define MENU_BG_DARK [23 / 255, 11 / 255, 23 / 255]
#define MENU_BG_ALPHA 0.9
#define MENU_BORDER [74 / 255, 27 / 255, 74 / 255]
#define MENU_BUTTON [74 / 255, 27 / 255, 74 / 255]
#define MENU_BUTTON_BORDER [1, 1, 1]
#define MENU_TEXT_1 [1, 1, 1]
#define MENU_HIGHLIGHT [1, 1, 1]
#define MENU_DARKEN [1, 1, 1]
#define MENU_DIM_ALPHA 0.667

#define MENU_TEXT_SMALL [8, 8]
#define MENU_TEXT_MEDIUM [16, 16]
#define MENU_TEXT_LARGE [24, 24]

static string menu_confirm;

void() RandomizeConfirmation =
{
	if (random () < 0.1)
		menu_confirm = "Whatever";
	else
		menu_confirm = "OK";
}

static float() GetBlinkTextAlpha =
{
	return (sin (time * 3) + 1) * 0.4 + 0.2;
}

static void(string id, vector pos, vector size, float maxlen, __inout string text, __inout float cursor) TextInputControl =
{
	vector textsize = [size_y - 4, size_y - 4];
	sui_push_frame (pos, size);
	vector basecolor = sui_is_hovered (id) ? MENU_BG_DARK + MENU_HIGHLIGHT * 0.08 : MENU_BG_DARK;
	sui_fill ([0, 0], size, basecolor, 0.6, 0);

	sui_text_input (id, [0, 0], size, text, cursor);

	sui_set_align ([SUI_ALIGN_START, SUI_ALIGN_CENTER]);
	float focused = sui_is_last_clicked (id);
	sui_border_box ([0, 0], size, 1, MENU_BORDER, 0.6, 0);

	sui_push_frame ([2, 0], [size_x - 4, size_y - 4]);

	float cursorx;
	if (stringwidth (text, 1, textsize) > size_x - 4)
	{
		sui_clip_to_frame ();
		cursorx = 0;
		sui_set_align ([SUI_ALIGN_END, SUI_ALIGN_CENTER]);
		sui_text ([0, 0], textsize, text, MENU_TEXT_1, 1, 0);
	}
	else
	{
		cursorx = stringwidth (substring (text, 0, cursor), 1, textsize);
		sui_text ([0, 0], textsize, text, MENU_TEXT_1, 1, 0);
	}
	if (focused)
	{
		sui_fill ([cursorx, 0], [2, textsize_y], MENU_TEXT_1, GetBlinkTextAlpha (), 0);
	}
	sui_reset_clip ();
	sui_pop_frame ();

	sui_pop_frame ();
}

static float(string id, vector pos, vector size, string text) DrawButton =
{
	sui_push_frame (pos, size);
	vector basecolor = sui_is_hovered (id) ? MENU_BUTTON + MENU_HIGHLIGHT * 0.25 : MENU_BUTTON;
	basecolor = sui_is_held (id) ? MENU_BUTTON - MENU_DARKEN * 0.1 : basecolor;
	sui_fill ([0, 0], size, basecolor, 0.6, 0);
	sui_border_box ([0, 0], size, 1, MENU_BUTTON_BORDER, 0.4, 0);

	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_CENTER]);
	sui_text ([0, 0], MENU_TEXT_SMALL, text, MENU_TEXT_1, 1, 0);
	sui_action_element ([0, 0], size, id, sui_noop, false);
	sui_pop_frame ();

	return sui_is_clicked (id);
}

static void(string id, vector pos, vector size, vector minmaxsteps, __inout float value) DrawSlider =
{
	sui_push_frame (pos, size);

	value = sui_slidercontrol (id, [0, 0], size, minmaxsteps, value, sui_slider_noop);
	float minval = minmaxsteps[0];
	float maxval = minmaxsteps[1];
	float sliderx = ((value - minval) / (maxval - minval)) * size_x;
	sui_fill ([0, size_y * 0.25], [size_x, size_y * 0.5], MENU_BG_DARK, 1.0, 0);

	float is_active = sui_is_held (id) || (sui_is_hovered (id) && !sui_click_held ());
	vector slider_ctrl_color = is_active ? MENU_BUTTON + MENU_HIGHLIGHT * 0.2 : MENU_BUTTON;
	sui_fill ([sliderx - 2, 0], [4, size_y], slider_ctrl_color, 1.0, 0);

	sui_pop_frame ();
}

static void(vector pos, vector size, vector minmaxsteps, string cvar_s, string name, string format, string mnfmt = "", string mxfmt = "") DrawCvarSlider =
{
	float current = cvar (cvar_s);
	float old = current;
	sui_push_frame (pos, [size_x, size_y * 0.5 - 4]);
	sui_text ([0, 0], MENU_TEXT_SMALL, name, MENU_TEXT_1, 1, 0);
	sui_set_align ([SUI_ALIGN_END, SUI_ALIGN_START]);
	string s;
	if (current == minmaxsteps[0] && mnfmt != "")
		s = sprintf (mnfmt, current);
	else if (current == minmaxsteps[1] && mxfmt != "")
		s = sprintf (mxfmt, current);
	else
		s = sprintf (format, current);
	sui_text ([0, 0], MENU_TEXT_SMALL, s, MENU_TEXT_1, 1, 0);
	sui_pop_frame ();
	DrawSlider (strcat (cvar_s, "sldr"), [pos_x, pos_y + size_y * 0.5], [size_x, size_y * 0.5], minmaxsteps, current);
	if (current != old)
	{
		cvar_set (cvar_s, ftos (current));
		sui_queue_sound (SUI_SOUND_CLICK);
	}
}

// fixme: yuck!
static void(vector pos, vector size, vector minmaxsteps, string cvar_s, string name, string format) DrawGammaSlider =
{
	float current = cvar (cvar_s);
	float old = current;
	sui_push_frame (pos, [size_x, size_y * 0.5 - 4]);
	sui_text ([0, 0], MENU_TEXT_SMALL, name, MENU_TEXT_1, 1, 0);
	sui_set_align ([SUI_ALIGN_END, SUI_ALIGN_START]);
	sui_text ([0, 0], MENU_TEXT_SMALL, sprintf (format, 2 - current), MENU_TEXT_1, 1, 0);
	sui_pop_frame ();
	DrawSlider (strcat (cvar_s, "sldr"), [pos_x, pos_y + size_y * 0.5], [size_x, size_y * 0.5], minmaxsteps, current);
	if (current != old)
	{
		cvar_set (cvar_s, ftos (current));
		sui_queue_sound (SUI_SOUND_CLICK);
	}
}

static void(vector pos, vector size, vector minmaxsteps, string cvar_s, string name, float locked, string format, string lockedfmt = "") DrawLockableSlider =
{
	float current = cvar (cvar_s);
	float old = current;
	sui_push_frame (pos, [size_x, size_y * 0.5 - 4]);
	sui_text ([0, 0], MENU_TEXT_SMALL, name, MENU_TEXT_1, locked ? 0.8 : 1, 0);
	sui_set_align ([SUI_ALIGN_END, SUI_ALIGN_START]);
	string s;
	if (locked)
		s = sprintf (lockedfmt, current);
	else
		s = sprintf (format, current);
	sui_text ([0, 0], MENU_TEXT_SMALL, s, MENU_TEXT_1, locked ? 0.8 : 1, 0);
	sui_pop_frame ();
	if (locked)
		return;
	DrawSlider (strcat (cvar_s, "sldr"), [pos_x, pos_y + size_y * 0.5], [size_x, size_y * 0.5], minmaxsteps, current);
	if (current != old)
	{
		cvar_set (cvar_s, ftos (current));
		sui_queue_sound (SUI_SOUND_CLICK);
	}
}

struct name_command {
	string name;
	string command;
};

static const name_command bindlist[] =
{
	{"Forward", "+forward"},
	{"Back", "+back"},
	{"Left", "+moveleft"},
	{"Right", "+moveright"},
	{"Jump", "+jump"},
	{"Attack", "+attack"},
	{"Walk", "+speed"},
	{"Scoreboard", "+showscores"},
	{"Chat", "messagemode"},
	{"Taunt", "taunt"},
	{"Respawn", "respawn"},
	{"Zoom", "+zoom"},
};

static void(string id, vector pos, vector size, string name, string command) BindButton =
{
	sui_push_frame (pos, size);
	sui_set_align ([SUI_ALIGN_START, SUI_ALIGN_CENTER]);
	string key = sui_binder (id, [0, 0], size, name, command);
	if (sui_is_hovered (id))
	{
		sui_fill ([0, 0], size, MENU_HIGHLIGHT, 0.1, 0);
	}
	sui_text ([6, 0], MENU_TEXT_SMALL, name, MENU_TEXT_1, 1, 0);
	sui_set_align ([SUI_ALIGN_END, SUI_ALIGN_CENTER]);
	sui_text ([-6, 0], MENU_TEXT_SMALL, key, MENU_TEXT_1, 1, 0);

	sui_pop_frame ();
}

static void(string id, vector pos, vector size, __inout vector scrollofs) DrawBindList =
{
	sui_fill (pos, size, MENU_BG_DARK, MENU_BG_ALPHA, 0);
	sui_list_view_begin (strcat (id, "scrl"), pos, size, [size_x - 6, 24], bindlist.length, scrollofs, [0, 6]);
	vector listitem_pos = '0 0 0';
	for (float index = sui_list_item (listitem_pos); index > -1; index = sui_list_item (listitem_pos))
	{
		sui_push_frame (listitem_pos, [size_x - 6, 24]);
		BindButton (strcat (id, ftos (index)), [0, 0], [size_x - 6, 24], bindlist[index].name, bindlist[index].command);
		sui_pop_frame ();
	}
	sui_list_view_end ();
}

static void() DrawSettings =
{
	vector pos = [0, 0];
	vector size = [360, 280];

	sui_push_frame (pos, size);

	sui_fill ([0, 0], size, MENU_BG, MENU_BG_ALPHA, 0);
	sui_border_box ([0, 0], size, 2, MENU_BORDER, 0.3, 0);

	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_START]);
	sui_text ([0, 6], MENU_TEXT_MEDIUM, "Settings", MENU_TEXT_1, 1, 0);

	sui_set_align ([SUI_ALIGN_START, SUI_ALIGN_START]);

	float xpos = 8;
	float ypos = 32;
	float width = size_x * 0.5 - 8 * 2;

	DrawGammaSlider ([xpos, ypos], [width, 32], [1.0, 1.5, 10], "gamma", "Gamma", "%.2f");
	ypos += 32 + 4;

	DrawCvarSlider ([xpos, ypos], [width, 32], [0.5, 2, 30], "contrast", "Contrast", "%.2f");
	ypos += 32 + 4;

	float vsync = cvar ("vid_vsync");
	sui_text ([xpos, ypos], MENU_TEXT_SMALL, "VSync", MENU_TEXT_1, 1, 0);
	ypos += 16;
	if (DrawButton ("stg_vsync", [xpos, ypos], [width, 20], vsync ? "Enabled" : "Disabled"))
	{
		if (vsync)
			localcmd ("vid_vsync 0; cl_maxfps 144\n");
		else
			localcmd ("vid_vsync 1; cl_maxfps 0\n");
		sui_queue_sound (SUI_SOUND_CLICK);
	}
	ypos += 24 + 4;

	DrawLockableSlider ([xpos, ypos], [width, 32], [24, 300, 138], "cl_maxfps", "FPS limit", vsync, "%.0f", "Display");
	ypos += 32 + 4;

	float fullscreen = cvar ("vid_fullscreen");
	sui_text ([xpos, ypos], MENU_TEXT_SMALL, "Video mode", MENU_TEXT_1, 1, 0);
	ypos += 16;
	if (DrawButton ("stg_vidmode", [xpos, ypos], [width, 20], fullscreen ? "Fullscreen" : "Windowed"))
	{
		if (fullscreen)
			localcmd ("vid_fullscreen 0; vid_width 960; vid_height 720; vid_restart\n");
		else
			localcmd ("vid_fullscreen 2; vid_restart\n");
		sui_queue_sound (SUI_SOUND_CLICK);
	}
	ypos += 24;
	sui_text ([xpos, ypos], MENU_TEXT_SMALL, "Window is resizable", MENU_TEXT_1, 0.8, 0);
	ypos += 16 + 4;

	ypos = 32;
	xpos = 8 + width + 8 + 8;

	DrawCvarSlider ([xpos, ypos], [width, 32], [0, 1, 100], "volume", "Volume", "%.2f");
	ypos += 32 + 4;

	DrawCvarSlider ([xpos, ypos], [width, 32], [0, 1, 100], "musicvolume", "Music Volume", "%.2f");
	ypos += 32 + 4 + 8;

	sui_set_align ([SUI_ALIGN_START, SUI_ALIGN_END]);
	if (DrawButton ("stg_back", [8, -8], [80, 20], "Back"))
	{
		current_menu = MENU_MAIN;
		RandomizeTagline (true);
		sui_queue_sound (SUI_SOUND_ENTER);
	}

	sui_set_default_kb_focus ("gammasldr");

	if (sui_listen_back ())
	{
		current_menu = MENU_MAIN;
		RandomizeTagline (true);
		sui_queue_sound (SUI_SOUND_ENTER);
	}

	sui_pop_frame ();
}

static vector binds_scroll;

static string setup_name;
static float setup_cursor;

static const string setup_colors[] =
{
	"Trolley Grey",
	"Chamoisee",
	"Periwinkle",
	"Olive",
	"Burgundy",
	"Cinnamon",
	"Gold",
	"Tumbleweed",
	"Lavender Blue",
	"Plum",
	"Khaki",
	"Viridian",
	"Aureolin",
	"0x0000FF",
};

static const vector setup_colors_rgb[] =
{
	[0xeb / 255.0f, 0xeb / 255.0f, 0xeb / 255.0f],
	[0x8f / 255.0f, 0x6f / 255.0f, 0x23 / 255.0f],
	[0x8b / 255.0f, 0x8b / 255.0f, 0xcb / 255.0f],
	[0x6b / 255.0f, 0x6b / 255.0f, 0x0f / 255.0f],
	[0x7f / 255.0f, 0x00 / 255.0f, 0x00 / 255.0f],
	[0xaf / 255.0f, 0x67 / 255.0f, 0x23 / 255.0f],
	[0xef / 255.0f, 0xcb / 255.0f, 0x1f / 255.0f],
	[0xe3 / 255.0f, 0xb3 / 255.0f, 0x97 / 255.0f],
	[0xab / 255.0f, 0x8b / 255.0f, 0xa3 / 255.0f],
	[0xbb / 255.0f, 0x73 / 255.0f, 0x9f / 255.0f],
	[0xdb / 255.0f, 0xc3 / 255.0f, 0xbb / 255.0f],
	[0x6f / 255.0f, 0x83 / 255.0f, 0x7b / 255.0f],
	[0xff / 255.0f, 0xf3 / 255.0f, 0x1b / 255.0f],
	[0x00 / 255.0f, 0x00 / 255.0f, 0xff / 255.0f],
};

static float(string id, vector pos, vector size, string text, vector color, vector border) DrawColorButton =
{
	sui_push_frame (pos, size);
	vector basecolor = sui_is_hovered (id) ? color + MENU_HIGHLIGHT * 0.25 : color;
	basecolor = sui_is_held (id) ? color - MENU_DARKEN * 0.1 : basecolor;
	sui_fill ([0, 0], size, basecolor, 0.6, 0);
	sui_border_box ([0, 0], size, 1, border, 0.4, 0);

	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_CENTER]);
	sui_text ([0, 0], MENU_TEXT_SMALL, text, MENU_TEXT_1, 1, 0);
	sui_action_element ([0, 0], size, id, sui_noop, false);
	sui_pop_frame ();

	return sui_is_clicked (id);
}

// todo: make this not suck
static void(vector pos, vector size) DrawColors =
{
	float color;
	string setup_color;
	vector setup_color_rgb;

	color = cvar ("topcolor");
	if (color >= 0 && color < setup_colors.length)
	{
		setup_color = setup_colors[color];
		setup_color_rgb = setup_colors_rgb[color];
	}
	else
	{
		setup_color = "Custom";
		setup_color_rgb = MENU_BUTTON_BORDER;
	}
	sui_text (pos, MENU_TEXT_SMALL, "Color", MENU_TEXT_1, 1, 0);
	pos_y += 16;
	if (DrawColorButton ("plyr_color", pos, size, setup_color,
			setup_color_rgb * 0.75, MENU_BUTTON_BORDER))
	{
		color++;
		if (color >= setup_colors.length)
			color = 0;
		localcmd (sprintf ("color %.0f %.0f\n", color, color));
		sui_queue_sound (SUI_SOUND_CLICK);
	}
}

static void() ApplySetup =
{
	localcmd (strcat ("name \"", setup_name, "\"\n"));
}

static void() DrawSetup =
{
	vector pos = [0, 0];
	vector size = [360, 280];

	sui_push_frame (pos, size);

	sui_fill ([0, 0], size, MENU_BG, MENU_BG_ALPHA, 0);
	sui_border_box ([0, 0], size, 2, MENU_BORDER, 0.3, 0);

	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_START]);
	sui_text ([0, 6], MENU_TEXT_MEDIUM, "Player Setup", MENU_TEXT_1, 1, 0);

	sui_set_align ([SUI_ALIGN_START, SUI_ALIGN_START]);

	float xpos = 8;
	float ypos = 32;
	float width = size_x * 0.5 - 8 * 2;

	sui_text ([xpos, ypos], MENU_TEXT_SMALL, "Name", MENU_TEXT_1, 1, 0);
	ypos += 16;
	TextInputControl ("plyr_name", [xpos, ypos], [width, 12], 24, setup_name, setup_cursor);
	ypos += 16 + 4;

	DrawColors ([xpos, ypos], [width, 20]);
	ypos += 40 + 4;

	DrawCvarSlider ([xpos, ypos], [width, 32], [0.25, 10, 39], "sensitivity", "Look speed", "%.2f");
	ypos += 32 + 4;

	DrawCvarSlider ([xpos, ypos], [width, 32], [54, 170, 116], "fov", "Field o'view", "%.0f", "", "I CAN SEE FOR MILES");
	ypos += 32 + 4;

	float filtered = cvar ("msg_filter") == 3;
	sui_text ([xpos, ypos], MENU_TEXT_SMALL, "Messages", MENU_TEXT_1, 1, 0);
	ypos += 16;
	if (DrawButton ("plyr_msg", [xpos, ypos], [width, 20], filtered ? "Hidden" : "Shown"))
	{
		cvar_set ("msg_filter", filtered ? "0" : "3");
		sui_queue_sound (SUI_SOUND_CLICK);
	}
	ypos += 24 + 4;

	ypos = 32;
	xpos = 8 + width + 8 + 8;

	sui_text ([xpos, ypos], MENU_TEXT_SMALL, "Controls", MENU_TEXT_1, 1, 0);
	ypos += 16;

	float hand = cvar ("hand");
	if (DrawButton ("plyr_hand", [xpos, ypos], [width, 20], hand ? "Left-handed" : "Right-handed"))
	{
		hand = !hand;
		if (hand)
			localcmd ("exec lefthand.cfg\n");
		else
			localcmd ("exec righthand.cfg\n");
		sui_queue_sound (SUI_SOUND_CLICK);
	}
	ypos += 24 + 4;

	DrawBindList ("bindlist", [xpos, ypos], [width, 168], binds_scroll);
	ypos += 168 + 8;

	sui_set_align ([SUI_ALIGN_START, SUI_ALIGN_END]);
	if (DrawButton ("plyr_back", [8, -8], [80, 20], "Back"))
	{
		ApplySetup ();
		current_menu = MENU_MAIN;
		RandomizeTagline (true);
		sui_queue_sound (SUI_SOUND_ENTER);
	}

	sui_set_default_kb_focus ("plyr_name");

	if (sui_listen_back ())
	{
		ApplySetup ();
		current_menu = MENU_MAIN;
		RandomizeTagline (true);
		sui_queue_sound (SUI_SOUND_ENTER);
	}

	sui_pop_frame ();
}

static string connect_address;
static float connect_cursor;

static void() ConnectToServer =
{
	localcmd ("connect ");
	localcmd (connect_address);
	localcmd ("\n");

	m_toggle (0);
}

static void() DrawConnect =
{
	vector pos = [0, 0];
	vector size = [360, 140];

	sui_push_frame (pos, size);

	sui_fill ([0, 0], size, MENU_BG, MENU_BG_ALPHA, 0);
	sui_border_box ([0, 0], size, 2, MENU_BORDER, 0.3, 0);

	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_START]);
	sui_text ([0, 6], MENU_TEXT_MEDIUM, "Direct Connect", MENU_TEXT_1, 1, 0);

	float xpos = 0;
	float ypos = 32;
	float width = size_x - 8 * 2;

	TextInputControl ("cct_address", [xpos, ypos], [width, 20], 128, connect_address, connect_cursor);

	sui_set_align ([SUI_ALIGN_START, SUI_ALIGN_END]);
	if (DrawButton ("cct_back", [8, -8], [80, 20], "Back"))
	{
		current_menu = MENU_MAIN;
		RandomizeTagline (true);
		sui_queue_sound (SUI_SOUND_ENTER);
	}

	sui_set_align ([SUI_ALIGN_END, SUI_ALIGN_END]);
	if (DrawButton ("cct_connect", [-8, -8], [80, 20], "Connect"))
	{
		ConnectToServer ();
		sui_queue_sound (SUI_SOUND_ENTER);
	}

	sui_set_default_kb_focus ("cct_address");

	if (sui_listen_back ())
	{
		current_menu = MENU_MAIN;
		RandomizeTagline (true);
		sui_queue_sound (SUI_SOUND_ENTER);
	}

	sui_pop_frame ();
}

static var string about_credits[] =
{
	"Justin Keller - Alchemist",
	"Jon Freiberg - Oracle - YouTube: @ekie805",
	"Victor Martinez - Craftsman",
	"Sam O\'Brien - Bard - YouTube: @quesogrande",
	"Fyrehart - Announcer",
	"Chris Hoover - Artist",
	"Dusty - UI Artist",
};

// chicanery required for inconsistent behavior of random between engines
static float(float mn, float mx) randomi =
{
	float x;
	x = mn + random () * (mx - mn + 0.03125);
	x = min (x, mx);
	x = rint (x);
	return x;
}

static void() RandomizeCredits =
{
	for (float i = 0; i < about_credits.length - 1; i++)
	{
		float j = i + randomi (0, about_credits.length - i - 1);
		string t = about_credits[j];
		about_credits[j] = about_credits[i];
		about_credits[i] = t;
	}
}

static void() DrawAbout =
{
	vector pos = [0, 0];
	vector size = [360, 280];

	sui_push_frame (pos, size);

	sui_fill ([0, 0], size, MENU_BG, MENU_BG_ALPHA, 0);
	sui_border_box ([0, 0], size, 2, MENU_BORDER, 0.3, 0);

	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_START]);
	sui_text ([0, 6], MENU_TEXT_MEDIUM, "TagWorld", MENU_TEXT_1, 1, 0);

	float ypos = 32;
	sui_text ([0, ypos], MENU_TEXT_SMALL, "toodles2you.itch.io/tagworld", MENU_TEXT_1, 1, 0);

	ypos += 24;
	sui_text ([0, ypos], MENU_TEXT_MEDIUM, "The Team", MENU_TEXT_1, 1, 0);
	ypos += 24;
	for (float i = 0; i < about_credits.length; i++)
	{
		sui_text ([0, ypos], MENU_TEXT_SMALL, about_credits[i], MENU_TEXT_1, 1, 0);
		ypos += 10;
	}

	ypos += 12;
	sui_text ([0, ypos], MENU_TEXT_MEDIUM, "Special Thanks", MENU_TEXT_1, 1, 0);
	ypos += 24;
	sui_text ([0, ypos], MENU_TEXT_SMALL, "FTE Team", MENU_TEXT_1, 1, 0);
	ypos += 10;
	sui_text ([0, ypos], MENU_TEXT_SMALL, "LibreQuake contributors", MENU_TEXT_1, 1, 0);
	ypos += 10;
	sui_text ([0, ypos], MENU_TEXT_SMALL, "Lunaran", MENU_TEXT_1, 1, 0);
	ypos += 10;
	sui_text ([0, ypos], MENU_TEXT_SMALL, "shpuld", MENU_TEXT_1, 1, 0);
	ypos += 10;
	sui_text ([0, ypos], MENU_TEXT_SMALL, "Bair", MENU_TEXT_1, 1, 0);

	sui_set_align ([SUI_ALIGN_END, SUI_ALIGN_END]);
	if (DrawButton ("about_ok", [-8, -8], [80, 20], menu_confirm))
	{
		current_menu = MENU_MAIN;
		RandomizeTagline (true);
		sui_queue_sound (SUI_SOUND_ENTER);
	}

	sui_set_default_kb_focus ("about_ok");

	if (sui_listen_back ())
	{
		current_menu = MENU_MAIN;
		RandomizeTagline (true);
		sui_queue_sound (SUI_SOUND_ENTER);
	}

	sui_pop_frame ();
}

static const string main_taglines[] =
{
	"32-bit!",
	"100% sewer-free!",
	"Also try LibreQuake!",
	"As envisioned by the Oracle!",
	"As seen on TV!",
	"Available on itch.io!",
	"Packed!",
	"Partitioned!",
	"Portable!",
	"Full registered version",
	"Come get it while it's hot!",
	"Groovy",
	"Hmph!",
	"It's free!",
	"It's radical!",
	"Made with TrenchBroom!",
	"Magic missiles!",
	"No more, no less",
	"Now with 100% more pretzels!",
	"Origination transmogrification!",
	"Powered by Frag-Net!",
	"Powered by FTEQW!",
	"Powered by that magical Quake engine!",
	"(real)",
	"Runs in your browser!",
	"Runs on Arch BTW",
	"Tag! You're it!",
	"That tag arena shooter",
	"Written in QuakeC!",
};

static const string main_taglines_uncommon[] =
{
	"A burnin' ring of fire!",
	"A difficult situation!",
	"At the top of the bill!",
	"Ballin'!",
	"Eaten by a ghost!",
	"Friend inside me!",
	"Giant enemy spider!",
	"Good day, my underpaid men!",
	"Got my barbeque shoes on!",
	"Greetings",
	"HOORT!",
	"I wonder- I wonder-",
	"Living at the top of the hill!",
	"NIGHTMARE!",
	"No recall or intervention!",
	"Now you're playing with power!",
	"Oh! So itchy!",
	"One-man cheeseburger apocalypse!",
	"Quit all the downloadin'!",
	"Spin!",
	"swim swim hungry, swim swim hungry",
	"That heretic is a spy!",
	"TV! Free TV!",
	"WARNING: huge winding",
	"Where's all the data?",
};

static const string main_taglines_rare[] =
{
	"",
	"AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
	"asdkgjsljgd;lfjdfgdasdldkjfl",
	"From the creators of Pawn & Purloin!",
	"IT'S A SECRET TO EVERYBODY!",
	"A porject like none other!",
	"\bOminous red text",
	"TagWorld",
	"Wait... what!?",
};

static string main_tagline;

void(float special) RandomizeTagline =
{
	float r;

	if (special)
	{
		r = random ();
		if (r < 0.2)
		{
			if (r < 0.02)
				main_tagline = main_taglines_rare[randomi (0, main_taglines_rare.length - 1)];
			else
				main_tagline = main_taglines_uncommon[randomi (0, main_taglines_uncommon.length - 1)];
			return;
		}
	}

	main_tagline = main_taglines[randomi (0, main_taglines.length - 1)];
}

static void() DrawMain =
{
	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_START]);
	sui_pic ([0, 16], [320, 80], "gfx/title.lmp", [1, 1, 1], 1, 0);
	if (state != ACTIVE)
		sui_text ([0, 96], MENU_TEXT_SMALL, main_tagline, [1, 1, 1] * GetBlinkTextAlpha (), 1, 0);

	vector pos = [0, -14];
	vector size = [120, 160];
	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_END]);
	sui_push_frame (pos, size);

	sui_fill ([0, 0], size, MENU_BG, 0.3, 0);
	sui_border_box ([0, 0], size, 2, MENU_BORDER, 0.2, 0);

	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_START]);

	float xpos = 0;
	float ypos = 8;

	if (state == ACTIVE)
	{
		if (DrawButton ("mm_resume", [xpos, ypos], [size_x - 16, 16], "Resume"))
		{
			m_toggle (0);
			sui_queue_sound (SUI_SOUND_ENTER);
		}
		ypos += 20;
	}
	else
	{
		if (DrawButton ("mm_servers", [xpos, ypos], [size_x - 16, 16], "Find"))
		{
			localcmd ("menu_servers\n");
			sui_queue_sound (SUI_SOUND_ENTER);
		}
		ypos += 20;
		if (DrawButton ("mm_connect", [xpos, ypos], [size_x - 16, 16], "Connect"))
		{
			current_menu = MENU_CONNECT;
			sui_queue_sound (SUI_SOUND_ENTER);
		}
		ypos += 20;
		if (DrawButton ("mm_host", [xpos, ypos], [size_x - 16, 16], "Host"))
		{
			localcmd ("exec server.cfg\n");
			sui_queue_sound (SUI_SOUND_ENTER);
		}
		ypos += 20;
	}
	if (DrawButton ("mm_setup", [xpos, ypos], [size_x - 16, 16], "Player"))
	{
		current_menu = MENU_SETUP;
		setup_name = cvar_string ("name");
		sui_queue_sound (SUI_SOUND_ENTER);
	}
	ypos += 20;
	if (DrawButton ("mm_settings", [xpos, ypos], [size_x - 16, 16], "Settings"))
	{
		current_menu = MENU_SETTINGS;
		sui_queue_sound (SUI_SOUND_ENTER);
	}
	ypos += 20;
	if (DrawButton ("mm_about", [xpos, ypos], [size_x - 16, 16], "About"))
	{
		current_menu = MENU_ABOUT;
		RandomizeConfirmation ();
		RandomizeCredits ();
		sui_queue_sound (SUI_SOUND_ENTER);
	}

	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_END]);

	if (DrawButton ("mm_quit", [0, -8], [size_x - 16, 16], state != DISCONNECTED ? "Disconnect" : "Quit"))
	{
		if (state != DISCONNECTED)
		{
			localcmd ("disconnect\n");
			sui_queue_sound (SUI_SOUND_CLICK);
		}
		else if (cvar ("developer"))
			localcmd ("quit\n");
		else
		{
			current_menu = MENU_QUIT;
			sui_queue_sound (SUI_SOUND_ENTER);
		}
	}

	sui_set_default_kb_focus (state == ACTIVE ? "mm_resume" : "mm_servers");

	sui_pop_frame ();
}

static void() DrawQuit =
{
	vector pos = [0, 0];
	vector size = [180, 60];

	sui_push_frame (pos, size);

	sui_fill ([0, 0], size, MENU_BG, MENU_BG_ALPHA, 0);
	sui_border_box ([0, 0], size, 2, MENU_BORDER, 0.3, 0);

	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_START]);
	sui_text ([0, 10], [12, 12], "Are you sure?", MENU_TEXT_1, 1, 0);

	sui_set_align ([SUI_ALIGN_START, SUI_ALIGN_END]);
	if (DrawButton ("quit_no", [8, -8], [80, 20], "No"))
	{
		current_menu = MENU_MAIN;
		RandomizeTagline (true);
		sui_queue_sound (SUI_SOUND_ENTER);
	}

	sui_set_align ([SUI_ALIGN_END, SUI_ALIGN_END]);
	if (DrawButton ("quit_yes", [-8, -8], [80, 20], "Yes"))
	{
		localcmd ("quit\n");
	}

	sui_set_default_kb_focus ("quit_yes");

	if (sui_listen_back ())
	{
		current_menu = MENU_MAIN;
		RandomizeTagline (true);
		sui_queue_sound (SUI_SOUND_ENTER);
	}

	sui_pop_frame ();
}

static string motd[19];
static float motd_lines;

void() OpenMOTD =
{
	if (cvar ("developer"))
		return;
	if (cvar ("msg_filter") == 3)
		return;

	string s = serverkey ("motd");

	if (s == "")
		return;

	motd_lines = min (tokenizebyseparator (s, "\\n"), 19);

	for (float i = 0; i < motd_lines; i++)
		motd[i] = argv (i);

	current_menu = MENU_MOTD;
	RandomizeConfirmation ();
	m_toggle (1);
}

static void() DrawMOTD =
{
	vector pos = [0, 0];
	vector size = [360, 280];

	sui_push_frame (pos, size);

	sui_fill ([0, 0], size, MENU_BG, MENU_BG_ALPHA, 0);
	sui_border_box ([0, 0], size, 2, MENU_BORDER, 0.3, 0);

	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_START]);
	sui_text ([0, 6], MENU_TEXT_MEDIUM, motd[0], MENU_TEXT_1, 1, 0);

	float ypos = 32;

	for (float i = 1; i < motd_lines; i++)
	{
		sui_text ([0, ypos], MENU_TEXT_SMALL, motd[i], MENU_TEXT_1, 1, 0);
		ypos += 12;
	}

	sui_set_align ([SUI_ALIGN_END, SUI_ALIGN_END]);
	if (DrawButton ("motd_ok", [-8, -8], [80, 20], menu_confirm))
	{
		current_menu = MENU_MAIN;
		m_toggle (0);
		sui_queue_sound (SUI_SOUND_ENTER);
	}

	sui_set_default_kb_focus ("motd_ok");

	if (sui_listen_back ())
	{
		current_menu = MENU_MAIN;
		m_toggle (0);
		sui_queue_sound (SUI_SOUND_ENTER);
	}

	sui_pop_frame ();
}

void(vector size) DrawMenu =
{
	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_CENTER]);
	sui_fill ([0, 0], size, '0 0 0', MENU_DIM_ALPHA, 0);

	sui_set_align ([SUI_ALIGN_END, SUI_ALIGN_END]);
	sui_text ([-2, -2], MENU_TEXT_SMALL, version, [1, 1, 1], 1, 0);

	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_CENTER]);

	switch (current_menu)
	{
	case MENU_MAIN:
	{
		DrawMain ();
		break;
	}
	case MENU_SETUP:
	{
		DrawSetup ();
		break;
	}
	case MENU_SETTINGS:
	{
		DrawSettings ();
		break;
	}
	case MENU_ABOUT:
	{
		DrawAbout ();
		break;
	}
	case MENU_CONNECT:
	{
		DrawConnect ();
		break;
	}
	case MENU_QUIT:
	{
		DrawQuit ();
		break;
	}
	case MENU_MOTD:
	{
		DrawMOTD ();
		break;
	}
	}
}
