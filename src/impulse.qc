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

static float() MayCheat =
{
	if (!cheats)
		sprint (self, PRINT_HIGH, "Cheats are not allowed on this server\n");
	return cheats;
}

static void(float i) CheatImpulseCommand =
{
	switch (i)
	{
	case 1 .. 6:
	{
		break;
	}
	case 7:
	{
		if (!MayCheat ())
			break;
		if ((self.items & IT_ROCKET_LAUNCHER))
		{
			self.items &= ~(IT_ROCKET_LAUNCHER | IT_ROCKETS);
			self.ammo_rockets = 0;
			W_SelectBestWeapon ();
			break;
		}
		self.items |= (IT_ROCKET_LAUNCHER | IT_ROCKETS);
		self.ammo_rockets = max (self.ammo_rockets, 3);
		W_SetWeapon (IT_ROCKET_LAUNCHER);
		break;
	}
	case 8:
	{
		if (!MayCheat ())
			break;
		if ((self.items & IT_LIGHTNING))
		{
			self.items &= ~(IT_LIGHTNING | IT_CELLS);
			self.ammo_cells = 0;
			W_SelectBestWeapon ();
			break;
		}
		self.items |= (IT_LIGHTNING | IT_CELLS);
		self.ammo_cells = max (self.ammo_cells, 1);
		W_SetWeapon (IT_LIGHTNING);
		break;
	}
	case 9:
	{
		if (!MayCheat ())
			break;
		if (IsRoundRunning ())
		{
			if (IsPlayerTagged (self))
				UntagPlayer ();
			else
				TagPlayer ();
		}
		break;
	}
	case 10 .. 12:
	{
		break;
	}
	case 99:
	{
		if (!MayCheat ())
			break;
		self.items |= IT_KEYS;
		break;
	}
	case 225:
	{
		if (!MayCheat ())
			break;
		self.items ^= IT_SUIT;
		self.rad_time = 1;
		self.radsuit_finished = 0;
		if ((self.items & IT_SUIT))
			W_SetWeapon (IT_SUIT);
		else
			W_SelectBestWeapon ();
		break;
	}
	case 235:
	{
		if (!MayCheat ())
			break;
		self.items ^= IT_INVULNERABILITY;
		self.invincible_time = 1;
		self.invincible_finished = 0;
		break;
	}
	case 245:
	{
		if (!MayCheat ())
			break;
		self.items ^= IT_INVISIBILITY;
		self.invisible_time = 1;
		self.invisible_finished = 0;
		break;
	}
	case 255:
	{
		if (!MayCheat ())
			break;
		self.items ^= IT_QUAD;
		self.super_time = 1;
		self.super_damage_finished = 0;
		break;
	}
	default:
	{
		sprint (self, PRINT_HIGH, "Unknown impulse (");
		sprint (self, PRINT_HIGH, ftos (i));
		sprint (self, PRINT_HIGH, ")\n");
		break;
	}
	}
}

static void() PlayerTaunt =
{
	vector src;

	if (self.net_time > time)
		return;
	if (!self.solid)
		return;
	if (self.health <= 0)
		return;
	if (self.weaponframe)
		return;
	self.net_time = time + 1;

	self.weaponframe = 0;
	self.weaponmodel = "progs/v_rock.mdl";
	player_rocket1 ();
	SUB_AttackFinished (1);

	sound (self, CHAN_BODY, "player/taunt.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);

	src = self.origin + self.view_ofs;
	makevectors (self.v_angle);
	// lag compensation for optimal taunting
	traceline (src, src + v_forward * 8192, MOVE_LAGGED, self);

	if (!trace_ent)
		return;
	if (!(trace_ent.flags & FL_CLIENT))
		return;

	bprint (PRINT_HIGH, self.netname);
	bprint (PRINT_HIGH, " taunts ");
	bprint (PRINT_HIGH, trace_ent.netname);
	bprint (PRINT_HIGH, "\n");
}

static void() PlayerExpression =
{
	if (self.net_time > time)
		return;
	self.net_time = time + 0.5;

	if (IsRoundBeginning ())
	{
		bprint (PRINT_CHAT, self.netname);
		bprint (PRINT_CHAT, " says GLHF!\n");
	}
	else if (IsRoundOver ())
	{
		bprint (PRINT_CHAT, self.netname);
		bprint (PRINT_CHAT, " says GG!\n");
	}
}

void(float i) ImpulseCommand =
{
	switch (i)
	{
	case 150:
	{
		PlayerTaunt ();
		break;
	}
	case 151:
	{
		if (IsRoundRunning () || IsRoundOver ())
			PlayerExpression ();
		else
			RequestTagStart ();
		break;
	}
	case 152:
	{
		RequestTagEnd ();
		break;
	}
	case 153 .. 155:
	{
		break;
	}
	default:
	{
		CheatImpulseCommand (i);
		break;
	}
	}
}
