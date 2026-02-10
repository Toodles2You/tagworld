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

// running
$frame axrun1 axrun2 axrun3 axrun4 axrun5 axrun6

$frame rockrun1 rockrun2 rockrun3 rockrun4 rockrun5 rockrun6

// standing
$frame stand1 stand2 stand3 stand4 stand5

$frame axstnd1 axstnd2 axstnd3 axstnd4 axstnd5 axstnd6
$frame axstnd7 axstnd8 axstnd9 axstnd10 axstnd11 axstnd12

// pain
$frame axpain1 axpain2 axpain3 axpain4 axpain5 axpain6

$frame pain1 pain2 pain3 pain4 pain5 pain6

// death
$frame axdeth1 axdeth2 axdeth3 axdeth4 axdeth5 axdeth6
$frame axdeth7 axdeth8 axdeth9

$frame deatha1 deatha2 deatha3 deatha4 deatha5 deatha6 deatha7 deatha8
$frame deatha9 deatha10 deatha11

$frame deathb1 deathb2 deathb3 deathb4 deathb5 deathb6 deathb7 deathb8
$frame deathb9

$frame deathc1 deathc2 deathc3 deathc4 deathc5 deathc6 deathc7 deathc8
$frame deathc9 deathc10 deathc11 deathc12 deathc13 deathc14 deathc15

$frame deathd1 deathd2 deathd3 deathd4 deathd5 deathd6 deathd7
$frame deathd8 deathd9

$frame deathe1 deathe2 deathe3 deathe4 deathe5 deathe6 deathe7
$frame deathe8 deathe9

// attacks
$frame nailatt1 nailatt2

$frame light1 light2

$frame rockatt1 rockatt2 rockatt3 rockatt4 rockatt5 rockatt6

$frame shotatt1 shotatt2 shotatt3 shotatt4 shotatt5 shotatt6

$frame axatt1 axatt2 axatt3 axatt4 axatt5 axatt6

$frame axattb1 axattb2 axattb3 axattb4 axattb5 axattb6

$frame axattc1 axattc2 axattc3 axattc4 axattc5 axattc6

$frame axattd1 axattd2 axattd3 axattd4 axattd5 axattd6

float modelindex_player, modelindex_eyes, modelindex_shield;

.float lefty;

.float items2;
.float walkframe;

.float attack_finished;
.float pain_finished;

.float invincible_finished;
.float invisible_finished;
.float super_damage_finished;
.float radsuit_finished;

.float invincible_time, invincible_sound;
.float invisible_time, invisible_sound;
.float super_time, super_sound;
.float rad_time;
.float fly_sound;

.float axhitme;

.float show_hostile;

.float jump_flag;
.float swim_flag;
.float air_finished;

.float pausetime;

.float step_flag;
.vector prev_origin;

void() PlayerSpawn =
{
	entity spot;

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
	self.ammo_shells = 0;
	self.ammo_nails = 0;
	self.ammo_rockets = 0;
	self.ammo_cells = 0;

	DecodeLevelParms ();

	self.attack_finished = time;
	self.pain_finished = time;
	self.th_pain = player_pain;
	self.th_die = PlayerDie;

	self.deadflag = DEAD_NO;
	// paustime is set by teleporters to keep the player from moving a while
	self.pausetime = 0;

	spot = SelectPlayerSpawnPoint ();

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
	self.oldorigin = self.origin;
	self.fixangle = true;

	if (modelindex_eyes == 0)
	{
		// oh, this is a hack!
		setmodel (self, "progs/eyes.mdl");
		modelindex_eyes = self.modelindex;
	}

	if (modelindex_shield == 0)
	{
		// oh, this is still a hack!
		setmodel (self, "progs/shield.mdl");
		modelindex_shield = self.modelindex;
	}

	if (modelindex_player == 0)
	{
		setmodel (self, "progs/player.mdl");
		modelindex_player = self.modelindex;
	}
	else
	{
		self.model = "progs/player.mdl";
		self.modelindex = modelindex_player;
	}

	setsize (self, VEC_HULL_MIN, VEC_HULL_MAX);

	self.view_ofs = '0 0 22';

	self.velocity = '0 0 0';
	self.jump_velocity = '0 0 0';
	self.prev_origin = self.origin;
	self.jump_flag = 0;
	self.step_flag = 0;

	PlayerStand ();

	TagSpawn ();
}

