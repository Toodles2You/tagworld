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

static float() MayCheat =
{
	if (!cheats)
		sprint (self, PRINT_HIGH, "Cheats are not allowed on this server\n");
	return cheats;
}

static void() CheatImpulseCommands =
{
	switch (self.impulse)
	{
	case 9:
	{
		if (!MayCheat ())
			break;
		if (IsPlayerTagged (self))
			UntagPlayer ();
		else
			TagPlayer ();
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
		self.items |= IT_SUIT;
		self.rad_time = 1;
		self.radsuit_finished = time + 30;
		break;
	}
	case 235:
	{
		if (!MayCheat ())
			break;
		self.items |= IT_INVULNERABILITY;
		self.invincible_time = 1;
		self.invincible_finished = time + 30;
		break;
	}
	case 245:
	{
		if (!MayCheat ())
			break;
		self.items |= IT_INVISIBILITY;
		self.invisible_time = 1;
		self.invisible_finished = time + 30;
		break;
	}
	case 255:
	{
		if (!MayCheat ())
			break;
		self.items |= IT_QUAD;
		self.super_time = 1;
		self.super_damage_finished = time + 30;
		break;
	}
	}
}

void() ImpulseCommands =
{
	switch (self.impulse)
	{
	case 151:
	{
		RequestTagStart ();
		break;
	}
	case 152:
	{
		RequestTagEnd ();
		break;
	}
	default:
	{
		CheatImpulseCommands ();
		break;
	}
	}
	self.impulse = 0;
}
