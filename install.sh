#!/usr/bin/env bash
# Installs a VS Code-like editing setup into Herdr (herdr-app):
#   - file-editor, editor-links, file-explorer, project-search, go-to-file
#     from https://github.com/stefanoginella/herdr-powertools (Apache-2.0)
#   - explorer-keys (this repo): the Ctrl+Shift+E toggle
#   - the active personal layout and keys.json patched to use them
# Existing mod folders are never overwritten. Safe to run again.
# Env: HERDR_APP_HOME (default ~/.config/herdr-app), LAYOUT (default: the shown one),
#      POWERTOOLS_DIR (an existing checkout, instead of cloning).
set -euo pipefail

APP="${HERDR_APP_HOME:-$HOME/.config/herdr-app}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="https://github.com/stefanoginella/herdr-powertools.git"

die() { echo "error: $*" >&2; exit 1; }
[ -d "$APP/mods" ] || die "$APP/mods not found: start Herdr once first"
for tool in python3 git herdr-app; do
  command -v "$tool" >/dev/null || die "$tool is required"
done
command -v rg >/dev/null || echo "warning: ripgrep (rg) not found: project search needs it" >&2

SRC="${POWERTOOLS_DIR:-}"
if [ -z "$SRC" ]; then
  TMP="$(mktemp -d)"
  trap 'rm -rf "$TMP"' EXIT
  git clone --quiet --depth 1 "$REPO" "$TMP/powertools"
  SRC="$TMP/powertools"
fi

add_mod() { # <source folder> <mod name>
  if [ -e "$APP/mods/$2" ]; then
    echo "kept existing mod: $2"
  else
    cp -R "$1" "$APP/mods/$2"
    echo "installed mod: $2"
  fi
}
add_mod "$SRC/packages/file-editor/mods/file-editor" file-editor
add_mod "$SRC/packages/file-editor/mods/editor-links" editor-links
add_mod "$SRC/packages/file-explorer/mods/file-explorer" file-explorer
add_mod "$SRC/packages/project-search/mods/project-search" project-search
add_mod "$SRC/packages/go-to-file/mods/go-to-file" go-to-file
add_mod "$HERE/mods/explorer-keys" explorer-keys

APP="$APP" LAYOUT="${LAYOUT:-}" python3 - <<'PY'
import json, os, platform, shutil, sys

app = os.environ["APP"]

def load(path, default=None):
    try:
        with open(path) as f:
            return json.load(f)
    except FileNotFoundError:
        return default

def save(path, data):
    backup = path + ".before-editor-kit"
    if os.path.exists(path) and not os.path.exists(backup):
        shutil.copy2(path, backup)
    tmp = path + ".tmp"
    with open(tmp, "w") as f:
        json.dump(data, f, indent=2)
        f.write("\n")
    os.replace(tmp, path)

# --- layout -----------------------------------------------------------------
name = os.environ["LAYOUT"] or (load(f"{app}/shared.json", {}) or {}).get("layout") or "main"
path = f"{app}/layouts/{name}.json"
root = load(path)
if root is None:
    sys.exit(f"error: no layout {path}")
if f"layout:{name}" in (load(f"{app}/installed.json", {}) or {}):
    sys.exit(f"error: '{name}' is a shipped layout, which Herdr does not let mods change.\n"
             f"Clone it, then run this again:\n"
             f"  herdr-app do layout.clone '{{\"name\":\"{name}\"}}'")

def find(node, id, parent=None):
    if node.get("id") == id:
        return node, parent
    for child in node.get("children", []):
        found = find(child, id, node)
        if found:
            return found
    return None

before = json.dumps(root)
handlers = root.setdefault("link_handlers", [])
if "editor-links" not in handlers:
    handlers.append("editor-links")

