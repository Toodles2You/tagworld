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

#define TAG_COLOR_ANY -1

#define TAG_TEAM_IT 1
#define TAG_COLOR_IT_TOP 0
#define TAG_COLOR_IT_BOTTOM 0

#define TAG_TEAM_NOT 0
#define TAG_COLOR_NOT_TOP 1
#define TAG_COLOR_NOT_BOTTOM 6

#define TAG_PARTICLE_COLOR 0

#define TAG_ROUND_TIME 300
#define TAG_WAIT_TIME 10
#define TAG_PREROUND_TIME 5
#define TAG_SPEED_TIME 30
#define TAG_TRANSFER_BUFF_TIME 5
#define TAG_TRANSFER_NERF_TIME 2

float round_time;
float wait_time;
float tag_check_time;

.float tag_time;
.float tag_save;
.float tag_epoch;

#if 0
.float atopcolor, abottomcolor;
#endif

float(entity client) IsPlayerTagged =
{
	return (client.items & IT_AXE) != 0;
}

void(entity client, float amount) ModifyTagTime =
{
	float save;

	if (amount == 0)
		return;

	save = client.tag_save;
	if (IsPlayerTagged (client))
		save += time - client.tag_epoch;

	client.tag_save = max (save + amount, 0);
	client.tag_epoch = time;
	client.tag_time = client.tag_save;
}

static float() GetPlayerCount =
{
	float count;
	entity ent;

	count = 0;

	for (ent = nextent (world); ent != world; ent = nextent (ent))
	{
		if (!(ent.flags & FL_CLIENT))
			continue;

		count++;
	}

	return count;
}

static float() GetTaggedPlayerCount =
{
	float count;
	entity ent;

	count = 0;

	for (ent = nextent (world); ent != world; ent = nextent (ent))
	{
		if (!(ent.flags & FL_CLIENT))
			continue;

		if (!IsPlayerTagged (ent))
			continue;

		count++;
	}

	return count;
}

static void() UpdateFrags =
{
	entity ent;

	for (ent = nextent (world); ent != world; ent = nextent (ent))
	{
		if (!(ent.flags & FL_CLIENT))
			continue;

		ent.frags = -rint (ent.tag_time);
	}
}

void(entity client, float late) ResetTagStats =
{
	client.tag_time = 0;
	if (late)
		// add half the time the player wasn't in the round
		client.tag_save = bound (0, TAG_ROUND_TIME - (round_time - time), TAG_ROUND_TIME) * 0.5;
	else
		client.tag_save = 0;
	client.tag_epoch = 0;
	client.frags = 0;
}

void(entity client) CheckTagPauseTime =
{
	float delta;

	delta = round_time - time;

	if (delta <= TAG_ROUND_TIME)
		return;

	delta -= TAG_ROUND_TIME;

	client.pausetime = time + delta;
}

static void() TagStart =
{
	entity ent, oldself;

	round_time = time + TAG_ROUND_TIME + TAG_PREROUND_TIME;
	wait_time = 0;

	for (ent = nextent (world); ent != world; ent = nextent (ent))
	{
		if (!(ent.flags & FL_CLIENT))
			continue;

		ent.solid = SOLID_NOT;
	}

	for (ent = nextent (world); ent != world; ent = nextent (ent))
	{
		if (!(ent.flags & FL_CLIENT))
			continue;

		ResetTagStats (ent, FALSE);

		oldself = self;
		self = ent;

		respawn ();

		self = oldself;
	}

	tag_check_time = time + TAG_PREROUND_TIME;

	// allow any dormant items to respawn
	RegenerateDormantItems ();
}

void() RequestTagStart =
{
	if (wait_time > time)
		return;
	if (round_time > 0)
		return;
	if (intermission_running || gameover)
		return;
	// todo: voting system
	TagStart ();
}

void() RequestTagEnd =
{
	if (wait_time > time)
		return;
	if (round_time > 0)
		return;
	if (intermission_running || gameover)
		return;
	// todo: voting system
	NextLevel (FALSE);
}

void() TagPrecache =
{
	wait_time = time + TAG_WAIT_TIME;
}

void() QueueTagCheck =
{
	if (intermission_running || gameover)
		return;

	if (round_time <= 0)
		return;

	if (tag_check_time != 0)
		return;

	tag_check_time = time + 2;
}

