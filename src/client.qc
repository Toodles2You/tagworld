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
	parm1 = 0;
	parm2 = 100;
	parm3 = 0;
	parm4 = 0;
	parm5 = 0;
	parm6 = 0;
	parm7 = 0;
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

void() ExitIntermission =
{
	GotoNextMap ();
}

void() IntermissionThink =
{
	if (time < intermission_exittime)
		return;

	if (!self.button0 && !self.button1 && !self.button2)
		return;

	ExitIntermission ();
}

void() execute_changelevel =
{
	entity pos;

	intermission_running = 1;

	// enforce a wait time before allowing changelevel
	intermission_exittime = time + 5;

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

void() ClientKill = {}

entity() SelectSpawnPoint =
{
	entity spot;
	entity thing;
	float pcount;

	spot = lastspawn;
	do {
		spot = find (spot, classname, "info_player_deathmatch");
		if (spot != world)
		{
			if (spot == lastspawn)
				return lastspawn;
			pcount = 0;
			thing = findradius (spot.origin, 32);
			while (thing)
			{
				if (thing.classname == "player")
					pcount = pcount + 1;
				thing = thing.chain;
			}
			if (pcount == 0)
			{
				lastspawn = spot;
				return spot;
			}
		}
	} while (spot != world);

	spot = find (world, classname, "info_player_start");
	if (!spot)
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
	self.movetype = MOVETYPE_WALK;
	self.max_health = 100;
	self.flags = FL_CLIENT;
	self.super_damage_finished = 0;
	self.radsuit_finished = 0;
	self.invisible_finished = 0;
	self.invincible_finished = 0;
	self.effects = 0;
	self.invincible_time = 0;

	DecodeLevelParms ();

	self.attack_finished = time;
	self.th_pain = player_pain;
	self.th_die = PlayerDie;

	self.deadflag = DEAD_NO;

	self.origin = spot.origin + '0 0 1';
	self.angles = spot.angles;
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

	player_stand1 ();

	makevectors (self.angles);
	spawn_tfog (self.origin + v_forward * 20);

	spawn_tdeath (self.origin, self);

	UntagPlayer ();
	QueueTagCheck ();
}

void() info_player_start = {}

void() info_player_deathmatch = {}

// for deathmatch; only called if a time or frag limit has expired
void() NextLevel =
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

	if (!(self.flags & FL_ONGROUND))
		return;

	if (!(self.flags & FL_JUMPRELEASED))
		return;

	self.flags = self.flags - (self.flags & FL_JUMPRELEASED);

	self.button2 = 0;
	if (self.super_damage_finished > time)
		sound (self, CHAN_BODY, "items/damage3.wav", 1, ATTN_NORM);
	else
	{
		r = random ();
		if (r < 0.4)
			sound (self, CHAN_BODY, "player/plyrjmp6.wav", 1, ATTN_NORM);
		else if (r < 0.8)
			sound (self, CHAN_BODY, "player/plyrjmp7.wav", 1, ATTN_NORM);
		else
			sound (self, CHAN_BODY, "player/plyrjmp8.wav", 1, ATTN_NORM);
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

	if (self.button2)
		PlayerJump ();
	else
		self.flags = self.flags | FL_JUMPRELEASED;
}

void() CheckPowerups =
{
	if (self.health <= 0)
		return;

	self.modelindex = modelindex_player;

	// sound and screen flash when items start to run out

	// invisibility
	if (self.invisible_finished)
	{
		if (self.invisible_sound < time)
		{
			sound (self, CHAN_AUTO, "items/inv3.wav", 0.5, ATTN_IDLE);
			self.invisible_sound = time + ((random () * 3) + 1);
		}

		if (self.invisible_finished < time + 3)
		{
			if (self.invisible_time == 1)
			{
				sprint (self, PRINT_HIGH, "Ring of Shadows magic is fading\n");
				stuffcmd (self, "bf\n");
				sound (self, CHAN_AUTO, "items/inv2.wav", 1, ATTN_NORM);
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
			self.items = self.items - IT_INVISIBILITY;
			self.invisible_finished = 0;
			self.invisible_time = 0;
		}

		self.frame = 0;
		self.modelindex = modelindex_eyes;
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
				sound (self, CHAN_AUTO, "items/protect2.wav", 1, ATTN_NORM);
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
			self.items = self.items - IT_INVULNERABILITY;
			self.invincible_time = 0;
			self.invincible_finished = 0;
		}
		if (self.invincible_finished > time)
			self.effects = self.effects | EF_DIMLIGHT;
		else
			self.effects = self.effects - (self.effects & EF_DIMLIGHT);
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
				sound (self, CHAN_AUTO, "items/damage2.wav", 1, ATTN_NORM);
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
			self.items = self.items - IT_QUAD;
			self.super_damage_finished = 0;
			self.super_time = 0;
		}
		if (self.super_damage_finished > time)
			self.effects = self.effects | EF_DIMLIGHT;
		else
			self.effects = self.effects - (self.effects & EF_DIMLIGHT);

		self.maxspeed *= 1.5;
		self.gravity *= 0.25;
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
				sound (self, CHAN_AUTO, "items/suit2.wav", 1, ATTN_NORM);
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
			self.items = self.items - IT_SUIT;
			self.rad_time = 0;
			self.radsuit_finished = 0;
		}
		else if (self.modelindex == modelindex_player)
			self.modelindex = modelindex_shield;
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
	if (self.deadflag)
		return;

	W_WeaponFrame ();

	// check to see if player landed and play landing sound
	if ((self.jump_flag < -300) && (self.flags & FL_ONGROUND) &&
		(self.health > 0))
	{
		sound (self, CHAN_VOICE, "player/land.wav", 1, ATTN_NORM);
		self.jump_flag = 0;
	}

	if (!(self.flags & FL_ONGROUND))
		self.jump_flag = self.velocity_z;

	CheckPowerups ();
}

void() ClientConnect =
{
	ResetTagStats (self);

	bprint (PRINT_HIGH, self.netname);
	bprint (PRINT_HIGH, " entered the game\n");

	// a client connecting during an intermission can cause problems
	if (intermission_running)
		GotoNextMap ();
}

void() ClientDisconnect =
{
	if (gameover)
	{
		self.classname = "";
		self.flags &= ~FL_CLIENT;
		return;
	}

	UntagPlayer ();
	QueueTagCheck ();

	bprint (PRINT_HIGH, self.netname);
	bprint (PRINT_HIGH, " left the game\n");

	sound (self, CHAN_BODY, "player/tornoff2.wav", 1, ATTN_NORM);

	self.classname = "";
	self.health = 0;
	self.takedamage = DAMAGE_NO;
	self.solid = SOLID_NOT;
	self.movetype = MOVETYPE_NONE;
	self.flags &= ~FL_CLIENT;
	self.deadflag = DEAD_DEAD;
	self.modelindex = 0;
}

void(entity targ, entity attacker) ClientObituary =
{
	if (targ.classname == "player")
	{
		bprint (PRINT_MEDIUM, targ.netname);
		bprint (PRINT_MEDIUM, " died\n");
	}
}
