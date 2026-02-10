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

#define TAG_TEAM_IT 1
#define TAG_TEAM_NOT 0

#define TAG_PARTICLE_COLOR 52

#define TAG_ROUND_TIME 300
#define TAG_WAIT_TIME 10
#define TAG_PREROUND_TIME 5
#define TAG_SPEED_TIME 30
#define TAG_AIM_TIME 30
#define TAG_TRANSFER_BUFF_TIME 5
#define TAG_TRANSFER_NERF_TIME 2

float round_time;
float wait_time;
float tag_check_time;

.float tag_time;
.float tag_save;
.float tag_epoch;

.float net_time;

// fixme: indeed! this is a hack
static nosave float tag_beginning;
static nosave float prev_round_time;
static nosave float powerup_time;
static nosave float prev_powerup_time;

float() IsRoundBeginning =
{
	if (intermission_running || gameover)
		return false;
	if (round_time - time <= TAG_ROUND_TIME)
		return false;
	return true;
}

float() IsRoundRunning =
{
	if (intermission_running || gameover)
		return false;
	if (round_time <= 0)
		return false;
	return true;
}

float() IsRoundOver =
{
	if (intermission_running || gameover)
		return true;
	return false;
}

float(entity client) IsPlayerTagged =
{
	return (client.flags & FL_CLIENT) != 0 && (client.items & IT_AXE) != 0;
}

void(entity client, float amount) ModifyTagTime =
{
	float save;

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

void(entity client, float late) ResetTagStats =
{
	client.tag_time = 0;
	if (late)
		// add half the time the player wasn't in the round
		client.tag_save = bound (0, TAG_ROUND_TIME - (round_time - time), TAG_ROUND_TIME) * 0.5;
	else
		client.tag_save = 0;
	client.tag_epoch = 0;
	client.armorvalue = 0;
	client.currentammo = 0;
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
		{
			// clean up projectiles
			// todo: make this more robust
			if (ent.classname == "missile" || ent.classname == "chaos")
				remove (ent);
			continue;
		}

		SetPlayerTagged (ent, false, world);

		ent.solid = SOLID_NOT;
	}

	for (ent = nextent (world); ent != world; ent = nextent (ent))
	{
		if (!(ent.flags & FL_CLIENT))
			continue;

		ResetTagStats (ent, false);

		oldself = self;
		self = ent;

		ClientSpawn ();

		self = oldself;
	}

	tag_check_time = time + TAG_PREROUND_TIME;

	ClientFeedbackAll ("feedback/prepare.wav");
	tag_beginning = 1;
	prev_round_time = -1;
	powerup_time = 0;
	prev_powerup_time = -1;

	// respawn any items that are dependent on players being tagged
	RespawnItems ();
}

void() RequestTagStart =
{
	if (!cheats && wait_time > time)
		return;
	if (IsRoundRunning () || IsRoundOver ())
		return;
	// todo: voting system
	TagStart ();
}

void() RequestTagEnd =
{
	if (cheats)
	{
		NextLevel (!IsRoundOver ());
		return;
	}
	if (wait_time > time)
		return;
	if (IsRoundRunning () || IsRoundOver ())
		return;
	// todo: voting system
	NextLevel (false);
}

void() InitTag =
{
	precache_sound ("misc/null.wav");
	precache_sound ("feedback/it.wav");
	precache_sound ("feedback/enemyit.wav");
	precache_sound ("feedback/prepare.wav");
	precache_sound ("feedback/ten.wav");
	precache_sound ("feedback/nine.wav");
	precache_sound ("feedback/eight.wav");
	precache_sound ("feedback/seven.wav");
	precache_sound ("feedback/six.wav");
	precache_sound ("feedback/five.wav");
	precache_sound ("feedback/four.wav");
	precache_sound ("feedback/three.wav");
	precache_sound ("feedback/two.wav");
	precache_sound ("feedback/one.wav");
	precache_sound ("feedback/fight.wav");
	precache_sound ("feedback/minute1.wav");
	precache_sound ("feedback/second30.wav");
	precache_sound ("feedback/second10.wav");
	precache_sound ("feedback/powerups.wav");

	round_time = -1;
	wait_time = time + TAG_WAIT_TIME;
}

