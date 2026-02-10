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

static float(entity ent) ChaosTeleport =
{
	entity spot;

	if (!(ent.flags & FL_CLIENT))
		return false;
	if (ent.health <= 0)
		return false;

	spot = SelectRandomSpawnPoint ("info_player_deathmatch");

	if (spot == world)
		spot = find (world, classname, "info_player_start");

	if (spot == world)
		return false;

	// put a tfog where the player was
	spawn_tfog (ent.origin);

	ent.origin = spot.origin + '0 0 1';
	ent.angles = spot.angles;
	ent.fixangle = true;

	ent.velocity = '0 0 0';

	ent.flags &= ~FL_ONGROUND;

	makevectors (ent.angles);
	spawn_tfog (ent.origin + v_forward * 20);

	spawn_tdeath (ent.origin, ent);

	return true;
}

void() chaos_think =
{
	if (self.enemy != world)
		remove (self.enemy);
	remove (self);
}

void() chaos_touch =
{
	if (self.attack_finished > time)
		return;
	self.attack_finished = time + 0.1;

	// todo: check on ground in a way that works with bunny hopping

	// ensure they're standing on the rune
	if (other.origin_z + other.mins_z < self.origin_z + self.mins_z)
		return;

	traceline (other.origin + other.view_ofs, self.origin + '0 0 1', MOVE_NOMONSTERS, other);
	if (trace_fraction != 1)
		return;

	if (ChaosTeleport (other))
		chaos_think ();
}

static entity(vector org, vector normal, float yaw, entity forent) SpawnChaosRuneSprite =
{
	entity ent;

	// this is purely visual and exists to avoid hitbox shenanigans

	ent = spawn ();
	ent.classname = "chaos";
	ent.owner = forent;
	ent.origin = org + normal * 0.2;
	setmodel (ent, "progs/s_tele.spr");
	ent.alpha = 0.5;

	if (fabs (normal_z) == 1)
	{
		if (normal_z > 0)
			ent.angles_x = 90;
		else
			ent.angles_x = 270;
		ent.angles_y = yaw;
	}
	else
	{
		normal = -normal;
		normal_z = -normal_z;
		ent.angles = vectoangles (normal);
	}

	ent.think = SUB_Remove;
	ent.nextthink = time + forent.nextthink;

	return ent;
}

static entity(vector org, vector normal, float yaw) SpawnChaosRune =
{
	entity ent;
	vector mins;

	ent = spawn ();
	ent.classname = "chaos";
	ent.origin = org;
	ent.solid = SOLID_TRIGGER;
	ent.touch = chaos_touch;
	mins = '-32 -32 0';
	mins_z = -24 * normal_z;
	setsize (ent, mins, '32 32 8');

	ent.think = chaos_think;
	ent.air_finished = time;
	if (!IsRoundRunning ())
		ent.nextthink = time + 3;
	else
		ent.nextthink = time + 30;

	ent.enemy = SpawnChaosRuneSprite (org, normal, yaw, ent);

	return ent;
}

void() W_FireLightning =
{
	vector org, pos, normal;
	entity ent;
	float success;

	if (self.weapon != IT_LIGHTNING)
	{
		PlayerRun ();
		return;
	}

	if (self.t_width > 0)
	{
		self.t_width--;
		return;
	}

	MakeAimVectors (self.v_angle, 1);

	org = self.origin + self.view_ofs;

	traceline (org, org + v_forward * 2048, MOVE_NORMAL, self);

	ent = trace_ent;
	pos = trace_endpos;
	normal = trace_plane_normal;
	success = false;

	if (ChaosTeleport (ent))
	{
		success = true;

		fx_trail (self.origin, pos, 15);
	}
	else if (SUB_TouchingEntity (pos + normal * 30, self))
	{
		if (ChaosTeleport (self))
			success = true;
	}
	else
	{
		if (normal_z <= 0.7)
		{
			if (normal_z != -1)
			{
				traceline (pos + normal, pos + normal * 15, MOVE_NOMONSTERS, self);

				pos = trace_endpos;
			}

			traceline (pos, pos + '0 0 -60', MOVE_NOMONSTERS, self);

			ent = trace_ent;
			pos = trace_endpos;
			normal = trace_plane_normal;
		}

		if (SUB_IsValidSurface (pos, normal, 12, self))
		{
			ent = SpawnChaosRune (pos, normal, self.angles_y);

			if (ent != world)
			{
				success = true;

				if (ent.enemy != world)
					ent = ent.enemy;

				fx_trail (self.origin, ent.origin, 15);

				WriteByte (MSG_MULTICAST, SVC_TEMPENTITY);
				WriteByte (MSG_MULTICAST, TE_TELEPORT);
				WriteCoord (MSG_MULTICAST, ent.origin_x);
				WriteCoord (MSG_MULTICAST, ent.origin_y);
				WriteCoord (MSG_MULTICAST, ent.origin_z);
				multicast (ent.origin, MULTICAST_PHS);
			}
		}
	}

	self.effects &= ~EF_DIMLIGHT;

	SUB_AttackFinished (0.7);
	PlayerRun ();

	if (success)
	{
		sound (self, CHAN_WEAPON, "weapons/lhit.wav", 1, ATTN_NORM);

		if (self.ammo_cells <= 0)
		{
			self.items &= ~(IT_LIGHTNING | IT_CELLS);
			self.ammo_cells = 0;

			W_SelectBestWeapon ();
		}
	}
	else
		sound (self, CHAN_WEAPON, "weapons/lmiss.wav", 1, ATTN_NORM);
}

void() W_StartLightning =
{
	self.ammo_cells--;

	sound (self, CHAN_WEAPON, "weapons/lstart.wav", 1, ATTN_NORM);

	self.t_width = 10;
	self.attack_finished = 0;

	player_light1 ();
}
