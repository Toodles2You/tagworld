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

entity damage_inflictor, damage_attacker;

.void(entity attacker, float damage) th_pain;
.void() th_die;

float(entity targ, entity inflictor) CanDamage =
{
	vector center;

	// check model center (explosion origin) to the player's view
	if ((targ.flags & FL_CLIENT))
	{
		center = inflictor.origin + (inflictor.mins + inflictor.maxs) * 0.5;
		traceline (center, targ.origin + targ.view_ofs, MOVE_NOMONSTERS, inflictor);
		if (trace_fraction == 1)
			return true;
		return false;
	}

	// bmodels need special checking because their origin is 0,0,0
	if (targ.movetype == MOVETYPE_PUSH)
	{
		center = 0.5 * (targ.absmin + targ.absmax);
		traceline (inflictor.origin, center, MOVE_NOMONSTERS, inflictor);
		if (trace_fraction == 1)
			return true;
		if (trace_ent == targ)
			return true;
		return false;
	}

	traceline (inflictor.origin, targ.origin, MOVE_NOMONSTERS, inflictor);
	if (trace_fraction == 1)
		return true;
	traceline (inflictor.origin, targ.origin + '15 15 0', MOVE_NOMONSTERS, inflictor);
	if (trace_fraction == 1)
		return true;
	traceline (inflictor.origin, targ.origin + '-15 -15 0', MOVE_NOMONSTERS, inflictor);
	if (trace_fraction == 1)
		return true;
	traceline (inflictor.origin, targ.origin + '-15 15 0', MOVE_NOMONSTERS, inflictor);
	if (trace_fraction == 1)
		return true;
	traceline (inflictor.origin, targ.origin + '15 -15 0', MOVE_NOMONSTERS, inflictor);
	if (trace_fraction == 1)
		return true;

	return false;
}

void(entity targ, entity inflictor, entity attacker) Killed =
{
	entity oldself, oldinflictor, oldattacker;

	oldself = self;

	self = targ;

	if (self.health > 0)
		self.health = 0;
	else if (self.health < -99)
		self.health = -99;

	// doors, triggers, etc
	if (self.movetype != MOVETYPE_PUSH && self.movetype != MOVETYPE_NONE)
	{
		if (self.flags & FL_MONSTER)
		{
#if 0
			self.enemy = attacker;
			self.oldenemy = world;
#endif

			killed_monsters++;
			WriteByte (MSG_MULTICAST, SVC_KILLEDMONSTER);
			multicast ('0 0 0', MULTICAST_ALL);

			if (killed_monsters > total_monsters)
			{
				total_monsters = killed_monsters;
				WriteByte (MSG_MULTICAST, SVC_UPDATESTATLONG);
				WriteByte (MSG_MULTICAST, STAT_TOTALMONSTERS);
				WriteLong (MSG_MULTICAST, total_monsters);
				multicast ('0 0 0', MULTICAST_ALL);
			}
		}

		ClientObituary (self, inflictor, attacker);

		self.takedamage = DAMAGE_NO;
		self.touch = nullptr;

		if (self.target != "")
		{
			activator = self.enemy;
			SUB_UseTargets ();
		}
	}

	// used by buttons and triggers to set activator for target firing
	oldinflictor = damage_inflictor;
	oldattacker = damage_attacker;

	damage_inflictor = inflictor;
	damage_attacker = attacker;

	self.th_die ();

	self = oldself;
	damage_inflictor = oldinflictor;
	damage_attacker = oldattacker;
}

static float(entity targ, entity inflictor, entity attacker, float damage) PlayerDamage =
{
	entity oldself, oldinflictor, oldattacker;
	float take, flinch;

	take = ceil (damage);

	// add to the damage total for clients, which will be sent as a single
	// message at the end of the frame
	targ.dmg_take += take;
	targ.dmg_inflictor = inflictor;

	if (targ.axhitme && TransferTag (targ, attacker))
		flinch = false;
	else
		flinch = true;

	// only a high damage attack can kill players
	if (targ.health <= take)
	{
		targ.health -= take;
		Killed (targ, inflictor, attacker);
		return true;
	}

	if (!flinch)
		return true;

	oldself = self;
	// used by buttons and triggers to set activator for target firing
	oldinflictor = damage_inflictor;
	oldattacker = damage_attacker;

	self = targ;
	damage_inflictor = inflictor;
	damage_attacker = attacker;

	if (self.th_pain)
		self.th_pain (attacker, take);

	self = oldself;
	damage_inflictor = oldinflictor;
	damage_attacker = oldattacker;

	return true;
}