void() QueueTagCheck =
{
	if (tag_check_time != 0)
		return;
	if (!IsRoundRunning () || IsRoundOver ())
		return;
	tag_check_time = time;
}

static void(entity client, float changing, float tm) CheckPlayerAlliance =
{
	float team;

	team = stof (infokey (client, "team"));

	// enforce teams so fte lets me use the autoid feature
	if (tm != team)
	{
		stuffcmd (client, "team ");
		stuffcmd (client, ftos (tm));
		stuffcmd (client, "\n");
	}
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

		RemovePowerups (client, false);
		RemoveWeapons (client, false);

		CheckPlayerAlliance (client, true, TAG_TEAM_IT);

		client.air_finished = time;
		client.swim_flag = time;
		client.show_hostile = time;

		oldself = self;
		self = client;

		W_SelectBestWeapon ();

		if (self.th_pain)
		{
			self.axhitme = true;
			self.pain_finished = time;
			self.th_pain (attacker, 0);
			self.axhitme = false;
		}

		self = oldself;

		ClientCenterPrint (client, "\sTag!\n""You're It!");

		if (tag_beginning == 2)
		{
			tag_beginning = 0;
			ClientFeedbackAllButOne ("feedback/fight.wav", client, "feedback/it.wav");
		}
		else
			ClientFeedbackAllButOne ("feedback/enemyit.wav", client, "feedback/it.wav");

		// allow any dormant power-ups to respawn
		RegenerateDormantPowerups ();
	}
	else
	{
		// save the added time
		ModifyTagTime (client, 0);

		client.items &= ~IT_AXE;

		CheckPlayerAlliance (client, true, TAG_TEAM_NOT);

		if (!client.solid)
			return;

		if (client.health <= 0)
			return;

		client.air_finished = time;

		oldself = self;
		self = client;

		W_SelectBestWeapon ();

		self = oldself;

		if (attacker != world)
			ClientCenterPrint (client, "You are no longer It!");
		else
			ClientCenterPrint (client, "");
	}
}

void() TagPlayer =
{
	SetPlayerTagged (self, true, world);
}

void() UntagPlayer =
{
	SetPlayerTagged (self, false, world);
}

float(entity to, entity from) TransferTag =
{
	if (!(to.flags & FL_CLIENT) || !(from.flags & FL_CLIENT))
		return false;

	if (!to.solid)
		return false;

	if (to.health <= 0)
		return false;

	// don't transfer if the player is already tagged
	if (IsPlayerTagged (to) || !IsPlayerTagged (from))
		return false;

	SetPlayerTagged (to, true, from);
	SetPlayerTagged (from, false, world);

	return true;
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
		return false; // no players to tag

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

		SetPlayerTagged (ent, true, world);

		return true;
	}

	return false;
}

static void() TagEnd =
{
	entity oldself, client;
	float best;

	round_time = -2;
	wait_time = 0;
	tag_check_time = 0;

	// determine which player has the lowest tag time
	// todo: handle ties, i guess

	client = world;
	best = 86400;

	oldself = self;

	for (self = nextent (world); self != world; self = nextent (self))
	{
		if (!(self.flags & FL_CLIENT))
			continue;

		SetPlayerTagged (self, false, world);

		if (self.tag_time < best)
		{
			client = self;
			best = self.tag_time;
		}

		ClientUpdateStats ();
	}

	self = oldself;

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
			ClientCenterPrint (ent, "\sYou win!");
		else
			ClientCenterPrint (ent, "You lose...");
	}
#endif

	NextLevel (true);
}

void(float t) AnnouncePowerups =
{
	if (powerup_time && (powerup_time <= t || t < time + 10))
		return;
#if 0
	dprint ("Announcing powerup wave in ");
	dprint (ftos (t - time - 5));
	dprint (" seconds\n");
#endif
	powerup_time = t;
	prev_powerup_time = -1;
}

