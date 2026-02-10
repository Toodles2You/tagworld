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

float LIGHT_OFF = 1;
float LIGHT_SILENT = 2;

float MISC_SOLID = 2;

entity newmis;

.float volume;

.float oldstyle;

// 'a' is total darkness, 'z' is maxbright.

static const string light_styles[] =
{
	"m",
	"mmnmmommommnonmmonqnmmo",
	"abcdefghijklmnopqrstuvwxyzyxwvutsrqponmlkjihgfedcba",
	"mmmmmaaaaammmmmaaaaaabcdefgabcdefg",
	"mamamamamama",
	"jklmnopqrstuvwxyzyxwvutsrqponmlkj",
	"nmonqnmomnmomomno",
	"mmmaaaabcdefgmmmmaaaammmaamm",
	"mmmaaammmaaammmabcdefaaaammmmabcdefmmmaaaa",
	"aaaaaaaazzzzzzzz",
	"mmamammmmammamamaaamammma",
	"abcdefghijklmnopqrrqponmlkjihgfedcba",
};

void() InitLightStyles =
{
	float i;

	// Setup light animation tables.

	for (i = 0; i < light_styles.length; i++)
		lightstyle (i, light_styles[i]);

	// styles 32-62 are assigned by the light program for switchable lights

	// 63 testing
	lightstyle (63, "a");
}

void() info_null =
{
	remove (self);
}

void() info_notnull = {}

void() misc_model =
{
	if (self.model == "")
		objerror ("no model");

	if ((self.spawnflags & MISC_SOLID))
		self.solid = SOLID_BBOX;

	precache_model (self.model);
	setmodel (self, self.model);

	if (!(self.spawnflags & MISC_SOLID))
		makestatic (self);
}

void() light_use =
{
	if ((self.spawnflags & LIGHT_OFF))
		lightstyle (self.style, light_styles[self.oldstyle]);
	else
		lightstyle (self.style, "a");
	self.spawnflags ^= LIGHT_OFF;
}

void() light_check =
{
	entity oldself;
	string tn;
	float s, os;

	tn = self.targetname;
	s = self.style;
	os = self.oldstyle;

	oldself = self;

	for (self = find (world, targetname, tn); self != world; self = find (self, targetname, tn))
	{
		if (self.style != s)
			continue;
		if (self.oldstyle == os)
		{
			// could throw a fit over mismatches but i'm feeling merciful today
			self.oldstyle = os;
#if 0
			dprint (self.classname);
			dprint (": Assigned style ");
			dprint (ftos (self.oldstyle));
			dprint ("\n");
#endif
		}

		if (self.think == light_check)
		{
			self.think = nullptr;
			self.nextthink = -1;
			self.spawnflags ^= LIGHT_OFF;
			self.use = light_use;
			self.use ();
		}
	}

	self = oldself;
}

static void() SetLightUse =
{
	if (self.style < 32)
		return;

	if (self.oldstyle != 0)
	{
		if (self.oldstyle >= light_styles.length || self.oldstyle < 0)
			objerror ("why are you like this");
		self.think = light_check;
		self.nextthink = time + 0.1;
		return;
	}

	self.spawnflags ^= LIGHT_OFF;
	self.use = light_use;
	self.use ();
}

void() light =
{
	if (self.targetname == "")
	{
		remove (self);
		return;
	}

	SetLightUse ();
}

void(string samp, float vol) SpawnAmbient =
{
	vector o;

	precache_sound (samp);

	o = self.origin + (self.mins + self.maxs) * 0.5;
	ambientsound (o, samp, vol, ATTN_STATIC);
}

void() light_fluoro =
{
	SetLightUse ();
	SpawnAmbient ("ambience/fl_hum1.wav", 0.5);
}

void() light_fluorospark =
{
	if (!self.style)
		self.style = 10;
	SpawnAmbient ("ambience/buzz1.wav", 0.5);
}

void() light_globe =
{
	precache_model ("progs/s_light.spr");
	setmodel (self, "progs/s_light.spr");
	makestatic (self);
}

static void() FireAmbient =
{
	if ((self.spawnflags & LIGHT_SILENT))
		return;
	SpawnAmbient ("ambience/fire1.wav", 0.5);
}

void() light_torch_small_walltorch =
{
	vector org;

	FireAmbient ();

	precache_model ("progs/flame.mdl");
	setmodel (self, "progs/flame.mdl");
	org = self.origin;
	makestatic (self);

	self = spawn ();
	self.origin = org;
	precache_model ("progs/s_flame.spr");
	setmodel (self, "progs/s_flame.spr");
	makestatic (self);
}

void() light_flame_small_yellow =
{
	FireAmbient ();

	precache_model ("progs/s_flame2.spr");
	setmodel (self, "progs/s_flame2.spr");
	makestatic (self);
}

void() light_flame_large_yellow =
{
	self.frame = 1;
	light_flame_small_yellow ();
}

void() light_flame_small_white =
{
	light_flame_small_yellow ();
}

void() misc_fireball =
{
	precache_model ("progs/lavaball.mdl");
	self.classname = "fireball";
	self.nextthink = time + (random () * 5);
	self.think = fire_fly;
	if (!self.speed)
		self.speed = 1000;
}

void() fire_fly =
{
	entity fireball;

	fireball = spawn ();
	fireball.solid = SOLID_TRIGGER;
	fireball.movetype = MOVETYPE_TOSS;
	fireball.velocity = '0 0 1000';
	fireball.velocity_x = (random () * 100) - 50;
	fireball.velocity_y = (random () * 100) - 50;
	fireball.velocity_z = self.speed + (random () * 200);
	fireball.classname = "fireball";
	setmodel (fireball, "progs/lavaball.mdl");
	setsize (fireball, '0 0 0', '0 0 0');
	setorigin (fireball, self.origin);
	fireball.nextthink = time + 5;
	fireball.think = SUB_Remove;
	fireball.touch = fire_touch;

	self.nextthink = time + (random () * 5) + 3;
	self.think = fire_fly;
}

