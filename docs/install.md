# Install Haulx

Installing takes about a minute. Haulx is one file in the game's folder plus its plugins in your
Documents, and the installer puts both in place for every copy of the game it finds.

## What you need

- **Euro Truck Simulator 2 or American Truck Simulator** from Steam, the Windows version.
- **Windows 10 or 11**, 64-bit. Or **Linux**, with the game running through Proton.
- The game running on **DirectX 11**. Haulx draws through DirectX 11, so it does not show with
  OpenGL.

> [!NOTE]
> On Linux, use the Windows version of the game through Proton, not the native Linux build. In
> Steam, open the game's *Properties › Compatibility* and pick a Proton version.

## Install it

1. Download `haulx-<version>.zip` from [Releases](https://github.com/xdziuba/haulx/releases/latest)
   and unpack it anywhere.
2. Close the game.
3. Run `haulx-install.exe` on Windows, or `./haulx-install` from a terminal on Linux. It finds
   ETS2 and ATS in all your Steam libraries and installs into each one.
4. Start the game with DirectX 11. Steam asks which way to start it the first time.
5. The game says that it found SDK plugins ("advanced SDK features"): choose **OK**. It asks at
   every start; that is the game, not Haulx.

Then press **Insert** in the game to open the Haulx menu. [Your first drive](first-drive.md)
shows what to do next.

> [!TIP]
> Windows may say that the installer comes from an unknown publisher. If you downloaded it from
> Releases, choose *More info › Run anyway*.

## Check your download

Each release lists the SHA-256 checksum of every file in `SHA256SUMS.txt`. To check that your
download has not been changed, compare it with:

```
certutil -hashfile haulx-0.1.0.zip SHA256     # Windows
sha256sum haulx-0.1.0.zip                     # Linux
```

> [!WARNING]
> Download Haulx only from the [GitHub releases](https://github.com/xdziuba/haulx/releases).
> Copies elsewhere may have been changed.

## What the installer does

- It copies `haulx.dll` into the game's `bin/win_x64/plugins/` folder, where the game looks for
  SDK plugins.
- It copies the plugins that come with Haulx into `Documents/<game>/haulx/plugins/`.
- Running it again for a new version keeps your settings and your own plugins.

## Installing by hand

If you would rather not run the installer:

1. Copy `haulx.dll` into `<game folder>/bin/win_x64/plugins/`. Make the `plugins` folder if it is
   not there.
2. Copy the folders in the archive's `plugins/` into `Documents/<game>/haulx/plugins/`.

`<game>` is `Euro Truck Simulator 2` or `American Truck Simulator`. On Linux, Documents is inside
the game's Proton prefix: see [Files and folders](files.md).
