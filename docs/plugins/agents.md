# With a coding agent

Haulx comes with a skill that teaches a coding agent to write Haulx plugins: where the API of your
Haulx version is, how to start a plugin, how to test it without the game with `haulx-dev`, and what
makes a plugin good to drive with.

## Claude Code

```
/plugin marketplace add xdziuba/haulx
/plugin install haulx@haulx
```

Then ask for a plugin, for example *"Write a Haulx plugin that warns me with a sound when I drive 10
km/h over the limit"*. The agent reads the API from your `haulx-dev`, writes the plugin, runs it on
test scenarios and looks at the pictures of its widgets before it tells you it is done.

To get a newer skill later: `/plugin marketplace update haulx`.

## Other agents

The skill is one folder,
[`agent-plugin/skills/haulx-plugin`](https://github.com/xdziuba/haulx/tree/main/agent-plugin/skills/haulx-plugin),
in the Agent Skills format: a `SKILL.md` with a short description at the top. Copy it to where your
agent looks for skills, or tell your agent to read that `SKILL.md` before it works on a Haulx plugin.

## Why it stays current

The skill does not carry a copy of the API. It tells the agent to ask your `haulx-dev`:

```
haulx-dev api    # the types of every call, as your version has them
haulx-dev docs   # the API reference
```

So when Haulx gains new calls, the agent knows them as soon as you update.

> [!TIP]
> Put `haulx-dev` on your PATH, or tell the agent where it is. It comes in each release, for Windows
> and Linux.

> [!WARNING]
> Read what an agent wrote before you turn it on, above all a plugin that steers or uses the internet.
> Haulx shows its permissions when you turn it on: check they are what you asked for.