/*
==============================================================================
T_Damage

The damage is coming from inflictor, but get mad at attacker
This should be the only function that ever reduces health.
==============================================================================
*/
float(entity targ, entity inflictor, entity attacker, float damage) T_Damage =
{
	vector yaw, dir;
	entity oldself, oldinflictor, oldattacker;
	float save, take, force;

	if (!targ.takedamage)
		return false;

	if (CanProcPowerup (targ, IT_SUIT) && inflictor != world &&
		inflictor.movetype != MOVETYPE_PUSH && inflictor.solid != SOLID_TRIGGER)
	{
		if ((attacker.flags & FL_CLIENT) && attacker == inflictor)
		{
			// use the player's attack vector for direction
			yaw = '0 0 0';
			yaw_y = attacker.v_angle_y;
			makevectors (yaw);
			dir = v_forward;
		}
		else if (inflictor.movetype == MOVETYPE_FLYMISSILE || inflictor.movetype == MOVETYPE_FLY)
			dir = normalize (inflictor.velocity);
		else
		{
			dir = targ.origin - (inflictor.absmin + inflictor.absmax) * 0.5;
			dir = normalize (dir);
		}

		yaw = '0 0 0';
		yaw_y = targ.v_angle_y;
		makevectors (yaw);

		// block attacks from the front
		if (crossproduct2 (dir, v_right) >= 0)
		{
			if ((targ.flags & FL_CLIENT))
			{
				targ.dmg_save += ceil (damage * 0.2);
				targ.dmg_inflictor = inflictor;
			}
			sound (targ, CHAN_ITEM, "items/protect3.wav", 1, ATTN_NORM);
			return false;
		}
	}

	if (targ.movetype == MOVETYPE_WALK && inflictor != world &&
		inflictor.movetype != MOVETYPE_PUSH && inflictor.solid != SOLID_TRIGGER)
	{
		if ((attacker.flags & FL_CLIENT) && attacker == inflictor)
		{
			// use the player's attack vector for direction
			makevectors (attacker.v_angle);
			dir = v_forward;
		}
		else if (inflictor.movetype == MOVETYPE_FLYMISSILE || inflictor.movetype == MOVETYPE_FLY)
			dir = normalize (inflictor.velocity);
		else
		{
			dir = targ.origin - (inflictor.absmin + inflictor.absmax) * 0.5;
			dir = normalize (dir);
		}

		if ((targ.flags & FL_CLIENT))
		{
			// extra force

			// todo: fixed values for now; thse stun players pretty sufficiently
			if (!targ.axhitme)
				force = 720;
			else if ((targ.flags & FL_ONGROUND))
				force = 640;
			else
				force = 0;
		}
		else
			force = damage * 8;

		targ.velocity += dir * force;
	}

	if ((targ.flags & FL_GODMODE) || CanProcPowerup (targ, IT_INVULNERABILITY))
	{
		if ((targ.flags & FL_CLIENT))
		{
			targ.dmg_save += ceil (damage);
			targ.dmg_inflictor = inflictor;
		}
		sound (targ, CHAN_ITEM, "items/protect3.wav", 1, ATTN_NORM);
		return false;
	}

	if ((targ.flags & FL_CLIENT))
		return PlayerDamage (targ, inflictor, attacker, damage);

	save = ceil (targ.armortype * damage);
	if (save > targ.armorvalue)
		save = targ.armorvalue;

	take = ceil (damage - save);

	targ.armorvalue -= save;
	if (targ.armorvalue <= 0)
	{
		targ.armorvalue = 0;
		targ.armortype = 0;
		targ.items &= ~(IT_ARMOR1 | IT_ARMOR2 | IT_ARMOR3);
	}

	targ.health -= take;

	if (targ.health <= 0)
	{
		Killed (targ, inflictor, attacker);
		return true;
	}

	oldself = self;
	// used by buttons and triggers to set activator for target firing
	oldinflictor = damage_inflictor;
	oldattacker = damage_attacker;

	self = targ;
	damage_inflictor = inflictor;
	damage_attacker = attacker;

	if (self.th_pain)
		self.th_pain (attacker, take);

	self = oldself;
	damage_inflictor = oldinflictor;
	damage_attacker = oldattacker;

	return true;
}

void(entity inflictor, entity attacker, float damage, entity ignore, float rj) T_RadiusDamage =
{
	float points;
	entity head;
	vector org;
	float radius;

	radius = damage + 40;
	head = nextent (world);

	while (head)
	{
		if (head.solid)
		{
			if (head != ignore)
			{
				if (head.takedamage)
				{
					org = head.origin + (head.mins + head.maxs) * 0.5;
					points = vlen (inflictor.origin - org);
					if (points <= radius)
					{
						points = 0.5 * points;
						if (points < 0)
							points = 0;
						points = damage - points;
						if (head == attacker)
							points *= rj;
						if (points > 0)
						{
							if (CanDamage (head, inflictor))
								T_Damage (head, inflictor, attacker, points);
						}
					}
				}
			}
		}
		head = nextent (head);
	}
}
