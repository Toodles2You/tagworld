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

#define ZOOM_IN_TIME 0.3
#define ZOOM_OUT_TIME 0.15

float menu;

static float ancient_api, showscores, zoom, zoom_time;

static float() GetZoomAlpha =
{
	float a;
	a = time - zoom_time;
	if (zoom)
		a /= ZOOM_IN_TIME;
	else
		a /= ZOOM_OUT_TIME;
	a = bound (0, a, 1);
	return a;
}

static void() UpdateFieldOfView =
{
	float a, fov, fov2;

	if (!zoom && time - zoom_time >= ZOOM_OUT_TIME)
	{
		setsensitivityscaler (1);
		return;
	}

	fov = getproperty (VF_AFOV);
	fov2 = autocvar (r_zoom_fov, 22.5);

	a = GetZoomAlpha ();
	if (!zoom)
		a = 1 - a;
	if (a != 1)
	{
		a = a * a * (3 - 2 * a);
		fov2 = fov + (fov2 - fov) * a;
	}

	setproperty (VF_AFOV, fov2);
	setsensitivityscaler (fov2 / fov);
}

static void(float active) SetZoomActive =
{
	float t;

	if (zoom == active)
		return;

	if (active)
		t = ZOOM_IN_TIME;
	else
		t = ZOOM_OUT_TIME;
	zoom_time = time - t * (1 - GetZoomAlpha ());

	zoom = active;
}

void(float vwidth, float vheight, float notmenu) CSQC_UpdateView =
{
	vector virtsize;

	virtsize_x = vwidth;
	virtsize_y = vheight;
	virtsize_z = 0;

	menu = !notmenu;

	clearscene ();
	addentities (MASK_ENGINE | MASK_VIEWMODEL);
	UpdateFieldOfView ();
	setproperty (VF_MIN, '0 0 0');
	setproperty (VF_SIZE, virtsize);
	setproperty (VF_DRAWENGINESBAR, false);
	// only draw crosshair if we have a weapon
	if (!menu && getstatf (STAT_WEAPONMODELI, 0, 23))
		setproperty (VF_DRAWCROSSHAIR, true);
	renderscene ();

	if (ancient_api)
	{
#pragma warning disable F333
		virtsize_x = cvar ("vid_conwidth");
		virtsize_y = cvar ("vid_conheight");
#pragma warning enable F333
	}

	if (!intermission)
	{
		intermission_time = time;
		CSQC_DrawHud (virtsize, showscores);
	}
	CSQC_DrawScores (virtsize, showscores);
}

__wrap float(string cmdstr) CSQC_ConsoleCommand =
{
	string cmd;

	if (prior (cmdstr))
		return true;

	tokenize_console (cmdstr);
	cmd = argv (0);

	if (cmd == "+showscores")
		showscores = true;
	else if (cmd == "-showscores")
		showscores = false;
	if (cmd == "+zoom")
		SetZoomActive (true);
	else if (cmd == "-zoom")
		SetZoomActive (false);
	else if (cmd == "zoom_in" || cmd == "zoom_out")
		SetZoomActive (!zoom);
	else
		return false;

	return true;
}

__wrap void(float apilevel, string enginename, float engineversion) CSQC_Init =
{
	ancient_api = !apilevel && !enginename && !engineversion;

	prior (apilevel, enginename, engineversion);

	registercommand ("+showscores");
	registercommand ("-showscores");
	registercommand ("+zoom");
	registercommand ("-zoom");
	registercommand ("zoom_in");
	registercommand ("zoom_out");

	zoom = false;
	zoom_time = -666;
}

__weak void() CSQC_Input_Frame = {}
