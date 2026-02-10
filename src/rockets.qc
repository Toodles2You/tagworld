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

void() T_MissileTouch =
{
	if (pointcontents (self.origin) == CONTENT_SKY)
	{
		remove (self);
		return;
	}

	T_Damage (other, self, self.owner, 110);
	T_RadiusDamage (self, self.owner, 120, other, 1);

	self.origin -= 8 * normalize (self.velocity);

	BecomeExplosion (TE_EXPLOSION);
}

void() W_FireRocket =
{
	entity missile;
	float compensation;

	MakeAimVectors (self.v_angle, 1);

	self.ammo_rockets--;

	sound (self, CHAN_WEAPON, "weapons/sgun1.wav", 1, ATTN_NORM);

	missile = spawn ();
	missile.owner = self;
	missile.flags = FL_LAGGEDMOVE;
	missile.movetype = MOVETYPE_BOUNCE;
	missile.gravity = 0.5;
	missile.solid = SOLID_BBOX;
	missile.classname = "missile";

	compensation = cvar ("sv_gravity") * missile.gravity * 0.1;

	missile.velocity = v_forward * (800 - compensation);
	missile.velocity_z += compensation;
	missile.angles = vectoangles (missile.velocity);

	missile.touch = T_MissileTouch;

	missile.nextthink = time + 30;
	missile.think = SUB_Remove;

	setmodel (missile, "progs/missile.mdl");
	missile.avelocity = '-2700 0 0';
	setsize (missile, '0 0 0', '0 0 0');
	setorigin (missile, self.origin + self.view_ofs + v_forward * 16);

	player_rocket1 ();
	muzzleflash ();
	SUB_AttackFinished (1);

	if (self.ammo_rockets <= 0)
	{
		sprint (self, PRINT_HIGH, "Magic depleted\n");
		sound (self, CHAN_AUTO, "weapons/lock4.wav", 1, ATTN_NORM);
		stuffcmd (self, "bf\n");

		self.items &= ~(IT_ROCKET_LAUNCHER | IT_ROCKETS);
		self.ammo_rockets = 0;

		W_SelectBestWeapon ();
	}
}
