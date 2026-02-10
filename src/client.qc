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

float SOUNDFLAG_NOTIFY = (SOUNDFLAG_NOSPACIALISE | SOUNDFLAG_NOREVERB | SOUNDFLAG_UNICAST);

float SPOT_SPAWN = 1;
float SPOT_VALID = 2048;

float gameover;
float intermission_running, intermission_exittime;
float restarting;

void() restartlevel =
{
	restarting = true;
	changelevel (mapname);
}

void() info_intermission = {}

void() SetChangeParms =
{
	if (restarting)
	{
		setspawnparms (self);
		return;
	}
	SetNewParms ();
	parm10 = self.items2;
}

void() SetNewParms =
{
	parm1 = (self.items & IT_AXE);
	parm2 = 100;
	parm8 = 0;
}

void() DecodeLevelParms =
{
	self.items = parm1;
	self.health = parm2;
	self.weapon = -1;

	if ((self.items & parm8))
		W_SetWeapon (parm8);
	else
		W_SelectBestWeapon ();

	self.items2 = parm10;
}

static entity() FindIntermission =
{
	entity spot;

	spot = SUB_FindRandomEntity ("info_intermission");

	if (spot != world)
		return spot;

	dprint ("FindIntermission: no info_intermission in level\n");

	spot = find (world, classname, "info_player_start");

	if (spot != world)
		return spot;

	spot = find (world, classname, "info_player_deathmatch");

	return spot;
}

string nextmap;

static void() GotoNextMap =
{
	string newmap;

	intermission_exittime = 0;

	if (intermission_running == -1 || cvar ("samelevel"))
	{
		intermission_running = -2;
		changelevel (mapname);
	}
	else
	{
		intermission_running = -1;
		newmap = infokey (world, mapname);
		if (newmap != "")
			changelevel (newmap);
		else if (nextmap != "")
			changelevel (nextmap);
		else
			changelevel ("tag1");
	}
}

static void() ExitIntermission =
{
	error ("level change failed");
}

void() IntermissionThink =
{
	if (intermission_running == 0)
		return;

	if (intermission_running == -1)
		GotoNextMap ();
	else if (intermission_running == -2)
		ExitIntermission ();

	if (intermission_exittime != 0 && intermission_exittime <= time)
		GotoNextMap ();
}

static void() EnterIntermission =
{
	entity pos;

	if (intermission_running != 0)
		return;

	intermission_running = 1;

	// enforce a wait time before allowing changelevel
	intermission_exittime = time + 10;

	pos = FindIntermission ();

	WriteByte (MSG_MULTICAST, SVC_INTERMISSION);
	WriteCoord (MSG_MULTICAST, pos.origin_x);
	WriteCoord (MSG_MULTICAST, pos.origin_y);
	WriteCoord (MSG_MULTICAST, pos.origin_z);
	WriteAngle (MSG_MULTICAST, pos.mangle_x);
	WriteAngle (MSG_MULTICAST, pos.mangle_y);
	WriteAngle (MSG_MULTICAST, pos.mangle_z);
	multicast (pos.origin, MULTICAST_ALL);

	other = find (world, classname, "player");
	while (other != world)
	{
		other.items &= ~IT_INVENTORY;
		other.invisible_finished = 0;
		other.invincible_finished = 0;
		other.super_damage_finished = 0;
		other.radsuit_finished = 0;
		other.weaponmodel = "";
		other.view_ofs = '0 0 0';
		other.angles = pos.mangle;
		other.fixangle = true;
		other.nextthink = time + 0.5;
		other.takedamage = DAMAGE_NO;
		other.solid = SOLID_NOT;
		other.movetype = MOVETYPE_NONE;
		other.modelindex = 0;
		setorigin (other, pos.origin);
		other = find (other, classname, "player");
	}
}

void() execute_changelevel =
{
	self.think = nullptr;
	self.nextthink = -1;

	EnterIntermission ();
}

void() changelevel_touch =
{
	float noexit;

	if (other.classname != "player")
		return;

	noexit = cvar ("noexit");
	if (noexit == 1 || (noexit == 2 && mapname != "start"))
	{
		T_Damage (other, self, self, 50000);
		return;
	}

	ClientActionPrint (other, PRINT_HIGH, "exited the level");

	nextmap = self.map;

	self.touch = nullptr;

	// we can't move people right now, because touch functions are called in the
	// middle of C movement code, so set a think time to do it
	self.think = execute_changelevel;
	self.nextthink = time + 0.1;

	SUB_UseTargets ();
}

