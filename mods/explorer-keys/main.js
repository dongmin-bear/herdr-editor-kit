// Draws nothing: sits in an always-shown zero-size layout block and takes the key command
// `explorer-keys.toggle` (keys.json), like VS Code's Ctrl+Shift+E. Hidden panel, or another
// panel shown: show Files and give it the keyboard. Files already shown: hide the panel and
// give the keyboard back to the focused pane.
// Props (all optional): { panel: "panel", stack: "panel-body", child: "files" }, layout node ids.
import { View, div } from "gpui-kit";
import { layout, run, nextCommand, props, focused, checking } from "herdr";

const EXPLORER = "file-explorer";
// The panel is not drawn yet right after layout.show: the focus command waits for it.
const FOCUS_AFTER = 150;

function find(node, id) {
  if (!node || typeof node !== "object") return null;
  if (node.id === id) return node;
  for (const child of node.children ?? []) {
    const found = find(child, id);
    if (found) return found;
  }
  return null;
}

export default class ExplorerKeys extends View {
  init(_props, cx) {
    // Not in a check: the loop would be left stranded.
    if (checking()) return;
    const p = props() ?? {};
    const at = { panel: p.panel ?? "panel", stack: p.stack ?? "panel-body", child: p.child ?? "files" };
    cx.spawn(async cx => {
      for (;;) {
        if ((await nextCommand()) === "toggle") this.toggle(at, cx);
      }
    });
  }

  toggle({ panel, stack, child }, cx) {
    const root = layout();
    if (find(root, panel)?.hidden || find(root, stack)?.active !== child) {
      run("layout.select", { stack, child });
      run("layout.show", { id: panel });
      cx.timer.after(FOCUS_AFTER, () => run(`${EXPLORER}.focus`));
      return;
    }
    run("layout.hide", { id: panel });
    const pane = focused()?.pane;
    if (pane) run("pane.focus", { pane });
  }

  render() {
    return div();
  }
}
