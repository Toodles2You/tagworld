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

/*
	FUNC_BOBBING

a lot has been done here to never ever rely on values that are repeatedly summed
over time, as floating point error will cause gradual drift.

usually, movers use self.ltime so that time doesn't advance for them while they're
blocked, preventing SUB_CalcMove from being shifted off the end of its motion and
screwing up doors. we don't do that here, because accumulated time error in .ltime  
will cause bobbings to slowly slide out of phase with each other and not keep good 
time. if the mapper sets an oscillation period of 5.0 seconds, the mover damn sure
better oscillate once every exactly 5 seconds, not '5-ish'.

engine structure requires that mover thinks be scheduled using .ltime because that's
what it compares a MOVETYPE_PUSH's nextthink against, but we can use global time for
actual positioning/velocity. it requires some particular gymnastics in the .blocked()
function, but the result is precise and seamless.

.wait: wavelength in seconds
.delay: current phase offset (0-1)
.search_time: origin point in time of the cosine wave. whenever we save it, we shift
	it backwards by the current .delay * .wait
.length: think rate, usually 0.1 but can be lower on hyperactive bobbers
*/

float SFLAG_BOB_START_OFF = 1;
float SFLAG_BOB_CRUSHER = 2;
float SFLAG_BOB_STOPLOW = 4;
float SFLAG_BOB_STOPMID = 8;
float SFLAG_BOB_STOPHI = 16;
float SFLAG_BOB_STOP = 28;

.float search_time;

.float distance;

.float length;

void() func_bobbing_blocked = 
{
	if (self.dmg != 0 && self.attack_finished <= time)
	{
		T_Damage (other, self, self, self.dmg);
		self.attack_finished = time + 0.1;
	}

#if 0
	if ((self.spawnflags & SFLAG_BOB_CRUSHER)) // don't reverse
		return;

	// reversing direction entails reversing the phase
	self.delay = (self.delay * -1) + 1 + (self.length / self.wait);
	// put it one think in the future too

	// set new starting conditions to reanchor the reverse movement at
	// the moment of contact
	self.search_time = time - self.delay * self.wait - self.length;
	// subtracting .length puts the reversed wave one more think in the past.
	// if we don't we'll get a frame of 0 movement

	// start new movement now or we'll be a CRUSHER anyway
	func_bobbing_think ();
#else
	self.ltime = time;
#endif
}

void() func_bobbing_use = 
{
	self.think = func_bobbing_think;

	if (self.state == 2) // a future stop was requested but we never reached it
		self.state = 1; // go back to being plain old 'on'
	else
		self.state = !self.state;

	if (self.state) // start immediately
	{
		self.search_time = time - self.delay * self.wait;
		sound (self, CHAN_VOICE, self.noise1, 1, ATTN_NORM); // move
		self.think ();
		return;
	}

	if ((self.spawnflags & SFLAG_BOB_STOP)) // stop at an apex, not immediately
	{
		self.state = 2;
		return;
	}

	// stop immediately
	sound (self, CHAN_VOICE, self.noise, 1, ATTN_NORM); // cut off move sound with stop sound
	self.nextthink = -1;
}

vector(float phase) func_bobbing_pos =
{
	vector pos;
	float cosD;

	cosD = (1 - cos (360 * phase)) / 2;	// flip -1/1 and scale to 0-1
	pos = self.pos1 + (cosD * (self.pos2 - self.pos1));
	return pos;
}

void() func_bobbing_think =
{
	if (!self.state)
	{
		self.velocity = '0 0 0';
		return;
	}

	vector dst;
	float phase;
	float atLow, atHigh, stop;

	// always derive current phase from a fixed starting time rather than
	// summing an offset every think, or we'll accumulate error and drift
	phase = ((time - self.search_time) / self.wait) % 1;
	if (phase < self.delay)
		phase += 1; // don't wrap yet

	atLow = (self.delay < 0.5 && phase >= 0.5);
	atHigh = (self.delay < 1 && phase >= 1);

	stop = false;

	if (self.state == 2) // stop at our earliest convenience
	{
		if (atLow && (self.spawnflags & SFLAG_BOB_STOPLOW))
		{
			phase = 0.5;
			stop = true;
		}
		else if (atHigh && (self.spawnflags & SFLAG_BOB_STOPHI))
		{
			phase = 0;
			stop = true;
		}
		else if ((self.spawnflags & SFLAG_BOB_STOPMID))
		{
			if (self.delay < 0.25 && phase >= 0.25)
			{
				phase = 0.25;
				stop = true;
			}
			else if (self.delay < 0.75 && phase >= 0.75)
			{
				phase = 0.75;
				stop = true;
			}
		}
	}
	else if (atLow || atHigh)
	{
		// when we pass either apex, repeat the noises
		sound (self, CHAN_VOICE, self.noise1, 1, ATTN_NORM); // move
		sound (self, CHAN_BODY, self.noise, 1, ATTN_NORM); // stop
	}

	if (stop)
	{
		self.state = 0;
		sound (self, CHAN_VOICE, self.noise, 1, ATTN_NORM); // cut off move sound with stop sound
	}

	self.delay = phase;
	if (self.delay > 1) // now we can wrap
		self.delay -= 1;

	// whither are we going
	dst = func_bobbing_pos (phase);

	self.velocity = (dst - self.origin) / self.length;
	self.nextthink = self.ltime + self.length;
}

void() func_bobbing =
{
	if (self.sounds == 0)
	{
		self.noise = ("misc/null.wav");
		precache_sound ("misc/null.wav");
		self.noise1 = ("misc/null.wav");
		precache_sound ("misc/null.wav");
	}
	else if (self.sounds == 1)
	{
		self.noise = ("plats/train2.wav");
		precache_sound ("plats/train2.wav");
		self.noise1 = ("plats/train1.wav");
		precache_sound ("plats/train1.wav");
	}
	else if (self.sounds == 2)
	{
		precache_sound ("plats/plat1.wav");
		precache_sound ("plats/plat2.wav");
		self.noise1 = "plats/plat1.wav";
		self.noise = "plats/plat2.wav";
	}

	SetMovedir ();
	if (!self.distance)
		self.distance = 64;
	if (self.wait <= 0)
		self.wait = 4;

	if (!self.dmg)
		self.dmg = 2;
	else if (self.dmg == -1)
		self.dmg = 0;

	if (!self.pos1 && !self.pos2)
	{
		self.pos1 = self.origin + self.distance * 0.5 * self.movedir;
		self.pos2 = self.origin - self.distance * 0.5 * self.movedir;
	}
	self.length = min (0.1, self.wait / 6);

	if (!(self.spawnflags & SFLAG_BOB_START_OFF))
	{
		self.think = func_bobbing_use;
		self.nextthink = time + 0.3; // wait for items and monsters to rest on it
	}

	self.use = func_bobbing_use;
	self.blocked = func_bobbing_blocked;

	if (!self.solid)
		self.solid = SOLID_BSP;
	else if (self.solid == -1)
		self.solid = SOLID_NOT;

	if (!self.solid)
		self.movetype = MOVETYPE_NOCLIP;
	else
		self.movetype = MOVETYPE_PUSH;

	setmodel (self, self.model);
	setsize (self, self.mins, self.maxs);
	setorigin (self, func_bobbing_pos (self.delay));
}
