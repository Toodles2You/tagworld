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

// Added Aug11'97 by Zoid <zoid@idsoftware.com>

/*
==============================================================================
SpectatorConnect

called when a spectator connects to a server
==============================================================================
*/
void() SpectatorConnect =
{
	bprint (PRINT_MEDIUM, "Spectator ");
	bprint (PRINT_MEDIUM, self.netname);
	bprint (PRINT_MEDIUM, " entered the game\n");

	self.goalentity = world; // used for impulse 1 below
}

/*
==============================================================================
SpectatorDisconnect

called when a spectator disconnects from a server
==============================================================================
*/
void() SpectatorDisconnect =
{
	bprint (PRINT_MEDIUM, "Spectator ");
	bprint (PRINT_MEDIUM, self.netname);
	bprint (PRINT_MEDIUM, " left the game\n");
}

/*
==============================================================================
SpectatorImpulseCommand

Called by SpectatorThink if the spectator entered an impulse
==============================================================================
*/
static void(float i) SpectatorImpulseCommand =
{
	switch (i)
	{
	case 1:
	{
		// teleport the spectator to the next spawn point note that if the
		// spectator is tracking, this doesn't do much
		self.goalentity = find (self.goalentity, classname, "info_player_deathmatch");
		if (self.goalentity == world)
			self.goalentity = find (self.goalentity, classname, "info_player_deathmatch");

		if (self.goalentity != world)
		{
			setorigin (self, self.goalentity.origin);
			self.angles = self.goalentity.angles;
			self.fixangle = true; // turn this way immediately
		}
		break;
	}
	}
}

/*
==============================================================================
SpectatorThink

Called every frame after physics are run
==============================================================================
*/
void() SpectatorThink =
{
	float i;

	if (self.impulse != 0)
	{
		i = self.impulse;
		self.impulse = 0;
		SpectatorImpulseCommand (i);
	}
}
