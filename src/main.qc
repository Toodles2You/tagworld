static int menu_active;
static int menu_ctrl;

string version;

void() m_init =
{
	version = cvar_string ("gameversion");
	setcursormode (TRUE, "", [0, 0], cvar ("vid_conautoscale"));
	current_menu = MENU_MAIN;
	menu_ctrl = FALSE;
}

void(vector screensize) m_draw =
{
	vector realsize = getproperty (VF_SCREENPSIZE);	
	float target_conauto = 2;
	if (realsize_y < 600)
		target_conauto = 1;
	else if (realsize_y < 900)
		target_conauto = 2;
	else if (realsize_y < 1440)
		target_conauto = 3;
	else
		target_conauto = 4;

	if (target_conauto != cvar ("vid_conautoscale"))
	{
		localcmd (sprintf ("vid_conautoscale %f\n", target_conauto));
		setcursormode (TRUE, "", [0, 0], target_conauto);
	}

	sui_begin (screensize_x, screensize_y);
	if (menu_active)
		DrawMenu (screensize);
	sui_menu_nav ();
	sui_end ();
}

static void() CloseMenu =
{
	setkeydest (0);
	menu_active = FALSE;
}

static void() OpenMenu =
{
	setkeydest (2);
	menu_active = TRUE;
}

float(float evtype, float scanx, float chary, float devid) Menu_InputEvent =
{
	if (menu_ctrl)
	{
		if (evtype == IE_KEYDOWN)
		{
			switch (scanx)
			{
			case 'v':
			case 'V':
			{
				menu_ctrl = FALSE;
				clipboard_get (0);
				menu_ctrl = TRUE;
				return TRUE;
			}
			}
			return FALSE;
		}
		else if (evtype == IE_KEYUP)
		{
			switch (scanx)
			{
			case K_LCTRL:
			case K_RCTRL:
			{
				menu_ctrl = FALSE;
				break;
			}
			}
			return FALSE;
		}
	}
	else if (evtype == IE_KEYDOWN)
	{
		switch (scanx)
		{
		case K_LCTRL:
		case K_RCTRL:
		{
			menu_ctrl = TRUE;
			return FALSE;
		}
		}
	}

	float used = sui_input_event (evtype, scanx, chary, devid);

	if (evtype == IE_KEYDOWN && !used)
	{
		switch (scanx)
		{
		case K_GP_MENU:
		{
			CloseMenu ();
			return TRUE;
		}
		}

		switch (getkeybind (scanx))
		{
		case "togglemenu":
		{
			CloseMenu ();
			return TRUE;
		}
		case "toggleconsole":
		{
			localcmd ("toggleconsole\n");
			return TRUE;
		}
		}
	}
	return FALSE;
}

float(string cmd) m_consolecommand =
{
	return FALSE;
}

void(float wantmode) m_toggle =
{
	if (menu_active)
		CloseMenu ();
	else
		OpenMenu ();
}

void() m_shutdown =
{
}
