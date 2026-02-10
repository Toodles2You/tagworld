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

static const string sb_items[] =
{
	"gfx/sb_key1.lmp",
	"gfx/sb_key2.lmp",
	"gfx/sb_invis.lmp",
	"gfx/sb_invuln.lmp",
	"gfx/sb_suit.lmp",
	"gfx/sb_quad.lmp",
};

static float stat_items, stat_items2;
static float stat_health;
static float stat_round_time;
static float item_time[23];
static float prev_intermission;
static float respawn_time;

static void() Sbar_Init =
{
	float i;

	precache_pic ("gfx/sb_rocket.lmp", false);
	precache_pic ("gfx/sb_cells.lmp", false);

	for (i = 0; i < sb_items.length; i++)
		precache_pic (sb_items[i], false);

	precache_pic ("gfx/ranking.lmp", false);
	precache_pic ("gfx/finale.lmp", false);
}

static void() Sbar_UpdateStats =
{
	float prev_items, prev_health, f, prev_round_time;

	prev_items = stat_items;
	stat_items = getstatf (STAT_ITEMS, 0, 23);
	stat_items2 = getstatf (STAT_ITEMS, 23, 9);

	if (stat_items != prev_items)
		for (f = 0; f < 23; f++)
			if ((stat_items & (1 << f)) && !(prev_items & (1 << f)))
				item_time[f] = time;

	prev_round_time = stat_round_time;
	stat_round_time = getstatf (STAT_ARMOR);

	if (stat_round_time >= 0)
	{
		if (prev_round_time < 0)
			Music_Play (MUSIC_START);

		// update music for tagged state
		if ((stat_items & IT_AXE) != (prev_items & IT_AXE))
		{
			if (stat_items & IT_AXE)
				Music_Play (MUSIC_IT);
			else
				Music_Play (MUSIC_GAME);
		}
	}

	prev_health = stat_health;
	stat_health = getstatf (STAT_HEALTH);

	if (prev_health > 0 && stat_health <= 0)
		respawn_time = time + 5;
}

static void(vector pos, float value) drawdigit =
{
	drawcharacter (pos, 18 + (floor (value) % 10), '8 8 0', '1 1 1', 1);
}

static void(vector pos, float value, float right) drawnumber =
{
	if (value >= 100)
	{
		drawdigit (pos, value / 100);
		pos_x += 8;
	}
	else if (right)
		pos_x += 8;
	if (value >= 10)
	{
		drawdigit (pos, value / 10);
		pos_x += 8;
	}
	else if (right)
		pos_x += 8;
	drawdigit (pos, value);
}

static void(vector pos, string str) drawcenterstring =
{
	pos_x -= strlen (str) * 4;
	drawrawstring (pos, str, '8 8 0', '1 1 1', 1);
}

static void(vector pos, float showscores) Sbar_Scoreboard =
{
	vector pos2;
	float delta, secs, mins, dividend, total;
	string s;

	pos2 = pos;

	if (world.message != "")
	{
		pos2_y += 2;
		drawcenterstring (pos2, world.message);
		pos2_y += 8;
	}

	if (stat_round_time == -1)
	{
		pos2_y += 2;
		drawcenterstring (pos2, "Waiting for players");
		pos2_y += 8;
	}
	else if (stat_round_time >= 0)
	{
		pos2_y += 2;
		delta = stat_round_time;
		if (delta > 500)
			s = sprintf ("Round begins in %.0f", delta - 500);
		else
		{
			if (delta < 0)
				delta = 0;
			mins = floor (delta / 100);
			secs = floor (delta - mins * 100);
			s = sprintf ("%1.0f:%02.0f", mins, secs);
		}
		drawcenterstring (pos2, s);
		pos2_y += 8;
	}

	if (showscores || stat_health <= 0)
	{
		dividend = getstatf (STAT_FOUNDSECRETS);
		total = getstatf (STAT_TOTALSECRETS);

		if (total != 0 || dividend != 0)
		{
			pos2_y += 2;
			s = sprintf ("Secrets: %.0f/%.0f", dividend, total);
			drawcenterstring (pos2, s);
			pos2_y += 8;
		}
	}
}

static void(float num, vector pos) Sbar_Item =
{
	drawpic (pos, sb_items[num], '128 128 0', '1 1 1', 1);
}

