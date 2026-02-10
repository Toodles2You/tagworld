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

static vector(float damage) VelocityForDamage =
{
	vector org, v;

	org = damage_inflictor.origin + (damage_inflictor.mins + damage_inflictor.maxs) * 0.5;

	v = 25 * normalize (self.origin - org);

	v += 0.2 * self.velocity;

	if (damage_inflictor == damage_attacker)
		v += 0.2 * damage_inflictor.velocity;

	if ((self.flags & FL_CLIENT))
	{
		v_x += 50 * crandom ();
		v_y += 50 * crandom ();
		v_z = 100 + 100 * random ();
	}
	else
	{
		v_x += 100 * crandom ();
		v_y += 100 * crandom ();
		v_z = 200 + 100 * random ();
	}

#if 0
	if (damage > -50)
		v *= 0.7;
	else if (damage > -200)
		v *= 2;
	else
		v *= 10;
#else
	v *= 2;
#endif

	return v;
}

void() gib_think =
{
	self.nextthink = time + 0.1;

	if (self.pain_finished <= time)
	{
		remove (self);
		return;
	}

	self.alpha = bound (0.0625, (self.pain_finished - time) / 5, 1);

	if (!(self.flags & FL_ONGROUND))
		return;

	self.angles_x = 0;
	self.angles_z = 0;
	self.avelocity = '0 0 0';
	setorigin (self, self.origin);
}

entity(string gibname, float damage) ThrowGib =
{
	entity gib;

	gib = spawn ();
	gib.origin = self.origin;
	setmodel (gib, gibname);
	gib.frame = 0;
	gib.skin = 0;
	gib.colormap = self.colormap;
	setsize (gib, '0 0 0', '0 0 0');
	gib.velocity = VelocityForDamage (damage);
	gib.movetype = MOVETYPE_BOUNCE;
	gib.solid = SOLID_NOT;
	gib.avelocity_x = random () * 600;
	gib.avelocity_y = random () * 600;
	gib.avelocity_z = random () * 600;
	gib.think = gib_think;
	gib.nextthink = time + 0.1;
	gib.pain_finished = time + 10 + random () * 10;

	return gib;
}

void(string gibname, float damage) ThrowHead =
{
	setmodel (self, gibname);
	self.frame = 0;
	self.skin = 0;
	self.nextthink = -1;
	self.think = nullptr;
	self.movetype = MOVETYPE_BOUNCE;
	self.takedamage = DAMAGE_NO;
	self.solid = SOLID_NOT;
	self.view_ofs = '0 0 8';
	setsize (self, '-16 -16 0', '16 16 56');
	self.velocity = VelocityForDamage (damage);
	self.origin_z -= 24;
	self.flags &= ~FL_ONGROUND;
	self.avelocity = '0 0 0';
	self.avelocity_y = crandom () * 600;

	if ((self.flags & FL_CLIENT))
		ThrowPlayerHead ();
}

void() head_touch =
{
	if (self.attack_finished > time)
		return;
	self.attack_finished = time + 0.1;

	if (other.solid != SOLID_BSP)
		return;

	self.angles_x = 0;
	self.angles_z = 0;

	if ((self.flags & FL_ONGROUND))
		return;

	self.avelocity_x = random () * 600;
	self.avelocity_y = random () * 600;
	self.avelocity_z = random () * 600;

	if (vlen (self.velocity) < 100)
		return;

	self = self.owner;

	sound (self, CHAN_WEAPON, "player/axhit2.wav", 0.25, ATTN_NORM);
}

void() head_trigger_touch =
{
	if (other == self.aiment)
		return;

	self = self.aiment;

	if (self.attack_finished > time)
		return;
	self.attack_finished = time + 0.1;

	if (other == self.owner)
		return;
	if (!(self.flags & FL_ONGROUND))
		return;
	if (!(other.flags & FL_CLIENT))
		return;
	if (vlen (other.velocity) < 240)
		return;

	self.velocity += other.velocity * 2;
	self.velocity_z = 300;

	self.avelocity_x = random () * 600;
	self.avelocity_y = random () * 600;
	self.avelocity_z = random () * 600;

	self = self.owner;

	if (random () < 0.5)
		sound (self, CHAN_WEAPON, "weapons/axhit1.wav", 1, ATTN_NORM);
	else
		sound (self, CHAN_WEAPON, "weapons/axhit2.wav", 1, ATTN_NORM);
}

void() InitPlayerHead =
{
	if (self.trigger_field)
		return;

	self.trigger_field = spawn ();
	self.trigger_field.owner = self;
	self.trigger_field.movetype = MOVETYPE_FOLLOW;
	self.trigger_field.touch = head_trigger_touch;
	setsize (self.trigger_field, '-16 -16 0', '16 16 32');
}

void() ThrowPlayerHead =
{
	entity gib;

	if (!self.trigger_field)
		return;
	if (self.trigger_field.aiment)
		return;

	gib = ThrowGib (self.model, self.health);
	gib.mdl = gib.model;
	gib.model = "";
	gib.owner = self;
	gib.solid = SOLID_BBOX;
	gib.touch = head_touch;
	gib.think = nullptr;
	gib.nextthink = -666;

	self.trigger_field.aiment = gib;
	self.trigger_field.solid = SOLID_TRIGGER;
}

void() UpdatePlayerHead =
{
	if (!self.trigger_field)
		return;
	if (!self.trigger_field.aiment)
		return;

	self.movetype = MOVETYPE_NONE;
	self.origin = self.trigger_field.aiment.origin;
	self.angles = self.trigger_field.aiment.angles;
	self.fixangle = true;
}

void() KillPlayerHead =
{
	entity gib;

	if (!self.trigger_field)
		return;
	if (!self.trigger_field.aiment)
		return;

	gib = self.trigger_field.aiment;
	gib.model = gib.mdl;
	gib.solid = SOLID_NOT;
	gib.touch = nullptr;
	gib.think = gib_think;
	gib.nextthink = time + 0.1;
	gib.pain_finished = time + 5;

	self.trigger_field.aiment = nullptr;
	self.trigger_field.solid = SOLID_NOT;
}