static void(entity client, float changing, float tm, float top, float bottom) CheckPlayerAlliance =
{
	float team;
#if 0
	float topcolor, bottomcolor;
#endif

	client.skin = tm;

	team = stof (infokey (client, "team"));

	// enforce teams so fte lets me use the autoid feature
	if (tm != team)
	{
		stuffcmd (client, "team ");
		stuffcmd (client, ftos (tm));
		stuffcmd (client, "\n");
	}

#if 0
	topcolor = stof (infokey (client, "topcolor"));
	bottomcolor = stof (infokey (client, "bottomcolor"));

	if (top == TAG_COLOR_ANY)
	{
		if (changing)
		{
			// use cached colors
			topcolor = self.atopcolor;
			bottomcolor = self.abottomcolor;
		}

		// ensure the player isn't trying to use tagged colors

		if (topcolor == TAG_COLOR_IT_TOP)
			top = TAG_COLOR_NOT_TOP;
		else
			top = topcolor;

		if (bottomcolor == TAG_COLOR_IT_BOTTOM)
			bottom = TAG_COLOR_NOT_BOTTOM;
		else
			bottom = bottomcolor;
	}

	if (topcolor == top && bottomcolor == bottom)
		return;

	if (!changing)
	{
		// cache colors
		self.atopcolor = topcolor;
		self.abottomcolor = bottomcolor;
	}

	stuffcmd (client, "color ");
	stuffcmd (client, ftos (top));
	stuffcmd (client, " ");
	stuffcmd (client, ftos (bottom));
	stuffcmd (client, "\n");
#endif
}

static void(entity client, float tagged, entity attacker) SetPlayerTagged =
{
	entity oldself;

	if (IsPlayerTagged (client) == tagged)
		return;

	if (tagged)
	{
		if (!client.solid)
			return;

		if (client.health <= 0)
			return;

		bprint (PRINT_HIGH, client.netname);
		bprint (PRINT_HIGH, " is now It\n");

		// save the time we were tagged
		client.tag_epoch = time;

		client.items |= IT_AXE;

		RemovePowerups (client, FALSE);

		CheckPlayerAlliance (client, TRUE, TAG_TEAM_IT, TAG_COLOR_IT_TOP, TAG_COLOR_IT_BOTTOM);

		client.air_finished = time;
		client.swim_flag = time;
		client.show_hostile = time;

		oldself = self;
		self = client;

		W_SetWeapon (IT_AXE);

		if (self.th_pain)
		{
			self.axhitme = TRUE;
			self.pain_finished = time;
			self.th_pain (attacker, 0);
			self.axhitme = FALSE;
		}

		self = oldself;

		centerprint (client, "\sTag!\n""You're It!");
	}
	else
	{
		// save the added time
		client.tag_save += time - client.tag_epoch;

		client.items &= ~IT_AXE;

		CheckPlayerAlliance (client, TRUE, TAG_TEAM_NOT, TAG_COLOR_ANY, TAG_COLOR_ANY);

		if (!client.solid)
			return;

		if (client.health <= 0)
			return;

		client.air_finished = time;

		oldself = self;
		self = client;

		W_SetWeapon (0);

		self = oldself;

		centerprint (client, "You are no longer It!");
	}
}

void() TagPlayer =
{
	SetPlayerTagged (self, TRUE, world);
}

void() UntagPlayer =
{
	SetPlayerTagged (self, FALSE, world);
}

float(entity to, entity from) TransferTag =
{
	if (!(to.flags & FL_CLIENT) || !(from.flags & FL_CLIENT))
		return FALSE;

	if (!to.solid)
		return FALSE;

	if (to.health <= 0)
		return FALSE;

	// don't transfer if the player is already tagged
	if (IsPlayerTagged (to) || !IsPlayerTagged (from))
		return FALSE;

	SetPlayerTagged (to, TRUE, from);
	SetPlayerTagged (from, FALSE, world);

	// allow any dormant items to respawn
	RegenerateDormantItems ();

	return TRUE;
}