void() trigger_changelevel =
{
	if (self.map == "")
		objerror ("no level");

	InitTrigger ();
	self.touch = changelevel_touch;
}

void() ClientSpawn =
{
	SetNewParms ();
	PutClientInServer ();
}

void() ClientKill =
{
	if (!IsRoundRunning ())
		return;
	if (self.pausetime >= time)
		return;
	Killed (self, self, self);
}

static float(vector org, float radius) GetPlayersInRadius =
{
	entity ent;
	for (ent = findradius (org, radius); ent != world; ent = ent.chain)
		if ((ent.flags & FL_CLIENT))
			return true;
	return false;
}

static float(string cls) GetValidSpawnPoints =
{
	float count;
	entity spot;

	count = 0;

	for (spot = find (world, classname, cls); spot != world; spot = find (spot, classname, cls))
		if (!GetPlayersInRadius (spot.origin, 32))
		{
			spot.spawnflags |= SPOT_VALID;
			count++;
		}
		else
			spot.spawnflags &= ~SPOT_VALID;

	return count;
}

entity(string cls) SelectRandomSpawnPoint =
{
	float count;
	entity spot;

	count = GetValidSpawnPoints (cls);

#if 0
	dprint (ftos (count));
	dprint (" valid spawn points\n");
#endif

	count = randomi (0, count - 1);

#if 0
	dprint (ftos (count));
	dprint (" selected\n");
#endif

	for (spot = find (world, classname, cls); spot != world; spot = find (spot, classname, cls))
	{
		if ((spot.spawnflags & SPOT_VALID))
		{
			if (count == 0)
				lastspawn = spot;
			count--;
		}
		spot.spawnflags &= ~SPOT_VALID;
	}

	return lastspawn;
}

entity() SelectPlayerSpawnPoint =
{
	entity spot;

	if (developer)
	{
		spot = find (world, classname, "info_player_start_test");

		if (spot != world)
			return spot;
	}

	spot = SelectRandomSpawnPoint ("info_player_deathmatch");

	if (spot != world)
		return spot;

	dprint ("PutClientInServer: no info_player_deathmatch in level\n");

	spot = find (world, classname, "info_player_start");

	if (spot != world)
		return spot;

	dprint ("PutClientInServer: no info_player_start in level\n");

	return world;
}

static void() ObserverSpawn =
{
	entity spot;

	spot = FindIntermission ();

	WriteByte (MSG_MULTICAST, SVC_INTERMISSION);
	WriteCoord (MSG_MULTICAST, spot.origin_x);
	WriteCoord (MSG_MULTICAST, spot.origin_y);
	WriteCoord (MSG_MULTICAST, spot.origin_z);
	WriteAngle (MSG_MULTICAST, spot.mangle_x);
	WriteAngle (MSG_MULTICAST, spot.mangle_y);
	WriteAngle (MSG_MULTICAST, spot.mangle_z);
	msg_entity = self;
	multicast ('0 0 0', MULTICAST_ONE_R);

	self.items &= ~IT_INVENTORY;
	self.invisible_finished = 0;
	self.invincible_finished = 0;
	self.super_damage_finished = 0;
	self.radsuit_finished = 0;
	self.weaponmodel = "";
	self.view_ofs = '0 0 0';
	self.angles = spot.mangle;
	self.fixangle = true;
	self.nextthink = time + 0.5;
	self.takedamage = DAMAGE_NO;
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
	self.modelindex = 0;
	setorigin (self, spot.origin);
}

void() PutClientInServer =
{
	KillPlayerHead ();

	self.button0 = 0;
	self.button1 = 0;
	self.button2 = 0;

	PlayerSpawn ();

	if (intermission_running)
	{
		ObserverSpawn ();
		return;
	}

	makevectors (self.angles);
	spawn_tfog (self.origin + v_forward * 20);

	spawn_tdeath (self.origin, self);
}

void() info_player_start = {}

void() info_player_deathmatch =
{
	self.spawnflags &= ~SPOT_VALID;
}

