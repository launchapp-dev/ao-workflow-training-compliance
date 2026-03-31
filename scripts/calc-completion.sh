#!/usr/bin/env bash
# calc-completion.sh
# Aggregates monthly completion statistics from data/completions.json
# Outputs data/monthly-stats.json for use by the monthly-regulatory-report workflow

set -euo pipefail

COMPLETIONS="data/completions.json"
ASSIGNMENTS="data/assignments.json"
EMPLOYEES="data/employees.json"
OUTPUT="data/monthly-stats.json"

REPORT_MONTH=$(date +%Y-%m)
REPORT_START="${REPORT_MONTH}-01"

python3 - <<PYEOF
import json
import sys
from datetime import date, datetime
from collections import defaultdict

report_month = "$REPORT_MONTH"
report_start = date.fromisoformat("$REPORT_START")

# Load data
with open("$EMPLOYEES") as f:
    employees = {e["id"]: e for e in json.load(f)}

with open("$ASSIGNMENTS") as f:
    assignments = json.load(f)

completions = []
if __import__("os").path.exists("$COMPLETIONS"):
    with open("$COMPLETIONS") as f:
        completions = json.load(f)

# Filter completions for this month
monthly_completions = [
    c for c in completions
    if c["completed_date"].startswith(report_month)
]

# Department breakdown
dept_completions = defaultdict(list)
dept_assignments = defaultdict(list)
for asgn in assignments:
    emp = employees.get(asgn["employee_id"], {})
    dept = emp.get("department", "unknown")
    dept_assignments[dept].append(asgn)

for comp in monthly_completions:
    emp = employees.get(comp["employee_id"], {})
    dept = emp.get("department", "unknown")
    dept_completions[dept].append(comp)

# Course completion counts
course_counts = defaultdict(int)
for comp in monthly_completions:
    course_counts[comp["course_id"]] += 1

# Overall stats
total_active_employees = sum(1 for e in employees.values() if e.get("active"))
total_required_assignments = len(assignments)
certified_assignments = sum(1 for a in assignments if a.get("status") == "certified")
completion_pct = round((certified_assignments / total_required_assignments * 100), 1) if total_required_assignments > 0 else 0.0

dept_stats = []
for dept in set(list(dept_completions.keys()) + list(dept_assignments.keys())):
    dept_emp_count = sum(1 for e in employees.values() if e.get("department") == dept and e.get("active"))
    dept_asgn_count = len(dept_assignments[dept])
    dept_cert_count = sum(1 for a in dept_assignments[dept] if a.get("status") == "certified")
    dept_pct = round((dept_cert_count / dept_asgn_count * 100), 1) if dept_asgn_count > 0 else 0.0
    dept_stats.append({
        "department": dept,
        "employee_count": dept_emp_count,
        "total_assignments": dept_asgn_count,
        "certified": dept_cert_count,
        "completion_pct": dept_pct,
        "monthly_completions": len(dept_completions[dept])
    })

output = {
    "report_month": report_month,
    "generated_at": datetime.utcnow().isoformat() + "Z",
    "overall": {
        "total_employees": total_active_employees,
        "total_required_assignments": total_required_assignments,
        "certified_assignments": certified_assignments,
        "org_completion_pct": completion_pct,
        "monthly_completions_count": len(monthly_completions)
    },
    "departments": dept_stats,
    "top_completed_courses": sorted(
        [{"course_id": k, "completions_this_month": v} for k, v in course_counts.items()],
        key=lambda x: -x["completions_this_month"]
    )[:10]
}

with open("$OUTPUT", "w") as f:
    json.dump(output, f, indent=2)

print(f"Monthly stats for {report_month} written to $OUTPUT")
print(f"  Active employees:   {total_active_employees}")
print(f"  Total assignments:  {total_required_assignments}")
print(f"  Certified:          {certified_assignments} ({completion_pct}%)")
print(f"  Monthly completions: {len(monthly_completions)}")
PYEOF
