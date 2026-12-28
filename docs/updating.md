# Update and uninstall

## Updates

Once a day, when the game starts, Haulx asks GitHub whether there is a new release. If there is:

1. A notification tells you. **See what's new** opens the release notes in the menu.
2. **Update** downloads the release and checks it against its checksum. **Later** asks again
   another day, and **Skip this version** waits for the one after.
3. The new version starts the next time you start the game. The plugins that come with Haulx
   are updated then too.

Nothing is installed until you choose Update, and your own plugins and settings are never
touched.

> [!TIP]
> *Settings › Updates* turns the daily check off, and has **Check now**.

### Updating by hand

Download the new release and run the installer again with the game closed. It keeps your
settings and plugins.

## Uninstall

Close the game, then either:

- run the installer with `--uninstall`: `haulx-install.exe --uninstall`, or
- delete `haulx.dll` from the game's `bin/win_x64/plugins/` folder.

Your plugins and settings stay in `Documents/<game>/haulx/`. Delete that folder too if you want
them gone.

> [!NOTE]
> If Navigation replaced the game's route panel, turn Navigation off and close the game once
> before you uninstall: Haulx gives the game its panel back as the game closes.
