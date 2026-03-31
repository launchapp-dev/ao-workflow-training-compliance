#!/usr/bin/env bash
# check-deadlines.sh
# Reads data/assignments.json and data/completions.json
# Outputs data/deadline-status.json with days_remaining (negative = overdue) for each pending assignment

set -euo pipefail

ASSIGNMENTS="data/assignments.json"
COMPLETIONS="data/completions.json"
OUTPUT="data/deadline-status.json"
TODAY=$(date +%Y-%m-%d)

if [ ! -f "$ASSIGNMENTS" ]; then
  echo "ERROR: $ASSIGNMENTS not found" >&2
  exit 1
fi

python3 - <<PYEOF
import json
import sys
from datetime import date, datetime

today = date.fromisoformat("$TODAY")

with open("$ASSIGNMENTS") as f:
    assignments = json.load(f)

# Build set of completed course IDs per employee
completed_set = set()
if __import__("os").path.exists("$COMPLETIONS"):
    with open("$COMPLETIONS") as f:
        completions = json.load(f)
    for c in completions:
        completed_set.add((c["employee_id"], c["course_id"]))

results = []
flags = {"within_7_days": 0, "within_3_days": 0, "overdue": 0, "severely_overdue": 0}

for asgn in assignments:
    # Skip already completed/certified
    if asgn.get("status") in ("certified", "completed"):
        continue
    if (asgn["employee_id"], asgn["course_id"]) in completed_set:
        continue

    due = date.fromisoformat(asgn["due_date"])
    days_remaining = (due - today).days  # negative = overdue

    flag = None
    if days_remaining < -30:
        flag = "severely_overdue"
        flags["severely_overdue"] += 1
    elif days_remaining < 0:
        flag = "overdue"
        flags["overdue"] += 1
    elif days_remaining <= 3:
        flag = "within_3_days"
        flags["within_3_days"] += 1
    elif days_remaining <= 7:
        flag = "within_7_days"
        flags["within_7_days"] += 1

    results.append({
        "assignment_id": asgn["id"],
        "employee_id": asgn["employee_id"],
        "course_id": asgn["course_id"],
        "due_date": asgn["due_date"],
        "days_remaining": days_remaining,
        "flag": flag
    })

output = {
    "generated_at": datetime.utcnow().isoformat() + "Z",
    "as_of_date": "$TODAY",
    "summary": flags,
    "items": results
}

with open("$OUTPUT", "w") as f:
    json.dump(output, f, indent=2)

total_flagged = sum(flags.values())
print(f"Deadline check complete: {len(results)} pending assignments scanned")
print(f"  Severely overdue (30+ days): {flags['severely_overdue']}")
print(f"  Overdue:                     {flags['overdue']}")
print(f"  Due within 3 days:           {flags['within_3_days']}")
print(f"  Due within 7 days:           {flags['within_7_days']}")
print(f"  Total requiring attention:   {total_flagged}")
print(f"Output written to $OUTPUT")
PYEOF
