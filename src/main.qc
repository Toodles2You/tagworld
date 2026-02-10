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

enum
{
	MENU_NONE,
	MENU_MAIN,
	MENU_SETUP,
	MENU_SETTINGS,
	MENU_ABOUT,
	MENU_CONNECT,
	MENU_QUIT,
	MENU_MOTD,
};

enum
{
	DISCONNECTED,
	CONNECTING,
	ACTIVE,
};

void(vector size) DrawMenu;
void() RandomizeConfirmation;
void(float special) RandomizeTagline;
void() OpenMOTD;

int state;
int current_menu;
string version;

static int prev_state;
static int menu_active;
static int menu_ctrl;

void() m_init =
{
	version = cvar_string ("gameversion");
	setcursormode (true, "", [0, 0], cvar ("vid_conautoscale"));
	current_menu = MENU_MAIN;
	RandomizeConfirmation ();
	RandomizeTagline (false);
	menu_ctrl = false;
	prev_state = 666;
	precache_pic ("gfx/title.spr", false);
	precache_sound ("misc/menu1.wav");
	precache_sound ("misc/menu2.wav");
	precache_sound ("misc/menu3.wav");
}

void(vector screensize) m_draw =
{
	if (clientstate () == 2)
	{
		if (serverkey ("constate") == "active")
			state = ACTIVE;
		else
			state = CONNECTING;
	}
	else
		state = DISCONNECTED;

	if (state != prev_state)
	{
		if (state == ACTIVE)
		{
			localcmd ("music stop\n");
			OpenMOTD ();
		}
		else if (prev_state != CONNECTING && state == DISCONNECTED)
			localcmd ("music menu\n");
		prev_state = state;
	}

	vector realsize = getproperty (VF_SCREENPSIZE);	
	float target_conauto = max (rint (realsize_y / 400), 1);

	if (target_conauto != cvar ("vid_conautoscale"))
	{
		localcmd (sprintf ("vid_conautoscale %f\n", target_conauto));
		setcursormode (true, "", [0, 0], target_conauto);
	}

	sui_begin (screensize_x, screensize_y);
	if (menu_active)
		DrawMenu (screensize);
	sui_menu_nav ();
	sui_end ();
}

static void() CloseMenu =
{
	sui_queue_sound (SUI_SOUND_ENTER);
	setkeydest (0);
	menu_active = false;
}

static void() OpenMenu =
{
	if (clientstate () == 2 && serverkey ("transferring") != "")
		localcmd ("disconnect\n");

	sui_queue_sound (SUI_SOUND_ENTER);
	setkeydest (2);
	menu_active = true;
}

float(float evtype, float scanx, float chary, float devid) Menu_InputEvent =
{
	if (menu_ctrl)
	{
		if (evtype == IE_KEYDOWN)
		{
			switch (scanx)
			{
			case 'v':
			case 'V':
			{
				menu_ctrl = false;
				clipboard_get (0);
				menu_ctrl = true;
				return true;
			}
			}
			return false;
		}
		else if (evtype == IE_KEYUP)
		{
			switch (scanx)
			{
			case K_LCTRL:
			case K_RCTRL:
			{
				menu_ctrl = false;
				break;
			}
			}
			return false;
		}
	}
	else if (evtype == IE_KEYDOWN)
	{
		switch (scanx)
		{
		case K_LCTRL:
		case K_RCTRL:
		{
			menu_ctrl = true;
			return false;
		}
		}
	}

	float used = sui_input_event (evtype, scanx, chary, devid);

	if (evtype == IE_KEYDOWN && !used)
	{
		switch (scanx)
		{
		case K_GP_MENU:
		{
			CloseMenu ();
			return true;
		}
		}

		switch (getkeybind (scanx))
		{
		case "togglemenu":
		{
			CloseMenu ();
			return true;
		}
		case "toggleconsole":
		{
			localcmd ("toggleconsole\n");
			return true;
		}
		}
	}
	return false;
}

float(string cmd) m_consolecommand =
{
	return false;
}

void(float wantmode) m_toggle =
{
	if (menu_active)
		CloseMenu ();
	else
		OpenMenu ();
}

void() m_shutdown = {}
