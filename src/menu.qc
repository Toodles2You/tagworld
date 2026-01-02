enum
{
	MENU_NONE,
	MENU_MAIN,
	MENU_SETTINGS,
	MENU_ABOUT,
	MENU_CONNECT,
};

#define MENU_BG [39 / 255, 27 / 255, 15 / 255]
#define MENU_BG_DARK [23 / 255, 15 / 255, 11 / 255]
#define MENU_BORDER [75 / 255, 55 / 255, 27 / 255]
#define MENU_BUTTON [75 / 255, 55 / 255, 27 / 255]
#define MENU_BUTTON_BORDER [1, 1, 1]
#define MENU_TEXT_1 [1, 1, 1]
#define MENU_TEXT_2 [203 / 255, 179 / 255, 167 / 255]
#define MENU_HIGHLIGHT [1, 1, 1]
#define MENU_DARKEN [1, 1, 1]

#define MENU_TEXT_SMALL [8, 8]
#define MENU_TEXT_MEDIUM [16, 16]
#define MENU_TEXT_LARGE [24, 24]

int current_menu;

static void() InputTester =
{
	float c = 0;
	float scan = 0;
	string printme = "";
	while (sui_get_input (c, scan))
	{
		printme = strcat (printme, chr2str (c));
	}
	if (printme != "")
	{
		printf ("INPUT: %s\n", printme);
	}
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
		sui_fill ([cursorx, 0], [2, textsize_y], MENU_TEXT_1, fabs (sin (time * 4)), 0);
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
	sui_action_element ([0, 0], size, id, sui_noop, FALSE);
	sui_pop_frame ();

	return sui_is_clicked (id);
}

static void(string id, vector pos, vector size, vector minmaxsteps, __inout float value) DrawSlider =
{
	sui_push_frame (pos, size);

	value = sui_slidercontrol (id, [0, 0], size, minmaxsteps, value, sui_slider_noop);
	float maxval = minmaxsteps[1];
	float sliderx = (value / maxval) * size_x;
	sui_fill ([0, size_y * 0.25], [size_x, size_y * 0.5], MENU_BG_DARK, 1.0, 0);

	float is_active = sui_is_held (id) || (sui_is_hovered (id) && !sui_click_held ());
	vector slider_ctrl_color = is_active ? MENU_BUTTON + MENU_HIGHLIGHT * 0.2 : MENU_BUTTON;
	sui_fill ([sliderx - 2, 0], [4, size_y], slider_ctrl_color, 1.0, 0);

	sui_pop_frame ();
}

