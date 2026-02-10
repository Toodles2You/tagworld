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

float ITEM_SUSPENDED = 4;
float ITEM_OFF = 8;
float ITEM_DORMANT = 2048;

.string mdl;

.float healamount, healtype;

static void(string s) PlayerGrievance =
{
	vector yaw, dir;

	if (self.attack_finished > time)
		return;
	// check player's facing direction
	yaw = '0 0 0';
	yaw_y = other.angles_y;
	makevectors (yaw);
	dir = self.origin - other.origin;
	dir_z = 0;
	dir = normalize (dir);
	if (v_forward * dir < 0)
	{
		self.attack_finished = time + 2;
		return;
	}
	if (self.enemy != other || (time - self.attack_finished) >= 1)
	{
		// see if they go away...
		self.enemy = other;
		self.attack_finished = time + 2;
		return;
	}
	// nope! tell them what for
	ClientCenterPrint (other, s);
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

static void() ReconcileGrievances =
{
	if (self.enemy != other)
		return;
	self.enemy = world;
	self.attack_finished = 0;
}

static float() MayTouchItem =
{
	if (!(other.flags & FL_CLIENT))
		return false;
	if (other.health <= 0)
		return false;
	if ((self.flags & FL_ONGROUND))
		// chicanery to prevent grabbing powerups atop pillars from below
		if ((other.origin_z + other.mins_z) < (self.origin_z + self.mins_z - 8))
			return false;
	return true;	
}

void() SUB_regen =
{
	if (self.solid == SOLID_TRIGGER)
		return;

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

	// play respawn sound
	if (self.model == "" || self.alpha)
		sound (self, CHAN_VOICE, "items/itembk2.wav", 1, ATTN_NORM);

	if (self.think == SUB_regen)
	{
		self.think = nullptr;
		self.nextthink = -1;
	}
	self.model = self.mdl; // restore original model
	self.alpha = 0;
	self.solid = SOLID_TRIGGER; // allow it to be touched again
	setorigin (self, self.origin);
}

static void() RegenerateDormantItem =
{
	if (!(self.spawnflags & ITEM_DORMANT))
		return;
	self.spawnflags &= ~ITEM_DORMANT;
	self.model = self.mdl;
	self.alpha = 0.075;
	self.nextthink = time + 30;
	self.think = SUB_regen;
	AnnouncePowerups (self.nextthink);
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
	else
	{
		self.nextthink = -1;
		self.think = nullptr;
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

void() RespawnItems =
{
	entity oldself;

	oldself = self;

	for (self = nextent (world); self != world; self = nextent (self))
	{
		if (!(self.flags & FL_ITEM))
			continue;
		if (!(self.items & (IT_ARTS | IT_WEAPONS)))
			continue;
		RespawnItem (-1, true);
	}

	self = oldself;
}

void() RegenerateDormantPowerups =
{
	entity oldself;

	oldself = self;

	// only regenerate if all powerups are dormant
	for (self = nextent (world); self != world; self = nextent (self))
	{
		if (!(self.flags & FL_ITEM))
			continue;
		if (!(self.items & (IT_ARTS | IT_WEAPONS)))
			continue;
		if (!(self.spawnflags & ITEM_DORMANT))
		{
#if 0
			dprint ("Cannot queue powerup wave due to ");
			dprint (self.classname);
			dprint ("\n");
#endif
			return;
		}
	}

#if 0
	dprint ("Powerup wave queued\n");
#endif

	for (self = nextent (world); self != world; self = nextent (self))
	{
		if (!(self.flags & FL_ITEM))
			continue;
		if (!(self.items & (IT_ARTS | IT_WEAPONS)))
			continue;
		RegenerateDormantItem ();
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

void() item_use =
{
	if ((self.spawnflags & ITEM_DORMANT))
		SUB_regen ();
	else
		RespawnItem (-1, true);
}

void() PlaceItem =
{
	float oldz;

	self.flags = FL_ITEM; // make extra wide
	self.solid = SOLID_TRIGGER;
	self.velocity = '0 0 0';
	self.use = item_use;

	if ((self.spawnflags & ITEM_SUSPENDED))
		self.movetype = MOVETYPE_FLY;
	else
	{
		self.movetype = MOVETYPE_TOSS;
		self.origin_z += 6;
		oldz = self.origin_z;
		if (!droptofloor ())
		{
			dprint ("Bonus item fell out of level at ");
			dprint (vtos (self.origin));
			dprint ("\n");
			remove (self);
			return;
		}
	}

	if ((self.spawnflags & ITEM_OFF))
	{
		self.spawnflags &= ~ITEM_OFF;
		self.use ();
	}
}

static void() StartItem =
{
	self.spawnflags &= ~ITEM_DORMANT;
	self.nextthink = time + 0.2; // items start after other solids
	self.think = PlaceItem;
}

void() item_touch =
{
	if (!MayTouchItem ())
		return;
	if ((other.items2 & self.items2) == self.items2)
	{
		HaveItem ();
		return;
	}

	ReconcileGrievances ();

	ClientItemPrint (other, PRINT_LOW, self.netname);

	sound (other, CHAN_ITEM, self.noise, 1, ATTN_NORM);
	stuffcmd (other, "bf\n");
	other.items2 |= self.items2;

	if (self.wait >= 0)
		RespawnItem (self.wait, false);
	else
		RespawnItem (-1, true);
}

void() item =
{
	if (!self.items)
		objerror ("no items");

	self.items2 = self.items;
	self.items = 0;

	if (self.model == "")
		self.model = "progs/s_robert.spr";
	if (self.noise == "")
		self.noise = "misc/runekey.wav";
	if (self.netname == "")
		self.netname = "Item";

	precache_model (self.model);
	precache_sound (self.noise);

	setmodel (self, self.model);
	self.touch = item_touch;
	setsize (self, '-16 -16 -24', '16 16 32');
	StartItem ();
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

	// quake map compatibility
	self.origin += '16 16 0';

	if ((self.spawnflags & H_ROTTEN))
	{
		precache_model ("progs/b_bh10.mdl");
		precache_sound ("items/r_item1.wav");
		setmodel (self, "progs/b_bh10.mdl");
		setsize (self, '-16 -16 0', '16 16 32');
		self.noise = "items/r_item1.wav";
		self.healamount = 15;
		self.healtype = 0;
	}
	else if ((self.spawnflags & H_MEGA))
	{
		precache_model ("progs/b_bh100.mdl");
		precache_sound ("items/r_item2.wav");
		setmodel (self, "progs/b_bh100.mdl");
		setsize (self, '-16 -16 0', '16 16 56');
		self.noise = "items/r_item2.wav";
		self.healamount = 100;
		self.healtype = 2;
	}
	else
	{
		precache_model ("progs/b_bh25.mdl");
		precache_sound ("items/health1.wav");
		setmodel (self, "progs/b_bh25.mdl");
		setsize (self, '-16 -16 0', '16 16 32');
		self.noise = "items/health1.wav";
		self.healamount = 25;
		self.healtype = 1;
	}
	if (self.angles_y == 0)
		self.angles_y = 360 * random ();
	StartItem ();
}

void() health_touch =
{
	float amount;
	string s;

	if (round_time <= 0)
		return;
	if (!MayTouchItem ())
		return;

	if ((self.spawnflags & H_ROTTEN))
		amount = 1;
	else if ((self.spawnflags & H_MEGA))
		amount = 10;
	else
		amount = 3;

	ModifyTagTime (other, -amount);

	sprint (other, PRINT_LOW, "You save ");
	s = ftos (amount);
	sprint (other, PRINT_LOW, s);
	sprint (other, PRINT_LOW, " second");
	if (fabs (amount) != 1)
		sprint (other, PRINT_LOW, "s");
	sprint (other, PRINT_LOW, " \n");

	sound (other, CHAN_ITEM, self.noise, 1, ATTN_NORM);

	stuffcmd (other, "bf\n");

	if ((self.spawnflags & H_MEGA))
		RespawnItem (20, false);
	else
		RespawnItem (10, false);
}

void() weapon_touch =
{
	entity oldself;

	if (!MayTouchItem ())
		return;
	if ((other.items & self.items & IT_WEAPONS))
	{
		HaveItem ();
		return;
	}
	if (IsPlayerTagged (other))
	{
		IllegalItem ();
		return;
	}

	ReconcileGrievances ();

	// only allow one powerup at a time
	RemovePowerups (other, true);
	RemoveWeapons (other, false);

	ClientItemPrint (other, PRINT_LOW, self.netname);

	sound (other, CHAN_ITEM, "weapons/pkup.wav", 1, ATTN_NORM);
	stuffcmd (other, "bf\n");
	other.items |= self.items;

	if ((self.items & IT_ROCKET_LAUNCHER))
		ClientCenterPrint (other, "Magic missiles!");
	if ((self.items & IT_LIGHTNING))
		ClientCenterPrint (other, "Teleportation rune!");

	if ((self.items & IT_ROCKETS))
		other.ammo_rockets = max (other.ammo_rockets, 3);
	if ((self.items & IT_CELLS))
		other.ammo_cells = max (other.ammo_cells, 1);

	oldself = self;
	self = other;

	W_SetWeapon (oldself.weapon);

	self = oldself;

	if (round_time <= 0)
		RespawnItem (0, false);
	else
		RespawnItem (-1, true);
}

void() weapon_rocketlauncher =
{
	precache_sound ("weapons/pkup.wav");
	precache_model ("progs/g_rock2.mdl");
	setmodel (self, "progs/g_rock2.mdl");
	self.items = (IT_ROCKET_LAUNCHER | IT_ROCKETS);
	self.weapon = IT_ROCKET_LAUNCHER;
	self.netname = "Fireball spell";
	self.touch = weapon_touch;
	setsize (self, '-16 -16 0', '16 16 56');
	StartItem ();
}

void() weapon_lightning =
{
	precache_sound ("weapons/pkup.wav");
	precache_model ("progs/g_light.mdl");
	setmodel (self, "progs/g_light.mdl");
	self.items = (IT_LIGHTNING | IT_CELLS);
	self.weapon = IT_LIGHTNING;
	self.netname = "Teleport spell";
	self.touch = weapon_touch;
	setsize (self, '-16 -16 0', '16 16 56');
	StartItem ();
}

void() key_touch =
{
	if (!MayTouchItem ())
		return;
	if ((other.items & self.items))
	{
		HaveItem ();
		return;
	}
	// only allow one powerup at a time
	if ((other.items & (IT_ARTS | IT_WEAPONS)))
	{
		IllegalItem ();
		return;
	}

	ReconcileGrievances ();

	ClientItemPrint (other, PRINT_LOW, self.netname);

	sound (other, CHAN_ITEM, self.noise, 1, ATTN_NORM);
	stuffcmd (other, "bf\n");
	other.items |= self.items;

	RespawnItem (0, false);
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

void() sigil_touch =
{
	if (!MayTouchItem ())
		return;
	if ((other.items2 & self.items2) == self.items2)
	{
		HaveItem ();
		return;
	}

	ReconcileGrievances ();

	ClientCenterPrint (other, "YOU'RE\nWINNER!");
	ClientItemPrint (other, PRINT_LOW, self.netname);

	sound (other, CHAN_ITEM, self.noise, 1, ATTN_NORM);
	stuffcmd (other, "bf\n");
	other.items2 |= self.items2;

	RespawnItem (0, false);
}

void() item_sigil =
{
	self.items2 = (self.spawnflags & ~SPAWNFLAG_APPEARANCE) << 5;
	self.spawnflags = (self.spawnflags & SPAWNFLAG_APPEARANCE) | ITEM_SUSPENDED;

	if (!self.items2)
		objerror ("no spawnflags");

	precache_sound ("misc/runekey.wav");
	self.noise = "misc/runekey.wav";

	if ((self.items2 & IT2_RUNE4))
	{
		precache_model ("progs/end4.mdl");
		setmodel (self, "progs/end4.mdl");
	}
	else if ((self.items2 & IT2_RUNE3))
	{
		precache_model ("progs/end3.mdl");
		setmodel (self, "progs/end3.mdl");
	}
	else if ((self.items2 & IT2_RUNE2))
	{
		precache_model ("progs/end2.mdl");
		setmodel (self, "progs/end2.mdl");
	}
	else
	{
		precache_model ("progs/end1.mdl");
		setmodel (self, "progs/end1.mdl");
	}

	self.netname = "Magic MacGuffin";

	self.touch = sigil_touch;
	setsize (self, '-16 -16 -24', '16 16 32');
	StartItem ();
}

void() powerup_touch =
{
	entity oldself;

	if (!MayTouchItem ())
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

	ReconcileGrievances ();

	// only allow one powerup at a time
	RemovePowerups (other, true);
	RemoveWeapons (other, true);

	ClientItemPrint (other, PRINT_LOW, self.netname);

	sound (other, CHAN_AUTO, self.noise, 1, ATTN_NORM);
	stuffcmd (other, "bf\n");
	other.items |= self.items;

	// do the apropriate action
	if ((self.items & IT_SUIT))
	{
		other.rad_time = 1;
		other.radsuit_finished =
			max (other.radsuit_finished, time) + 30;
		ClientCenterPrint (other, "Frontal defense!");

		oldself = self;
		self = other;

		W_SetWeapon (IT_SUIT);

		self = oldself;
	}
	if ((self.items & IT_INVULNERABILITY))
	{
		other.invincible_time = 1;
		other.invincible_finished =
			max (other.invincible_finished, time) + 30;
		ClientCenterPrint (other, "Protection!");
	}
	if ((self.items & IT_INVISIBILITY))
	{
		other.invisible_time = 1;
		other.invisible_finished =
			max (other.invisible_finished, time) + 30;
		ClientCenterPrint (other, "Invisibility...?");
	}
	if ((self.items & IT_QUAD))
	{
		other.super_time = 1;
		other.super_damage_finished =
			max (other.super_damage_finished, time) + 30;
		ClientCenterPrint (other, "Double jump!");
	}

	if (round_time <= 0)
		RespawnItem (0, false);
	else
		RespawnItem (-1, true);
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