static void() CheckHastiness =
{
	if ((self.items & IT_QUAD))
		self.nextthink = time + 0.075;
}

void() player_stand1 = [$axstnd1, player_stand1]
{
	if (self.velocity_x || self.velocity_y)
	{
		PlayerRun ();
		return;
	}

	if ((self.items & IT_AXE) || round_time <= 0)
	{
		if (self.walkframe >= 12)
			self.walkframe = 0;
		self.frame = $axstnd1 + self.walkframe;
	}
	else
	{
		if (self.walkframe >= 5)
			self.walkframe = 0;
		self.frame = $stand1 + self.walkframe;
	}

	self.walkframe++;
}

void() PlayerStand =
{
	self.walkframe = 0;
	W_SetWeaponModel ();
	player_stand1 ();
}

static void() CheckFootsteps =
{
	float dist, r;
	vector vel;

	if ((self.items & IT_AXE))
		return;

	vel = self.origin - self.prev_origin;
	vel_z = 0;

	dist = vlen (vel);

	self.step_flag += dist;
	self.prev_origin = self.origin;

	if (!(self.flags & FL_ONGROUND))
		return;
	if (self.step_flag <= 95)
		return;
	self.step_flag = 95;
	if (dist < 72)
		return;

	r = random ();
	if (!self.lefty)
	{
		if (r < 0.5)
			sound (self, CHAN_STEP, "player/step1.wav", 0.5, ATTN_NORM);
		else
			sound (self, CHAN_STEP, "player/step2.wav", 0.5, ATTN_NORM);
	}
	else
	{
		if (r < 0.5)
			sound (self, CHAN_STEP, "player/step3.wav", 0.5, ATTN_NORM);
		else
			sound (self, CHAN_STEP, "player/step4.wav", 0.5, ATTN_NORM);
	}
	self.lefty = !self.lefty;
}

void() player_run = [$rockrun1, player_run]
{
	if (!(self.velocity_x || self.velocity_y))
	{
		PlayerStand ();
		return;
	}

	if ((self.items & IT_AXE) || round_time <= 0)
	{
		if (self.walkframe >= 6)
			self.walkframe = 0;
		self.frame = $axrun1 + self.walkframe;
	}
	else
	{
		if (self.walkframe >= 6)
			self.walkframe = 0;
		self.frame = self.frame + self.walkframe;
	}

	if (self.walkframe == 0 || self.walkframe == 3)
		CheckFootsteps ();

	self.walkframe++;

	CheckHastiness ();
}

void() PlayerRun =
{
	self.walkframe = 0;
	W_SetWeaponModel ();
	player_run ();
}

void() muzzleflash =
{
	WriteByte (MSG_MULTICAST, SVC_MUZZLEFLASH);
	WriteEntity (MSG_MULTICAST, self);
	multicast (self.origin, MULTICAST_PVS);
}

static void(float wf = 0) Attacking =
{
	self.weaponframe++;
	if (wf != 0 && self.weaponframe >= wf)
		self.weaponframe = 1;
	CheckHastiness ();
}

void() player_shot1 = [$shotatt1, player_shot2] { Attacking (); }
void() player_shot2 = [$shotatt2, player_shot3] { Attacking (); }
void() player_shot3 = [$shotatt3, player_shot4] { Attacking (); }
void() player_shot4 = [$shotatt4, player_shot5] { Attacking (); }
void() player_shot5 = [$shotatt5, player_shot6] { Attacking (); }
void() player_shot6 = [$shotatt6, PlayerRun] { Attacking (); }

static void(float wf, void() fn) PowerAttacking =
{
	Attacking ();
	makevectors (self.v_angle);
	if (W_ReadyAxePowerAttack ())
	{
		self.weaponframe = wf;
		self.think = fn;
	}
}

static void(float wf, void() fn) MeleeAttacking =
{
	Attacking ();
	// fixme: hack to show the impact frame for power attacks that end immediately
	if ((self.flags & FL_POWERATTACK))
		self.weaponframe = wf;
	makevectors (self.v_angle);
	if (W_FireAxe ())
	{
		self.weaponframe = wf;
		self.think = fn;
	}
}