void() info_player_start_test =
{
	if (!developer || !(self.spawnflags & SPOT_SPAWN))
		remove (self);
}

// for deathmatch; only called if a time or frag limit has expired
void(float intermission) NextLevel =
{
	entity ent;

	if (intermission_running != 0)
	{
		if (!intermission)
			GotoNextMap ();
		return;
	}

	if (gameover)
		return;

	gameover = true;

	ent = find (world, classname, "trigger_changelevel");

	if (ent != world)
		nextmap = ent.map;
	else
		nextmap = "";

	if (!intermission)
	{
		GotoNextMap ();
		return;
	}

	if (ent == world)
	{
		ent = spawn ();
		ent.map = nextmap;
	}

	ent.touch = nullptr;

	if (ent.think != execute_changelevel)
	{
		ent.think = execute_changelevel;
		ent.nextthink = time + 0.1;
	}
}

void() ClientUpdateStats =
{
	float delta, secs, mins;

	if (IsRoundRunning ())
	{
		delta = ceil (round_time - time);
		mins = floor (delta / 60);
		secs = floor (delta - mins * 60);
		self.armorvalue = mins * 100 + secs;
		self.armorvalue = max (self.armorvalue, 0);
	}
	else
		self.armorvalue = round_time;

	mins = floor (self.tag_time / 60);
	secs = floor (self.tag_time - mins * 60);
	self.currentammo = mins * 100 + secs;
	self.currentammo = max (self.currentammo, 0);

	self.frags = -floor (self.currentammo);
}

void() ClientUpdateStatsAll =
{
	entity oldself;

	oldself = self;

	for (self = nextent (world); self != world; self = nextent (self))
		if ((self.flags & FL_CLIENT))
			ClientUpdateStats ();

	self = oldself;
}

void() ClientConnect =
{
	self.items2 = 0;

	self.secrets = 0;
	self.secretflags = 0;

	WriteByte (MSG_MULTICAST, SVC_UPDATESTATLONG);
	WriteByte (MSG_MULTICAST, STAT_FOUNDSECRETS);
	WriteLong (MSG_MULTICAST, 0);
	msg_entity = self;
	multicast ('0 0 0', MULTICAST_ONE_R);

	ResetTagStats (self, true);

	SetNewParms ();

	ClientActionPrint (self, PRINT_HIGH, "entered the game");

	self.movetype = MOVETYPE_WALK;

	InitPlayerHead ();
}

void() ClientDisconnect =
{
	if (!gameover)
	{
		UntagPlayer ();
		QueueTagCheck ();

		ClientActionPrint (self, PRINT_HIGH, "left the game"); // dissociation

		sound (self, CHAN_BODY, "player/tornoff2.wav", 1, ATTN_NORM);
	}

	KillPlayerHead ();

	self.classname = "";
	self.health = 0;
	self.takedamage = DAMAGE_NO;
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
	self.flags &= ~FL_CLIENT;
	self.deadflag = DEAD_DEAD;
	self.modelindex = 0;
}

