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

void(vector v1, vector v2, float mindot, float nomonsters, entity forent) tracecone =
{
	float best_allsolid, best_startsolid, best_fraction, best_plane_dist;
	float best_inopen, best_inwater, best_dot, best_takedamage, dist, dist2;
	float radius, dot;
	vector best_endpos, best_plane_normal, dir, dir2, org;
	entity best_ent, ent;

	best_allsolid = false;
	best_startsolid = false;
	best_fraction = 1;
	best_endpos = '0 0 0';
	best_plane_normal = '0 0 1';
	best_plane_dist = 0;
	best_ent = world;
	best_inopen = true;
	best_inwater = false;
	best_dot = mindot;
	best_takedamage = DAMAGE_NO;

	dir = v2 - v1;
	dist = vlen (dir);
	if (dist != 0)
		dir /= dist;
	else
		dir = '0 0 1';

	// todo: obey more engine rules, such as owner
	// todo: obey fte move flags
	// todo: determine how to best weight dot product and distance

	for (ent = nextent (world); ent != world; ent = nextent (ent))
	{
		if (!ent.solid || ent.solid == SOLID_TRIGGER)
			continue;
		if (ent == forent)
			continue;
		if ((nomonsters & MOVE_NOMONSTERS) && ent.solid != SOLID_BSP)
			continue;
		if (ent.takedamage < best_takedamage)
			continue;
		if (ent.movetype == SOLID_BSP && !ent.takedamage)
			continue;

		radius = max (ent.size_x, max (ent.size_y, ent.size_z));

		org = ent.origin + (ent.mins + ent.maxs) * 0.5;
		dir2 = org - v1;
		dist2 = vlen (dir2);

		if (dist2 - radius > dist)
			continue;

		if (dist2 != 0)
			dir2 /= dist2;
		else
			dir2 = '0 0 1';

		dot = dir * dir2;
#if 0
		dprint (ent.classname);
		dprint (": ");
		dprint (ftos (rint (dot * 100) / 100));
		dprint ("\n");
#endif
		if (dot < best_dot)
			continue;

		// check line of sight
		traceline (v1, org, MOVE_NOMONSTERS | (nomonsters & MOVE_LAGGED), ent);
		if (trace_fraction != 1)
			continue;

		// check obstructions
		traceline (v1, v1 + dir2 * dist, (nomonsters & ~MOVE_NOMONSTERS), forent);
		if (trace_fraction != 1 && trace_ent != ent)
			continue;
#if 0
		if (trace_fraction >= best_fraction)
			continue;
#endif

		best_allsolid = trace_allsolid;
		best_startsolid = trace_startsolid;
		if (trace_fraction == 1)
		{
			if (dist == 0)
				best_fraction = 0;
			else
				best_fraction = dist2 / dist;
			best_endpos = org;
		}
		else
		{
			best_fraction = trace_fraction;
			best_endpos = trace_endpos;
		}
		best_plane_normal = trace_plane_normal;
		best_plane_dist = trace_plane_dist;
		best_ent = ent;
		best_inopen = trace_inopen;
		best_inwater = trace_inwater;
		best_dot = dot;
		best_takedamage = ent.takedamage;
	}

	trace_allsolid = best_allsolid;
	trace_startsolid = best_startsolid;
	trace_fraction = best_fraction;
	trace_endpos = best_endpos;
	trace_plane_normal = best_plane_normal;
	trace_plane_dist = best_plane_dist;
	trace_ent = best_ent;
	trace_inopen = best_inopen;
	trace_inwater = best_inwater;
}
