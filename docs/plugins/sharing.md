# Sharing your plugin

Your plugin is its folder. To share it, zip the folder; the player unpacks it into their
`Documents/<game>/haulx/plugins/` folder and turns it on in the menu.

## Before you share

- [ ] `haulx-dev check <folder>` reports no problems.
- [ ] It has a `description`, a one-line `summary` and an `author`.
- [ ] It has an `icon` and a `color`, so it is easy to find in the list and the dock.
- [ ] It asks only for the permissions it uses, each with a `[why]`.
- [ ] Anything risky has a `warning` in the manifest: the player sees it first.
- [ ] Its settings have plain labels and hints, and sensible defaults.
- [ ] It works in the Daylight theme as well as the dark ones.

## New versions

Raise `version` in the manifest. If the new version asks for a permission the old one did not have,
Haulx asks the player again before it runs. Settings and storage are kept, so a new version should
cope with values an old one saved.

> [!TIP]
> Keep a short list of what changed in each version in your plugin's description or a `CHANGELOG.md`
> next to it. Players read it.

## Where to put it

A GitHub repository with the plugin's folder and a picture of it in the game is the easiest for players
to find and trust.

## In the catalogue

Players find plugins in the menu's **Get plugins** page, which reads
[`catalog.json`](../../catalog.json) in this repository. To be listed:

1. Make a release on GitHub with your plugin as a zip: `plugin.toml` at the top of the zip, or in
   its one folder.
2. Take the zip's SHA-256: `sha256sum my_plugin.zip` (on Windows,
   `certutil -hashfile my_plugin.zip SHA256`).
3. Open a pull request that adds your plugin to `catalog.json`:

```json
{
  "id": "tacho",
  "name": "Tachograph",
  "version": "1.0.0",
  "summary": "Your driving and rest hours, with a warning before a break is due.",
  "author": "Ola",
  "homepage": "https://github.com/ola/haulx-tacho",
  "permissions": [],
  "zip": "https://github.com/ola/haulx-tacho/releases/download/v1.0.0/tacho.zip",
  "sha256": "…"
}
```

`id` and `version` are those in your `plugin.toml`, and `permissions` what it asks for (players
see them before installing). A library adds `"library": true`, and a plugin that needs one adds
its `requires`, as in its `plugin.toml` (`"requires": ["sheets"]`): installing the plugin installs
the libraries it needs that are in the catalogue. The zip must be on `github.com`. Haulx installs exactly the file with
that checksum, so a new version is a new release and a pull request that changes `version`, `zip`
and `sha256`.

Before a plugin is listed, its code is read: it must do what its summary says, ask only for what it
uses, and send nothing about the player anywhere they would not expect. Plugins that need another
one (`requires`) are listed once that one is.
