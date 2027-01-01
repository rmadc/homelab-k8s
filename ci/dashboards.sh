set -eu
# Nothing else reads the dashboard files: a broken one renders into its
# ConfigMap all the same, and Grafana leaves it out without failing the sync.
python3 - <<'EOF'
import collections
import json
import pathlib
import re
import sys

base = pathlib.Path("apps/grafana/base")
listed = set(re.findall(r"dashboards/\S+\.json", (base / "kustomization.yaml").read_text()))
problems = []
uids = collections.defaultdict(list)


def panels(items):
    for panel in items:
        yield panel
        # A collapsed row holds its own panels.
        yield from panels(panel.get("panels", []))


files = sorted(base.glob("dashboards/*.json"))
if not files:
    problems.append("no dashboards found")
for path in files:
    print(path.as_posix())
    if path.relative_to(base).as_posix() not in listed:
        problems.append(f"{path.name}: not listed in kustomization.yaml, so it is never deployed")
    try:
        dashboard = json.loads(path.read_text(encoding="utf-8"))
    except ValueError as error:
        problems.append(f"{path.name}: not valid JSON: {error}")
        continue
    # Grafana's two formats: the newer one names the dashboard in metadata and
    # keeps its panels in spec.elements, apart from the layout.
    if "spec" in dashboard:
        uid = dashboard.get("metadata", {}).get("name")
        found = [e["spec"] for e in dashboard["spec"].get("elements", {}).values()]
    else:
        uid = dashboard.get("uid")
        found = panels(dashboard.get("panels", []))
    if uid:
        uids[uid].append(path.name)
    else:
        problems.append(f"{path.name}: has no uid, so links to it would not survive a redeploy")
    ids = collections.Counter(p.get("id") for p in found)
    for number, times in ids.items():
        if times > 1:
            problems.append(f"{path.name}: {times} panels have the id {number}")

for uid, names in uids.items():
    if len(names) > 1:
        problems.append(f"the uid {uid} is used by {' and '.join(names)}")

for problem in problems:
    print(problem)
sys.exit(1 if problems else 0)
EOF
