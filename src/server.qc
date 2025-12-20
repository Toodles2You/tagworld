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

#if 1
#define STUB(fn) void() fn = { remove (self); }
#else
#define STUB(fn)
#endif

STUB(monster_ogre)
STUB(monster_demon1)
STUB(monster_shambler)
STUB(monster_knight)
STUB(monster_army)
STUB(monster_wizard)
STUB(monster_dog)
STUB(monster_zombie)
STUB(monster_boss)
STUB(monster_tarbaby)
STUB(monster_hell_knight)
STUB(monster_fish)
STUB(monster_shalrath)
STUB(monster_enforcer)
STUB(monster_oldone)
STUB(event_lightning)
STUB(item_armor1)
STUB(item_armor2)
STUB(item_armorInv)
STUB(weapon_supershotgun)
STUB(weapon_nailgun)
STUB(weapon_supernailgun)
STUB(weapon_grenadelauncher)
STUB(weapon_rocketlauncher)
STUB(weapon_lightning)
STUB(item_shells)
STUB(item_spikes)
STUB(item_rockets)
STUB(item_cells)
STUB(item_weapon)
STUB(item_sigil)
STUB(info_player_start2)
STUB(testplayerstart)
STUB(info_player_coop)
STUB(misc_teleporttrain)
STUB(light_fluoro)
STUB(light_fluorospark)
STUB(light_globe)
STUB(light_flame_large_yellow)
STUB(light_flame_small_yellow)
STUB(light_flame_small_white)
STUB(misc_fireball)
STUB(trap_spikeshooter)
STUB(trap_shooter)
STUB(air_bubbles)
STUB(viewthing)
STUB(func_episodegate)
STUB(func_bossgate)
STUB(ambient_suck_wind)
STUB(ambient_drone)
STUB(ambient_flouro_buzz)
STUB(ambient_drip)
STUB(ambient_comp_hum)
STUB(ambient_thunder)
STUB(ambient_light_buzz)
STUB(ambient_swamp1)
STUB(ambient_swamp2)
STUB(misc_noisemaker)

/*
==============================================================================

MOVETARGET CODE

The angle of the movetarget effects standing and bowing direction, but has no
effect on movement, which allways heads to the next target.

targetname
must be present.  The name of this movetarget.

target
the next spot to move to.  If not present, stop here for good.

pausetime
The number of seconds to spend standing or bowing for path_stand or path_bow

==============================================================================
*/

void() path_corner = {}
