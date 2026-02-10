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
STUB(item_shells)
STUB(item_spikes)
STUB(item_rockets)
STUB(item_cells)
STUB(item_weapon)
STUB(info_player_start2)
STUB(testplayerstart)
STUB(info_player_coop)
STUB(trigger_monsterjump)
STUB(misc_teleporttrain)
STUB(air_bubbles)
STUB(viewthing)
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
