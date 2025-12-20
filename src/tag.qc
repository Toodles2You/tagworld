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

#define TAG_COLOR_IT_TOP 0
#define TAG_COLOR_IT_BOTTOM 0

#define TAG_COLOR_NOT_TOP 1
#define TAG_COLOR_NOT_BOTTOM 6

#define TAG_PARTICLE_COLOR 15

#define TAG_ROUND_TIME 600
#define TAG_SPEED_TIME 30

float round_time;
float tag_check_time;

.float tag_time;
.float tag_save;
.float tag_epoch;

float(entity client) IsPlayerTagged =
{
	return (client.items & IT_AXE);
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

void(entity client) ResetTagStats =
{
	client.tag_time = 0;
	client.tag_save = 0;
	client.tag_epoch = 0;
	client.frags = 0;
}

static void() TagStart =
{
	entity ent;

	round_time = time + TAG_ROUND_TIME;

	for (ent = nextent (world); ent != world; ent = nextent (ent))
	{
		if (!(ent.flags & FL_CLIENT))
			continue;

		ResetTagStats (ent);
	}

	tag_check_time = time + 10;
}

void() TagPrecache =
{
	TagStart ();
}

void() QueueTagCheck =
{
	if (intermission_running || gameover)
		return;

	if (tag_check_time != 0)
		return;

	tag_check_time = time + 2;
}

static void(entity client, float top, float bottom) SetPlayerColor =
{
	float topcolor, bottomcolor;

	topcolor = stof (infokey (client, "topcolor"));
	bottomcolor = stof (infokey (client, "bottomcolor"));

	if (topcolor == top && bottomcolor == bottom)
		return;

	stuffcmd (client, "color ");
	stuffcmd (client, ftos (top));
	stuffcmd (client, " ");
	stuffcmd (client, ftos (bottom));
	stuffcmd (client, "\n");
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

		// remove powerups
		client.items &= ~(IT_INVISIBILITY | IT_INVULNERABILITY | IT_SUIT | IT_QUAD);
		client.invisible_time = 0;
		client.invisible_finished = 0;
		client.invincible_time = 0;
		client.invincible_finished = 0;
		client.rad_time = 0;
		client.radsuit_finished = 0;
		client.super_time = 0;
		client.super_damage_finished = 0;
		client.effects &= ~EF_DIMLIGHT;
		client.modelindex = modelindex_player;

		SetPlayerColor (client, TAG_COLOR_IT_TOP, TAG_COLOR_IT_BOTTOM);

		client.air_finished = time;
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

		SetPlayerColor (client, TAG_COLOR_NOT_TOP, TAG_COLOR_NOT_BOTTOM);

		if (!client.solid)
			return;

		if (client.health <= 0)
			return;

		oldself = self;
		self = client;

		W_SetWeapon (0);

		self = oldself;

		centerprint (client, "You're no longer It!");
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

	return TRUE;
}

void(entity targ, entity inflictor, entity attacker, float damage) T_Tag =
{
	vector dir;

	if (!targ.takedamage)
		return;

	// used by buttons and triggers to set activator for target firing
	damage_attacker = attacker;

	// add to the damage total for clients, which will be sent as a single
	// message at the end of the frame
	if (targ.flags & FL_CLIENT)
	{
		targ.dmg_take = targ.dmg_take + ceil (damage);
		targ.dmg_inflictor = inflictor;
	}

	if ((inflictor != world) && (targ.movetype == MOVETYPE_WALK))
	{
		dir = targ.origin - (inflictor.absmin + inflictor.absmax) * 0.5;
		dir = normalize (dir);
		targ.velocity = targ.velocity + dir * damage * 8;
	}

	if (targ.flags & FL_GODMODE)
		return;
	if (targ.invincible_finished >= time)
	{
		if (targ.invincible_sound < time)
		{
			sound (targ, CHAN_ITEM, "items/protect3.wav", 1, ATTN_NORM);
			targ.invincible_sound = time + 2;
		}
		return;
	}

	TransferTag (targ, attacker);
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

	count = rint (random (0, count - 1));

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

	round_time = 0;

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

	for (ent = nextent (world); ent != world; ent = nextent (ent))
	{
		if (!(ent.flags & FL_CLIENT))
			continue;

		if (ent == client)
			centerprint (ent, "\sYou win!");
		else
			centerprint (ent, "You lose...");
	}

	UpdateFrags ();

	NextLevel ();
}

void() TagThink =
{
	if (intermission_running || gameover)
		return;

	if (round_time != 0 && round_time <= time)
	{
		TagEnd ();
		return;
	}

	if (tag_check_time != 0 && tag_check_time <= time)
	{
		tag_check_time = 0;

		if (GetTaggedPlayerCount () == 0)
			TagRandomPlayer ();
	}

	UpdateFrags ();
}

void() CheckTag =
{
	vector org;

	if (IsPlayerTagged (self))
		SetPlayerColor (self, TAG_COLOR_IT_TOP, TAG_COLOR_IT_BOTTOM);
	else
		SetPlayerColor (self, TAG_COLOR_NOT_TOP, TAG_COLOR_NOT_BOTTOM);

	if (intermission_running || gameover)
		return;

	// update the tag time
	self.tag_time = self.tag_save;

	if (self.health <= 0)
		return;

	if (!IsPlayerTagged (self))
		return;

	// add in the new time
	self.tag_time += time - self.tag_epoch;

	// increase max speed if tagged for long enough
	if (time - self.air_finished >= TAG_SPEED_TIME)
		self.maxspeed *= 1.25;

	if ((extensions & 2) && self.show_hostile <= time)
	{
		self.show_hostile = time + 0.1;

		// emit stink particles
		org_x = random (self.mins_x, self.maxs_x);
		org_y = random (self.mins_y, self.maxs_y);
		org_z = random (self.mins_z, self.maxs_z);
		org = self.origin + org * 0.5;
		particle (org, '0 0 1', TAG_PARTICLE_COLOR, 20);
	}
}
