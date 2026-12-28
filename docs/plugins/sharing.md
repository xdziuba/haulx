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