static void() UpdateAnnouncerPowerups =
{
	float new_powerup_time;

	new_powerup_time = ceil (powerup_time - time);

	if (powerup_time <= time)
		powerup_time = 0;

	if (prev_powerup_time == new_powerup_time)
		return;
	prev_powerup_time = new_powerup_time;

	switch (new_powerup_time)
	{
	case 5: ClientFeedbackAll ("feedback/powerups.wav"); break;
	case 3: ClientFeedbackAll ("feedback/three.wav"); break;
	case 2: ClientFeedbackAll ("feedback/two.wav"); break;
	case 1: ClientFeedbackAll ("feedback/one.wav"); break;
	}
}

static void() UpdateAnnouncer =
{
	float new_round_time;

	// todo: do this on the client

	if (powerup_time && powerup_time <= time + 5)
	{
		if (round_time - time >= 15)
			UpdateAnnouncerPowerups ();

		if (powerup_time <= time)
			powerup_time = 0;
	}

	new_round_time = ceil (round_time - time);

	if (prev_round_time == new_round_time)
		return;
	prev_round_time = new_round_time;

	switch (new_round_time)
	{
	case 60: ClientFeedbackAll ("feedback/minute1.wav"); break;
	case 30: ClientFeedbackAll ("feedback/second30.wav"); break;
	case 10: ClientFeedbackAll ("feedback/second10.wav"); break;
	case 5: ClientFeedbackAll ("feedback/five.wav"); break;
	case 4: ClientFeedbackAll ("feedback/four.wav"); break;
	case 303:
	case 3: ClientFeedbackAll ("feedback/three.wav"); break;
	case 302:
	case 2: ClientFeedbackAll ("feedback/two.wav"); break;
	case 301:
	case 1: ClientFeedbackAll ("feedback/one.wav"); break;
	}
}

void() TagThink =
{
	if (wait_time > time)
		return;
	if (!IsRoundRunning () || IsRoundOver ())
		return;

	UpdateAnnouncer ();

	if (round_time <= time)
	{
		TagEnd ();
		return;
	}

	if (tag_check_time != 0 && tag_check_time <= time)
	{
		tag_check_time = 0;

		// hmm..
		if (tag_beginning == 1)
			tag_beginning = 2;

		if (GetTaggedPlayerCount () == 0)
			TagRandomPlayer ();

		if (tag_beginning != 0)
		{
			// hmm...
			tag_beginning = 0;
			ClientFeedbackAll ("feedback/fight.wav");
		}
	}

	ClientUpdateStatsAll ();
}

void() TagSpawn =
{
	if (IsRoundOver ())
		return;

	self.tag_epoch = time;

	if (!IsRoundRunning ())
	{
		W_SetWeapon (IT_AXE);
		return;
	}

	QueueTagCheck ();
	CheckTagPauseTime (self);
}

static void() CheckTrail =
{
	vector org, vel;

	if (!(extensions & EXT_PARTICLE) || self.show_hostile > time)
		return;

	self.show_hostile = time + 0.05;

	vel = self.velocity;
	vel_z = 0;

	if (vlen (vel) >= 240)
	{
		org_x = random (-self.size_x, self.size_x);
		org_y = random (-self.size_x, self.size_x);
		org_z = random (-self.size_x, self.size_x);
		org = self.origin + (self.mins + self.maxs) * 0.5 + org * 0.25;
		org -= vel * 0.025;

		// emit stink particles
		particle (org, normalize (vel), TAG_PARTICLE_COLOR + rint (random () * 11), 10);
	}
}

void() CheckTag =
{
	float air_time, swim_time;

	if (IsPlayerTagged (self))
		CheckPlayerAlliance (self, false, TAG_TEAM_IT);
	else
		CheckPlayerAlliance (self, false, TAG_TEAM_NOT);

	// update the tag time
	self.tag_time = self.tag_save;
	// add in the new time
	if (IsPlayerTagged (self))
		self.tag_time += time - self.tag_epoch;

	if (IsRoundOver ())
		return;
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

	air_time = time - self.air_finished;

	// increase max speed if tagged for long enough
	if (air_time >= TAG_SPEED_TIME)
		self.maxspeed *= 1.2;

	// make it easier to tag others if tagged for long enough
	if (air_time >= TAG_AIM_TIME)
		self.flags |= FL_AIM;

	CheckTrail ();
}
