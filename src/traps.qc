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

float SPAWNFLAG_SUPERSPIKE = 1;
float SPAWNFLAG_LASER = 2;

static vector() wall_velocity =
{
	vector vel;

	vel = normalize (self.velocity);
	vel = vel + v_up * (random () - 0.5) + v_right * (random () - 0.5);
	vel = normalize (vel);
	vel = vel + 2 * trace_plane_normal;
	vel = vel * 200;

	return vel;
}

static void(float damage) spawn_touchblood =
{
	vector vel;

	vel = wall_velocity () * 0.2;
	SpawnBlood (self.origin + vel * 0.01, vel, damage);
}

void() spike_touch =
{
	float damage;

	if (pointcontents (self.origin) == CONTENT_SKY)
	{
		remove (self);
		return;
	}

	if (self.model == "progs/s_spike.mdl")
		damage = 18;
	else
		damage = 9;

	// hit something that bleeds
	if (T_Damage (other, self, self.owner, damage))
		spawn_touchblood (damage);
	else
	{
		WriteByte (MSG_MULTICAST, SVC_TEMPENTITY);
		if (damage == 18)
			WriteByte (MSG_MULTICAST, TE_SUPERSPIKE);
		else
			WriteByte (MSG_MULTICAST, TE_SPIKE);
		WriteCoord (MSG_MULTICAST, self.origin_x);
		WriteCoord (MSG_MULTICAST, self.origin_y);
		WriteCoord (MSG_MULTICAST, self.origin_z);
		multicast (self.origin, MULTICAST_PHS);
	}

	remove (self);
}

static void(vector org, vector dir, float super) launch_spike =
{
	newmis = spawn ();
	newmis.owner = self;
	newmis.movetype = MOVETYPE_FLYMISSILE;
	newmis.solid = SOLID_BBOX;

	newmis.angles = vectoangles (dir);

	newmis.touch = spike_touch;
	newmis.classname = "spike";
	newmis.think = SUB_Remove;
	newmis.nextthink = time + 6;
	if (super)
		setmodel (newmis, "progs/s_spike.mdl");
	else
		setmodel (newmis, "progs/spike.mdl");
	setsize (newmis, '0 0 0', '0 0 0');
	setorigin (newmis, org);

	newmis.velocity = dir * 1000;
}

void() Laser_Touch =
{
	vector org;

	if (pointcontents (self.origin) == CONTENT_SKY)
	{
		remove (self);
		return;
	}

	sound (self, CHAN_WEAPON, "enforcer/enfstop.wav", 1, ATTN_STATIC);

	org = self.origin - 8 * normalize (self.velocity);

	if (T_Damage (other, self, self.owner, 15))
		SpawnBlood (org, self.velocity * 0.2, 15);
	else
	{
		if ((extensions & EXT_PARTICLE))
			particle (org, '0 0 0', 239, 100);
		else
		{
			WriteByte (MSG_MULTICAST, SVC_TEMPENTITY);
			WriteByte (MSG_MULTICAST, TE_GUNSHOT);
			WriteByte (MSG_MULTICAST, 5);
			WriteCoord (MSG_MULTICAST, org_x);
			WriteCoord (MSG_MULTICAST, org_y);
			WriteCoord (MSG_MULTICAST, org_z);
			multicast (org, MULTICAST_PVS);
		}
	}

	remove (self);
}

static void(vector org, vector vec) LaunchLaser =
{
	vec = normalize (vec);

	newmis = spawn ();
	newmis.owner = self;
	newmis.movetype = MOVETYPE_FLY;
	newmis.solid = SOLID_BBOX;
	newmis.effects = EF_DIMLIGHT;

	setmodel (newmis, "progs/laser.mdl");
	setsize (newmis, '0 0 0', '0 0 0');

	setorigin (newmis, org);

	newmis.velocity = vec * 600;
	newmis.angles = vectoangles (newmis.velocity);

	newmis.nextthink = time + 5;
	newmis.think = SUB_Remove;
	newmis.touch = Laser_Touch;
}

void() spikeshooter_use =
{
	if ((self.spawnflags & SPAWNFLAG_LASER))
	{
		sound (self, CHAN_VOICE, "enforcer/enfire.wav", 1, ATTN_NORM);
		LaunchLaser (self.origin, self.movedir);
	}
	else
	{
		if ((self.spawnflags & SPAWNFLAG_SUPERSPIKE))
			sound (self, CHAN_VOICE, "weapons/spike2.wav", 1, ATTN_NORM);
		else
			sound (self, CHAN_VOICE, "weapons/rocket1i.wav", 1, ATTN_NORM);
		launch_spike (self.origin, self.movedir, (self.spawnflags & SPAWNFLAG_SUPERSPIKE) != 0);
		newmis.velocity = self.movedir * 500;
	}
}

void() trap_spikeshooter =
{
	SetMovedir ();
	self.use = spikeshooter_use;
	if ((self.spawnflags & SPAWNFLAG_LASER))
	{
		precache_model ("progs/laser.mdl");
		precache_sound ("enforcer/enfire.wav");
		precache_sound ("enforcer/enfstop.wav");
	}
	else if ((self.spawnflags & SPAWNFLAG_SUPERSPIKE))
	{
		precache_model ("progs/s_spike.mdl");
		precache_sound ("weapons/spike2.wav");
	}
	else
	{
		precache_model ("progs/spike.mdl");
		precache_sound ("weapons/rocket1i.wav");
	}
}

void() shooter_think =
{
	spikeshooter_use ();
	self.nextthink = time + self.wait;
	newmis.velocity = self.movedir * 500;
}

void() trap_shooter =
{
	trap_spikeshooter ();

	if (self.wait == 0)
		self.wait = 1;
	self.nextthink = self.nextthink + self.wait + self.ltime;
	self.think = shooter_think;
}
