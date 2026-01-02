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

#pragma noref 1

#define SSQC
#define QWSSQC

/*
==============================================================================

SOURCE FOR GLOBALVARS_T C STRUCTURE

==============================================================================
*/

// system globals
entity self;
entity other;
entity world;
float time;
float frametime;

entity newmis; // a new missile that should be simulated immediately

float force_retouch; // force all entities to touch triggers next frame

string mapname;

// propagated from level to level, used to keep track of completed episodes
float serverflags;

float total_secrets;
float total_monsters;

float found_secrets;
float killed_monsters;

// parms are used to encode information about clients across level changes
float parm1, parm2, parm3, parm4, parm5, parm6, parm7, parm8, parm9, parm10;
float parm11, parm12, parm13, parm14, parm15, parm16;

// global variables set by built in functions

// makevectors
vector v_forward, v_up, v_right;

// traceline
float trace_allsolid;
float trace_startsolid;
float trace_fraction;
vector trace_endpos;
vector trace_plane_normal;
float trace_plane_dist;
entity trace_ent;
float trace_inopen;
float trace_inwater;

entity msg_entity; // destination of single entity writes

// required prog functions

void() main; // only for testing

void() StartFrame;

void() PlayerPreThink;
void() PlayerPostThink;

void() ClientKill;
void() ClientConnect;
void() PutClientInServer;
void() ClientDisconnect;

// called when a client first connects to a server.
// sets parms so they can be saved off for restarts
void() SetNewParms;

// call to set parms for self so they can be saved for a level transition
void() SetChangeParms;

void end_sys_globals; // flag for structure dumping

/*
==============================================================================

SOURCE FOR ENTVARS_T C STRUCTURE

==============================================================================
*/

// system fields

.float modelindex;
.vector absmin, absmax;

.float ltime; // local time for entity
.float lastruntime; // allow entities to run out of sequence

.float movetype;
.float solid;

.vector origin;
.vector oldorigin;
.vector velocity;
.vector angles;
.vector avelocity;

.string classname;
.string model;
.float frame;
.float skin;
.float effects;

.vector mins, maxs;
.vector size;

.void() touch;
.void() use;
.void() think;
.void() blocked; // for doors or plats, called when can't push other

.float nextthink;
.entity groundentity;

// stats
.float health;
.float frags;
.float weapon;
.string weaponmodel;
.float weaponframe;
.float currentammo;
.float ammo_shells, ammo_nails, ammo_rockets, ammo_cells;

.float items;

.float takedamage;
.entity chain;
.float deadflag;

.vector view_ofs;

.float button0; // fire
.float button1; // use
.float button2; // jump

.float impulse; // weapon changes

.float fixangle;
.vector v_angle; // view / targeting angle for players

.string netname;

.entity enemy;

.float flags;

.float colormap;
.float team;

.float max_health;

.float teleport_time; // don't back up

.float armortype; // save this fraction of incoming damage
.float armorvalue;

.float waterlevel; // 0 = not in, 1 = feet, 2 = wast, 3 = eyes
.float watertype; // a contents value

.float ideal_yaw;
.float yaw_speed;

.entity aiment;

.entity goalentity; // a movetarget or an enemy

.float spawnflags;

.string target;
.string targetname;

// damage is accumulated through a frame. and sent as one single message,
// so the super shotgun doesn't generate huge messages
.float dmg_take;
.float dmg_save;
.entity dmg_inflictor;

.entity owner;
.vector movedir; // mostly for doors, but also used for waterjump

.string message;

.float sounds;

.string noise, noise1, noise2, noise3;

void end_sys_fields; // flag for structure dumping

/*
==============================================================================

VARS NOT REFERENCED BY C CODE

==============================================================================
*/

// constants

float FALSE = 0;
float TRUE = 1;

float FL_FLY = 1;
float FL_SWIM = 2;
float FL_CLIENT = 8;
float FL_INWATER = 16;
float FL_MONSTER = 32;
float FL_GODMODE = 64;
float FL_NOTARGET = 128;
float FL_ITEM = 256; // extra size against players and monsters
float FL_ONGROUND = 512;
float FL_PARTIALGROUND = 1024; // not all corners are valid
float FL_WATERJUMP = 2048; // player jumping out of water
float FL_JUMPRELEASED = 4096;
float FL_DOUBLEJUMP = 8192;

