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

#define SOUNDFLAG_MUSIC (SOUNDFLAG_FORCELOOP | SOUNDFLAG_NOSPACIALISE | SOUNDFLAG_ABSVOLUME | SOUNDFLAG_NOREVERB)
#define SOUNDFLAG_STINGER (SOUNDFLAG_NOSPACIALISE | SOUNDFLAG_NOREVERB)

#define CHAN_MUSIC_A 5
#define CHAN_MUSIC_B 6
#define CHAN_STINGER 7

#define SOUND_MUSIC_A "music/game0a.wav"
#define SOUND_MUSIC_B "music/game0b.wav"
#define SOUND_STINGER_START "music/start.wav"
#define SOUND_STINGER_VICTORY "music/victory.wav"
#define SOUND_STINGER_FAILURE "music/failure.wav"

static float music_track;
static float music_volume;
static float music_resume_time;

void() Music_Init =
{
	precache_sound (SOUND_MUSIC_A);
	precache_sound (SOUND_MUSIC_B);
	precache_sound (SOUND_STINGER_START);
	precache_sound (SOUND_STINGER_VICTORY);
	precache_sound (SOUND_STINGER_FAILURE);

	music_track = MUSIC_NONE;
	music_volume = autocvar (bgmvolume, 0.3);
	music_resume_time = 0;
}

void(float track) Music_Play =
{
	localcmd ("cd stop\n");

	if (track == MUSIC_START || track == MUSIC_VICTORY || track == MUSIC_FAILURE)
	{
		// temporarily override the current music track

		if (track == MUSIC_START)
			soundupdate (world, CHAN_STINGER, SOUND_STINGER_START, 1, ATTN_NONE, 0, SOUNDFLAG_STINGER, 0);
		else if (track == MUSIC_VICTORY)
		{
			soundupdate (world, CHAN_MUSIC_A, "", 0, ATTN_NONE, 0, 0, 0);
			soundupdate (world, CHAN_MUSIC_B, "", 0, ATTN_NONE, 0, 0, 0);
			soundupdate (world, CHAN_STINGER, SOUND_STINGER_VICTORY, 1, ATTN_NONE, 0, SOUNDFLAG_STINGER, 0);
		}
		else if (track == MUSIC_FAILURE)
		{
			soundupdate (world, CHAN_MUSIC_A, "", 0, ATTN_NONE, 0, 0, 0);
			soundupdate (world, CHAN_MUSIC_B, "", 0, ATTN_NONE, 0, 0, 0);
			soundupdate (world, CHAN_STINGER, SOUND_STINGER_FAILURE, 1, ATTN_NONE, 0, SOUNDFLAG_STINGER, 0);
		}

		if (music_track != MUSIC_NONE)
		{
			if (track == MUSIC_VICTORY || track == MUSIC_FAILURE)
				track = MUSIC_NONE;
			else
			{
				soundupdate (world, CHAN_MUSIC_A, SOUND_MUSIC_A, 0, ATTN_NONE, 0, SOUNDFLAG_MUSIC, 0);
				soundupdate (world, CHAN_MUSIC_B, SOUND_MUSIC_B, 0, ATTN_NONE, 0, SOUNDFLAG_MUSIC, 0);
				track = music_track;
			}
		}
		else
			track = MUSIC_GAME;

		music_resume_time = time + 2;
	}

	music_track = track;

	if (music_resume_time != 0)
		return;

	music_volume = autocvar (bgmvolume, 0.3);

	switch (track)
	{
	case MUSIC_GAME:
	{
		soundupdate (world, CHAN_MUSIC_A, SOUND_MUSIC_A, music_volume, ATTN_NONE, 0, SOUNDFLAG_MUSIC, 0);
		soundupdate (world, CHAN_MUSIC_B, SOUND_MUSIC_B, music_volume, ATTN_NONE, 0, SOUNDFLAG_MUSIC, 0);

		soundupdate (world, CHAN_MUSIC_B, SOUND_MUSIC_B, 0, ATTN_NONE, 0, SOUNDFLAG_MUSIC, 0);
		break;
	}
	case MUSIC_IT:
	{
		soundupdate (world, CHAN_MUSIC_A, SOUND_MUSIC_A, music_volume, ATTN_NONE, 0, SOUNDFLAG_MUSIC, 0);
		soundupdate (world, CHAN_MUSIC_B, SOUND_MUSIC_B, music_volume, ATTN_NONE, 0, SOUNDFLAG_MUSIC, 0);

		soundupdate (world, CHAN_MUSIC_A, SOUND_MUSIC_A, 0, ATTN_NONE, 0, SOUNDFLAG_MUSIC, 0);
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
	float volume;

	if (music_resume_time != 0)
	{
		if (music_resume_time > time)
			return;

		music_resume_time = 0;
		music_volume = -1;
	}

	volume = autocvar (bgmvolume, 0.3);

	// fixme: resume music if something like a sound restart stops it

	if (music_volume != volume)
		Music_Play (music_track);
}

void() Music_Stop =
{
	soundupdate (world, CHAN_MUSIC_A, "", 0, ATTN_NONE, 0, 0, 0);
	soundupdate (world, CHAN_MUSIC_B, "", 0, ATTN_NONE, 0, 0, 0);

	music_track = MUSIC_NONE;
	music_volume = autocvar (bgmvolume, 0.3);
	music_resume_time = 0;
}
