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

.vector jump_velocity;

#define JUMP_SOUND "weapons/grenade.wav"

static void(entity ent, vector org) SpawnJumpEffect =
{
	vector ofs;

	if ((extensions & EXT_PARTICLE))
	{
		ofs = '0 0 0';
		for (ofs_y = -16; ofs_y <= 16; ofs_y += 16)
			for (ofs_x = -16; ofs_x <= 16; ofs_x += 16)
				particle (org + ofs, '0 0 100', 0, 120);
	}
	else
	{
		WriteByte (MSG_MULTICAST, SVC_TEMPENTITY);
		WriteByte (MSG_MULTICAST, TE_TELEPORT);
		WriteCoord (MSG_MULTICAST, org_x);
		WriteCoord (MSG_MULTICAST, org_y);
		WriteCoord (MSG_MULTICAST, org_z);
		multicast (org, MULTICAST_PHS);
	}

	sound (ent, CHAN_AUTO, JUMP_SOUND, 1, ATTN_NORM);
}

static void() UseJumpPad =
{
	vector org, vel;
	float grav, spd;
	entity spot;

	if (self.target != "")
	{
		org = other.origin;
		org_z += other.mins_z;

		spot = SUB_FindRandomTarget (self.target);
		if (spot == world)
			return;

		spd = self.speed;
		vel = '0 0 0';

		SUB_CheckToss (org, spot.origin - '0 0 3', spd, other, vel);

		other.fly_sound = time + 0.7;
		other.jump_velocity = vel;
	}
	else
	{
		other.fly_sound = time;
		other.jump_velocity = other.velocity;

		if (self.speed != 0)
		{
			other.fly_sound = time + 0.7;
			other.jump_velocity = self.speed * self.movedir;

			if (self.solid == SOLID_TRIGGER && self.height == 0)
				// emulate push trigger speed quirk
				other.jump_velocity *= 10;
		}

		spd = self.speed;

		if (self.height != 0)
		{
			grav = cvar ("sv_gravity");

			if (other.gravity != 0)
				grav *= other.gravity;

			if (grav != 0)
			{
				spd = grav * sqrt (2 * self.height / grav);

				if (self.speed != 0)
					other.jump_velocity_z = spd;
				else
					other.jump_velocity_z = max (other.jump_velocity_z + spd, spd);
			}
		}
	}

	SpawnJumpEffect (other, self.pos1);
	if (self.enemy)
		self.enemy.nextthink = max (self.enemy.nextthink, time + 1);
}

void() trigger_jump_touch =
{
	if (!(other.flags & FL_CLIENT))
		return;
	if (other.health <= 0)
		return;
	UseJumpPad ();
}

float(entity jump) CheckJumpPad =
{
	entity oldself, oldother;

	if (!(self.flags & FL_ONGROUND))
		return false;
	if (jump == world)
		return false;
	if (jump.classname != "jump")
		return false;

	// ensure the player is mostly on the jump pad
	if (self.origin_x < jump.origin_x + jump.mins_x)
		return false;
	if (self.origin_y < jump.origin_y + jump.mins_y)
		return false;
	if (self.origin_x > jump.origin_x + jump.maxs_x)
		return false;
	if (self.origin_y > jump.origin_y + jump.maxs_y)
		return false;

	oldself = self;
	oldother = other;

	other = self;
	self = jump;

	UseJumpPad ();

	self = oldself;
	other = oldother;

	return true;
}

void() ApplyJumpVelocity =
{
	// maintain horizontal velocity to prevent clumsy players from killing it
	if (self.fly_sound > time)
		self.maxspeed = 0;

	if (self.jump_velocity == '0 0 0')
		return;

	if (self.jump_velocity_x != 0 || self.jump_velocity_y != 0)
	{
		self.velocity_x = self.jump_velocity_x;
		self.velocity_y = self.jump_velocity_y;
		self.jump_velocity_x = 0;
		self.jump_velocity_y = 0;
	}

	if (self.jump_velocity_z != 0)
	{
		self.velocity_z = self.jump_velocity_z;
		self.jump_velocity_z = 0;
	}

	self.flags &= ~FL_ONGROUND;
	self.prev_origin = self.origin;
	self.jump_flag = 0;
	self.step_flag = 0;
}

void() jump_think =
{
	vector org;

	if (!checkclient ())
	{
		self.nextthink = time + 1;
		return;
	}

	self.nextthink = time + 0.2;

	org = self.origin;
	org_x += 16 * crandom ();
	org_y += 16 * crandom ();
	particle (org, '0 0 5', 0, 12);
}

static void(entity jump) SpawnEvilJumpPadParticleSpawner =
{
	entity oldself;

	jump.pos1 = jump.origin + (jump.mins + jump.maxs) * 0.5;
	if (jump.solid != SOLID_TRIGGER)
		jump.pos1_z = jump.origin_z + jump.maxs_z + 8;

	if (!(extensions & EXT_PARTICLE))
		return;

	oldself = self;

	self = spawn ();

	if (self)
	{
		self.owner = jump;
		setorigin (self, jump.pos1);

		SpawnAmbient ("ambience/fanblow.wav", 0.5);

		self.think = jump_think;
		self.nextthink = time + 1;
	}

	jump.enemy = self;

	self = oldself;
}

static void(float touchable) InitJumpPad =
{
	if (self.speed <= 0)
	{
		if (self.target != "")
			objerror ("no speed");
		else if (self.height <= 0)
			objerror ("bruh");
	}

	precache_sound (JUMP_SOUND);

	if (self.angles == '0 0 0')
		self.angles = '0 360 0';

	if (touchable)
		self.touch = trigger_jump_touch;
	else
		self.classname = "jump";
}

void() trigger_jump =
{
	InitJumpPad (true);
	InitTrigger ();

	if (!(self.spawnflags & SILENT))
		SpawnEvilJumpPadParticleSpawner (self);
}

void() func_jump =
{
	InitJumpPad (false);
	SetMovedir ();
	self.movetype = MOVETYPE_PUSH;
	self.solid = SOLID_BSP;
	setmodel (self, self.model);

	if (!(self.spawnflags & SILENT))
		SpawnEvilJumpPadParticleSpawner (self);
}
