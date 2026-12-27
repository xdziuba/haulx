# Security

Haulx runs inside the game and loads scripts other people write, so security problems matter.

## Reporting a problem

Please do not open a public issue for a security problem. Use
[GitHub's private reporting](../../security/advisories/new) for this repository instead. Say what
the problem is, how to reproduce it and which version you used. You will get an answer as soon
as possible, and a fix in a new release.

Examples of what to report: a plugin able to do something it has no permission for, a plugin
reading or writing files outside its own folders, or Haulx running code it should not.

## How Haulx keeps plugins in check

- Each plugin runs in its own Luau sandbox, with no access to the file system beyond its own
  folder and saved data, and no way to load native code.
- Steering, pedals, buttons, the internet, sound, hiding the game's widgets and setting
  Navigation's destination each need a permission the player gives, and gives again when a new
  version of the plugin asks for more.
- The player always wins over a plugin on the controls.
- Haulx uses SCS Software's official SDK. It does not read or write the game's memory.

Only download Haulx from this repository's Releases, and check the checksums each release lists.
