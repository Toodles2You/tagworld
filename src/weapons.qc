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

float() crandom =
{
	return 2 * (random () - 0.5);
}

float(vector a, vector b) crossproduct =
{
	return a_x * b_y - b_x * a_y;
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

static void() W_AxeHitSound =
{
	if (random () < 0.5)
		sound (self, CHAN_WEAPON, "weapons/axhit1.wav", 1, ATTN_NORM);
	else
		sound (self, CHAN_WEAPON, "weapons/axhit2.wav", 1, ATTN_NORM);
}

void() W_FireAxe =
{
	vector source;
	entity hit;
	vector org, dir;

	makevectors (self.v_angle);
	source = self.origin + self.view_ofs;
	traceline (source, source + v_forward * 64, FALSE, self);
	if (trace_fraction == 1.0)
		return;

	hit = trace_ent;
	org = trace_endpos - v_forward * 4;

	if (hit.flags & FL_CLIENT)
	{
		if (hit.radsuit_finished > time)
		{
			// block attacks from the front

			dir = v_right;
			makevectors (hit.v_angle);

			if (crossproduct (dir, v_forward) <= 0)
			{
				sound (self, CHAN_WEAPON, "player/axhit2.wav", 1, ATTN_NORM);
				SpawnGunshot (org);
				return;
			}
		}
		// tag players
		hit.axhitme = TRUE;
		W_AxeHitSound ();
		SpawnBlood (org, '0 0 0', 20);
		T_Tag (hit, self, self, 20);
		hit.axhitme = FALSE;
	}
	else if (SUB_ShouldBleed (hit))
	{
		hit.axhitme = TRUE;
		W_AxeHitSound ();
		SpawnBlood (org, '0 0 0', 20);
		T_Damage (hit, self, self, 20);
		hit.axhitme = FALSE;
	}
	else
	{ // hit wall
		sound (self, CHAN_WEAPON, "player/axhit2.wav", 1, ATTN_NORM);
		SpawnGunshot (org);
	}
}

void(vector org, vector vel, float damage) SpawnBlood =
{
	if (extensions & 2)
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

void(float weap) W_SetWeapon =
{
	if (self.weapon == weap)
		return;

	self.weapon = weap;

	if (self.weapon == IT_AXE)
		self.weaponmodel = "progs/v_axe.mdl";
	else
		self.weaponmodel = "";

	self.weaponframe = 0;

	player_run (); // get out of any weapon firing states
}

void() W_Attack =
{
	float r;

	makevectors (self.v_angle);

	if (self.weapon == IT_AXE)
	{
		sound (self, CHAN_WEAPON, "weapons/ax1.wav", 1, ATTN_NORM);
		r = random ();
		if (r < 0.45)
			player_axe1 ();
		else if (r < 0.9)
			player_axec1 ();
		else if (r < 0.95)
			player_axeb1 ();
		else
			player_axed1 ();
		self.attack_finished = time + 0.5;
	}
}

void() ImpulseCommands =
{
	self.impulse = 0;
}

void() W_WeaponFrame =
{
	if (time < self.attack_finished)
		return;

	if (self.impulse)
		ImpulseCommands ();

	// check for attack
	if (self.button0)
		W_Attack ();
}

void() SuperDamageSound = {}