stack = find(root, "panel-body")
if stack and find(root, "panel"):
    stack = stack[0]
    files = find(stack, "files")
    if files and files[0].get("content", {}).get("mod") == "files":
        files[0]["content"]["mod"] = "file-explorer"
    elif not files:
        stack.setdefault("children", []).insert(0, {"id": "files", "type": "block", "content": {"mod": "file-explorer"}})
    if not find(stack, "search"):
        stack["children"].append({"id": "search", "type": "block", "content": {
            "mod": "project-search", "props": {"back": {"stack": "panel-body", "child": "files"}}}})
    # Zero-size blocks that are always shown: they take the keys while the panel is hidden.
    body = find(root, "work-body")
    column = body[1] if body and body[1] and body[1].get("type") == "column" else None
    if column is None:
        print("warning: no column around 'work-body': add the search-keys and explorer-keys blocks by hand")
    else:
        for id, content in (
            ("search-keys", {"mod": "project-search", "props": {"keys": True, "show": {
                "stack": "panel-body", "child": "search", "panel": "panel"}}}),
            ("explorer-keys", {"mod": "explorer-keys"}),
        ):
            if not find(root, id):
                column["children"].append({"id": id, "type": "block", "content": content, "size": {"px": 0}})
else:
    print(f"warning: layout '{name}' has no 'panel' / 'panel-body': Ctrl-click and the editor work, "
          "the Files and Search panels were not added")
if json.dumps(root) != before:
    save(path, root)
    print(f"patched layout: {name}")

# --- keys -------------------------------------------------------------------
mac = platform.system() == "Darwin"
m = "cmd" if mac else "ctrl"
kpath = f"{app}/keys.json"
keys = load(kpath, {}) or {}
kbefore = json.dumps(keys)

# Asked for by name: these replace what the key did, and the old action moves if its new key is free.
forced = {f"{m}-shift-e": "explorer-keys.toggle", f"{m}-shift-f": "project-search.toggle"}
moves = {"pane.split:down": f"{m}-shift-d", "terminal.search": f"{m}-alt-f"}
for section in ("global", "terminal"):
    table = keys.setdefault(section, {})
    for key, action in forced.items():
        old = table.get(key)
        if old == action or (old is None and section != "global"):
            continue
        table[key] = action
        if old is None:
            continue
        to = moves.get(old)
        if to and to not in table:
            table[to] = old
            print(f"key moved ({section}): {old}  {key} -> {to}")
        else:
            print(f"key replaced ({section}): {key} was {old}")

defaults = {
    "global": {"f4": "project-search.next", "shift-f4": "project-search.prev"},
    "mod:file-editor": {
        f"{m}-s": "file-editor.save",
        f"{m}-f": "file-editor.find",
        ("cmd-alt-f" if mac else "ctrl-h"): "file-editor.replace",
        "f3": "file-editor.find-next",
        "shift-f3": "file-editor.find-prev",
        "escape": "file-editor.escape",
        f"{m}-w": "file-editor.close",
        f"{m}-/": "file-editor.comment",
        "alt-up": "file-editor.line-up",
        "alt-down": "file-editor.line-down",
        f"{m}-d": "file-editor.next-same",
        f"{m}-p": "mod.open:go-to-file",
        f"{m}-shift-f": "file-editor.search-project",
    },
    "mod:file-editor > Input": {
        f"{m}-f": "file-editor.find",
        f"{m}-w": "file-editor.close",
        f"{m}-shift-f": "file-editor.search-project",
    },
    "mod:file-explorer": {f"{m}-z": "file-explorer.undo"},
    "mod:project-search": {"alt-up": "project-search.older", "alt-down": "project-search.newer"},
    "mod:project-search > Input": {
        f"{m}-shift-f": "project-search.toggle",
        "down": "project-search.list",
        "tab": "project-search.tab",
        "shift-tab": "project-search.back-tab",
    },
    "mod:go-to-file > Input": {"up": "go-to-file.up", "down": "go-to-file.down"},
}
for section, table in defaults.items():
    mine = keys.setdefault(section, {})
    for key, action in table.items():
        if key not in mine:
            mine[key] = action
        elif mine[key] != action:
            print(f"key kept ({section}): {key} stays {mine[key]} (wanted {action})")
if json.dumps(keys) != kbefore:
    save(kpath, keys)
    print("patched keys.json")
PY

status=0
for mod in file-editor editor-links file-explorer project-search go-to-file explorer-keys; do
  if herdr-app check "$APP/mods/$mod" >/dev/null 2>&1; then
    echo "check passed: $mod"
  else
    echo "check FAILED: $mod (run: herdr-app check $APP/mods/$mod)" >&2
    status=1
  fi
done
exit $status
