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

float ITEM_SUSPENDED = 4;
float ITEM_DORMANT = 2048;

.float healamount, healtype;

static void(string s) PlayerGrievance =
{
	if (self.attack_finished > time)
		return;
	if (self.enemy != other || (time - self.attack_finished) >= 1)
	{
		// see if they go away...
		self.enemy = other;
		self.attack_finished = time + 2;
		return;
	}
	// nope! tell them what for
	centerprint (other, s);
	self.attack_finished = time + 2;
}

static void() IllegalItem =
{
	PlayerGrievance ("You cannot use that right now...");
}

static void() HaveItem =
{
	PlayerGrievance ("You already possess that item...");
}

static void() SuperfluousItem =
{
	PlayerGrievance ("You do not need that right now...");
}

static void() RegenerateItem =
{
	float snd;

	if ((self.spawnflags & ITEM_DORMANT))
		// only play dormant respawn sound for powerups to prevent sound spam
		snd = (self.items & IT_INVENTORY) != 0;
	else
		snd = self.nextthink != -1;

	self.spawnflags &= ~ITEM_DORMANT;

	// don't regenerate too soon; SUB_regen will call this later
	if (self.nextthink > time)
	{
		self.model = self.mdl;
		self.alpha = 0.075;
#if 0
		dprint (self.classname);
		dprint (": Regenerating in ");
		dprint (ftos (self.nextthink - time));
		dprint (" seconds\n");
#endif
		return;
	}

	self.model = self.mdl; // restore original model
	self.alpha = 0;
	self.solid = SOLID_TRIGGER; // allow it to be touched again
	// play respawn sound
	if (snd)
		sound (self, CHAN_VOICE, "items/itembk2.wav", 1, ATTN_NORM);
	setorigin (self, self.origin);
}

void() SUB_regen =
{
	if ((self.spawnflags & ITEM_DORMANT))
	{
#if 0
		dprint (self.classname);
		dprint (": Regenerating on activation\n");
#endif
		return;
	}

	RegenerateItem ();
}

static void(float t, float dormant) RespawnItem =
{
	self.mdl = self.model; // so it can be restored on respawn

	if (t != 0 || dormant)
	{
		// disable the item if it doesn't stay active or goes dormant

		if (dormant)
		{
			self.spawnflags |= ITEM_DORMANT;
			self.model = "";
		}
		else
		{
			self.spawnflags &= ~ITEM_DORMANT;
#if 1
			self.model = self.mdl;
			self.alpha = 0.075;
#else
			self.model = "";
#endif
		}

		self.solid = SOLID_NOT;
	}

	if (t >= 0)
	{
		// set think if the item respawns
		self.nextthink = time + t;
		self.think = SUB_regen;
	}

	activator = other;
	SUB_UseTargets ();

	// think now if the item immediately respawns
	if (t == 0)
	{
		self.nextthink = -1;
		self.think ();
	}
}

void(string cls) RegenerateDormantItem =
{
	entity oldself;

	oldself = self;

	for (self = find (world, classname, cls); self != world; self = find (self, classname, cls))
		if ((self.spawnflags & ITEM_DORMANT))
			RegenerateItem ();

	self = oldself;
}

void() RegenerateDormantItems =
{
	entity oldself;

	oldself = self;

	for (self = nextent (world); self != world; self = nextent (self))
	{
		if (!(self.flags & FL_ITEM))
			continue;
		if (!(self.spawnflags & ITEM_DORMANT))
			continue;
		RegenerateItem ();
	}

	self = oldself;
}

void() noclass =
{
	dprint ("noclass spawned at");
	dprint (vtos (self.origin));
	dprint ("\n");
	remove (self);
}

void() PlaceItem =
{
	float oldz;

	self.flags = FL_ITEM; // make extra wide
	self.solid = SOLID_TRIGGER;
	self.velocity = '0 0 0';

	// delay spawns until a round starts
	if (!(self.items & IT_ARTS))
		RespawnItem (-1, TRUE);

	if ((self.spawnflags & ITEM_SUSPENDED))
		self.movetype = MOVETYPE_NONE;
	else
	{
		self.movetype = MOVETYPE_TOSS;
		self.origin_z += 6;
		oldz = self.origin_z;
		if (!droptofloor (0, 0))
		{
			dprint ("Bonus item fell out of level at ");
			dprint (vtos (self.origin));
			dprint ("\n");
			remove (self);
			return;
		}
	}
}

