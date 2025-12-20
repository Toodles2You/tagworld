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

void() info_null =
{
	remove (self);
}

void() info_notnull = {}

float START_OFF = 1;

void() light_use =
{
	if (self.spawnflags & START_OFF)
	{
		lightstyle (self.style, "m");
		self.spawnflags = self.spawnflags - START_OFF;
	}
	else
	{
		lightstyle (self.style, "a");
		self.spawnflags = self.spawnflags + START_OFF;
	}
}

void() light =
{
	if (self.targetname == "")
	{
		remove (self);
		return;
	}

	if (self.style >= 32)
	{
		self.use = light_use;
		if (self.spawnflags & START_OFF)
			lightstyle (self.style, "a");
		else
			lightstyle (self.style, "m");
	}
}

void() light_torch_small_walltorch =
{
	vector org;

	precache_model ("progs/flame.mdl");
	precache_model ("progs/s_flame.spr");
	setmodel (self, "progs/flame.mdl");
	org = self.origin;
	makestatic (self);

	self = spawn ();
	self.origin = org;
	setmodel (self, "progs/s_flame.spr");
	makestatic (self);
}

void() barrel_regen =
{
	self.model = self.mdl; // restore original model
	self.solid = SOLID_BBOX; // allow it to be touched again
	self.health = self.max_health;
	// play respawn sound
	sound (self, CHAN_VOICE, "items/itembk2.wav", 1, ATTN_NORM);
	setorigin (self, self.origin);
}

void() barrel_explode =
{
	particle (self.origin, '0 0 0', 75, 255);

	WriteByte (MSG_BROADCAST, SVC_TEMPENTITY);
	WriteByte (MSG_BROADCAST, TE_EXPLOSION);
	WriteCoord (MSG_BROADCAST, self.origin_x);
	WriteCoord (MSG_BROADCAST, self.origin_y);
	WriteCoord (MSG_BROADCAST, self.origin_z + 32);

	self.model = "";
	self.solid = SOLID_NOT;

	self.nextthink = time + 20;
	self.think = barrel_regen;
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
	self.mdl = self.model;
	setsize (self, '-16 -16 0', '16 16 40');
	self.health = 20;
	self.max_health = self.health;
	self.th_die = barrel_explode;
	self.takedamage = DAMAGE_AIM;

	if (self.angles_y == 0)
		self.angles_y = 360 * random ();

	self.origin_z = self.origin_z + 2;
	oldz = self.origin_z;
	droptofloor (0, 0);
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
	self.mdl = self.model;
	setsize (self, '-16 -16 0', '16 16 32');
	self.health = 20;
	self.max_health = self.health;
	self.th_die = barrel_explode;
	self.takedamage = DAMAGE_AIM;

	if (self.angles_y == 0)
		self.angles_y = 360 * random ();

	self.origin_z = self.origin_z + 2;
	oldz = self.origin_z;
	droptofloor (0, 0);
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
	self.angles = '0 0 0';
	self.movetype = MOVETYPE_NONE;
	self.solid = SOLID_NOT;
	setmodel (self, self.model);
	makestatic (self);
}
