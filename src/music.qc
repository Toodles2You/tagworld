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

enum
{
	MUSIC_NONE = -1,
	MUSIC_GAME,
	MUSIC_IT,
	MUSIC_START,
	MUSIC_VICTORY,
	MUSIC_FAILURE,
};

#define SOUNDFLAG_MUSIC (SOUNDFLAG_FORCELOOP | SOUNDFLAG_NOSPACIALISE | SOUNDFLAG_ABSVOLUME | SOUNDFLAG_NOREVERB)
#define SOUNDFLAG_STINGER (SOUNDFLAG_NOSPACIALISE | SOUNDFLAG_NOREVERB)

#define SOUND_MUSIC_A "music/game%02.0fa.wav"
#define SOUND_MUSIC_B "music/game%02.0fb.wav"
#define SOUND_STINGER_START "music/start.wav"
#define SOUND_STINGER_VICTORY "music/victory.wav"
#define SOUND_STINGER_FAILURE "music/failure.wav"

static float music_type;
static float music_track;
static string music_track_a;
static string music_track_b;
static float music_volume;
static float music_check_time;
static float music_resume_time;

void() Music_Init =
{
	precache_sound (SOUND_STINGER_START);
	precache_sound (SOUND_STINGER_VICTORY);
	precache_sound (SOUND_STINGER_FAILURE);

	music_type = MUSIC_NONE;
	music_track = 0;
	music_track_a = "";
	music_track_b = "";
	music_volume = autocvar (bgmvolume, 0.3);
	music_check_time = 0;
	music_resume_time = 0;
}

void(float type) Music_Play =
{
	float music_pitch;

	if (music_type == MUSIC_NONE && type != MUSIC_NONE)
		localcmd ("music pause\n");

	music_pitch = serverkeyfloat ("*gamespeed", 100);
	if (music_pitch <= 0)
		music_pitch = 100;
	// note: pitches get truncated, which will cause distortion but, it's honestly kinda funny
	music_pitch = 10000 / music_pitch;

	if (type == MUSIC_START || type == MUSIC_VICTORY || type == MUSIC_FAILURE)
	{
		// temporarily override the current music track

		if (type == MUSIC_START)
			soundupdate (world, CHAN_STINGER, SOUND_STINGER_START, 1, ATTN_NONE, music_pitch, SOUNDFLAG_STINGER, 0);
		else if (type == MUSIC_VICTORY)
		{
			soundupdate (world, CHAN_MUSIC_A, "", 0, ATTN_NONE, 0, 0, 0);
			soundupdate (world, CHAN_MUSIC_B, "", 0, ATTN_NONE, 0, 0, 0);
			soundupdate (world, CHAN_STINGER, SOUND_STINGER_VICTORY, 1, ATTN_NONE, music_pitch, SOUNDFLAG_STINGER, 0);
		}
		else if (type == MUSIC_FAILURE)
		{
			soundupdate (world, CHAN_MUSIC_A, "", 0, ATTN_NONE, 0, 0, 0);
			soundupdate (world, CHAN_MUSIC_B, "", 0, ATTN_NONE, 0, 0, 0);
			soundupdate (world, CHAN_STINGER, SOUND_STINGER_FAILURE, 1, ATTN_NONE, music_pitch, SOUNDFLAG_STINGER, 0);
		}

		if (type == MUSIC_VICTORY || type == MUSIC_FAILURE)
			type = MUSIC_NONE;
		else if (music_type != MUSIC_NONE)
		{
			soundupdate (world, CHAN_MUSIC_A, music_track_a, 0, ATTN_NONE, music_pitch, SOUNDFLAG_MUSIC, 0);
			soundupdate (world, CHAN_MUSIC_B, music_track_b, 0, ATTN_NONE, music_pitch, SOUNDFLAG_MUSIC, 0);
			type = music_type;
		}
		else
			type = MUSIC_GAME;

		music_resume_time = time + 5;
	}

	music_type = type;

	if (music_resume_time != 0)
		return;

	music_volume = autocvar (bgmvolume, 0.3);

	if (menu)
		music_volume *= 0.25;

	switch (type)
	{
	case MUSIC_GAME:
	{
		soundupdate (world, CHAN_MUSIC_A, music_track_a, music_volume, ATTN_NONE, music_pitch, SOUNDFLAG_MUSIC, 0);
		soundupdate (world, CHAN_MUSIC_B, music_track_b, music_volume, ATTN_NONE, music_pitch, SOUNDFLAG_MUSIC, 0);

		soundupdate (world, CHAN_MUSIC_B, music_track_b, 0, ATTN_NONE, music_pitch, SOUNDFLAG_MUSIC, 0);
		break;
	}
	case MUSIC_IT:
	{
		soundupdate (world, CHAN_MUSIC_A, music_track_a, music_volume, ATTN_NONE, music_pitch, SOUNDFLAG_MUSIC, 0);
		soundupdate (world, CHAN_MUSIC_B, music_track_b, music_volume, ATTN_NONE, music_pitch, SOUNDFLAG_MUSIC, 0);

		soundupdate (world, CHAN_MUSIC_A, music_track_a, 0, ATTN_NONE, music_pitch, SOUNDFLAG_MUSIC, 0);
		break;
	}
	default:
	{
		soundupdate (world, CHAN_MUSIC_A, "", 0, ATTN_NONE, 0, 0, 0);
		soundupdate (world, CHAN_MUSIC_B, "", 0, ATTN_NONE, 0, 0, 0);
		break;
	}
	}
}

void() Music_Frame =
{
	if (music_resume_time != 0)
	{
		if (music_resume_time > time)
			return;

		music_check_time = 0;
		music_resume_time = 0;
		music_volume = -1;
	}

	if (music_check_time <= time)
	{
		music_check_time = time + 0.2;
		Music_Play (music_type);
	}
}

void() Music_Stop =
{
	soundupdate (world, CHAN_MUSIC_A, "", 0, ATTN_NONE, 0, 0, 0);
	soundupdate (world, CHAN_MUSIC_B, "", 0, ATTN_NONE, 0, 0, 0);

	music_type = MUSIC_NONE;
	music_track = 0;
	music_track_a = "";
	music_track_b = "";
	music_volume = autocvar (bgmvolume, 0.3);
	music_check_time = 0;
	music_resume_time = 0;

	localcmd ("music resume\n");
}

void(float track) Music_SetTrack =
{
	Music_Stop ();

	music_track = track;
	music_track_a = sprintf (SOUND_MUSIC_A, music_track);
	music_track_b = sprintf (SOUND_MUSIC_B, music_track);

	precache_sound (music_track_a);
	precache_sound (music_track_b);
}
