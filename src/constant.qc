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

float STAT_HEALTH = 0;
float STAT_WEAPONMODELI = 2;
float STAT_AMMO = 3;
float STAT_ARMOR = 4;
float STAT_SHELLS = 6;
float STAT_NAILS = 7;
float STAT_ROCKETS = 8;
float STAT_CELLS = 9;
float STAT_ACTIVEWEAPON = 10;
float STAT_TOTALSECRETS = 11;
float STAT_TOTALMONSTERS = 12;
float STAT_FOUNDSECRETS = 13;
float STAT_KILLEDMONSTERS = 14;
float STAT_ITEMS = 15;

float STAT_ROUNDTIME = 32;
float STAT_TAGTIME = 33;

float IT_AXE = 4096;
float IT_SHOTGUN = 1;
float IT_SUPER_SHOTGUN = 2;
float IT_NAILGUN = 4;
float IT_SUPER_NAILGUN = 8;
float IT_GRENADE_LAUNCHER = 16;
float IT_ROCKET_LAUNCHER = 32;
float IT_LIGHTNING = 64;
float IT_EXTRA_WEAPON = 128;

float IT_SHELLS = 256;
float IT_NAILS = 512;
float IT_ROCKETS = 1024;
float IT_CELLS = 2048;

float IT_ARMOR1 = 8192;
float IT_ARMOR2 = 16384;
float IT_ARMOR3 = 32768;
float IT_SUPERHEALTH = 65536;

float IT_KEY1 = 131072;
float IT_KEY2 = 262144;

float IT_INVISIBILITY = 524288;
float IT_INVULNERABILITY = 1048576;
float IT_SUIT = 2097152;
float IT_QUAD = 4194304;

float IT_KEYS = (IT_KEY1 | IT_KEY2);
float IT_ARTS = (IT_INVISIBILITY | IT_INVULNERABILITY | IT_SUIT | IT_QUAD);
float IT_INVENTORY = (IT_KEYS | IT_ARTS | IT_SUPERHEALTH);

float IT2_RUNE1 = 32;
float IT2_RUNE2 = 64;
float IT2_RUNE3 = 128;
float IT2_RUNE4 = 256;