void() player_axe1 = [$axatt1, player_axe2] { Attacking (); }
void() player_axe2 = [$axatt2, player_axe3] { PowerAttacking (2, player_axe2); }
void() player_axe3 = [$axatt3, player_axe4] { MeleeAttacking (3, player_axe3); }
void() player_axe4 = [$axatt4, PlayerRun] { Attacking (); }

void() player_axeb1 = [$axattb1, player_axeb2]
{
	self.weaponframe += 4;
	Attacking ();
}
void() player_axeb2 = [$axattb2, player_axeb3] { PowerAttacking (6, player_axeb2); }
void() player_axeb3 = [$axattb3, player_axeb4] { MeleeAttacking (7, player_axeb3); }
void() player_axeb4 = [$axattb4, PlayerRun] { Attacking (); }

void() player_axec1 = [$axattc1, player_axec2] { Attacking (); }
void() player_axec2 = [$axattc2, player_axec3] { PowerAttacking (2, player_axec2); }
void() player_axec3 = [$axattc3, player_axec4] { MeleeAttacking (3, player_axec3); }
void() player_axec4 = [$axattc4, PlayerRun] { Attacking (); }

void() player_axed1 = [$axattd1, player_axed2]
{
	self.weaponframe += 4;
	Attacking ();
}
void() player_axed2 = [$axattd2, player_axed3] { PowerAttacking (6, player_axed2); }
void() player_axed3 = [$axattd3, player_axed4] { MeleeAttacking (7, player_axed3); }
void() player_axed4 = [$axattd4, PlayerRun] { Attacking (); }

static void() PlayerNail =
{
	if (!self.button0)
	{
		PlayerRun ();
		return;
	}
	Attacking (9);
	SUB_AttackFinished (0.2);
}

void() player_nail1 = [$nailatt1, player_nail2] { PlayerNail (); }
void() player_nail2 = [$nailatt2, player_nail1] { PlayerNail (); }

static void() PlayerLightning =
{
	Attacking (5);
	self.effects |= EF_DIMLIGHT;
	makevectors (self.v_angle);
	W_FireLightning ();
}

void() player_light1 = [$light1, player_light2] { PlayerLightning (); }
void() player_light2 = [$light2, player_light1] { PlayerLightning (); }

void() player_rocket1 = [$rockatt1, player_rocket2] { Attacking (); }
void() player_rocket2 = [$rockatt2, player_rocket3] { Attacking (); }
void() player_rocket3 = [$rockatt3, player_rocket4] { Attacking (); }
void() player_rocket4 = [$rockatt4, player_rocket5] { Attacking (); }
void() player_rocket5 = [$rockatt5, player_rocket6] { Attacking (); }
void() player_rocket6 = [$rockatt6, PlayerRun] { Attacking (); }

