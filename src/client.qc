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

float SPOT_VALID = 2048;

float modelindex_eyes, modelindex_shield, modelindex_player;

float intermission_running;
float intermission_exittime;
float restarting;

void() restartlevel =
{
	restarting = TRUE;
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
}

void() SetNewParms =
{
	parm1 = (self.items & IT_AXE);
	parm2 = 100;
	parm3 = 0;
	parm4 = 0;
	parm5 = 0;
	parm6 = 0;
	parm7 = 0;
	if (self.weapon == IT_AXE)
		parm8 = IT_AXE;
	else
		parm8 = 0;
	parm9 = 0;
}

void() DecodeLevelParms =
{
	SetNewParms ();

	self.items = parm1;
	self.health = parm2;
	self.armorvalue = parm3;
	self.ammo_shells = parm4;
	self.ammo_nails = parm5;
	self.ammo_rockets = parm6;
	self.ammo_cells = parm7;
	self.weapon = -1;
	W_SetWeapon (parm8);
	self.armortype = parm9 * 0.01;
}

entity() FindIntermission =
{
	entity spot;
	float cyc;

	spot = find (world, classname, "info_intermission");
	if (spot)
	{ // pick a random one
		cyc = random () * 4;
		while (cyc > 1)
		{
			spot = find (spot, classname, "info_intermission");
			if (!spot)
				spot = find (spot, classname, "info_intermission");
			cyc = cyc - 1;
		}
		return spot;
	}

	spot = find (world, classname, "info_player_start");
	if (!spot)
		dprint ("FindIntermission: no spot\n");

	return spot;
}

string nextmap;

void() GotoNextMap =
{
	if (cvar ("samelevel"))
		changelevel (mapname);
	else
		changelevel (nextmap);
}

static void() ExitIntermission =
{
	GotoNextMap ();
}

static void() IntermissionThink =
{
	if (time < intermission_exittime)
		return;

	ExitIntermission ();
}

void() execute_changelevel =
{
	entity pos;

	intermission_running = 1;

	// enforce a wait time before allowing changelevel
	intermission_exittime = time + 15;

	pos = FindIntermission ();

	WriteByte (MSG_ALL, SVC_INTERMISSION);
	WriteCoord (MSG_ALL, pos.origin_x);
	WriteCoord (MSG_ALL, pos.origin_y);
	WriteCoord (MSG_ALL, pos.origin_z);
	WriteAngle (MSG_ALL, pos.mangle_x);
	WriteAngle (MSG_ALL, pos.mangle_y);
	WriteAngle (MSG_ALL, pos.mangle_z);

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
		other.fixangle = TRUE;
		other.nextthink = time + 0.5;
		other.takedamage = DAMAGE_NO;
		other.solid = SOLID_NOT;
		other.movetype = MOVETYPE_NONE;
		other.modelindex = 0;
		setorigin (other, pos.origin);
		other = find (other, classname, "player");
	}
}

void() changelevel_touch =
{
	float noexit;

	if (other.classname != "player")
		return;

	noexit = cvar ("noexit");

	if ((noexit == 1) || ((noexit == 2) && (mapname != "start")))
	{
		T_Damage (other, self, self, 50000);
		return;
	}

	bprint (PRINT_HIGH, other.netname);
	bprint (PRINT_HIGH, " exited the level\n");

	nextmap = self.map;

	SUB_UseTargets ();

	self.touch = SUB_Null;

	// we can't move people right now, because touch functions are called in the
	// middle of C movement code, so set a think time to do it
	self.think = execute_changelevel;
	self.nextthink = time + 0.1;
}

void() trigger_changelevel =
{
	if (self.map == "")
		objerror ("chagnelevel trigger doesn't have map");

	InitTrigger ();
	self.touch = changelevel_touch;
}

void() respawn =
{
	SetNewParms ();
	PutClientInServer ();
}

void() ClientKill =
{
	if (round_time <= 0)
		return;
	if (self.pausetime >= time)
		return;
	Killed (self, self, self);
}

