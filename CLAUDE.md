# Training Compliance Tracker — Agent Context

## What This Project Does

Automated compliance management for regulated industries. Tracks mandatory training assignments across roles (clinical, finance, operations, engineering, HR), monitors completion progress, sends escalating reminders when deadlines approach or pass, certifies completions, and generates formal regulatory reports for OSHA, HIPAA, and SOX.

## Data Flow

```
config/ (static definitions)
    roles.yaml        → defines required courses per job role
    courses.yaml      → course catalog with deadlines and pass thresholds
    regulations.yaml  → regulatory framework requirements
    escalation-policy.yaml → reminder tier rules

data/ (live state, written by agents)
    employees.json    → employee roster with manager info
    assignments.json  → each employee's required course assignments
    completions.json  → completion events (employee, course, date, score)
    deadline-status.json → command phase output: days remaining per assignment
    compliance-status.json → agent output: status per employee/department
    escalation-decision.json → compliance-assessor decision for reminder-composer
    monthly-stats.json → command phase output: monthly aggregates for reporting
    reminders/        → individual reminder message files
    audit-trail.json  → append-only log of all actions

output/ (final artifacts)
    dashboard.md      → human-readable compliance snapshot
    reports/          → OSHA/HIPAA/SOX regulatory reports
    certificates/     → individual completion certificates
```

## Key Rules for Agents

1. **Never overwrite audit-trail.json** — always append entries, never replace the array
2. **assignments.json is the source of truth** for what's required; completions.json is for evidence
3. **Certification requires cross-referencing** — don't certify without matching assignment
4. **Escalation tier history matters** — check audit-trail.json before sending reminders to avoid duplicate notifications within the cooldown period (48 hours)
5. **Statistics must match** — the auditor's regulatory reports must match numbers in compliance-status.json exactly
6. **All dates are ISO 8601** (YYYY-MM-DD or YYYY-MM-DDTHH:MM:SSZ)

## Status Values

### Assignment status
- `pending` — assigned but not started
- `in-progress` — started (if LMS integration were present)
- `completed` — employee has finished but not yet certified
- `certified` — auditor has verified and issued certificate
- `expired` — valid_until has passed, reassignment needed

### Employee compliance status
- `compliant` — all required courses complete, none overdue
- `at-risk` — at least one course due within 7 days
- `non-compliant` — at least one course is past its due date

## Regulatory Context

**HIPAA (healthcare):** Clinical staff must complete HIPAA training annually. The HHS Office for Civil Rights can audit at any time. Audit reports reference 45 CFR 164.530(b).

**OSHA (workplace safety):** Safety training is required before employees perform hazardous tasks. Records must be retained for 3 years. Reports reference specific CFR standards.

**SOX (finance):** Finance staff at public companies must document internal controls training. External auditors review completion records during annual SOX audits.

## Sample Data

The repo ships with 10 sample employees across 4 departments (clinical, finance, operations, engineering) and 18 sample assignments with realistic due dates. Some assignments are intentionally overdue to demonstrate the escalation workflow.
