# Building

[FTEQCC](https://fteqcc.org) is required to compile the game code.

Set your working directory to the `tag/src` directory and run `fteqcc64`. Alternatively, you can just put it in said directory and run it.

To compile a game module, run FTEQCC with one of the following configurations:

- **Server** - `fteqcc64`
- **Client** - `fteqcc64 -srcfile csprogs.src`
- **Menu** - `fteqcc64 -srcfile menu.src`

Successfully compiling all of them will result in `qwprogs.dat`, `csprogs.dat` and `menu.dat` being output to the `tag` directory.
