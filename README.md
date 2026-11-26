# Oma Base Task

An Omarchy bar widget for a Baserow task list. Open the ☑ panel to see unchecked tasks sorted by due date, with undated tasks last. Check a task to mark it complete in Baserow. The panel refreshes when opened and every 30 seconds while open.

## Configure Baserow

Use a table with a text field named `Task Name`, a date field named `Due By`, and a checkbox named `Done`. Give the widget's database token read and update access to this table.

Create the configuration directory:

```bash
mkdir -p ~/.config/omarchy-baserow-tasks
```

Save the following as `~/.config/omarchy-baserow-tasks/config.json`, replacing the example server and table ID:

```json
{"server": "https://baserow.example.org", "table_id": 123}
```

If you already saved your token for the prototype, the widget uses that same file. For a new setup, save the token locally:

```bash
(umask 077; systemd-ask-password "Baserow database token:" > ~/.config/omarchy-baserow-tasks/token)
```

## Install

```bash
omarchy plugin add https://github.com/supergeoffofohio/oma-base-task.git --enable
```

Requires Omarchy with Quickshell and Python 3. For a read-only connection check after installation, run:

```bash
python3 ~/.config/omarchy/plugins/io.github.supergeoffofohio.baserowtasks/tasks.py list
```
