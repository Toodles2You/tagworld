/*  Copyright (C) 1996-2022 id Software LLC

    This program is free software; you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation; either version 2 of the License, or
    (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with this program; if not, write to the Free Software
    Foundation, Inc., 59 Temple Place, Suite 330, Boston, MA 02111-1307 USA

    See file, 'COPYING', for details.
*/

nosave float extensions;
nosave float cheats;

void() main = {}

entity lastspawn;

void() worldspawn =
{
	extensions = 0;

	if (cvar ("pr_checkextension"))
	{
		extensions |= 1;
		if (builtin_find ("cvar_string"))
			dprint (cvar_string ("pr_engine"));
		else
			dprint ("Engine");
		dprint (" supports extensions\n");

		if (builtin_find ("particle"))
			extensions |= 2;

		if (builtin_find ("globalstat"))
			globalstat (STAT_ROUNDTIME, 2, "round_time");

		if (builtin_find ("clientstat"))
			clientstat (STAT_TAGTIME, 2, tag_time);
	}
	else
		dprint ("Engine does not support extensions\n");

	if (cvari ("maxclients") < 2 || infokey (world, "*cheats") == "ON")
		cheats = TRUE;

	lastspawn = world;

	precache_sound ("demon/dland2.wav"); // used in C physics code
	precache_sound ("misc/h2ohit1.wav"); // used in C physics code

	precache_sound ("items/itembk2.wav");
	precache_sound ("player/plyrjmp6.wav");
	precache_sound ("player/plyrjmp7.wav");
	precache_sound ("player/plyrjmp8.wav");
	precache_sound ("player/land.wav");

	precache_sound ("misc/talk.wav");
	precache_sound ("player/teledth1.wav");
	precache_sound ("misc/r_tele1.wav");
	precache_sound ("misc/r_tele2.wav");
	precache_sound ("misc/r_tele3.wav");
	precache_sound ("misc/r_tele4.wav");
	precache_sound ("misc/r_tele5.wav");

	precache_sound ("player/gib.wav");
	precache_sound ("player/udeath.wav");
	precache_sound ("player/tornoff2.wav");

	precache_sound ("player/pain1.wav");
	precache_sound ("player/pain2.wav");
	precache_sound ("player/pain3.wav");
	precache_sound ("player/pain4.wav");
	precache_sound ("player/pain5.wav");
	precache_sound ("player/pain6.wav");

	precache_sound ("player/death1.wav");
	precache_sound ("player/death2.wav");
	precache_sound ("player/death3.wav");
	precache_sound ("player/death4.wav");
	precache_sound ("player/death5.wav");

	precache_sound ("weapons/ax1.wav");
	precache_sound ("weapons/axhit1.wav");
	precache_sound ("weapons/axhit2.wav");
	precache_sound ("player/axhit1.wav");
	precache_sound ("player/axhit2.wav");

	precache_sound ("player/step1.wav");
	precache_sound ("player/step2.wav");
	precache_sound ("player/step3.wav");
	precache_sound ("player/step4.wav");

	precache_sound ("items/protect2.wav");
	precache_sound ("items/protect3.wav");
	precache_sound ("items/suit2.wav");
	precache_sound ("items/inv2.wav");
	precache_sound ("items/inv3.wav");
	precache_sound ("items/damage2.wav");
	precache_sound ("items/damage3.wav");

	precache_model ("progs/player.mdl");
	precache_model ("progs/eyes.mdl");
	precache_model ("progs/shield.mdl");
	precache_model ("progs/h_player.mdl");
	precache_model ("progs/gib1.mdl");
	precache_model ("progs/gib2.mdl");
	precache_model ("progs/gib3.mdl");

	precache_model ("progs/s_explod.spr");

	precache_model ("progs/v_axe.mdl");

	precache_model ("progs/bolt.mdl"); // used in C code
	precache_model ("progs/bolt2.mdl"); // used in C code
	precache_model ("progs/bolt3.mdl"); // used in C code

	TagPrecache ();

	// Setup light animation tables. 'a' is total darkness, 'z' is maxbright.

	// 0 normal
	lightstyle (0, "m");

	// 1 flicker (first variety)
	lightstyle (1, "mmnmmommommnonmmonqnmmo");

	// 2 slow strong pulse
	lightstyle (2, "abcdefghijklmnopqrstuvwxyzyxwvutsrqponmlkjihgfedcba");

	// 3 candle (first variety)
	lightstyle (3, "mmmmmaaaaammmmmaaaaaabcdefgabcdefg");

	// 4 fast strobe
	lightstyle (4, "mamamamamama");

	// 5 gentle pulse 1
	lightstyle (5, "jklmnopqrstuvwxyzyxwvutsrqponmlkj");

	// 6 flicker (second variety)
	lightstyle (6, "nmonqnmomnmomomno");

	// 7 candle (second variety)
	lightstyle (7, "mmmaaaabcdefgmmmmaaaammmaamm");

	// 8 candle (third variety)
	lightstyle (8, "mmmaaammmaaammmabcdefaaaammmmabcdefmmmaaaa");

	// 9 slow strobe (fourth variety)
	lightstyle (9, "aaaaaaaazzzzzzzz");

	// 10 fluorescent flicker
	lightstyle (10, "mmamammmmammamamaaamammma");

	// 11 slow pulse not fade to black
	lightstyle (11, "abcdefghijklmnopqrrqponmlkjihgfedcba");

	// styles 32-62 are assigned by the light program for switchable lights

	// 63 testing
	lightstyle (63, "a");
}

void() StartFrame =
{
	TagThink ();
}