void() fire_touch =
{
	T_Damage (other, self, self, 20);
	remove (self);
}

void() barrel_regen =
{
	self.model = self.mdl; // restore original model
	self.alpha = 0;
	self.solid = SOLID_BBOX; // allow it to be touched again
	self.health = self.max_health;
	// play respawn sound
	sound (self, CHAN_VOICE, "items/itembk2.wav", 1, ATTN_NORM);
	setorigin (self, self.origin);
}

void() barrel_explode =
{
	float rj;

	if (self.takedamage)
	{
		self.enemy = damage_attacker;

		if (damage_inflictor.classname == "misc_explobox" ||
			damage_inflictor.classname == "misc_explobox2" ||
			damage_inflictor.classname == "missile")
		{
			self.think = barrel_delay;
			self.nextthink = time + 0.3;
			self.takedamage = DAMAGE_NO;
			return;
		}
	}

	particle (self.origin, '0 0 0', 75, 255);

	WriteByte (MSG_MULTICAST, SVC_TEMPENTITY);
	WriteByte (MSG_MULTICAST, TE_EXPLOSION);
	WriteCoord (MSG_MULTICAST, self.origin_x);
	WriteCoord (MSG_MULTICAST, self.origin_y);
	WriteCoord (MSG_MULTICAST, self.origin_z + 32);
	multicast (self.origin + '0 0 32', MULTICAST_PHS);

	self.mdl = self.model;
#if 1
	self.alpha = 0.075;
#else
	self.model = "";
#endif
	self.solid = SOLID_NOT;

	// gib players that power attack explosives
	if (self.axhitme && (self.enemy.flags & FL_POWERATTACK))
		rj = 1;
	else
		rj = 0.5;

	T_RadiusDamage (self, self.enemy, 160, world, rj);

	self.enemy = world;

	self.nextthink = time + 20;
	self.think = barrel_regen;
}

void() barrel_delay =
{
	self.th_die ();
	self.takedamage = DAMAGE_AIM;
}

void() misc_explobox =
{
	float oldz;

	self.solid = SOLID_BBOX;
	self.movetype = MOVETYPE_NONE;
	// quake map compatibility
	self.origin += '16 16 0';
	precache_model ("progs/b_explob.mdl");
	setmodel (self, "progs/b_explob.mdl");
	setsize (self, '-16 -16 0', '16 16 40');
	self.health = 20;
	self.max_health = self.health;
	self.th_die = barrel_explode;
	self.takedamage = DAMAGE_AIM;
	self.enemy = world;

	if (self.angles_y == 0)
		self.angles_y = 360 * random ();

	self.origin_z += 2;
	oldz = self.origin_z;
	droptofloor ();
	if (oldz - self.origin_z > 250)
	{
		dprint ("item fell out of level at ");
		dprint (vtos (self.origin));
		dprint ("\n");
		remove (self);
	}
}

void() misc_explobox2 =
{
	float oldz;

	self.solid = SOLID_BBOX;
	self.movetype = MOVETYPE_NONE;
	// quake map compatibility
	self.origin += '16 16 0';
	precache_model2 ("progs/b_exbox2.mdl");
	setmodel (self, "progs/b_exbox2.mdl");
	setsize (self, '-16 -16 0', '16 16 32');
	self.health = 20;
	self.max_health = self.health;
	self.th_die = barrel_explode;
	self.takedamage = DAMAGE_AIM;
	self.enemy = world;

	if (self.angles_y == 0)
		self.angles_y = 360 * random ();

	self.origin_z += 2;
	oldz = self.origin_z;
	droptofloor ();
	if (oldz - self.origin_z > 250)
	{
		dprint ("item fell out of level at ");
		dprint (vtos (self.origin));
		dprint ("\n");
		remove (self);
	}
}

void() func_wall_use =
{ // change to alternate textures
	self.frame = 1 - self.frame;
}

void() func_wall =
{
	self.angles = '0 0 0';
	self.movetype = MOVETYPE_PUSH;
	self.solid = SOLID_BSP;
	self.use = func_wall_use;
	setmodel (self, self.model);
}

void() func_illusionary =
{
	func_wall ();

	self.solid = SOLID_NOT;

	if (self.targetname == "")
		makestatic (self);
}

void() func_episodegate = { remove (self); }
void() func_bossgate = { func_wall (); }

void() ambient_sound =
{
	if (self.noise == "")
		objerror ("no noise");

	if (!self.volume)
		self.volume = 1;

	SpawnAmbient (self.noise, self.volume);
}

void() ambient_suck_wind = { SpawnAmbient ("ambience/suck1.wav", 1); }
void() ambient_drone = { SpawnAmbient ("ambience/drone6.wav", 0.5); }
void() ambient_flouro_buzz = { SpawnAmbient ("ambience/buzz1.wav", 1); }
void() ambient_drip = { SpawnAmbient ("ambience/drip1.wav", 0.5); }
void() ambient_comp_hum = { SpawnAmbient ("ambience/comp1.wav", 1); }
void() ambient_thunder = { SpawnAmbient ("ambience/thunder1.wav", 0.5); }
void() ambient_light_buzz = { SpawnAmbient ("ambience/fl_hum1.wav", 0.5); }
void() ambient_swamp1 = { SpawnAmbient ("ambience/swamp1.wav", 0.5); }
void() ambient_swamp2 = { SpawnAmbient ("ambience/swamp2.wav", 0.5); }