static float() TagRandomPlayer =
{
	float count;
	entity ent;

	count = 0;

	for (ent = nextent (world); ent != world; ent = nextent (ent))
	{
		if ((ent.flags & (FL_CLIENT | FL_NOTARGET)) != FL_CLIENT)
			continue;

		if (!ent.solid)
			continue;

		if (ent.health <= 0)
			continue;

		count++;
	}

	if (count == 0)
		return FALSE; // no players to tag

	count = randomi (0, count - 1);

	for (ent = nextent (world); ent != world; ent = nextent (ent))
	{
		if ((ent.flags & (FL_CLIENT | FL_NOTARGET)) != FL_CLIENT)
			continue;

		if (!ent.solid)
			continue;

		if (ent.health <= 0)
			continue;

		if (count != 0)
		{
			count--;
			continue;
		}

		SetPlayerTagged (ent, TRUE, world);

		return TRUE;
	}

	return FALSE;
}

static void() TagEnd =
{
	entity ent, client;
	float best;

	round_time = -1;
	wait_time = 0;
	tag_check_time = 0;

	// determine which player has the lowest tag time
	// todo: handle ties, i guess

	client = world;
	best = 86400;

	for (ent = nextent (world); ent != world; ent = nextent (ent))
	{
		if (!(ent.flags & FL_CLIENT))
			continue;

		if (ent.tag_time < best)
		{
			client = ent;
			best = ent.tag_time;
		}
	}

	if (client)
		bprint (PRINT_HIGH, client.netname);
	else
		bprint (PRINT_HIGH, "Nobody ");
	bprint (PRINT_HIGH, " won the round\n");

#if 0
	for (ent = nextent (world); ent != world; ent = nextent (ent))
	{
		if (!(ent.flags & FL_CLIENT))
			continue;

		if (ent == client)
			centerprint (ent, "\sYou win!");
		else
			centerprint (ent, "You lose...");
	}
#endif

	UpdateFrags ();

	NextLevel (TRUE);
}

void() TagThink =
{
	if (intermission_running || gameover)
		return;

	if (round_time > 0 && round_time <= time)
	{
		TagEnd ();
		return;
	}

	if (tag_check_time != 0 && tag_check_time <= time)
	{
		tag_check_time = 0;

		if (GetTaggedPlayerCount () == 0)
		{
			TagRandomPlayer ();

			// allow any dormant items to respawn
			RegenerateDormantItems ();
		}
	}

	UpdateFrags ();
}

void() CheckTag =
{
	float air_time, swim_time;
	vector org, vel;

	if (IsPlayerTagged (self))
		CheckPlayerAlliance (self, FALSE, TAG_TEAM_IT, TAG_COLOR_IT_TOP, TAG_COLOR_IT_BOTTOM);
	else
		CheckPlayerAlliance (self, FALSE, TAG_TEAM_NOT, TAG_COLOR_ANY, TAG_COLOR_ANY);

	if (intermission_running || gameover)
		return;

	// update the tag time
	self.tag_time = self.tag_save;

	if (self.health <= 0)
		return;

	swim_time = time - self.swim_flag;

	// decrease max speed after being tagged
	if (swim_time <= TAG_TRANSFER_NERF_TIME)
		self.maxspeed *= 0.9;

	if (!IsPlayerTagged (self))
	{
		// increase max speed after transferring tag

		// nerf overrides buff to slow players repeatedly poking each other
		if (swim_time > TAG_TRANSFER_NERF_TIME)
		{
			air_time = time - self.air_finished;

			if (air_time <= TAG_TRANSFER_BUFF_TIME)
				self.maxspeed *= 1.1;
		}
		return;
	}

	// add in the new time
	self.tag_time += time - self.tag_epoch;

	air_time = time - self.air_finished;

	// increase max speed if tagged for long enough
	if (air_time >= TAG_SPEED_TIME)
		self.maxspeed *= 1.2;

	if ((extensions & 2) && self.show_hostile <= time)
	{
		self.show_hostile = time + 0.1;

		vel = self.velocity;
		vel_z = 0;

		if (vlen (vel) >= 240)
		{
			org_x = random (self.mins_x, self.maxs_x);
			org_y = random (self.mins_y, self.maxs_y);
			org_z = random (self.mins_z, 8);
			org = self.origin + org * 0.5;
			org -= vel * 0.025;

			// emit stink particles
			particle (org, '0 0 1', TAG_PARTICLE_COLOR, 20);
		}
	}
}
