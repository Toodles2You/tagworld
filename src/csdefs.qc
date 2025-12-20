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

#define CSQC
#define CSQC_SIMPLE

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

// sound channels
// channel 0 never willingly overrides
// other channels (1-7) allways override a playing sound on that channel
float CHAN_AUTO = 0;
float CHAN_WEAPON = 1;
float CHAN_VOICE = 2;
float CHAN_ITEM = 3;
float CHAN_BODY = 4;
float CHAN_NO_PHS_ADD = 8;

float SOUNDFLAG_FORCELOOP = 2;
float SOUNDFLAG_NOSPACIALISE = 4;
float SOUNDFLAG_ABSVOLUME = 16;
float SOUNDFLAG_NOREVERB = 32;
float SOUNDFLAG_FOLLOW = 64;
float SOUNDFLAG_NOREPLACE = 128;

float ATTN_NONE = 0;
float ATTN_NORM = 1;
float ATTN_IDLE = 2;
float ATTN_STATIC = 3;

enum
{
	MUSIC_NONE = -1,
	MUSIC_GAME,
	MUSIC_IT,
	MUSIC_START,
	MUSIC_VICTORY,
	MUSIC_FAILURE,
};

// globals

float intermission_time;
float intermission;
float player_localentnum;

// builtin functions

void() break = #6;
void(string e) error = #10;

void(entity e, float chan, string samp, float vol, float atten, optional float speedpct, optional float flags, optional float timeofs) sound = #8;
string(string s) precache_sound = #19;

void() traceon = #29; // turns statment trace on
void() traceoff = #30;
float(float v) rint = #36;
float(float v) floor = #37;
float(float v) ceil = #38;
float(float f) fabs = #43;
float(string s) cvar = #45;
void(string, ...) localcmd = #46;

void(string name, string value) cvar_set = #72;

float(string s) stof = #81;

float(string extname) checkextension = #99;
float(__variant funcref) checkbuiltin = #0;
float(string builtinname) builtin_find = #100;

float(string s) strlen = #114;
string(string s1, optional string s2, optional string s3, optional string s4, optional string s5, optional string s6, optional string s7, optional string s8) strcat = #115;
vector(string s) stov = #117;

float(float number, float quantity) bitshift = #218;

string(float ccase, float redalpha, float redchars, string str, ...) strconv = #224;

string(string name, optional float flags) precache_pic = #317;
float(vector position, float character, vector size, vector rgb, float alpha, optional float drawflag) drawcharacter = #320;
float(vector position, string pic, vector size, vector rgb, float alpha, optional float drawflag) drawpic = #322;
float(vector position, vector size, vector rgb, float alpha, optional float drawflag) drawfill = #323;
float(vector position, string text, vector size, vector rgb, float alpha, optional float drawflag) drawstring = #326;
float(vector position, string text, vector size, vector rgb, float alpha, optional float drawflag) drawrawstring = #321;

float(float stnum, optional float firstbit, optional float bitcount) getstatf = #331;

void(string cmdname, optional string desc) registercommand = #352;

string(float playernum, string keyname) getplayerkeyvalue = #348;

string(float n) argv = #442;

string(string cvarname) cvar_string = #448;

float(string str) tokenize_console = #514;

float(entity e, float channel, string newsample, float volume, float attenuation, float pitchpct, float flags, float timeoffset) soundupdate = #0:soundupdate;

string(string fmt, ...) sprintf = #627;

#pragma noref 0