static void(vector pos, vector size, vector minmaxsteps, string cvar_s, string name, string format) DrawCvarSlider =
{
	float current = cvar (cvar_s);
	float old = current;
	sui_push_frame (pos, [size_x, size_y * 0.5 - 4]);
	sui_text ([0, 0], MENU_TEXT_SMALL, name, MENU_TEXT_1, 1, 0);
	sui_set_align ([SUI_ALIGN_END, SUI_ALIGN_START]);
	sui_text ([0, 0], MENU_TEXT_SMALL, sprintf (format, current), MENU_TEXT_1, 1, 0);
	sui_pop_frame ();
	DrawSlider (strcat (cvar_s, "sldr"), [pos_x, pos_y + size_y * 0.5], [size_x, size_y * 0.5], minmaxsteps, current);
	if (current != old)
	{
		cvar_set (cvar_s, ftos (current));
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
	{"Respawn", "kill"},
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
	sui_fill (pos, size, MENU_BG_DARK, 0.75, 0);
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

static vector binds_scroll;

static string settings_name;
static float settings_cursor;

static const string settings_colors[] =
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

static const vector settings_colors_rgb[] =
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
	sui_action_element ([0, 0], size, id, sui_noop, FALSE);
	sui_pop_frame ();

	return sui_is_clicked (id);
}

// todo: make this not suck
static void(vector pos, vector size) DrawColors =
{
	float color;
	string settings_color;
	vector settings_color_rgb;

	color = cvar ("topcolor");
	if (color >= 0 && color < settings_colors.length)
	{
		settings_color = settings_colors[color];
		settings_color_rgb = settings_colors_rgb[color];
	}
	else
	{
		settings_color = "Custom";
		settings_color_rgb = MENU_BUTTON_BORDER;
	}
	sui_text (pos + [0, 2], MENU_TEXT_SMALL, "Color", MENU_TEXT_1, 1, 0);
	if (DrawColorButton ("stg_color", pos + [42, 0], size - [42, 0], settings_color,
			settings_color_rgb * 0.75, MENU_BUTTON_BORDER))
	{
		color++;
		if (color >= settings_colors.length)
			color = 0;
		localcmd (sprintf ("color %.0f\n", color));
	}
}

static void() ApplySettings =
{
	localcmd (strcat ("name \"", settings_name, "\"\n"));
}

static void() DrawSettings =
{
	vector pos = [0, 0];
	vector size = [360, 280];

	sui_push_frame (pos, size);

	sui_fill ([0, 0], size, MENU_BG, 0.75, 0);
	sui_border_box ([0, 0], size, 2, MENU_BORDER, 0.3, 0);

	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_START]);
	sui_text ([0, 4], MENU_TEXT_MEDIUM, "Settings", MENU_TEXT_1, 1, 0);

	sui_set_align ([SUI_ALIGN_START, SUI_ALIGN_START]);

	float xpos = 8;
	float ypos = 32;
	float width = size_x * 0.5 - 8 * 2;

	DrawCvarSlider ([xpos, ypos], [width, 32], [0, 1], "volume", "Volume", "%.2f");
	ypos += 32 + 4;
	DrawCvarSlider ([xpos, ypos], [width, 32], [0, 1], "musicvolume", "Music Volume", "%.2f");
	ypos += 32 + 4 + 8;

	sui_text ([xpos, ypos], MENU_TEXT_SMALL, "Video", MENU_TEXT_1, 1, 0);
	ypos += 16;
	if (DrawButton ("fs_btn", [xpos, ypos], [width, 12], "Fullscreen"))
	{
		localcmd ("vid_fullscreen 2; vid_restart\n");
	}
	ypos += 16;
	if (DrawButton ("wn_btn", [xpos, ypos], [width, 12], "Windowed"))
	{
		localcmd ("vid_fullscreen 0; vid_width 1024; vid_height 768; vid_restart\n");
	}
	ypos += 16;
	sui_text ([xpos, ypos], MENU_TEXT_SMALL, "Window can be resized.", MENU_TEXT_1, 0.8, 0);
	ypos += 16 + 4;

	sui_text ([xpos, ypos], MENU_TEXT_SMALL, "Name", MENU_TEXT_1, 1, 0);
	ypos += 16;
	TextInputControl ("stg_name", [xpos, ypos], [width - 56, 12], 32, settings_name, settings_cursor);
	if (DrawButton ("stg_apply", [xpos + width - 48, ypos], [48, 12], "Apply"))
		ApplySettings ();
	ypos += 16 + 4;

	DrawColors ([xpos, ypos], [width, 12]);
	ypos += 16;

	sui_text ([xpos, ypos + 2], MENU_TEXT_SMALL, "Chat", MENU_TEXT_1, 1, 0);
	float filtered = cvar ("msg_filter") == 3;
	if (DrawButton ("stg_msg", [xpos + 42, ypos], [width - 42, 12], filtered ? "Hidden" : "Shown"))
		cvar_set ("msg_filter", filtered ? "0" : "3");
	ypos += 16;

	ypos = 32;
	xpos = 8 + width + 8 + 8;

	sui_text ([xpos, ypos], MENU_TEXT_SMALL, "Controls", MENU_TEXT_1, 1, 0);
	ypos += 16;
	DrawBindList ("bindlist", [xpos, ypos], [width, 160], binds_scroll);
	ypos += 160 + 8;

	DrawCvarSlider ([xpos, ypos], [width, 32], [0.1, 10], "sensitivity", "Sensitivity", "%.2f");
	ypos += 32;

	sui_set_align ([SUI_ALIGN_START, SUI_ALIGN_END]);
	if (DrawButton ("stg_back", [8, -8], [80, 20], "Back"))
	{
		current_menu = MENU_MAIN;
	}

	sui_set_default_kb_focus ("volume");

	if (sui_listen_back ())
	{
		current_menu = MENU_MAIN;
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
	current_menu = MENU_MAIN;
}

static void() DrawConnect =
{
	vector pos = [0, 0];
	vector size = [360, 140];

	sui_push_frame (pos, size);

	sui_fill ([0, 0], size, MENU_BG, 0.75, 0);
	sui_border_box ([0, 0], size, 2, MENU_BORDER, 0.3, 0);

	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_START]);
	sui_text ([0, 4], MENU_TEXT_MEDIUM, "Direct Connect", MENU_TEXT_1, 1, 0);

	float xpos = 0;
	float ypos = 32;
	float width = size_x - 8 * 2;

	TextInputControl ("cct_address", [xpos, ypos], [width, 20], 128, connect_address, connect_cursor);

	sui_set_align ([SUI_ALIGN_START, SUI_ALIGN_END]);
	if (DrawButton ("cct_back", [8, -8], [80, 20], "Back"))
	{
		current_menu = MENU_MAIN;
	}

	float gaming = clientstate () == 2;

	sui_set_align ([SUI_ALIGN_END, SUI_ALIGN_END]);
	if (DrawButton ("cct_connect", [-8, -8], [80, 20], gaming ? "Cancel" : "Connect"))
	{
		if (gaming)
			localcmd ("disconnect\n");
		else
			ConnectToServer ();
	}

	sui_set_default_kb_focus ("cct_address");

	if (sui_listen_back ())
	{
		current_menu = MENU_MAIN;
	}

	sui_pop_frame ();
}

