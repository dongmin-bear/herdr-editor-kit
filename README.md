# herdr-editor-kit

VS Code-like editing inside [Herdr](https://herdr.dev) (herdr-app): an editor pane, a Files
panel, project search, and Ctrl-click on `path:line` in a terminal.

The editor, Files, Search and Go to File mods are
[herdr-powertools](https://github.com/stefanoginella/herdr-powertools) (Apache-2.0), fetched
at install time. This repo adds the wiring: `explorer-keys` (the Files toggle), the layout
patch and the key bindings.

## Install

Needs `git`, `python3`, `herdr-app` on PATH, and `rg` (ripgrep) for search. Start Herdr once first.

```sh
git clone https://github.com/dongmin-bear/herdr-editor-kit.git
./herdr-editor-kit/install.sh
```

It patches the layout that is shown. A shipped layout (`main`, `terminals`, `win98`) has to be
cloned first; the script says how. Mod folders that already exist are kept. The first change to
a layout file or `keys.json` leaves a `<file>.before-editor-kit` copy beside it. Running it
again changes nothing.

### Or as a prompt

Paste to an agent running inside Herdr:

> Clone https://github.com/dongmin-bear/herdr-editor-kit, read its `install.sh` and
> `mods/explorer-keys/main.js`, tell me what it will change in `~/.config/herdr-app`, then run
> `./install.sh` and report its output. Keep my current layout.

## Keys

On macOS read `cmd` for `ctrl` (replace is `cmd-alt-f`).

| Key | Where | Does |
|---|---|---|
| Ctrl-click `path:line[:col]` | terminal | open the file at that line in the tab's editor, focused |
| `ctrl-shift-e` | anywhere | show / hide the Files panel |
| `ctrl-shift-f` | anywhere | show / hide project search (from the editor: search the selection) |
| `f4` / `shift-f4` | anywhere | next / previous search result |
| `ctrl-p` | editor | Go to File |
| `ctrl-s` | editor | save |
| `ctrl-f` / `ctrl-h` | editor | find / replace |
| `f3` / `shift-f3` | editor | next / previous match |
| `ctrl-w` | editor | close the file tab |
| `ctrl-/` | editor | toggle comment |
| `alt-up` / `alt-down` | editor | move line |
| `ctrl-d` | editor | select next occurrence |
| `ctrl-z` | Files panel | undo the last move, rename or trash |

`ctrl-shift-e` and `ctrl-shift-f` replace whatever they did. If that was `pane.split:down` or
`terminal.search`, it moves to `ctrl-shift-d` / `ctrl-alt-f` when those are free. Every other
key is only added where the key is unused.

## What the layout needs

The Files and Search panels go into the layout's `panel` column and its `panel-body` stack
(layouts cloned from Herdr's `main` have them). Without those, only Ctrl-click and the editor
are set up.

## Remove

Restore the `.before-editor-kit` copies of the layout and `keys.json`, and delete
`~/.config/herdr-app/mods/explorer-keys` (and the powertools mods if you don't want them).