static void() StartItem =
{
	self.spawnflags &= ~ITEM_DORMANT;
	self.nextthink = time + 0.2; // items start after other solids
	self.think = PlaceItem;
}

// T_Heal: add health to an entity, limiting health to max_health
// "ignore" will ignore max_health limit
float(entity e, float healamount, float ignore) T_Heal =
{
	if (e.health <= 0)
		return 0;
	if ((!ignore) && (e.health >= e.max_health))
		return 0;
	healamount = ceil (healamount);

	e.health = e.health + healamount;
	if ((!ignore) && (e.health >= e.max_health))
		e.health = e.max_health;

	if (e.health > 250)
		e.health = 250;
	return 1;
}

float H_ROTTEN = 1;
float H_MEGA = 2;

void() item_health =
{
	self.touch = health_touch;

	if (self.spawnflags & H_ROTTEN)
	{
		precache_model ("progs/b_bh10.mdl");
		precache_sound ("items/r_item1.wav");
		setmodel (self, "progs/b_bh10.mdl");
		self.noise = "items/r_item1.wav";
		self.healamount = 1;
		self.healtype = 0;
	}
	else if (self.spawnflags & H_MEGA)
	{
		precache_model ("progs/b_bh100.mdl");
		precache_sound ("items/r_item2.wav");
		setmodel (self, "progs/b_bh100.mdl");
		self.noise = "items/r_item2.wav";
		self.healamount = 10;
		self.healtype = 2;
	}
	else
	{
		precache_model ("progs/b_bh25.mdl");
		precache_sound ("items/health1.wav");
		setmodel (self, "progs/b_bh25.mdl");
		self.noise = "items/health1.wav";
		self.healamount = 3;
		self.healtype = 1;
	}
	// quake map compatibility
	self.origin += '16 16 0';
	setsize (self, '-16 -16 0', '16 16 56');
	if (self.angles_y == 0)
		self.angles_y = 360 * random ();
	StartItem ();
}

void() health_touch =
{
	string s;

	if (round_time <= 0)
		return;
	if (!(other.flags & FL_CLIENT))
		return;
	if (other.health <= 0)
		return;

	ModifyTagTime (other, -self.healamount);

	sprint (other, PRINT_LOW, "You save ");
	s = ftos (self.healamount);
	sprint (other, PRINT_LOW, s);
	sprint (other, PRINT_LOW, " second");
	if (self.healamount != 1)
		sprint (other, PRINT_LOW, "s");
	sprint (other, PRINT_LOW, " \n");

	sound (other, CHAN_ITEM, self.noise, 1, ATTN_NORM);

	stuffcmd (other, "bf\n");

	RespawnItem (20, FALSE);
}

void() key_touch =
{
	if (round_time <= 0)
		return;
	if (!(other.flags & FL_CLIENT))
		return;
	if (other.health <= 0)
		return;
	if ((other.items & self.items))
	{
		HaveItem ();
		return;
	}
	// only allow one powerup at a time
	if ((other.items & IT_ARTS))
	{
		IllegalItem ();
		return;
	}

	sprint (other, PRINT_LOW, "You got the ");
	sprint (other, PRINT_LOW, self.netname);
	sprint (other, PRINT_LOW, "\n");

	sound (other, CHAN_ITEM, self.noise, 1, ATTN_NORM);
	stuffcmd (other, "bf\n");
	other.items |= self.items;

	RespawnItem (0, FALSE);
}

void() key_setsounds =
{
	if (world.worldtype == 0)
	{
		precache_sound ("misc/medkey.wav");
		self.noise = "misc/medkey.wav";
	}
	else if (world.worldtype == 1)
	{
		precache_sound ("misc/runekey.wav");
		self.noise = "misc/runekey.wav";
	}
	else if (world.worldtype == 2)
	{
		precache_sound ("misc/basekey.wav");
		self.noise = "misc/basekey.wav";
	}
}

void() item_key1 =
{
	if (world.worldtype == 0)
	{
		precache_model ("progs/w_s_key.mdl");
		setmodel (self, "progs/w_s_key.mdl");
		self.netname = "silver key";
	}
	else if (world.worldtype == 1)
	{
		precache_model ("progs/m_s_key.mdl");
		setmodel (self, "progs/m_s_key.mdl");
		self.netname = "silver runekey";
	}
	else if (world.worldtype == 2)
	{
		precache_model ("progs/b_s_key.mdl");
		setmodel (self, "progs/b_s_key.mdl");
		self.netname = "silver keycard";
	}
	key_setsounds ();
	self.touch = key_touch;
	self.items = IT_KEY1;
	setsize (self, '-16 -16 -24', '16 16 32');
	StartItem ();
}