static var string about_credits[] =
{
	"Justin Keller - Alchemist",
	"Jon Freiberg - Oracle - YouTube: @ekie805",
	"Victor Martinez - Craftsman",
	"Sam O\'Brien - Bard - YouTube: @quesogrande",
};

// chicanery required for inconsistent behavior of random between engines
static float(float mn, float mx) randomi =
{
	float x;
	x = random (mn, mx + 1);
	x = min (x, mx);
	x = floor (x);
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

	sui_fill ([0, 0], size, MENU_BG, 0.75, 0);
	sui_border_box ([0, 0], size, 2, MENU_BORDER, 0.3, 0);

	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_START]);
	sui_text ([0, 4], MENU_TEXT_MEDIUM, "TagWorld", MENU_TEXT_1, 1, 0);

	float xpos = 0;
	float ypos = 32;
	sui_text ([xpos, ypos], MENU_TEXT_SMALL, "Originally made in one week for 7dfps 2025", MENU_TEXT_1, 1, 0);

	ypos += 24;
	sui_text ([xpos, ypos], MENU_TEXT_MEDIUM, "The Team", MENU_TEXT_1, 1, 0);
	ypos += 32;
	for (float i = 0; i < about_credits.length; i++)
	{
		sui_text ([xpos, ypos], MENU_TEXT_SMALL, about_credits[i], MENU_TEXT_1, 1, 0);
		ypos += 12;
	}

	ypos += 12;
	sui_text ([xpos, ypos], MENU_TEXT_MEDIUM, "Special Thanks", MENU_TEXT_1, 1, 0);
	ypos += 32;
	sui_text ([xpos, ypos], MENU_TEXT_SMALL, "id Software", MENU_TEXT_1, 1, 0);
	ypos += 12;
	sui_text ([xpos, ypos], MENU_TEXT_SMALL, "FTE Team", MENU_TEXT_1, 1, 0);
	ypos += 12;
	sui_text ([xpos, ypos], MENU_TEXT_SMALL, "LibreQuake contributors", MENU_TEXT_1, 1, 0);
	ypos += 12;
	sui_text ([xpos, ypos], MENU_TEXT_SMALL, "shpuld", MENU_TEXT_1, 1, 0);
	ypos += 12;
	sui_text ([xpos, ypos], MENU_TEXT_SMALL, "Bair", MENU_TEXT_1, 1, 0);

	sui_set_align ([SUI_ALIGN_START, SUI_ALIGN_END]);
	if (DrawButton ("hlp_back", [8, -8], [80, 20], "Back"))
	{
		current_menu = MENU_MAIN;
	}

	if (sui_listen_back ())
	{
		current_menu = MENU_MAIN;
	}

	sui_pop_frame ();
}

static void() DrawMain =
{
	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_START]);
	sui_text ([0, 64], MENU_TEXT_LARGE, "TagWorld", [1, 1, 1], 1, 0);

	vector pos = [0, -24];
	vector size = [120, 140];
	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_END]);
	sui_push_frame (pos, size);

	sui_fill ([0, 0], size, MENU_BG, 0.3, 0);
	sui_border_box ([0, 0], size, 2, MENU_BORDER, 0.2, 0);

	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_START]);

	float gaming = clientstate () == 2;

	float xpos = 0;
	float ypos = 8;

	if (gaming)
	{
		if (DrawButton ("mm_resume", [xpos, ypos], [size_x - 16, 16], "Resume"))
		{
			m_toggle (0);
		}
		ypos += 20;
	}
	else
	{
		if (DrawButton ("mm_servers", [xpos, ypos], [size_x - 16, 16], "Find"))
		{
			localcmd ("menu_servers\n");
		}
		ypos += 20;
		if (DrawButton ("mm_connect", [xpos, ypos], [size_x - 16, 16], "Connect"))
		{
			current_menu = MENU_CONNECT;
		}
		ypos += 20;
		if (DrawButton ("mm_host", [xpos, ypos], [size_x - 16, 16], "Host"))
		{
			localcmd ("exec server.cfg\n");
		}
		ypos += 20;
	}
	if (DrawButton ("mm_settings", [xpos, ypos], [size_x - 16, 16], "Settings"))
	{
		current_menu = MENU_SETTINGS;
		settings_name = cvar_string ("name");
	}
	ypos += 20;
	if (DrawButton ("mm_about", [xpos, ypos], [size_x - 16, 16], "About"))
	{
		current_menu = MENU_ABOUT;
		RandomizeCredits ();
	}
	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_END]);
	float gaming = clientstate() == 2;
	if (DrawButton ("mm_quit", [0, -8], [size_x - 16, 16], gaming ? "Disconnect" : "Quit"))
	{
		localcmd (gaming ? "disconnect\n" : "quit\n");
	}

	sui_set_default_kb_focus (gaming ? "mm_resume" : "mm_servers");

	sui_pop_frame ();
}

void(vector size) DrawMenu =
{
	sui_set_align ([SUI_ALIGN_CENTER, SUI_ALIGN_CENTER]);
	sui_fill ([0, 0], size, '0 0 0', 0.5, 0);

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
	}
}