float MOVE_NORMAL = 0;
float MOVE_NOMONSTERS = 1;
float MOVE_MISSILE = 2;
float MOVE_HITMODEL = 4;
float MOVE_TRIGGERS = 16;
float MOVE_EVERYTHING = 32;
float MOVE_LAGGED = 64;
float MOVE_ENTCHAIN = 128;
float MOVE_OTHERONLY = 256;

float MOVETYPE_NONE = 0;
float MOVETYPE_WALK = 3; // player
float MOVETYPE_STEP = 4; // monster
float MOVETYPE_FLY = 5;
float MOVETYPE_TOSS = 6;
float MOVETYPE_PUSH = 7; // ignore world, push and crush
float MOVETYPE_NOCLIP = 8;
float MOVETYPE_FLYMISSILE = 9; // extra size against monsters
float MOVETYPE_BOUNCE = 10;
float MOVETYPE_BOUNCEMISSILE = 11; // extra size against monsters

float SOLID_NOT = 0;
float SOLID_TRIGGER = 1;
float SOLID_BBOX = 2; // missile
float SOLID_SLIDEBOX = 3; // player and monster
float SOLID_BSP = 4;

float RANGE_MELEE = 0;
float RANGE_NEAR = 1;
float RANGE_MID = 2;
float RANGE_FAR = 3;

float FIND_DIRECT = 0;
float FIND_INFORM = 1;
float FIND_DAMAGE = 2;

float DEAD_NO = 0;
float DEAD_DYING = 1;
float DEAD_DEAD = 2;
float DEAD_RESPAWNABLE = 3;

float DAMAGE_NO = 0;
float DAMAGE_YES = 1;
float DAMAGE_AIM = 2;

float CONTENT_EMPTY = -1;
float CONTENT_SOLID = -2;
float CONTENT_WATER = -3;
float CONTENT_SLIME = -4;
float CONTENT_LAVA = -5;
float CONTENT_SKY = -6;

float STATE_TOP = 0;
float STATE_BOTTOM = 1;
float STATE_UP = 2;
float STATE_DOWN = 3;

vector VEC_HULL_MIN = '-16 -16 -24';
vector VEC_HULL_MAX = '16 16 32';

vector VEC_HULL2_MIN = '-32 -32 -24';
vector VEC_HULL2_MAX = '32 32 64';

// protocol bytes
float SVC_UPDATESTAT = 3;
float SVC_TEMPENTITY = 23;
float SVC_KILLEDMONSTER = 27;
float SVC_FOUNDSECRET = 28;
float SVC_INTERMISSION = 30;
float SVC_FINALE = 31;
float SVC_CDTRACK = 32;
float SVC_SELLSCREEN = 33;
float SVC_SMALLKICK = 34;
float SVC_BIGKICK = 35;
float SVC_UPDATESTATLONG = 38;
float SVC_MUZZLEFLASH = 39;

float TE_SPIKE = 0;
float TE_SUPERSPIKE = 1;
float TE_GUNSHOT = 2;
float TE_EXPLOSION = 3;
float TE_TAREXPLOSION = 4;
float TE_LIGHTNING1 = 5;
float TE_LIGHTNING2 = 6;
float TE_WIZSPIKE = 7;
float TE_KNIGHTSPIKE = 8;
float TE_LIGHTNING3 = 9;
float TE_LAVASPLASH = 10;
float TE_TELEPORT = 11;
float TE_BLOOD = 12;
float TE_LIGHTNINGBLOOD = 13;

// sound channels
// channel 0 never willingly overrides
// other channels (1-7) allways override a playing sound on that channel
float CHAN_AUTO = 0;
float CHAN_WEAPON = 1;
float CHAN_VOICE = 2;
float CHAN_ITEM = 3;
float CHAN_BODY = 4;
float CHAN_NO_PHS_ADD = 8;