static float(vector org, float radius) GetPlayersInRadius =
{
	entity ent;
	for (ent = findradius (org, radius); ent != world; ent = ent.chain)
		if ((ent.flags & FL_CLIENT) != 0)
			return TRUE;
	return FALSE;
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

static entity(string cls) SelectRandomSpawnPoint =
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

	spot = world;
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

static entity() SelectSpawnPoint =
{
	entity spot;

	spot = SelectRandomSpawnPoint ("info_player_deathmatch");

	if (spot != world)
		return spot;

	spot = find (world, classname, "info_player_start");

	if (spot == world)
		dprint ("PutClientInServer: no info_player_start on level\n");

	return spot;
}

void() PutClientInServer =
{
	entity spot;

	spot = SelectSpawnPoint ();

	self.classname = "player";
	self.health = 100;
	self.takedamage = DAMAGE_AIM;
	self.solid = SOLID_SLIDEBOX;
	if (self.movetype != MOVETYPE_NOCLIP && self.movetype != MOVETYPE_FLY)
		self.movetype = MOVETYPE_WALK;
	self.max_health = 100;
	self.flags &= (FL_GODMODE | FL_NOTARGET);
	self.flags |= FL_CLIENT;
	self.air_finished = time - 999;
	self.swim_flag = time - 999;
	self.super_damage_finished = 0;
	self.radsuit_finished = 0;
	self.invisible_finished = 0;
	self.invincible_finished = 0;
	self.effects = 0;
	self.invincible_time = 0;

	DecodeLevelParms ();

	self.attack_finished = time;
	self.pain_finished = time;
	self.th_pain = player_pain;
	self.th_die = PlayerDie;

	self.deadflag = DEAD_NO;
	// paustime is set by teleporters to keep the player from moving a while
	self.pausetime = 0;

	if (spot == world)
	{
		self.origin = '0 0 1';
		self.origin_z -= self.mins_z;
		self.angles = '0 0 0';
	}
	else
	{
		self.origin = spot.origin + '0 0 1';
		self.angles = spot.angles;
	}
	self.fixangle = TRUE;

	// oh, this is a hack!
	setmodel (self, "progs/eyes.mdl");
	modelindex_eyes = self.modelindex;

	// oh, this is still a hack!
	setmodel (self, "progs/shield.mdl");
	modelindex_shield = self.modelindex;

	setmodel (self, "progs/player.mdl");
	modelindex_player = self.modelindex;

	setsize (self, VEC_HULL_MIN, VEC_HULL_MAX);

	self.view_ofs = '0 0 22';

	self.velocity = '0 0 0';
	self.jump_velocity = '0 0 0';
	self.prev_origin = self.origin;
	self.jump_flag = 0;
	self.step_flag = 0;

	PlayerStand ();

	QueueTagCheck ();
	CheckTagPauseTime (self);
	
	if (intermission_running)
	{
		spot = FindIntermission ();

		msg_entity = self;
		WriteByte (MSG_ONE, SVC_INTERMISSION);
		WriteCoord (MSG_ONE, spot.origin_x);
		WriteCoord (MSG_ONE, spot.origin_y);
		WriteCoord (MSG_ONE, spot.origin_z);
		WriteAngle (MSG_ONE, spot.mangle_x);
		WriteAngle (MSG_ONE, spot.mangle_y);
		WriteAngle (MSG_ONE, spot.mangle_z);

		self.items &= ~IT_INVENTORY;
		self.invisible_finished = 0;
		self.invincible_finished = 0;
		self.super_damage_finished = 0;
		self.radsuit_finished = 0;
		self.weaponmodel = "";
		self.view_ofs = '0 0 0';
		self.angles = spot.mangle;
		self.fixangle = TRUE;
		self.nextthink = time + 0.5;
		self.takedamage = DAMAGE_NO;
		self.solid = SOLID_NOT;
		self.movetype = MOVETYPE_NONE;
		self.modelindex = 0;
		setorigin (self, spot.origin);

		return;
	}

	makevectors (self.angles);
	spawn_tfog (self.origin + v_forward * 20);

	spawn_tdeath (self.origin, self);
}

static void() SpawnPoint =
{
	self.spawnflags &= ~SPOT_VALID;
}

void() info_player_start =
{
	SpawnPoint ();
}

void() info_player_deathmatch =
{
	SpawnPoint ();
}

// for deathmatch; only called if a time or frag limit has expired
void(float intermission) NextLevel =
{
	entity o;

	if (mapname == "start")
	{
		mapname = "e1m1";
		o = spawn ();
		o.map = mapname;
	}
	else
	{
		o = find (world, classname, "trigger_changelevel");

		if (!o)
		{
			mapname = "start";
			o = spawn ();
			o.map = mapname;
		}
	}

	nextmap = o.map;
	gameover = TRUE;

	if (!intermission)
	{
		GotoNextMap ();
		return;
	}

	if (o.nextthink < time)
	{
		o.think = execute_changelevel;
		o.nextthink = time + 0.1;
	}
}

void() PlayerDeathThink =
{
	float forward;

	if (self.flags & FL_ONGROUND)
	{
		forward = vlen (self.velocity);
		forward = forward - 1200 * frametime;
		if (forward <= 0)
			self.velocity = '0 0 0';
		else
			self.velocity = forward * normalize (self.velocity);
	}

	if (round_time <= 0)
	{
		// wait for all buttons released
		if (self.deadflag == DEAD_DEAD)
		{
			if (self.button2 || self.button1 || self.button0)
				return;
			self.deadflag = DEAD_RESPAWNABLE;
			return;
		}

		if (!self.button2 && !self.button1 && !self.button0)
			return;
	}
	else
	{
		// wait for respawn time
		if (self.deadflag == DEAD_DEAD)
		{
			if (self.pain_finished > time)
				return;
			self.deadflag = DEAD_RESPAWNABLE;
		}
	}

	self.button0 = 0;
	self.button1 = 0;
	self.button2 = 0;
	respawn ();
}

void() PlayerJump =
{
	float r;

	if (self.waterlevel >= 2)
		return;

	if (!(self.flags & FL_JUMPRELEASED))
		return;

	if (!(self.flags & FL_ONGROUND))
	{
		if (self.super_damage_finished > time && !(self.flags & FL_DOUBLEJUMP))
		{
			sound (self, CHAN_BODY, "items/damage3.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
			// todo: horizontal velocity
			self.jump_velocity = '0 0 0';
			self.jump_velocity_z = 360;
			self.fly_sound = time;
			self.flags |= FL_DOUBLEJUMP;
		}
		return;
	}

	self.flags &= ~(FL_JUMPRELEASED | FL_DOUBLEJUMP);

	self.button2 = 0;
	r = random ();
	if (r < 0.4)
		sound (self, CHAN_BODY, "player/plyrjmp6.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
	else if (r < 0.8)
		sound (self, CHAN_BODY, "player/plyrjmp7.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
	else
		sound (self, CHAN_BODY, "player/plyrjmp8.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
	self.prev_origin = self.origin;
	self.step_flag = 0;
}

static void() CheckPauseTime =
{
	if (self.movetype == MOVETYPE_NOCLIP || self.movetype == MOVETYPE_FLY)
	{
		self.pausetime = time;
		return;
	}
	// teleporters can force a non-moving pause time
	if (time < self.pausetime)
	{
		self.maxspeed = 0;
		self.gravity = 0;
		self.velocity = '0 0 0';
		self.flags &= ~(FL_ONGROUND | FL_JUMPRELEASED);
	}
}

/*
==============================================================================
PlayerPreThink

Called every frame before physics are run
==============================================================================
*/
void() PlayerPreThink =
{
	if (intermission_running)
	{
		IntermissionThink ();
		return;
	}

	if (self.view_ofs == '0 0 0')
		return; // intermission or finale

	makevectors (self.v_angle);

	if (self.deadflag >= DEAD_DEAD)
	{
		PlayerDeathThink ();
		return;
	}

	if (self.deadflag == DEAD_DYING)
		return;

	self.maxspeed = 320;
	self.gravity = 1;

	CheckTag ();

	if (!CheckJumpPad (self.groundentity))
	{
		if (self.button2)
			PlayerJump ();
		else
			self.flags = self.flags | FL_JUMPRELEASED;
	}

	CheckPauseTime ();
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
	client.effects &= ~(EF_DIMLIGHT | EF_RED | EF_BLUE | EF_GREEN);
	client.modelindex = modelindex_player;
	client.alpha = 0;
}

static void() CheckPowerups =
{
	if (self.health <= 0)
		return;

	self.modelindex = modelindex_player;
	self.alpha = 0;

	// sound and screen flash when items start to run out

	// invisibility
	if (self.invisible_finished)
	{
		if (self.invisible_finished < time + 3)
		{
			if (self.invisible_time == 1)
			{
				sprint (self, PRINT_HIGH, "Invisibility is fading\n");
				stuffcmd (self, "bf\n");
				sound (self, CHAN_AUTO, "items/inv2.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
				self.invisible_time = time + 1;
			}

			if (self.invisible_time < time)
			{
				self.invisible_time = time + 1;
				stuffcmd (self, "bf\n");
			}
		}

		if (self.invisible_finished < time)
		{
			self.items &= ~IT_INVISIBILITY;
			self.invisible_finished = 0;
			self.invisible_time = 0;
		}
		if (self.invisible_finished > time)
		{
			self.frame = 0;
			self.modelindex = modelindex_eyes;
		}
	}

	// invincibility
	if (self.invincible_finished)
	{
		if (self.invincible_finished < time + 3)
		{
			if (self.invincible_time == 1)
			{
				sprint (self, PRINT_HIGH, "Protection is almost burned out\n");
				stuffcmd (self, "bf\n");
				sound (self, CHAN_AUTO, "items/protect2.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
				self.invincible_time = time + 1;
			}

			if (self.invincible_time < time)
			{
				self.invincible_time = time + 1;
				stuffcmd (self, "bf\n");
			}
		}

		if (self.invincible_finished < time)
		{
			self.items &= ~IT_INVULNERABILITY;
			self.invincible_time = 0;
			self.invincible_finished = 0;
		}
		if (self.invincible_finished > time)
			self.effects |= EF_RED;
		else
			self.effects &= ~EF_RED;
	}

	// super damage
	if (self.super_damage_finished)
	{
		if (self.super_damage_finished < time + 3)
		{
			if (self.super_time == 1)
			{
				sprint (self, PRINT_HIGH, "Haste is wearing off\n");
				stuffcmd (self, "bf\n");
				sound (self, CHAN_AUTO, "items/damage2.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
				self.super_time = time + 1;
			}

			if (self.super_time < time)
			{
				self.super_time = time + 1;
				stuffcmd (self, "bf\n");
			}
		}

		if (self.super_damage_finished < time)
		{
			self.items &= ~IT_QUAD;
			self.super_damage_finished = 0;
			self.super_time = 0;
		}
		if (self.super_damage_finished > time)
			self.effects |= EF_BLUE;
		else
			self.effects &= ~EF_BLUE;

		self.maxspeed *= 1.3;
	}

	// suit
	if (self.radsuit_finished)
	{
		if (self.radsuit_finished < time + 3)
		{
			if (self.rad_time == 1)
			{
				sprint (self, PRINT_HIGH, "Shield is failing\n");
				stuffcmd (self, "bf\n");
				sound (self, CHAN_AUTO, "items/suit2.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
				self.rad_time = time + 1;
			}

			if (self.rad_time < time)
			{
				self.rad_time = time + 1;
				stuffcmd (self, "bf\n");
			}
		}

		if (self.radsuit_finished < time)
		{
			self.items &= ~IT_SUIT;
			self.rad_time = 0;
			self.radsuit_finished = 0;
		}
		if (self.radsuit_finished > time)
		{
#if 0
			self.effects |= EF_GREEN;
#endif
			if (self.modelindex == modelindex_player)
				self.modelindex = modelindex_shield;
		}
		else
			self.effects &= ~EF_GREEN;
	}
}

/*
==============================================================================
PlayerPostThink

Called every frame after physics are run
==============================================================================
*/
void() PlayerPostThink =
{
	if (self.view_ofs == '0 0 0')
		return; // intermission or finale

	if (self.impulse)
		ImpulseCommands ();

	if (self.deadflag)
		return;

	if (ApplyJumpVelocity ())
	{
		self.prev_origin = self.origin;
		self.jump_flag = 0;
		self.step_flag = 0;
	}

	W_WeaponFrame ();

	// check to see if player landed and play landing sound
	if ((self.jump_flag < -300) && (self.flags & FL_ONGROUND) &&
		(self.health > 0))
	{
		sound (self, CHAN_VOICE, "player/land.wav", 1, ATTN_NORM);
		self.prev_origin = self.origin;
		self.jump_flag = 0;
		self.step_flag = 0;
	}

	if (!(self.flags & FL_ONGROUND))
		self.jump_flag = self.velocity_z;
	else
		self.flags &= ~FL_DOUBLEJUMP;

	CheckPowerups ();
	CheckPauseTime ();
}

void() ClientConnect =
{
	self.secrets = 0;
	self.secretflags = 0;

	msg_entity = self;
	WriteByte (MSG_ONE, SVC_UPDATESTAT);
	WriteByte (MSG_ONE, STAT_FOUNDSECRETS);
	WriteByte (MSG_ONE, 0);

	ResetTagStats (self, TRUE);

	bprint (PRINT_HIGH, self.netname);
	bprint (PRINT_HIGH, " entered the game\n");

	self.movetype = MOVETYPE_WALK;
}

void() ClientDisconnect =
{
	if (!gameover)
	{
		UntagPlayer ();
		QueueTagCheck ();

		bprint (PRINT_HIGH, self.netname);
		bprint (PRINT_HIGH, " left the game\n");

		sound (self, CHAN_BODY, "player/tornoff2.wav", 1, ATTN_NORM);
	}

	self.classname = "";
	self.health = 0;
	self.takedamage = DAMAGE_NO;
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
	self.flags &= ~FL_CLIENT;
	self.deadflag = DEAD_DEAD;
	self.modelindex = 0;
}

void(entity client, entity attacker) ClientObituary =
{
	if (!(client.flags & FL_CLIENT))
		return;

	if (!intermission_running && !gameover && round_time > 0)
	{
		if (client == attacker)
			ModifyTagTime (client, 30);
		else
		{
			if ((attacker.flags & FL_CLIENT))
				ModifyTagTime (attacker, -3);

			ModifyTagTime (client, 15);
		}
	}

	bprint (PRINT_MEDIUM, client.netname);

	switch (attacker.classname)
	{
	case "player":
	{
		if (client == attacker)
			bprint (PRINT_MEDIUM, " died by their own hands\n");
		else if (client.axhitme)
		{
			bprint (PRINT_MEDIUM, " was poked too hard by ");
			bprint (PRINT_MEDIUM, attacker.netname);
			bprint (PRINT_MEDIUM, "\n");
		}
		else
		{
			bprint (PRINT_MEDIUM, " died by ");
			bprint (PRINT_MEDIUM, attacker.netname);
			bprint (PRINT_MEDIUM, "'s hands\n");
		}
		break;
	}
	case "trigger_hurt":
	{
		bprint (PRINT_MEDIUM, " was in the wrong place\n");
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
	{
		bprint (PRINT_MEDIUM, " was telefragged");

		if ((attacker.owner.flags & FL_CLIENT))
		{
			bprint (PRINT_MEDIUM, " by ");
			bprint (PRINT_MEDIUM, attacker.owner.netname);

			ModifyTagTime (attacker.owner, -3);
		}

		bprint (PRINT_MEDIUM, "\n");
		break;
	}
	case "teledeath2":
	{
		bprint (PRINT_MEDIUM, " was denied entry");

		if ((attacker.owner.flags & FL_CLIENT))
		{
			bprint (PRINT_MEDIUM, " by ");
			bprint (PRINT_MEDIUM, attacker.owner.netname);

			ModifyTagTime (attacker.owner, -3);
		}

		bprint (PRINT_MEDIUM, "\n");
		break;
	}
	case "teledeath3":
	{
		bprint (PRINT_MEDIUM, " should've brought better protection\n");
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
		bprint (PRINT_MEDIUM, " died\n");
		break;
	}
	}
}
