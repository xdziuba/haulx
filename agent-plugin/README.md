# Haulx for coding agents

A skill that teaches a coding agent to write Haulx plugins: where the API of the user's
version is, how to start a plugin, how to test it without the game with
[`haulx-dev`](../docs/plugins/testing.md), and what makes a plugin good to drive with.

## Claude Code

```
/plugin marketplace add xdziuba/haulx
/plugin install haulx@haulx
```

To get a newer skill later: `/plugin marketplace update haulx`.

## Other agents

The skill is one folder, [`skills/haulx-plugin`](skills/haulx-plugin), in the Agent Skills
format (`SKILL.md` with a short description at the top). Copy that folder to where your agent
looks for skills, or tell your agent to read `skills/haulx-plugin/SKILL.md` before it works on
a Haulx plugin.
