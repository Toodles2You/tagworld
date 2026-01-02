# TagWorld

*An unlucky Heretic, by the will of the malevolent gods, becomes afflicted with a divine disease. Keep away at all cost! If such fate befalls you, chase one you deem unworthy and pawn thy affliction off to them. Do not let It consume you.*

## Overview

*TagWorld* is an online multiplayer game that combines the classic childhood game of tag with fast paced arena shooter mechanics!

Originally made in one week for [7dfps 2025](https://itch.io/jam/7dfps).

## Installing

Unzip the contents of the archive anywhere and run "fteqw64!"

Be sure to keep an eye on the [official website](https://toodles2you.itch.io/tagworld) for updates!

## Troubleshooting

### Connection issues

Ad-hoc connection issues have been reported in recent Windows versions of FTEQW.

If a hosted game isn't being listed in the in-game "Find" screen, try looking at the [Frag-Net server list](https://master.frag-net.com:27950/game/TagWorld). If listed there, click on it and use the `/<number>` address to connect via the in-game "Connect" screen.

If that doesn't work, you can try port forwarding port `27500`, setting `sv_public` to `0` in the `tag/server.cfg` file and then hosting a game. Your friends should be able to connect via your public IP address.

Apologies for the inconvenience. We're looking into resolving the issue.

### Linux version not running

Downloads use official FTEQW release binaries, which may be linked to newer versions of standard libraries than those provided by your distro. If so, compiling the engine yourself is very easy. Visit the [FTEQW website](https://fteqw.org) for more info.

## Quake compatibility

Replacing the "id1" folder with the one included in copies of *Quake* allows you to play tag in its levels! *TagWorld* utilizes much of the same internal entity names and game logic.

### User levels

You can also download [user made deathmatch levels](https://quaddicted.com/files/idgames2/levels) off the internet to play tag in, as well! (Functionality and entertainment value may vary.)

If you're not in the mood to go idgames dumpster diving, The Council graciously offers a list of levels that endured "thorough testing" and "quality assurance."

- [dcdm3](https://quaddicted.com/files/idgames2/levels/deathmatch/d-f/dcdm3.zip)
- [dcdm4_id](https://quaddicted.com/files/idgames2/levels/deathmatch/d-f/dcdm4_id.zip)

## Modding

The [game code and map source files](https://toodles2you.itch.io/tagworld#download) are available to be downloaded and tinkered with. Go nuts. You'll probably want a [QuakeC compiler](https://fteqcc.org) for the former and a [level editor](https://trenchbroom.github.io) plus [map compile tools](https://ericwa.github.io/ericw-tools) for the latter.

### Building

See [src-docs/BUILDING.md](src-docs/BUILDING.md) for detailed instructions.

## Credits

### The team

- **Justin Keller** - Alchemist
- **Jon Freiberg** - Oracle - YouTube: [@ekie805](https://youtube.com/@ekie805)
- **Victor Martinez** - Craftsman
- **Sam O'Brien** - Bard - YouTube: [@quesogrande](https://youtube.com/@quesogrande)

### Special thanks

- id Software
- [FTE Team](https://fteqw.org)
- [LibreQuake contributors](https://github.com/lavenderdotpet/LibreQuake/blob/main/docs/CREDITS)
- [shpuld](https://shp.itch.io)
- Bair

## License

The *TagWorld* data files and map source files are "All rights reserved."

The game code source files are released under the [GPLv2](https://gnu.org/licenses/old-licenses/gpl-2.0.html) license. See [src-docs/COPYING](src-docs/COPYING) for more info.