static void(vector pos) Sbar_Inventory =
{
	float i, weapons;
	vector pos2;

#if 0
	weapons = !autocvar (r_drawviewmodel, 1);
#else
	weapons = true;
#endif

	pos2 = pos;

	if (weapons)
	{
		if ((stat_items & IT_ROCKETS))
		{
			drawpic (pos2 - '128 0 0', "gfx/sb_rocket.lmp", '128 128 0', '1 1 1', 1);
			pos2_x -= 32;
		}
		if ((stat_items & IT_CELLS))
		{
			drawpic (pos2 - '128 0 0', "gfx/sb_cells.lmp", '128 128 0', '1 1 1', 1);
			pos2_x -= 32;
		}
	}

	for (i = 0; i < sb_items.length; i++)
	{
		if (stat_items & (IT_KEY1 << i))
		{
			if ((IT_KEY1 << i) != IT_SUIT || weapons)
			{
				Sbar_Item (i, pos2 - '128 0 0');
				pos2_x -= 32;
			}
		}
	}
}

static void(vector pos) Sbar_Status =
{
	float delta, secs, mins;
	string s;

	if (stat_round_time < 0)
		return;

	delta = getstatf (STAT_AMMO);
	if (delta < 0)
		delta = 0;
	mins = floor (delta / 100);
	secs = floor (delta - mins * 100);
	s = sprintf ("%1.0f:%02.0f", mins, secs);
	// blinking arrow
	if ((stat_items & IT_AXE) && !(secs & 1))
		s = sprintf ("\x0d %s  ", s);
	drawcenterstring (pos, s);

	if (stat_round_time > 500)
		drawcenterstring (pos - '0 10 0', "[F1] \"Have fun\"");
	else if (stat_health <= 0)
	{
		secs = ceil (respawn_time - time);
		if (secs <= 0)
			s = "Preparing to respawn";
		else
			s = sprintf ("Respawning in %.0f", secs);
		drawcenterstring (pos - '0 10 0', s);
	}
	else if ((stat_items & IT_AXE))
		drawcenterstring (pos - '0 10 0', "You're It!");
	else
		drawcenterstring (pos - '0 10 0', "Not It");
}

static void(vector pos) Sbar_CommandPalette =
{
	drawcenterstring (pos - '0 10 0', "[F1] Start game");
	drawcenterstring (pos, "[F2] Next level");
}

static void(vector virtsize, float showscores) Sbar_Draw =
{
	vector pos;
	float viewsize;

	pos_x = virtsize_x * 0.5;
	pos_y = virtsize_y;
	pos_z = 0;

	Sbar_UpdateStats ();

	if (menu)
		return;

	viewsize = cvar ("viewsize");

	pos_y -= 2;

	// todo: make this less of a hack
	if (viewsize < 120 || showscores)
	{
		pos_y -= 10;
		if (stat_round_time == -1 && time >= 10)
			Sbar_CommandPalette (pos);
		else
			Sbar_Status (pos);
		pos_y -= 12;
	}

	pos_x = virtsize_x - 2;
	pos_y = virtsize_y - 130;

	if (viewsize < 110 || showscores)
		Sbar_Inventory (pos);

	pos_x = virtsize_x * 0.5;
	pos_y = 0;

	pos_y += 2;

	if (viewsize < 120 || showscores)
		Sbar_Scoreboard (pos, showscores);
}