static void() PainSound =
{
#if 0
	float rs;
#endif

	if (self.axhitme)
	{
		sound (self, CHAN_VOICE, "player/axhit1.wav", 1, ATTN_NORM);
		return;
	}

	if (self.pain_finished > time)
		return;
	self.pain_finished = time + 0.5;

#if 0
	if (self.invisible_finished > time)
		return;

	rs = rint ((random () * 5) + 1);

	if (rs == 1)
		sound (self, CHAN_VOICE, "player/pain1.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
	else if (rs == 2)
		sound (self, CHAN_VOICE, "player/pain2.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
	else if (rs == 3)
		sound (self, CHAN_VOICE, "player/pain3.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
	else if (rs == 4)
		sound (self, CHAN_VOICE, "player/pain4.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
	else if (rs == 5)
		sound (self, CHAN_VOICE, "player/pain5.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
	else
		sound (self, CHAN_VOICE, "player/pain6.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
#endif
}

void() player_pain1 = [$pain1, player_pain2] {}
void() player_pain2 = [$pain2, player_pain3] {}
void() player_pain3 = [$pain3, player_pain4] {}
void() player_pain4 = [$pain4, player_pain5] {}
void() player_pain5 = [$pain5, player_pain6] {}
void() player_pain6 = [$pain6, PlayerRun] {}

void() player_axpain1 = [$axpain1, player_axpain2] {}
void() player_axpain2 = [$axpain2, player_axpain3] {}
void() player_axpain3 = [$axpain3, player_axpain4] {}
void() player_axpain4 = [$axpain4, player_axpain5] {}
void() player_axpain5 = [$axpain5, player_axpain6] {}
void() player_axpain6 = [$axpain6, PlayerRun] {}

void(entity attacker, float damage) player_pain =
{
	PainSound ();

#if 0
	if (self.invisible_finished > time)
		return;

	if (self.weaponframe)
		return;

	if (self.weapon == IT_AXE)
		player_axpain1 ();
	else
		player_pain1 ();
#endif
}

#if 0
void() DeathSound =
{
	float rs;

	rs = rint ((random () * 4) + 1);

	if (rs == 1)
		sound (self, CHAN_VOICE, "player/death1.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
	else if (rs == 2)
		sound (self, CHAN_VOICE, "player/death2.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
	else if (rs == 3)
		sound (self, CHAN_VOICE, "player/death3.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
	else if (rs == 4)
		sound (self, CHAN_VOICE, "player/death4.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
	else
		sound (self, CHAN_VOICE, "player/death5.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
}
#endif

static void() PlayerDead =
{
	self.think = nullptr;
	self.nextthink = -1;
	// allow respawn after a certain time
	self.deadflag = DEAD_DEAD;
}

static void() GibPlayer =
{
	ThrowHead ("progs/h_player.mdl", self.health);
	ThrowGib ("progs/gib1.mdl", self.health);
	ThrowGib ("progs/gib2.mdl", self.health);
	ThrowGib ("progs/gib3.mdl", self.health);
	ThrowGib ("progs/gib4.mdl", self.health);
	ThrowGib ("progs/gib5.mdl", self.health);
	ThrowGib ("progs/gib6.mdl", self.health);

	PlayerDead ();

#if 0
	if (damage_attacker.classname == "teledeath" ||
		damage_attacker.classname == "teledeath2" ||
		damage_attacker.classname == "teledeath3")
	{
		sound (self, CHAN_VOICE, "player/teledth1.wav", 1, ATTN_NORM);
		return;
	}
#endif

#if 1
	sound (self, CHAN_VOICE, "player/gib.wav", 1, ATTN_NORM);
#else
	if (random () < 0.5)
		sound (self, CHAN_VOICE, "player/gib.wav", 1, ATTN_NORM);
	else
		sound (self, CHAN_VOICE, "player/udeath.wav", 1, ATTN_NORM);
#endif
}

void() PlayerDie =
{
#if 0
	float i;
#endif

	self.modelindex = modelindex_player;
	self.alpha = 0;

	DropBackpack ();

	self.items &= IT_AXE;
	self.ammo_shells = 0;
	self.ammo_nails = 0;
	self.ammo_rockets = 0;
	self.ammo_cells = 0;
	self.invisible_finished = 0;
	self.invincible_finished = 0;
	self.super_damage_finished = 0;
	self.radsuit_finished = 0;
	self.effects = 0;

	self.weaponmodel = "";
	self.weaponframe = 0;
	self.flags &= ~FL_POWERATTACK;
	self.touch = nullptr;
	self.view_ofs = '0 0 -8';
	self.deadflag = DEAD_DYING;
	self.solid = SOLID_NOT;
	self.flags &= ~FL_ONGROUND;
	self.movetype = MOVETYPE_TOSS;
	if (self.velocity_z < 10)
		self.velocity_z = self.velocity_z + random () * 300;

	self.pain_finished = time + 5;

	self.angles_x = 0;
	self.angles_z = 0;

#if 0
	if (self.health < -40)
	{
		GibPlayer ();
		return;
	}

	DeathSound ();

	if (self.weapon == IT_AXE)
	{
		player_die_ax1 ();
		return;
	}

	i = 1 + floor (random () * 6);

	if (i == 1)
		player_diea1 ();
	else if (i == 2)
		player_dieb1 ();
	else if (i == 3)
		player_diec1 ();
	else if (i == 4)
		player_died1 ();
	else
		player_diee1 ();
#else
	GibPlayer ();
#endif
}

void() player_diea1 = [$deatha1, player_diea2] {}
void() player_diea2 = [$deatha2, player_diea3] {}
void() player_diea3 = [$deatha3, player_diea4] {}
void() player_diea4 = [$deatha4, player_diea5] {}
void() player_diea5 = [$deatha5, player_diea6] {}
void() player_diea6 = [$deatha6, player_diea7] {}
void() player_diea7 = [$deatha7, player_diea8] {}
void() player_diea8 = [$deatha8, player_diea9] {}
void() player_diea9 = [$deatha9, player_diea10] {}
void() player_diea10 = [$deatha10, player_diea11] {}
void() player_diea11 = [$deatha11, player_diea11] { PlayerDead (); }

void() player_dieb1 = [$deathb1, player_dieb2] {}
void() player_dieb2 = [$deathb2, player_dieb3] {}
void() player_dieb3 = [$deathb3, player_dieb4] {}
void() player_dieb4 = [$deathb4, player_dieb5] {}
void() player_dieb5 = [$deathb5, player_dieb6] {}
void() player_dieb6 = [$deathb6, player_dieb7] {}
void() player_dieb7 = [$deathb7, player_dieb8] {}
void() player_dieb8 = [$deathb8, player_dieb9] {}
void() player_dieb9 = [$deathb9, player_dieb9] { PlayerDead (); }

void() player_diec1 = [$deathc1, player_diec2] {}
void() player_diec2 = [$deathc2, player_diec3] {}
void() player_diec3 = [$deathc3, player_diec4] {}
void() player_diec4 = [$deathc4, player_diec5] {}
void() player_diec5 = [$deathc5, player_diec6] {}
void() player_diec6 = [$deathc6, player_diec7] {}
void() player_diec7 = [$deathc7, player_diec8] {}
void() player_diec8 = [$deathc8, player_diec9] {}
void() player_diec9 = [$deathc9, player_diec10] {}
void() player_diec10 = [$deathc10, player_diec11] {}
void() player_diec11 = [$deathc11, player_diec12] {}
void() player_diec12 = [$deathc12, player_diec13] {}
void() player_diec13 = [$deathc13, player_diec14] {}
void() player_diec14 = [$deathc14, player_diec15] {}
void() player_diec15 = [$deathc15, player_diec15] { PlayerDead (); }

void() player_died1 = [$deathd1, player_died2] {}
void() player_died2 = [$deathd2, player_died3] {}
void() player_died3 = [$deathd3, player_died4] {}
void() player_died4 = [$deathd4, player_died5] {}
void() player_died5 = [$deathd5, player_died6] {}
void() player_died6 = [$deathd6, player_died7] {}
void() player_died7 = [$deathd7, player_died8] {}
void() player_died8 = [$deathd8, player_died9] {}
void() player_died9 = [$deathd9, player_died9] { PlayerDead (); }

void() player_diee1 = [$deathe1, player_diee2] {}
void() player_diee2 = [$deathe2, player_diee3] {}
void() player_diee3 = [$deathe3, player_diee4] {}
void() player_diee4 = [$deathe4, player_diee5] {}
void() player_diee5 = [$deathe5, player_diee6] {}
void() player_diee6 = [$deathe6, player_diee7] {}
void() player_diee7 = [$deathe7, player_diee8] {}
void() player_diee8 = [$deathe8, player_diee9] {}
void() player_diee9 = [$deathe9, player_diee9] { PlayerDead (); }

void() player_die_ax1 = [$axdeth1, player_die_ax2] {}
void() player_die_ax2 = [$axdeth2, player_die_ax3] {}
void() player_die_ax3 = [$axdeth3, player_die_ax4] {}
void() player_die_ax4 = [$axdeth4, player_die_ax5] {}
void() player_die_ax5 = [$axdeth5, player_die_ax6] {}
void() player_die_ax6 = [$axdeth6, player_die_ax7] {}
void() player_die_ax7 = [$axdeth7, player_die_ax8] {}
void() player_die_ax8 = [$axdeth8, player_die_ax9] {}
void() player_die_ax9 = [$axdeth9, player_die_ax9] { PlayerDead (); }

static void() ApplyCorpseFriction =
{
	float speed;

	if (!(self.flags & FL_ONGROUND))
		return;

	speed = vlen (self.velocity);
	speed -= 1200 * frametime;
	if (speed <= 0)
		self.velocity = '0 0 0';
	else
		self.velocity = speed * normalize (self.velocity);
}

static float() PlayerDeathThink =
{
	if (self.deadflag <= DEAD_DYING)
		return false;

	UpdatePlayerHead ();
	ApplyCorpseFriction ();

	if (!IsRoundRunning ())
	{
		if (self.deadflag != DEAD_RESPAWNABLE)
		{
			if (self.button2 || self.button1 || self.button0)
				// wait for all buttons released
				return true;

			self.deadflag = DEAD_RESPAWNABLE;
		}

		if (!self.button2 && !self.button1 && !self.button0)
			return true;
	}
	else if (self.deadflag != DEAD_RESPAWNABLE)
	{
		if (self.pain_finished > time)
			// wait for respawn time
			return true;

		self.deadflag = DEAD_RESPAWNABLE;
	}

	ClientSpawn ();

	return false;
}

static void() PlayerJump =
{
	float r;

	if (self.waterlevel >= 2)
		return;
	if (!(self.flags & FL_JUMPRELEASED))
		return;

	if (!(self.flags & FL_ONGROUND))
	{
		if (CanProcPowerup (self, IT_QUAD) && !(self.flags & FL_DOUBLEJUMP))
		{
			sound (self, CHAN_BODY, "items/damage3.wav", 1, ATTN_NORM, 0, SOUNDFLAG_FOLLOW);
			// todo: horizontal velocity
			self.jump_velocity = '0 0 0';
			if (self.velocity_z <= 360)
				self.jump_velocity_z = 360;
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
	if (self.pausetime > time)
	{
		self.movetype = MOVETYPE_NONE;
		self.maxspeed = 0;
		self.gravity = 0;
		self.velocity = '0 0 0';
		self.flags &= ~(FL_ONGROUND | FL_JUMPRELEASED);
	}
	else if (self.movetype == MOVETYPE_NONE)
		self.movetype = MOVETYPE_WALK;
}

/*
==============================================================================
PlayerPreThink

Called every frame before physics are run
==============================================================================
*/
void() PlayerPreThink =
{
	if (intermission_running || gameover)
		return;
	if (PlayerDeathThink ())
		return;

	self.maxspeed = 320;
	self.gravity = 1;
	self.flags &= ~FL_AIM;

	CheckTag ();

	if (!CheckJumpPad (self.groundentity))
	{
		if (self.button2)
			PlayerJump ();
		else
			self.flags |= FL_JUMPRELEASED;
	}

	CheckPauseTime ();
}

// check to see if player landed and play landing sound
static void() ApplyFallDamage =
{
	if (!(self.flags & FL_ONGROUND))
	{
		self.jump_flag = self.velocity_z;
		return;
	}

	self.flags &= ~FL_DOUBLEJUMP;

	if (self.jump_flag >= -300)
		return;

	if (self.deadflag == DEAD_NO && !(self.items & IT_AXE))
		sound (self, CHAN_VOICE, "player/land.wav", 1, ATTN_NORM);

	self.prev_origin = self.origin;
	self.jump_flag = 0;
	self.step_flag = 0;
}

/*
==============================================================================
PlayerPostThink

Called every frame after physics are run
==============================================================================
*/
void() PlayerPostThink =
{
	float i;

	if (self.impulse != 0)
	{
		i = self.impulse;
		self.impulse = 0;
		ImpulseCommand (i);
	}

	if (intermission_running || gameover)
	{
		ClientUpdateStats ();
		return;
	}

	if (self.deadflag != DEAD_NO)
	{
		ClientUpdateStats ();
		return;
	}

	ApplyJumpVelocity ();

	W_WeaponFrame ();

	if (self.t_width < 0 && (self.frame == $axatt2 || self.frame == $axattb2 ||
			self.frame == $axattc2 || self.frame == $axattd2))
		self.maxspeed *= 0.3;

	ApplyFallDamage ();

	CheckPowerups ();
	CheckPauseTime ();
	ClientUpdateStats ();
}