float SOUNDFLAG_RELIABLE = 1;
float SOUNDFLAG_FORCELOOP = 2;
float SOUNDFLAG_NOSPACIALISE = 4;
float SOUNDFLAG_NOREVERB = 32;
float SOUNDFLAG_FOLLOW = 64;
float SOUNDFLAG_NOREPLACE = 128;
float SOUNDFLAG_UNICAST = 256;
float SOUNDFLAG_SENDVELOCITY = 512;

float ATTN_NONE = 0;
float ATTN_NORM = 1;
float ATTN_IDLE = 2;
float ATTN_STATIC = 3;

float EF_BRIGHTLIGHT = 4;
float EF_DIMLIGHT = 8;
float EF_FLAG1 = 16;
float EF_FLAG2 = 32;
float EF_NODRAW = 16;
float EF_ADDITIVE = 32;
float EF_BLUE = 64;
float EF_RED = 128;
float EF_FULLBRIGHT = 512;
float EF_NOSHADOW = 4096;
float EF_NODEPTHTEST = 8192;
float EF_GREEN = 262144;
float EF_NOMODELFLAGS = 8388608;

float MF_ROCKET = 1;
float MF_GRENADE = 2;
float MF_GIB = 4;
float MF_ROTATE = 8;
float MF_TRACER = 16;
float MF_ZOMGIB = 32;
float MF_TRACER2 = 64;
float MF_TRACER3 = 128;

float SPAWNFLAG_NOT_EASY = 256;
float SPAWNFLAG_NOT_MEDIUM = 512;
float SPAWNFLAG_NOT_HARD = 1024;
float SPAWNFLAG_NOT_DEATHMATCH = 2048;

float MSG_BROADCAST = 0; // unreliable to all
float MSG_ONE = 1; // reliable to one (msg_entity)
float MSG_ALL = 2; // reliable to all
float MSG_INIT = 3; // write to the init string
float MSG_MULTICAST = 4;

float PRINT_LOW = 0;
float PRINT_MEDIUM = 1;
float PRINT_HIGH = 2;
float PRINT_CHAT = 3;

float MULTICAST_ALL = 0;
float MULTICAST_PHS = 1;
float MULTICAST_PVS = 2;
float MULTICAST_ALL_R = 3;
float MULTICAST_PHS_R = 4;
float MULTICAST_PVS_R = 5;

// globals

float super_secrets;

float movedist;
float gameover; // set when a rule exits

entity activator; // the entity that activated a trigger or brush

entity damage_attacker; // set by T_Damage
entity damage_inflictor;

// world (FIXME: make globals)
.string wad;
.string map;
.float worldtype;

.string killtarget;

// quakeed
.float light_lev; // not used by game
.float style;

// monsters
.void() th_stand;
.void() th_walk;
.void() th_run;
.void() th_missile;
.void() th_melee;
.void(entity attacker, float damage) th_pain;
.void() th_die;
.void() th_sight;
.float() th_checkattack;

.entity oldenemy; // mad at this player before taking damage

.float speed;

.float lefty;

.float search_time;
.float attack_state;

float AS_STRAIGHT = 1;
float AS_SLIDING = 2;
float AS_MELEE = 3;
float AS_MISSILE = 4;

// player
.float walkframe;

.float maxspeed;
.float gravity;
.float scale;
.float fatness;
.float alpha;
.float modelflags;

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

.float secrets;
.float secretflags;

// set to time + 1 whenever a client fires a weapon or takes damage.
// Used to alert monsters that otherwise would let the player go
.float show_hostile;

.float jump_flag;
.float swim_flag;
.float air_finished; // when time > air_finished, start drowning
.float bubble_count;
.string deathtype;

.string mdl;
.vector mangle;

.float t_length, t_width;

// doors, etc
.vector dest, dest1, dest2;
.float wait; // time from firing to restarting
.float delay; // time from activation to firing
.entity trigger_field;
.string noise4;

// monsters
.float pausetime;
.entity movetarget;

// doors
.float aflag;
.float dmg;

.float cnt;

.void() think1;
.vector finaldest, finalangle;

.float count;

// plats / doors / buttons
.float lip;
.float state;
.vector pos1, pos2; // top and bottom positions
.float height;

