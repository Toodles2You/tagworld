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

entity activator;

.string killtarget;
.float delay;

.float dmg;

.void() think1;
.vector finaldest, finalangle;

.float lip;
.float state;
.vector pos1, pos2;
.float height;

// chicanery required for inconsistent behavior of random between engines
float(float mn, float mx) randomi =
{
	float x;
	x = mn + random () * (mx - mn + 0.03125);
	x = min (x, mx);
	x = rint (x);
	return x;
}

float(string name) cvari =
{
	return floor (cvar (name));
}

entity(string cls) SUB_FindRandomEntity =
{
	float count;
	entity spot;

	count = 0;

	for (spot = find (world, classname, cls); spot != world; spot = find (spot, classname, cls))
		count++;

	count = randomi (0, count - 1);

	for (spot = find (world, classname, cls); spot != world; spot = find (spot, classname, cls))
	{
		if (count == 0)
			return spot;
		count--;
	}

	return world;
}

entity(string t) SUB_FindRandomTarget =
{
	float count;
	entity spot;

	count = 0;

	for (spot = find (world, targetname, t); spot != world; spot = find (spot, targetname, t))
		count++;

	count = randomi (0, count - 1);

	for (spot = find (world, targetname, t); spot != world; spot = find (spot, targetname, t))
	{
		if (count == 0)
			return spot;
		count--;
	}

	return world;
}

void() SUB_Nop = {}

void() SUB_Remove = { remove (self); }

/*
QuakeEd only writes a single float for angles (bad idea), so up and down are
just constant angles.
*/
void() SetMovedir =
{
	if (self.angles == '0 -1 0')
		self.movedir = '0 0 1';
	else if (self.angles == '0 -2 0')
		self.movedir = '0 0 -1';
	else
	{
		makevectors (self.angles);
		self.movedir = v_forward;
	}

	self.angles = '0 0 0';
}

void() InitTrigger =
{
	// trigger angles are used for one-way touches.  An angle of 0 is assumed to
	// mean no restrictions, so use a yaw of 360 instead.
	if (self.angles != '0 0 0')
		SetMovedir ();
	self.solid = SOLID_TRIGGER;
	setmodel (self, self.model); // set size and link into world
	self.movetype = MOVETYPE_NONE;
	self.modelindex = 0;
	self.model = "";
}

/*
==============================================================================
SUB_CalcMove

calculate self.velocity and self.nextthink to reach dest from
self.origin traveling at speed
==============================================================================
*/
void(entity ent, vector tdest, float tspeed, void() func) SUB_CalcMoveEnt =
{
	entity stemp;
	stemp = self;
	self = ent;

	SUB_CalcMove (tdest, tspeed, func);
	self = stemp;
}

void(vector tdest, float tspeed, void() func) SUB_CalcMove =
{
	vector vdestdelta;
	float len, traveltime;

	if (!tspeed)
		objerror ("No speed is defined!");

	self.think1 = func;
	self.finaldest = tdest;
	self.think = SUB_CalcMoveDone;

	if (tdest == self.origin)
	{
		self.velocity = '0 0 0';
		self.nextthink = self.ltime + 0.1;
		return;
	}

	// set destdelta to the vector needed to move
	vdestdelta = tdest - self.origin;

	// calculate length of vector
	len = vlen (vdestdelta);

	// divide by speed to get time to reach dest
	traveltime = len / tspeed;

	if (traveltime < 0.1)
	{
		self.velocity = '0 0 0';
		self.nextthink = self.ltime + 0.1;
		return;
	}

	// set nextthink to trigger a think when dest is reached
	self.nextthink = self.ltime + traveltime;

	// scale the destdelta vector by the time spent traveling to get velocity
	self.velocity = vdestdelta * (1 / traveltime); // qcc won't take vec/float
}

void() SUB_CalcMoveDone =
{
	setorigin (self, self.finaldest);
	self.velocity = '0 0 0';
	self.nextthink = -1;
	if (self.think1)
		self.think1 ();
}

/*
==============================================================================
SUB_CalcAngleMove

calculate self.avelocity and self.nextthink to reach destangle from self.angles
rotating

The calling function should make sure self.think is valid
==============================================================================
*/
void(entity ent, vector destangle, float tspeed, void() func) SUB_CalcAngleMoveEnt =
{
	entity stemp;
	stemp = self;
	self = ent;
	SUB_CalcAngleMove (destangle, tspeed, func);
	self = stemp;
}

void(vector destangle, float tspeed, void() func) SUB_CalcAngleMove =
{
	vector destdelta;
	float len, traveltime;

	if (!tspeed)
		objerror ("No speed is defined!");

	// set destdelta to the vector needed to move
	destdelta = destangle - self.angles;

	// calculate length of vector
	len = vlen (destdelta);

	// divide by speed to get time to reach dest
	traveltime = len / tspeed;

	// set nextthink to trigger a think when dest is reached
	self.nextthink = self.ltime + traveltime;

	// scale the destdelta vector by the time spent traveling to get velocity
	self.avelocity = destdelta * (1 / traveltime);

	self.think1 = func;
	self.finalangle = destangle;
	self.think = SUB_CalcAngleMoveDone;
}

void() SUB_CalcAngleMoveDone =
{
	self.angles = self.finalangle;
	self.avelocity = '0 0 0';
	self.nextthink = -1;
	if (self.think1)
		self.think1 ();
}

