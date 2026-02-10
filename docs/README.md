# TagWorld

*An unlucky Heretic, by the will of the malevolent gods, becomes afflicted with a divine disease. Keep away at all cost! If such fate befalls you, chase one you deem unworthy and pawn thy affliction off to them. Do not let It consume you.*

## Quick links

### [[TagWorld website]](https://toodles2you.itch.io/tagworld)
### [[Discussion board]](https://toodles2you.itch.io/tagworld/community)
### [[Issue tracker]](https://github.com/Toodles2You/tagworld/issues)

## Overview

*TagWorld* is an online multiplayer game that combines the classic childhood game of tag with fast paced arena shooter mechanics!

## Installing

Unzip the contents of the archive anywhere and run "fteqw64!"

## Troubleshooting

### Connection issues

If a hosted game isn't being listed in the in-game "Find" screen, try looking at the [Frag-Net server list](https://master.frag-net.com:27950/game/TagWorld). If listed there, click on it and use the `/<number>` address to connect via the in-game "Connect" screen.

If that doesn't work, you can try port forwarding port `27500`, setting `sv_public` to `0` in the `tag/server.cfg` file and then hosting a game. Your friends should be able to connect via your public IP address.

### Linux version not running

Downloads use official FTEQW release binaries, which may be linked to newer versions of standard libraries than those provided by your distro. If so, compiling the engine yourself is very easy. Visit the [FTEQW website](https://fteqw.org) for more info.

## Quake levels

Replacing the "id1" folder with the one included in copies of *Quake* allows you to play tag in its levels! *TagWorld* utilizes much of the same internal entity names and game logic.

### User levels

You can also download user made deathmatch levels off the internet to play tag in, as well! (Functionality and entertainment value may vary.)

If you're not in the mood to go idgames dumpster diving, The Council graciously offers a list of levels that endured "thorough testing" and "quality assurance."

- [dcdm3](https://quaddicted.com/files/idgames2/levels/deathmatch/d-f/dcdm3.zip)
- [dcdm4_id](https://quaddicted.com/files/idgames2/levels/deathmatch/d-f/dcdm4_id.zip)

## Modding

The [game code](https://github.com/Toodles2You/tagworld) and [map](https://toodles2you.itch.io/tagworld#download) source files are available to be tinkered with. Go nuts. You'll probably want a [QuakeC compiler](https://fteqcc.org) for the former and a [level editor](https://trenchbroom.github.io) plus [map compile tools](https://ericwa.github.io/ericw-tools) for the latter.

## Credits

### The team

- **Justin Keller** - Alchemist
- **Jon Freiberg** - Oracle - YouTube: [@ekie805](https://youtube.com/@ekie805)
- **Victor Martinez** - Craftsman
- **Sam O'Brien** - Bard - YouTube: [@quesogrande](https://youtube.com/@quesogrande)
- **Fyrehart** - Announcer
- **Chris Hoover** - Artist
- **Dusty** - UI Artist

### Special thanks

- [FTE Team](https://fteqw.org)
- [LibreQuake contributors](https://github.com/lavenderdotpet/LibreQuake/blob/main/docs/CREDITS)
- [Lunaran](https://lunaran.com)
- [shpuld](https://shp.itch.io)
- Bair

## License

The *TagWorld* data files and map source files are "All rights reserved."

The *TagWorld* game code source files are released under the [GPLv3](https://gnu.org/licenses/gpl-3.0.html) license. See [gpl-3.0.txt](gpl-3.0.txt) for more info.

The *TagWorld* documentation and entity definition file are available under the [FDLv1.3](https://gnu.org/licenses/fdl-1.3.html) license. See [fdl-1.3.txt](fdl-1.3.txt) for more info.