void() item_key2 =
{
	if (world.worldtype == 0)
	{
		precache_model ("progs/w_g_key.mdl");
		setmodel (self, "progs/w_g_key.mdl");
		self.netname = "gold key";
	}
	else if (world.worldtype == 1)
	{
		precache_model ("progs/m_g_key.mdl");
		setmodel (self, "progs/m_g_key.mdl");
		self.netname = "gold runekey";
	}
	else if (world.worldtype == 2)
	{
		precache_model ("progs/b_g_key.mdl");
		setmodel (self, "progs/b_g_key.mdl");
		self.netname = "gold keycard";
	}
	key_setsounds ();
	self.touch = key_touch;
	self.items = IT_KEY2;
	setsize (self, '-16 -16 -24', '16 16 32');
	StartItem ();
}

void() powerup_touch =
{
	if (!(other.flags & FL_CLIENT))
		return;
	if (other.health <= 0)
		return;
	if ((other.items & self.items))
	{
		HaveItem ();
		return;
	}
	if (IsPlayerTagged (other))
	{
		IllegalItem ();
		return;
	}

	// only allow one powerup at a time
	RemovePowerups (other, TRUE);

	sprint (other, PRINT_LOW, "You got the ");
	sprint (other, PRINT_LOW, self.netname);
	sprint (other, PRINT_LOW, "\n");

	sound (other, CHAN_AUTO, self.noise, 1, ATTN_NORM);
	stuffcmd (other, "bf\n");
	other.items |= self.items;

	// do the apropriate action
	if ((self.items & IT_SUIT))
	{
		other.rad_time = 1;
		other.radsuit_finished =
			max (other.radsuit_finished, time) + 30;
		// todo: i don't know how to better phrase this in a brief manner
		centerprint (other, "You employ a frontal defense!");
	}
	if ((self.items & IT_INVULNERABILITY))
	{
		other.invincible_time = 1;
		other.invincible_finished =
			max (other.invincible_finished, time) + 30;
		centerprint (other, "You are immune to all attacks!");
	}
	if ((self.items & IT_INVISIBILITY))
	{
		other.invisible_time = 1;
		other.invisible_finished =
			max (other.invisible_finished, time) + 30;
		centerprint (other, "You are invisible... mostly!");
	}
	if ((self.items & IT_QUAD))
	{
		other.super_time = 1;
		other.super_damage_finished =
			max (other.super_damage_finished, time) + 30;
		centerprint (other, "You can double jump!");
	}

	if (round_time <= 0)
		RespawnItem (0, FALSE);
	else
		RespawnItem (60, TRUE);
}

void() item_artifact_invulnerability =
{
	self.touch = powerup_touch;

	precache_model ("progs/invulner.mdl");
	precache_sound ("items/protect.wav");
	self.noise = "items/protect.wav";
	setmodel (self, "progs/invulner.mdl");
	self.netname = "Protection";
	self.items = IT_INVULNERABILITY;
	setsize (self, '-16 -16 -24', '16 16 32');
	StartItem ();
}

void() item_artifact_envirosuit =
{
	self.touch = powerup_touch;

	precache_model ("progs/suit.mdl");
	precache_sound ("items/suit.wav");
	self.noise = "items/suit.wav";
	setmodel (self, "progs/suit.mdl");
	self.netname = "Shield";
	self.items = IT_SUIT;
	setsize (self, '-16 -16 -24', '16 16 32');
	StartItem ();
}

void() item_artifact_invisibility =
{
	self.touch = powerup_touch;

	precache_model ("progs/invisibl.mdl");
	precache_sound ("items/inv1.wav");
	self.noise = "items/inv1.wav";
	setmodel (self, "progs/invisibl.mdl");
	self.netname = "Ring of Invisibility";
	self.items = IT_INVISIBILITY;
	setsize (self, '-16 -16 -24', '16 16 32');
	StartItem ();
}

void() item_artifact_super_damage =
{
	self.touch = powerup_touch;

	precache_model ("progs/quaddama.mdl");
	precache_sound ("items/damage.wav");
	self.noise = "items/damage.wav";
	setmodel (self, "progs/quaddama.mdl");
	self.netname = "Rune of Haste";
	self.items = IT_QUAD;
	setsize (self, '-16 -16 -24', '16 16 32');
	StartItem ();
}

void() DropBackpack = {}
