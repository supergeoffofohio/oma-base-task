import json
import sys
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.request import HTTPRedirectHandler, Request, build_opener

CONFIG = Path.home() / ".config/omarchy-baserow-tasks"


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None


def run(args):
    settings = json.loads((CONFIG / "config.json").read_text())
    server = settings["server"].rstrip("/")
    table = int(settings["table_id"])
    if table < 1 or not server.startswith(("http://", "https://")):
        raise ValueError("Check server and table_id in config.json.")
    base = f"{server}/api/database/rows/table/{table}/"
    token = (CONFIG / "token").read_text().strip()
    client = build_opener(NoRedirect())

    def request(path, change=None):
        headers = {"Authorization": "Token " + token}
        data = None
        if change is not None:
            headers["Content-Type"] = "application/json"
            data = json.dumps(change).encode()
        req = Request(base + path, data=data, headers=headers,
                      method="PATCH" if data is not None else "GET")
        with client.open(req, timeout=12) as response:
            return json.load(response)

    if len(args) == 2 and args[0] == "done" and args[1].isdecimal():
        row = request(args[1] + "/?user_field_names=true", {"Done": True})
        if row["Done"] is not True or row["id"] != int(args[1]):
            raise ValueError("Completion was not confirmed.")
        return {"done": row["id"]}

    if args != ["list"]:
        raise ValueError("Unknown action.")
    tasks = {}
    page = 1
    while True:
        batch = request(f"?user_field_names=true&size=200&page={page}")
        for row in batch["results"]:
            if row["Done"] is False:
                tasks[row["id"]] = {"id": row["id"], "title": row["Task Name"] or "(Untitled)",
                                    "due": (row["Due By"] or "")[:10]}
        if not batch["next"]:
            break
        page += 1
    return {"rows": sorted(tasks.values(), key=lambda r: (not r["due"], r["due"], r["id"]))}


if __name__ == "__main__":
    try:
        result = run(sys.argv[1:])
    except HTTPError as exc:
        result = {"error": f"Baserow returned HTTP {exc.code}."}
    except KeyError as exc:
        result = {"error": f"Missing Baserow field: {exc.args[0]}."}
    except (URLError, OSError, ValueError) as exc:
        result = {"error": str(exc)}
    print(json.dumps(result))
