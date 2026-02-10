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

float(entity targ, float it) CanProcPowerup =
{
	float success;

	success = false;

	if ((targ.flags & FL_CLIENT))
	{
		switch (it)
		{
		case IT_SUIT:
		{
			success = targ.weapon == it && targ.weaponframe == 0;
			break;
		}
		default:
		{
			success = (targ.items & it) != 0;
			break;
		}
		}

		return success;
	}

	switch (it)
	{
	case IT_INVISIBILITY:
	{
		success = targ.invisible_finished > time;
		break;
	}
	case IT_INVULNERABILITY:
	{
		success = targ.invincible_finished > time;
		break;
	}
	case IT_SUIT:
	{
		success = targ.radsuit_finished > time;
		break;
	}
	case IT_QUAD:
	{
		success = targ.super_damage_finished > time;
		break;
	}
	}

	return success;
}

static void() CheckInvisibility =
{
	if (self.invisible_finished != 0 && self.invisible_finished < time + 3)
	{
		if (self.invisible_time < time)
		{
			if (self.invisible_time == 1)
			{
				sprint (self, PRINT_HIGH, "Invisibility is fading\n");
				sound (self, CHAN_AUTO, "items/inv2.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
			}
			stuffcmd (self, "bf\n");
			self.invisible_time = time + 1;
		}

		if (self.invisible_finished < time)
		{
			self.items &= ~IT_INVISIBILITY;
			self.invisible_finished = 0;
			self.invisible_time = 0;
			return;
		}
	}
	else if (self.invisible_sound < time)
	{
		sound (self, CHAN_AUTO, "items/inv3.wav", 0.5, ATTN_IDLE, 0, SOUNDFLAG_FOLLOW);
		self.invisible_sound = time + ((random () * 3) + 1);
	}

	self.frame = 0;
	self.modelindex = modelindex_eyes;
}

static void() CheckProtection =
{
	if (self.invincible_finished != 0 && self.invincible_finished < time + 3)
	{
		if (self.invincible_time < time)
		{
			if (self.invincible_time == 1)
			{
				sprint (self, PRINT_HIGH, "Protection is almost burned out\n");
				sound (self, CHAN_AUTO, "items/protect2.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
			}
			stuffcmd (self, "bf\n");
			self.invincible_time = time + 1;
		}

		if (self.invincible_finished < time)
		{
			self.items &= ~IT_INVULNERABILITY;
			self.invincible_time = 0;
			self.invincible_finished = 0;
			return;
		}
	}

	self.effects |= EF_RED;
}

static void() CheckSuperDamage =
{
	if (self.super_damage_finished != 0 && self.super_damage_finished < time + 3)
	{
		if (self.super_time < time)
		{
			if (self.super_time == 1)
			{
				sprint (self, PRINT_HIGH, "Haste is wearing off\n");
				sound (self, CHAN_AUTO, "items/damage2.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
			}
			stuffcmd (self, "bf\n");
			self.super_time = time + 1;
		}

		if (self.super_damage_finished < time)
		{
			self.items &= ~IT_QUAD;
			self.super_damage_finished = 0;
			self.super_time = 0;
			return;
		}
	}

	self.maxspeed *= 1.3;

	self.effects |= EF_BLUE;
}

static void() CheckSuit =
{
	if (self.radsuit_finished != 0 && self.radsuit_finished < time + 3)
	{
		if (self.rad_time < time)
		{
			if (self.rad_time == 1)
			{
				sprint (self, PRINT_HIGH, "Shield is failing\n");
				sound (self, CHAN_AUTO, "items/suit2.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
			}
			stuffcmd (self, "bf\n");
			self.rad_time = time + 1;
		}

		if (self.radsuit_finished < time)
		{
			self.items &= ~IT_SUIT;
			self.rad_time = 0;
			self.radsuit_finished = 0;
			W_SelectBestWeapon ();
			return;
		}
	}

	if (CanProcPowerup (self, IT_SUIT))
	{
		if (self.modelindex == modelindex_player)
			self.modelindex = modelindex_shield;
#if 0
		self.effects |= EF_GREEN;
#endif
	}
}

void() CheckPowerups =
{
	if (self.health <= 0)
		return;

	self.modelindex = modelindex_player;
	self.effects &= ~(EF_RED | EF_BLUE | EF_GREEN);
	self.alpha = 0;

	// sound and screen flash when items start to run out

	if ((self.items & IT_INVISIBILITY))
		CheckInvisibility ();
	if ((self.items & IT_INVULNERABILITY))
		CheckProtection ();
	if ((self.items & IT_QUAD))
		CheckSuperDamage ();
	if ((self.items & IT_SUIT))
		CheckSuit ();
}

void(entity client, float keys) RemovePowerups =
{
	if (keys)
		client.items &= ~IT_INVENTORY;
	else
		client.items &= ~IT_ARTS;
	client.invisible_time = 0;
	client.invisible_finished = 0;
	client.invincible_time = 0;
	client.invincible_finished = 0;
	client.rad_time = 0;
	client.radsuit_finished = 0;
	client.super_time = 0;
	client.super_damage_finished = 0;
	client.modelindex = modelindex_player;
	client.effects &= ~(EF_RED | EF_BLUE | EF_GREEN);
	client.alpha = 0;
}