void() DelayThink =
{
	activator = self.enemy;
	SUB_UseTargets ();
	remove (self);
}

/*
==============================================================================
SUB_UseTargets

the global "activator" should be set to the entity that initiated the firing.

If self.delay is set, a DelayedUse entity will be created that will actually
do the SUB_UseTargets after that many seconds have passed.

Centerprints any self.message to the activator.

Removes all entities with a targetname that match self.killtarget,
and removes them, so some events can remove other triggers.

Search for (string)targetname in all entities that
match (string)self.target and call their .use function

==============================================================================
*/
void() SUB_UseTargets =
{
	entity t, stemp, otemp, act;
	string n;

	// check for a delay
	if (self.delay)
	{
		// create a temp object to fire at a later time
		t = spawn ();
		t.classname = "DelayedUse";
		t.nextthink = time + self.delay;
		t.think = DelayThink;
		t.enemy = activator;
		t.message = self.message;
		t.killtarget = self.killtarget;
		t.target = self.target;
		return;
	}

	// print the message
	if ((activator.flags & FL_CLIENT) && self.message != "")
	{
		if (self.noise != "")
			n = self.noise;
		else
			n = "misc/talk.wav";
		ClientCenterPrint (activator, self.message, n);
	}

	// kill the killtagets
	if (self.killtarget != "")
	{
		t = world;
		do {
			t = find (t, targetname, self.killtarget);
			if (!t)
				return;
			remove (t);
		} while (1);
	}

	// fire targets
	if (self.target != "")
	{
		act = activator;
		t = world;
		do {
			t = find (t, targetname, self.target);
			if (!t)
			{
				return;
			}
			stemp = self;
			otemp = other;
			self = t;
			other = stemp;
			if (self.use)
				self.use ();
			self = stemp;
			other = otemp;
			activator = act;
		} while (1);
	}
}

void(float normal) SUB_AttackFinished =
{
#if 0
	if ((self.flags & FL_MONSTER))
	{
		self.cnt = 0; // refire count for nightmare
		if (skill != 3)
			self.attack_finished = time + normal;
		return;
	}
#endif
	if ((self.flags & FL_CLIENT))
	{
		if ((self.items & IT_QUAD))
			normal *= 0.75;
		self.attack_finished = max (self.attack_finished, time + normal);
		return;
	}
	self.attack_finished = time + normal;
}

float(entity targ) SUB_ShouldBleed =
{
	if (targ.takedamage)
		return true;
	if (targ.flags & (FL_CLIENT | FL_MONSTER))
		return true;
	return false;
}

float(entity targ) SUB_IsAlive =
{
	if (targ.health <= 0)
		return false;
	if (!targ.solid)
		return false;
	return true;
}

float(vector v1, vector v2, float spd, entity forent, __inout vector vel) SUB_CheckToss =
{
	float grav, t;
	vector delta, apex;

	grav = cvar ("sv_gravity");

	if (forent.gravity != 0)
		grav *= forent.gravity;

	delta = v2 - v1;

	if (delta == '0 0 0')
		return false;

	if (forent.movetype == MOVETYPE_FLYMISSILE || forent.movetype == MOVETYPE_FLY || grav == 0)
	{
		vel = normalize (delta) * spd;

		traceline (v1, v2, MOVE_NOMONSTERS, forent);
		if (trace_fraction != 1)
			return false;
	}
	else
	{
		t = vlen (delta) / spd;
		vel = delta * (1 / t);

		t *= 0.5;

		vel_z += grav * t;

		apex = v1 + delta * 0.5;
		apex_z += grav * t * t * 0.5;

		traceline (v1, apex, MOVE_NOMONSTERS, forent);
		if (trace_fraction != 1)
			return false;

		traceline (v2, apex, MOVE_NOMONSTERS, forent);
		if (trace_fraction != 1)
			return false;
	}

	return true;
}

float(vector org, vector normal, float radius, entity forent) SUB_IsValidSurface =
{
	vector a, o;
	float r, u;

	a = vectoangles (normal);
	a_x = -a_x;
	makevectors (a);

	traceline (org + normal, org - normal, MOVE_NORMAL, forent);
	if (trace_fraction == 1 || trace_ent.solid != SOLID_BSP || pointcontents (trace_endpos) == CONTENT_SKY)
		return false;

	for (r = -1; r <= 1; r += 2)
		for (u = -1; u <= 1; u += 2)
		{
			o = org + v_right * (radius * r) + v_up * (radius * u);

			traceline (o + normal * 2, o - normal * 2, MOVE_NORMAL, forent);
			if (trace_fraction == 1 || trace_ent.solid != SOLID_BSP || pointcontents (trace_endpos) == CONTENT_SKY)
				return false;
		}

	return true;
}

float(vector o, entity e) SUB_TouchingEntity =
{
	if (e.origin_x + e.mins_x > o_x)
		return false;
	if (e.origin_y + e.mins_y > o_y)
		return false;
	if (e.origin_z + e.mins_z > o_z)
		return false;
	if (e.origin_x + e.maxs_x < o_x)
		return false;
	if (e.origin_y + e.maxs_y < o_y)
		return false;
	if (e.origin_z + e.maxs_z < o_z)
		return false;
	return true;
}
