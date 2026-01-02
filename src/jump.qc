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

.vector jump_velocity;

#if 0
#define JUMP_SOUND "weapons/sgun1.wav"
#endif

float JUMP_AUTOMATIC = 1;

static void(entity ent, vector org, float h) SpawnJumpEffect =
{
	vector dir;

	if (extensions & 2)
	{
		dir = '0 0 0';
		dir_z = h;
		particle (org + '-8 -8 0', dir, 15, 80);
		particle (org + '-8 8 0', dir, 15, 80);
		particle (org + '8 8 0', dir, 15, 80);
		particle (org + '8 -8 0', dir, 15, 80);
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

#if 0
	sound (ent, CHAN_BODY, JUMP_SOUND, 1, ATTN_NORM);
#endif
}

static void() UseJumpPad =
{
	vector org;
	float grav, spd;

	if (self.solid == SOLID_TRIGGER || (self.spawnflags & JUMP_AUTOMATIC))
		other.fly_sound = time + 0.2;
	else
		other.fly_sound = time;

	other.jump_velocity = other.velocity;

	if (self.speed != 0)
	{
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

		if (grav > 0)
		{
			spd = grav * sqrt (2 * self.height / grav);

			if (self.speed != 0)
				other.jump_velocity_z = spd;
			else
				other.jump_velocity_z = max (other.jump_velocity_z + spd, spd);
		}
	}

	org = (self.absmin + self.absmax) * 0.5;
	org_z = other.origin_z + other.mins_z;
	SpawnJumpEffect (other, org, spd);
}

void() trigger_jump_touch =
{
	if (!(other.flags & FL_CLIENT))
		return;
	if (other.health <= 0)
		return;
	if (other.fly_sound > time)
		return;
	UseJumpPad ();
}

float(entity jump) CheckJumpPad =
{
	entity oldself, oldother;
	vector org;

	if (!(self.flags & FL_ONGROUND))
		return FALSE;
	if (jump == world)
		return FALSE;
	if (jump.classname != "jump")
		return FALSE;

	if (self.button2)
	{
		if (!(jump.spawnflags & JUMP_AUTOMATIC) && !(self.flags & FL_JUMPRELEASED))
			return FALSE;
	}
	else
	{
		if (!(jump.spawnflags & JUMP_AUTOMATIC))
			return FALSE;

		// ensure the player is mostly on the jump pad
#if 1
		org = (jump.absmin + jump.absmax) * 0.5;
		if (self.origin_x + self.maxs_x < org_x)
			return FALSE;
		if (self.origin_y + self.maxs_y < org_y)
			return FALSE;
		if (self.origin_x + self.mins_x > org_x)
			return FALSE;
		if (self.origin_y + self.mins_y > org_y)
			return FALSE;
#else
		if (self.origin_x < jump.origin_x + jump.mins_x)
			return FALSE;
		if (self.origin_y < jump.origin_y + jump.mins_y)
			return FALSE;
		if (self.origin_x > jump.origin_x + jump.maxs_x)
			return FALSE;
		if (self.origin_y > jump.origin_y + jump.maxs_y)
			return FALSE;
#endif
	}

	oldself = self;
	oldother = other;

	other = self;
	self = jump;

	UseJumpPad ();

	self = oldself;
	other = oldother;

	return TRUE;
}

float() ApplyJumpVelocity =
{
	if (self.jump_velocity == '0 0 0')
		return FALSE;

	if (self.jump_velocity_x != 0 || self.jump_velocity_y != 0)
	{
		self.velocity_x = self.jump_velocity_x;
		self.velocity_y = self.jump_velocity_y;

		// maintain horizontal velocity to prevent clumsy players from killing it
		if (self.fly_sound <= time)
		{
			self.jump_velocity_x = 0;
			self.jump_velocity_y = 0;
		}
	}

	if (self.jump_velocity_z != 0)
	{
		self.velocity_z = self.jump_velocity_z;
		self.jump_velocity_z = 0;
	}

	if ((self.flags & FL_ONGROUND))
		self.flags &= ~FL_JUMPRELEASED;

	self.flags &= ~FL_ONGROUND;

	return TRUE;
}

#if 0

static void(float touchable) InitJumpPad =
{
	if (self.height <= 0 && self.speed <= 0)
		objerror ("bruh");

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
	InitJumpPad (TRUE);
	InitTrigger ();
}

void() func_jump =
{
	InitJumpPad (FALSE);
	SetMovedir ();
	self.movetype = MOVETYPE_PUSH;
	self.solid = SOLID_BSP;
	setmodel (self, self.model);
}

#endif