static void(vector virtsize, float showscores) Sbar_DeathmatchScoreboard =
{
	float i, me, spectator, viewentity, alt, team, dividend, total, base, secs;
	float delta, mins;
	vector pos, topcolor;
	string name, s;

	if (menu)
		return;

	if (!showscores && !intermission)
		return;

	dividend = getstatf (STAT_FOUNDSECRETS);
	total = getstatf (STAT_TOTALSECRETS);

	base = 2;

	if (world.message != "" || stat_round_time >= -1 || total != 0 || dividend != 0)
	{
		if (world.message != "")
			base += 10;
		if (stat_round_time >= -1)
			base += 10;
		if (total != 0 || dividend != 0)
			base += 10;
		base += 2;
	}

	base += 2;

	pos_x = (virtsize_x - 320) * 0.5;
	pos_y = base;
	pos_z = 0;

	pos_x += 160;
	pos_y += 26;

	me = 0;
	alt = false;

	for (i = -1; ; i--)
	{
		name = getplayerkeyvalue (i, "name");

		if (name == "")
			break;

		spectator = stof (getplayerkeyvalue (i, "*spectator"));

		if (spectator)
			continue;

		topcolor = stov (getplayerkeyvalue (i, "topcolor_rgb"));

		// alternate between values a bit to create contrast
		topcolor *= 0.9 + 0.2 * alt;
		alt = !alt;

		if (!me)
		{
			viewentity = stof (getplayerkeyvalue (i, "viewentity"));

			if (viewentity == player_localentnum)
			{
				// pulsing background
				topcolor *= 1.25 + fabs (cos (time * 0.5 * M_PI)) * 0.25;
				me = i;
			}
		}

#if 0
		if (intermission)
			drawfill (pos + '-144 0 0', '288 12 0', topcolor, 1, 0);
		else
#endif
			drawfill (pos + '-84 0 0', '168 12 0', topcolor, 1, 0);

		pos_y += 2;

		if (!intermission)
		{
			team = stof (getplayerkeyvalue (i, "team"));
			// blinking arrow for tagged player
			if (team && ((time * 4) & 1))
				name = strcat ("\x0d ", name, "  ");
			else
				name = strcat ("  ", name, "  ");
		}
		else
		{
			delta = -stof (getplayerkeyvalue (i, "frags"));
			mins = floor (delta / 100);
			secs = floor (delta - mins * 100);
			name = sprintf ("%s | %1.0f:%02.0f", name, mins, secs);
		}

		drawcenterstring (pos, name);

		pos_y += 10;
	}

	pos_x = (virtsize_x - 320) * 0.5;
	pos_y = base;

	if (intermission && me == -1)
		drawpic (pos + '16 0 0', "gfx/finale.lmp", '288 24 0', '1 1 1', 1);
	else
		drawpic (pos + '76 0 0', "gfx/ranking.lmp", '168 24 0', '1 1 1', 1);

	if (intermission)
	{
		if (prev_intermission != intermission)
		{
			if (me >= -1)
				Music_Play (MUSIC_VICTORY);
			else
				Music_Play (MUSIC_FAILURE);
		}

		pos_x = virtsize_x * 0.5;
		pos_y = virtsize_y;

		pos_y -= 12;

		drawcenterstring (pos - '0 10 0', "[F1] \"Good game\"");

		// todo: make this less of a hack
		secs = ceil (intermission_time + 10 - time);
		if (secs <= 0)
			s = "Preparing to change level";
		else
			s = sprintf ("Changing level in %.0f", secs);
		drawcenterstring (pos, s);
	}
}

void(float apilevel, string enginename, float engineversion) CSQC_Init =
{
	Sbar_Init ();
	Music_Init ();
}

void() CSQC_WorldLoaded =
{
	float f, music_track;

	stat_items = 0;
	stat_items2 = 0;
	stat_health = 0;
	stat_round_time = -1;
	for (f = 0; f < 23; f++)
		item_time[f] = 0;
	prev_intermission = false;
	respawn_time = 0;

	music_track = 1;

	// parse worldspawn fields

	string token = getentitytoken ();

	if (token == "{")
	{
		while (TRUE)
		{
			token = getentitytoken ();
			if (token == "" || token == "{" || token == "}")
				break;

			string key = token;

			token = getentitytoken ();
			if (token == "" || token == "{" || token == "}")
				break;

			string value = token;

			switch (key)
			{
			case "sounds":
			{
				music_track = rint (stof (value));
				break;
			}
			}
		}
	}

	Music_SetTrack (music_track);
}

void() StartFrame =
{
	Music_Frame ();
}

void(vector virtsize, float showscores) CSQC_DrawHud =
{
	Sbar_Draw (virtsize, showscores);
	prev_intermission = intermission;
}

void(vector virtsize, float showscores) CSQC_DrawScores =
{
	Sbar_DeathmatchScoreboard (virtsize, showscores);
	prev_intermission = intermission;
}

float(string cmdstr) CSQC_ConsoleCommand =
{
	return false;
}

float(float evtype, float scanx, float chary, float devid) CSQC_InputEvent =
{
	return false;
}
