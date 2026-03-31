# Training Compliance Tracker

Automated training compliance pipeline for regulated industries — assigns required courses by role, tracks completion, sends escalating reminders, certifies completions, and generates OSHA/HIPAA/SOX audit reports.

## Workflow Diagram

```
DAILY COMPLIANCE CHECK (runs 8:00 AM every day)
─────────────────────────────────────────────────────────────────────
sync-assignments ──► check-deadlines ──► track-progress
                                               │
                                               ▼
                                      assess-compliance
                                      (decision contract)
                                      ╔══════════════╗
                                      ║  all-clear   ╠──────────────────┐
                                      ║  escalate    ╠──► send-reminders │
                                      ║  critical    ╠──► send-reminders │
                                      ╚══════════════╝                   │
                                                                          │
                                              ┌───────────────────────────┘
                                              ▼
                                      certify-completions ──► generate-dashboard


MONTHLY REGULATORY REPORT (runs 1st of each month at 6:00 AM)
─────────────────────────────────────────────────────────────────────
calc-completion-stats ──► generate-reports ──► review-reports
                                ▲                    │
                                │          ╔══════════╧═══════════╗
                                │          ║  approve  → DONE     ║
                                └──────────╢  rework   → retry    ║
                                           ║  fail     → restart  ║
                                           ╚══════════════════════╝
```

## Quick Start

```bash
cd examples/training-compliance
ao daemon start

# Run the daily compliance check immediately
ao workflow run daily-compliance-check

# Run the monthly report
ao workflow run monthly-regulatory-report

# Or let the scheduler handle it automatically
# Daily check: 8:00 AM every day
# Monthly report: 1st of each month at 6:00 AM
```

## Agents

| Agent | Model | Role |
|---|---|---|
| **assignment-manager** | claude-haiku-4-5 | Maps employees to required courses by role, handles new hires and role changes |
| **progress-tracker** | claude-haiku-4-5 | Calculates completion rates per employee/department, tags compliance status |
| **compliance-assessor** | claude-sonnet-4-6 | Evaluates compliance state, determines escalation tier, routes workflow |
| **reminder-composer** | claude-haiku-4-5 | Drafts and queues escalating reminder messages by tier |
| **auditor** | claude-sonnet-4-6 | Certifies course completions, generates OSHA/HIPAA/SOX regulatory reports |

## Escalation Tiers

| Tier | Trigger | Action | Recipients |
|---|---|---|---|
| 1 | 7 days before deadline | Friendly reminder | Employee |
| 2 | Day of deadline | Urgent notice | Employee + Manager |
| 3 | 7 days overdue | Formal escalation | Employee + Manager + HR |
| 4 | 30+ days overdue | Access restriction review | Employee + Manager + Director + HR + Compliance Officer |

## AO Features Demonstrated

- **Scheduled workflows** — `daily-compliance-check` at 8AM daily, `monthly-regulatory-report` on the 1st
- **Decision contracts** — `assess-compliance` routes to reminders or skips to dashboard based on compliance state; `review-reports` loops back to regenerate if quality issues found
- **Rework loops** — Monthly report retries up to 2 times if `review-reports` returns `rework`
- **Command phases** — Shell scripts for deterministic deadline math and stats aggregation
- **Multi-agent pipeline** — 5 specialized agents with distinct responsibilities
- **Model variety** — Haiku for fast/formulaic tasks, Sonnet for judgment and regulatory analysis
- **Audit trail** — Every action logged with timestamps to `data/audit-trail.json`
- **Multiple workflows** — Daily operational loop + monthly reporting cycle in one project

## Requirements

No external API keys required — this example is fully self-contained using local files.

| Requirement | Details |
|---|---|
| `@modelcontextprotocol/server-filesystem` | Installed automatically via npx |
| `@modelcontextprotocol/server-sequential-thinking` | Installed automatically via npx |
| `python3` | For deadline calculation and stats scripts (pre-installed on most systems) |

## Project Structure

```
training-compliance/
├── .ao/workflows/
│   ├── agents.yaml          # 5 agent profiles
│   ├── phases.yaml          # 9 phase definitions
│   ├── workflows.yaml       # 2 workflow pipelines
│   ├── schedules.yaml       # 2 cron schedules
│   └── mcp-servers.yaml     # filesystem + sequential-thinking
├── config/
│   ├── roles.yaml           # Role → required courses mapping
│   ├── courses.yaml         # Course catalog with regulatory references
│   ├── regulations.yaml     # OSHA/HIPAA/SOX requirements
│   └── escalation-policy.yaml  # 4-tier escalation rules
├── data/
│   ├── employees.json       # Employee roster (sample: 10 employees)
│   ├── assignments.json     # Current course assignments
│   ├── completions.json     # Completion log
│   ├── audit-trail.json     # Full action history
│   └── reminders/           # Queued reminder messages
├── scripts/
│   ├── check-deadlines.sh   # Flags overdue/upcoming assignments
│   └── calc-completion.sh   # Monthly stats aggregation
└── output/
    ├── dashboard.md         # Org-wide compliance snapshot
    ├── reports/             # OSHA, HIPAA, SOX reports
    └── certificates/        # Individual completion certificates
```

## Regulatory Coverage

| Framework | Standard | Threshold |
|---|---|---|
| **HIPAA** | 45 CFR 164.530(b) | 95% minimum compliance |
| **OSHA** | 29 CFR 1910.132 | 100% required |
| **SOX** | Section 404 | 100% required for finance roles |