.float waitmin, waitmax;
.float distance;
.float volume;

// builtin functions

void(vector ang) makevectors = #1; // sets v_forward, v_right, v_up
void(entity e, vector o) setorigin = #2;
void(entity e, string m) setmodel = #3;
void(entity e, vector min, vector max) setsize = #4;
void() break = #6;
float() random = #7; // returns 0 - 1
void(entity e, float chan, string samp, float vol, float atten, optional float speedpct, optional float flags, optional float timeofs) sound = #8;
vector(vector v) normalize = #9;
void(string e) error = #10;
void(string e) objerror = #11;
float(vector v) vlen = #12;
float(vector v) vectoyaw = #13;
entity() spawn = #14;
void(entity e) remove = #15;

// sets trace_* globals
// nomonsters can be:
// An entity will also be ignored for testing if forent == test,
// forent->owner == test, or test->owner == forent
// a forent of world is ignored
void(vector v1, vector v2, float nomonsters, entity forent) traceline = #16;

entity() checkclient = #17; // returns a client to look for
entity(entity start, .string fld, string match) find = #18;
string(string s) precache_sound = #19;
string(string s) precache_model = #20;
void(entity client, string s) stuffcmd = #21;
entity(vector org, float rad) findradius = #22;
void(float level, string s) bprint = #23;
void(entity client, float level, string s) sprint = #24;
void(string s) dprint = #25;
string(float f) ftos = #26;
string(vector v) vtos = #27;
void() coredump = #28; // prints all edicts
void() traceon = #29; // turns statment trace on
void() traceoff = #30;
void(entity e) eprint = #31;
float(float yaw, float dist) walkmove = #32;
float(float yaw, float dist) droptofloor = #34; // TRUE if landed on floor
void(float style, string value) lightstyle = #35;
float(float v) rint = #36;
float(float v) floor = #37;
float(float v) ceil = #38;
float(entity e) checkbottom = #40;
float(vector v) pointcontents = #41;
float(float f) fabs = #43;
vector(entity e, float speed) aim = #44; // returns the auto-aim vector
float(string s) cvar = #45;
void(string s) localcmd = #46;
entity(entity e) nextent = #47; // for looping through all ents

void(vector o, vector d, float color, float count) particle = #48;

void() ChangeYaw = #49; // turn towards self.ideal_yaw at self.yaw_speed

vector(vector v) vectoangles = #51;

void(float to, float f) WriteByte = #52;
void(float to, float f) WriteChar = #53;
void(float to, float f) WriteShort = #54;
void(float to, float f) WriteLong = #55;
void(float to, float f) WriteCoord = #56;
void(float to, float f) WriteAngle = #57;
void(float to, string s) WriteString = #58;
void(float to, entity s) WriteEntity = #59;

float(float angle) sin = #60;
float(float angle) cos = #61;
float(float value) sqrt = #62;

void(float step) movetogoal = #67;

string(string s) precache_file = #68; // no effect except for -copy
void(entity e) makestatic = #69;
void(string s) changelevel = #70;

void(string var, string val) cvar_set = #72;

void(entity client, string s) centerprint = #73;

void(vector pos, string samp, float vol, float atten) ambientsound = #74;

// registered version only
string(string s) precache_model2 = #75;
string(string s) precache_sound2 = #76;
string(string s) precache_file2 = #77;

// set parms to the values at level start for coop respawn
void(entity e) setspawnparms = #78;
void(entity killer, entity killee) logfrag = #79;

string(entity e, string key) infokey = #80; // world = server info
float(string s) stof = #81;
void(vector where, float set) multicast = #82;

float(float a, float b, ...) min = #94;
float(float a, float b, ...) max = #95;
float(float minimum, float val, float maximum) bound = #96;

float(float value, float exp) pow = #97;

float(string extname) checkextension = #99;
float(__variant funcref) checkbuiltin = #0;
float(string builtinname) builtin_find = #100;

float(float number, float quantity) bitshift = #218;

void(float num, float type, .__variant fld) clientstat = #232;
void(float num, float type, string name) globalstat = #233;

string(string cvarname) cvar_string = #448;

#pragma noref 0