void(entity client, entity inflictor, entity attacker) ClientObituary =
{
	if (!(client.flags & FL_CLIENT))
		return;

	if (IsRoundRunning ())
	{
		if (attacker != client && (attacker.flags & FL_CLIENT))
			ModifyTagTime (attacker, -3);

		ModifyTagTime (client, 15);
	}

	bprint (PRINT_MEDIUM, client.netname);

	switch (attacker.classname)
	{
	case "player":
	{
		if (client == attacker)
		{
			switch (inflictor.classname)
			{
			case "missile":
			{
				if (!randomi (0, 19))
					bprint (PRINT_MEDIUM, " rolled a 1\n");
				else
					bprint (PRINT_MEDIUM, " played with fire\n");
				break;
			}
			case "misc_explobox":
			case "misc_explobox2":
			{
				bprint (PRINT_MEDIUM, " exploded\n");
				break;
			}
			default:
			{
				bprint (PRINT_MEDIUM, " died by their own hands\n");
				break;
			}
			}
		}
		else
		{
			switch (inflictor.classname)
			{
			case "missile":
			{
				bprint (PRINT_MEDIUM, " caught ");
				bprint (PRINT_MEDIUM, attacker.netname);
				bprint (PRINT_MEDIUM, "'s fireball\n");
				break;
			}
			case "misc_explobox":
			case "misc_explobox2":
			{
				bprint (PRINT_MEDIUM, " was launched into orbit by ");
				bprint (PRINT_MEDIUM, attacker.netname);
				bprint (PRINT_MEDIUM, "\n");
				break;
			}
			default:
			{
				bprint (PRINT_MEDIUM, " died by ");
				bprint (PRINT_MEDIUM, attacker.netname);
				bprint (PRINT_MEDIUM, "'s hands\n");
				break;
			}
			}
		}
		break;
	}
	case "trigger_hurt":
	{
		bprint (PRINT_MEDIUM, " fell or something\n");
		break;
	}
	case "trigger_changelevel":
	{
		bprint (PRINT_MEDIUM, " exited existence\n");
		break;
	}
	case "door":
	{
		bprint (PRINT_MEDIUM, " got caught in the door\n");
		break;
	}
	case "plat":
	case "train":
	{
		bprint (PRINT_MEDIUM, " was squished\n");
		break;
	}
	case "teledeath":
	case "teledeath2":
	{
		if (attacker.classname == "teledeath")
			bprint (PRINT_MEDIUM, " was telefragged");
		else
			bprint (PRINT_MEDIUM, " was denied entry");

		if ((attacker.owner.flags & FL_CLIENT))
		{
			bprint (PRINT_MEDIUM, " by ");
			bprint (PRINT_MEDIUM, attacker.owner.netname);

			if (IsRoundRunning ())
				ModifyTagTime (attacker.owner, -3);
		}

		bprint (PRINT_MEDIUM, "\n");
		break;
	}
	case "teledeath3":
	{
		bprint (PRINT_MEDIUM, " made a deal with the devil\n");
		break;
	}
	case "trap_spikeshooter":
	case "trap_shooter":
	{
		if ((attacker.spawnflags & SPAWNFLAG_LASER))
			bprint (PRINT_MEDIUM, " was blasted\n");
		else
			bprint (PRINT_MEDIUM, " was punctured\n");
		break;
	}
	case "fireball":
	{
		bprint (PRINT_MEDIUM, " caught a fireball\n");
		break;
	}
	case "misc_explobox":
	case "misc_explobox2":
	{
		bprint (PRINT_MEDIUM, " exploded\n");
		break;
	}
	default:
	{
		bprint (PRINT_MEDIUM, " died mysteriously\n");
		break;
	}
	}
}

void(entity client, string message, string sample = "") ClientCenterPrint =
{
	if (message == "")
		return;
	centerprint (client, message);
	if (sample == "")
		return;
	ClientFeedback (client, sample);
}

void(entity client, string sample) ClientFeedback =
{
	if (sample == "")
		sample = "misc/null.wav";

	msg_entity = client;
	sound (client, CHAN_AUTO, sample, 1, ATTN_NORM, 0, SOUNDFLAG_NOTIFY);
}

void(string sample) ClientFeedbackAll =
{
	entity client;

	for (client = nextent (world); client != world; client = nextent (client))
		if ((client.flags & FL_CLIENT))
			ClientFeedback (client, sample);
}

void(string sample, entity client_one, string sample_one) ClientFeedbackAllButOne =
{
	entity client;

	for (client = nextent (world); client != world; client = nextent (client))
	{
		if (!(client.flags & FL_CLIENT))
			continue;

		if (client == client_one)
			ClientFeedback (client, sample_one);
		else
			ClientFeedback (client, sample);
	}
}

void(entity who, float level, string what) ClientActionPrint =
{
	entity client;

	for (client = nextent (world); client != world; client = nextent (client))
	{
		if (!(client.flags & FL_CLIENT))
			continue;

		if (client == who)
			sprint (client, level, "You");
		else
			sprint (client, level, who.netname);
	}

	bprint (level, " ");
	bprint (level, what);
	bprint (level, "\n");
}

void(entity who, float level, string what) ClientItemPrint =
{
	entity client;

	for (client = nextent (world); client != world; client = nextent (client))
	{
		if (!(client.flags & FL_CLIENT))
			continue;

		if (client == who)
			sprint (client, level, "You");
		else
			sprint (client, level, who.netname);
	}

	bprint (level, " got the ");
	bprint (level, what);
	bprint (level, "\n");
}
