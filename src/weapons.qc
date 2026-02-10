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

float() crandom =
{
	return 2 * (random () - 0.5);
}

float(vector a, vector b) crossproduct2 =
{
	return a_x * b_y - b_x * a_y;
}

void(vector v_angle, float spread) MakeAimVectors =
{
	float a;

	a = M_PI * 2 * crandom ();

	spread *= 0.5 + 0.5 * random ();

	v_angle_x += sin (a) * spread;
	v_angle_y += cos (a) * spread;

	makevectors (v_angle);
}

void(vector org) SpawnGunshot =
{
	WriteByte (MSG_MULTICAST, SVC_TEMPENTITY);
	WriteByte (MSG_MULTICAST, TE_GUNSHOT);
	WriteByte (MSG_MULTICAST, 3);
	WriteCoord (MSG_MULTICAST, org_x);
	WriteCoord (MSG_MULTICAST, org_y);
	WriteCoord (MSG_MULTICAST, org_z);
	multicast (org, MULTICAST_PVS);
}

void(vector org, vector vel, float damage) SpawnBlood =
{
	if ((extensions & EXT_PARTICLE))
		particle (org, vel * 0.1, 73, damage * 2);
	else
	{
		WriteByte (MSG_MULTICAST, SVC_TEMPENTITY);
		WriteByte (MSG_MULTICAST, TE_BLOOD);
		WriteByte (MSG_MULTICAST, 1);
		WriteCoord (MSG_MULTICAST, org_x);
		WriteCoord (MSG_MULTICAST, org_y);
		WriteCoord (MSG_MULTICAST, org_z);
		multicast (org, MULTICAST_PVS);
	}
}

void(float type) BecomeExplosion =
{
	WriteByte (MSG_MULTICAST, SVC_TEMPENTITY);
	WriteByte (MSG_MULTICAST, type);
	WriteCoord (MSG_MULTICAST, self.origin_x);
	WriteCoord (MSG_MULTICAST, self.origin_y);
	WriteCoord (MSG_MULTICAST, self.origin_z);
	multicast (self.origin, MULTICAST_PHS);

	remove (self);
}

void() W_SetWeaponModel =
{
	switch (self.weapon)
	{
	case IT_AXE:
	{
		self.weaponmodel = "progs/v_axe.mdl";
		break;
	}
	case IT_ROCKET_LAUNCHER:
	{
		self.weaponmodel = "progs/v_rock2.mdl";
		break;
	}
	case IT_LIGHTNING:
	{
		self.weaponmodel = "progs/v_light.mdl";
		break;
	}
	case IT_SUIT:
	{
		self.weaponmodel = "progs/v_shield.mdl";
		break;
	}
	default:
	{
		self.weaponmodel = "";
		break;
	}
	}
	self.weaponframe = 0;
	self.effects &= ~EF_DIMLIGHT;

	// fixme: this is probably a bad place for this
	self.flags &= ~FL_POWERATTACK;
	self.touch = nullptr;
}

void(float weap) W_SetWeapon =
{
	if (self.weapon == weap)
		return;

	self.weapon = weap;

	// let animation finish
	if (self.weaponframe == 0)
		W_SetWeaponModel (); // get out of any weapon firing states

	if (self.weapon != 0)
		SUB_AttackFinished (0.7);
}

float() W_SelectBestWeapon =
{
	float weap;

	if ((self.items & IT_SUIT))
	{
		W_SetWeapon (IT_SUIT);
		return true;
	}

	for (weap = IT_LIGHTNING; weap >= IT_SHOTGUN; weap /= 2)
		if ((self.items & weap))
		{
			W_SetWeapon (weap);
			return true;
		}

	if (!IsRoundRunning ())
		W_SetWeapon (IT_AXE);
	else
		W_SetWeapon (self.items & IT_AXE);

	return false;
}

static void() W_Attack =
{
	if (self.attack_finished == 0 || self.attack_finished > time)
		return;

	self.flags &= ~FL_ATTACKRELEASED;

	makevectors (self.v_angle);

	self.weaponframe = 0;

	switch (self.weapon)
	{
	case IT_AXE:
	{
		W_SwingAxe ();
		break;
	}
	case IT_ROCKET_LAUNCHER:
	{
		W_FireRocket ();
		break;
	}
	case IT_LIGHTNING:
	{
		W_StartLightning ();
		break;
	}
	default:
	{
		break;
	}
	}
}

void() W_WeaponFrame =
{
	if ((self.flags & FL_POWERATTACKFRAME))
	{
		if ((self.flags & FL_POWERATTACK))
			self.flags &= ~FL_ONGROUND;

		self.flags &= ~FL_POWERATTACKFRAME;
	}

	// check for attack
	if (self.button0)
		W_Attack ();
	else
		self.flags |= FL_ATTACKRELEASED;
}

void() SuperDamageSound = {}

void(entity client, float set) RemoveWeapons =
{
	entity oldself;

	client.items &= ~(IT_WEAPONS | IT_AMMO);
	client.ammo_shells = 0;
	client.ammo_nails = 0;
	client.ammo_rockets = 0;
	client.ammo_cells = 0;
	client.effects &= ~EF_DIMLIGHT;

	if (set)
	{
		oldself = self;
		self = client;

		W_SelectBestWeapon ();

		self = oldself;
	}
}
