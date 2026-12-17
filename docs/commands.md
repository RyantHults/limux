# Command Reference

limux exposes a control surface for users and AI agents. Everything goes over a
Unix socket; `limux-cli` is the friendly wrapper, and the raw protocol is
available to scripts.

## Connecting

```sh
limux-cli ping                        # auto-resolves $LIMUX_SOCKET
limux-cli --socket /tmp/limux-123.sock ping
limux-cli --json list-workspaces      # global --json flag
```

`LIMUX_SOCKET` is exported in every shell limux spawns. If the CLI cannot find
it, pass `--socket <path>`.

## limux-cli commands

General:

| Command | Description |
|---------|-------------|
| `ping` | Test the connection |
| `version` | Show the server version |
| `list-surfaces` | List every surface (`surface:<id>` terminal / `browser:<id>` panel) |

Workspaces:

| Command | Description |
|---------|-------------|
| `new-workspace` | Create a new workspace |
| `workspace-count` | Number of workspaces |
| `list-workspaces` | List workspaces with id, title, pane count, pinned, color |
| `current-workspace` | Id + title of the focused workspace |
| `select-workspace <id>` | Switch to a workspace |
| `close-workspace [id]` | Close a workspace (defaults to current) |
| `rename-workspace <id> <name>` | Rename a workspace |
| `workspace-pin <id>` | Toggle a workspace's pinned state |
| `workspace-set-color <id> <color\|none>` | Accent color (red, orange, yellow, green, blue, purple, pink, gray) |
| `toggle-sidebar` | Toggle the workspace sidebar |

Panes / splits:

| Command | Description |
|---------|-------------|
| `split-right` | Split the focused pane horizontally (side by side) |
| `split-down` | Split the focused pane vertically (top and bottom) |
| `list-panes [ws-id]` | Pane ids in a workspace (defaults to current) |
| `focus-pane <id>` | Focus a pane |

Terminal I/O:

| Command | Description |
|---------|-------------|
| `send <surface-id> <text>` | Send text to a terminal surface |
| `read-screen <surface-id>` | Read the visible screen text of a terminal |

Browser panels (WebKitGTK):

| Command | Description |
|---------|-------------|
| `open-browser [url]` | Open a browser panel beside the focused pane |
| `navigate <browser-id> <url>` | Navigate a browser panel |
| `browser-back` / `browser-forward` / `browser-reload <browser-id>` | History / reload |
| `get-url <browser-id>` | Current URL of a browser panel |
| `js-eval <browser-id> <script>` | Evaluate JS (fire-and-forget — returns `OK`, not the result) |

Workspace metadata + feedback (target the **focused** workspace):

| Command | Description |
|---------|-------------|
| `set-status <key> <value> [--icon=X] [--color=X] [--priority=N]` | Show a status entry |
| `clear-status <key>` | Remove a status entry |
| `set-progress <0.0-1.0> [--label=X]` | Show a progress bar |
| `clear-progress` | Remove the progress bar |
| `log <message> [--level=info\|warning\|error\|success]` | Add a log entry |
| `clear-log` | Clear the workspace log |

Notifications:

| Command | Description |
|---------|-------------|
| `notify-enable` / `notify-disable` | Toggle desktop notifications |
| `notify-status` | Show whether notifications are enabled |

Remote SSH sessions:

| Command | Description |
|---------|-------------|
| `remote-connect <destination> [--port=N] [--identity=PATH] [--ssh-option=...] [--command=...]` | Open a remote workspace |
| `remote-disconnect [ws-id] [--clear]` | Disconnect a remote workspace |
| `remote-reconnect [ws-id]` | Reconnect a remote workspace |
| `remote-status [ws-id]` | Remote connection status (JSON) |

## Raw socket protocol

```text
request:  "<command> <args>\n"
response: "OK [payload]\n"              single-line
          "OK+<byte_count>\n<raw>"      length-prefixed
          "ERROR <message>\n"           error
```

Socket command names are the snake_case equivalents of the CLI
(`list_surfaces`, `open_browser`, `send`, ...). `send`, `navigate`, and
`js_eval` take the *rest of the line* as their value, so spaces need no
quoting. The authoritative list lives in `app/src/socket.rs`;
`tests_v2/limux.py` is a reference client.

## D-Bus

A subset of the socket commands is mirrored over D-Bus: interface
`com.limuxapp.Limux1` at `/com/limuxapp/Limux`.

## Notes for agents

- Get your bearings first: `list-surfaces` then target surfaces/browsers by id.
- `js-eval` does not return the script's result; use `get-url` for observable
  confirmation or evaluate an expression that writes to the DOM.
- Metadata commands are not id-addressable — they apply to whatever workspace
  is focused.
