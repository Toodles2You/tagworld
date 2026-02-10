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

float EXT_SUPPORTED = 1;
float EXT_PARTICLE = 2;

nosave float extensions;
nosave float developer;
nosave float cheats;

entity lastspawn;

.string wad;
.float worldtype;

void() main = {}

static void() CheckExtensions =
{
	extensions = 0;

	if (cvar ("pr_checkextension"))
	{
		extensions |= EXT_SUPPORTED;

		if (builtin_find ("particle"))
			extensions |= EXT_PARTICLE;
	}

	if (cvari ("developer"))
		developer = true;

	if (cvari ("maxclients") < 2 || infokey (world, "*cheats") == "ON")
		cheats = true;
}

static void() CommonPrecache =
{
	precache_sound ("weapons/r_exp3.wav"); // used in C code
	precache_sound ("weapons/sgun1.wav");
	precache_sound ("weapons/ric1.wav"); // used in C code
	precache_sound ("weapons/ric2.wav"); // used in C code
	precache_sound ("weapons/ric3.wav"); // used in C code
	precache_sound ("weapons/tink1.wav"); // used in C code
	precache_sound ("weapons/bounce.wav");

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
	precache_sound ("weapons/lock4.wav");
	precache_sound ("weapons/lhit.wav");
	precache_sound ("weapons/lstart.wav");
	precache_sound ("weapons/lmiss.wav");

	precache_sound ("player/gib.wav");
#if 0
	precache_sound ("player/udeath.wav");
#endif
	precache_sound ("player/tornoff2.wav");

#if 0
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
#endif

	precache_sound ("weapons/ax1.wav");
	precache_sound ("weapons/axhit1.wav");
	precache_sound ("weapons/axhit2.wav");
	precache_sound ("player/axhit1.wav");
	precache_sound ("player/axhit2.wav");
	precache_sound ("hknight/slash1.wav");
	precache_sound ("misc/ready.wav");

	precache_sound ("player/step1.wav");
	precache_sound ("player/step2.wav");
	precache_sound ("player/step3.wav");
	precache_sound ("player/step4.wav");

	precache_sound ("player/taunt.wav");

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
	precache_model ("progs/gib4.mdl");
	precache_model ("progs/gib5.mdl");
	precache_model ("progs/gib6.mdl");

	precache_model ("progs/s_explod.spr");

	precache_model ("progs/v_axe.mdl");
	precache_model ("progs/v_rock.mdl");
	precache_model ("progs/v_rock2.mdl");
	precache_model ("progs/v_light.mdl");
	precache_model ("progs/v_shield.mdl");

	precache_model ("progs/bolt.mdl"); // used in C code
	precache_model ("progs/bolt2.mdl"); // used in C code
	precache_model ("progs/bolt3.mdl"); // used in C code

	precache_model ("progs/missile.mdl");
	precache_model ("progs/s_tele.spr");
}

void() worldspawn =
{
	CheckExtensions ();

	lastspawn = world;

	if (self.gravity != 0)
		cvar_set ("sv_gravity", ftos (self.gravity));
	else if (mapname == "e1m8")
		cvar_set ("sv_gravity", "100");
	else
		cvar_set ("sv_gravity", "800");

	CommonPrecache ();
	InitLightStyles ();
	InitTag ();
}

void() StartFrame =
{
	IntermissionThink ();
	TagThink ();
}
