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

static void() W_AxeHitSound =
{
	if (random () < 0.5)
		sound (self, CHAN_WEAPON, "weapons/axhit1.wav", 1, ATTN_NORM);
	else
		sound (self, CHAN_WEAPON, "weapons/axhit2.wav", 1, ATTN_NORM);
}

static float(vector source, vector dir, entity forent) CheckDeflect =
{
	entity ent;
	float deflected;
	vector vel;

	deflected = 0;

	for (ent = findradius (source + dir * 64, 72); ent != world; ent = ent.chain)
	{
		// todo: make this more robust
		if (ent.classname != "missile")
			continue;

		SpawnGunshot (ent.origin);

		ent.owner = forent;

		// deflect towards the player's view
		traceline (source, source + dir * 8192, MOVE_LAGGED, ent);

		vel = normalize (trace_endpos - ent.origin) * 800;

		if (!SUB_CheckToss (ent.origin, trace_endpos, 800, ent, vel))
			ent.movetype = MOVETYPE_FLYMISSILE;

		ent.velocity = vel;
		ent.angles = normalize (ent.velocity);

		sound (ent, CHAN_AUTO, "weapons/bounce.wav", 1, ATTN_NORM);

		deflected++;
	}

	return deflected;
}

void() banana_slamma =
{
	vector dir, delta;

	// todo: find a way to register world in a way that plays well with bunny hopping
	self.enemy = world;

	if ((self.flags & FL_POWERATTACKFRAME))
		return;
	if ((self.flags & FL_ONGROUND) && self.groundentity == other)
		return;

	// ensure we're lunging towards the entity

	dir = normalize (self.velocity);

	delta = self.origin - other.origin;
	delta = normalize (delta);

	if (dir * delta < 0)
		return;

	self.touch = nullptr;
	self.enemy = other;
	self.think ();
}

float() W_FireAxe =
{
	vector source, dir, org, vel;
	entity hit;
	float success, damage;

	success = true;

	if (self.enemy != world)
	{
		hit = self.enemy;
		vel = normalize (self.velocity) * 64;
		vel_x = bound (self.mins_x, vel_x, self.maxs_x);
		vel_y = bound (self.mins_y, vel_y, self.maxs_y);
		vel_z = bound (self.mins_z, vel_y, self.maxs_z);
		org = self.origin + vel;
	}
	else
	{
		makevectors (self.v_angle);
		dir = v_forward;
		source = self.origin + self.view_ofs;

		if ((self.flags & (FL_POWERATTACK | FL_POWERATTACKFRAME)) != FL_POWERATTACK && CheckDeflect (source, dir, self))
			sound (self, CHAN_WEAPON, "player/axhit2.wav", 1, ATTN_NORM);

		traceline (source, source + dir * 64, MOVE_LAGGED, self);
		if (trace_fraction == 1)
		{
			if ((self.flags & (FL_AIM | FL_POWERATTACK)) == FL_AIM)
				tracecone (source, source + dir * 64, 0.5, MOVE_LAGGED, self);
			if (trace_fraction == 1)
				success = false;
		}
		hit = trace_ent;
		org = trace_endpos - dir * 4;
	}

	if (success)
	{
		if (hit != world)
			hit.axhitme = true;
		if ((self.flags & FL_POWERATTACK) && !IsRoundRunning ())
			damage = 100;
		else
			damage = 20;
		if (T_Damage (hit, self, self, damage))
		{
			W_AxeHitSound ();
			SpawnBlood (org, '0 0 0', damage);
		}
		else
		{ // hit wall
			sound (self, CHAN_WEAPON, "player/axhit2.wav", 1, ATTN_NORM);
			SpawnGunshot (org);
		}
		if (hit != world)
			hit.axhitme = false;

		self.flags &= ~FL_POWERATTACK;
		self.touch = nullptr;
		self.enemy = world;
	}
	else
	{
		if (!(self.flags & FL_POWERATTACKFRAME))
		{
			vel = self.velocity;
			vel_z = 0;
			if ((self.flags & FL_ONGROUND))
			{
				if (vlen (vel) <= 960)
				{
					self.flags &= ~FL_POWERATTACK;
					self.touch = nullptr;
				}
			}
			else if (vlen (vel) <= 320)
			{
				self.flags &= ~FL_POWERATTACK;
				self.touch = nullptr;
			}
		}
		self.enemy = world;
		if ((self.flags & FL_POWERATTACK))
			return true;
	}

	if (!(self.flags & FL_POWERATTACK))
		SUB_AttackFinished (0.3);

	return false;
}

float() W_ReadyAxePowerAttack =
{
	vector yaw, flat;
	float pitch;

	// update the power attack timer
	if (self.t_width >= 0)
	{
		self.t_width--;

		if (self.t_width == 0)
		{
			ClientFeedback (self, "misc/ready.wav");
			stuffcmd (self, "bf\n");
		}
	}

	if (!(self.flags & FL_ATTACKRELEASED))
	{
		self.attack_finished = 0;
		return true;
	}

	if (self.t_width <= 0)
	{
		// time for a power attack!

		yaw = self.v_angle;
		pitch = yaw_x;
		yaw_x = 0;
		makevectors (yaw);

		// lunge forward

		if (pitch > 45)
		{
			makevectors (self.v_angle);
			self.velocity += v_forward * 270;
		}
		else
		{
			flat = self.velocity;
			flat_z = 0;

			if ((self.flags & FL_ONGROUND) && (pitch <= -15 || vlen (flat) == 0))
			{
				self.velocity = v_forward * 545;
				self.velocity_z = 315;
			}
			else
			{
				if ((self.flags & FL_ONGROUND) && vlen (flat) < 240)
				{
					self.velocity_x = v_forward_x * 590;
					self.velocity_y = v_forward_y * 590;
				}
				else
					self.velocity += v_forward * 270;

				if ((self.flags & FL_ONGROUND))
					self.velocity_z += 270;
			}
		}

		sound (self, CHAN_WEAPON, "hknight/slash1.wav", 1, ATTN_NORM);

		self.flags |= (FL_POWERATTACK | FL_POWERATTACKFRAME);
		self.touch = banana_slamma;
		self.enemy = world;
		self.think ();
		// ^ retain the current frame's grounded flag for this
		if ((self.flags & FL_POWERATTACK))
			self.flags &= ~FL_ONGROUND;
	}
	else
		SUB_AttackFinished (self.t_width * 0.1);

	return false;
}

void() W_SwingAxe =
{
	float r;

	sound (self, CHAN_WEAPON, "weapons/ax1.wav", 1, ATTN_NORM);

	self.t_width = 5;
	self.attack_finished = 0;
	self.flags &= ~FL_POWERATTACK;
	self.touch = nullptr;
	self.enemy = world;

	r = random ();

	if (r < 0.45)
		player_axe1 ();
	else if (r < 0.9)
		player_axec1 ();
	else if (r < 0.95)
		player_axeb1 ();
	else
		player_axed1 ();
}
