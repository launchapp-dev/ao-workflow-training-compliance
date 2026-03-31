# Training Compliance Tracker — Plan

## Overview

Automated training compliance pipeline for regulated industries (healthcare, finance, manufacturing). Manages the full lifecycle: assign required courses by role, track completion, send escalating reminders, certify completions, and generate audit trails and regulatory reports for OSHA/HIPAA/SOX requirements.

All data lives in local JSON/YAML files managed via the filesystem MCP. No external APIs required — this is a self-contained compliance management system that runs on schedule.

---

## Agents

| Agent | Model | Role |
|---|---|---|
| **assignment-manager** | claude-haiku-4-5 | Fast agent — reads role definitions, maps employees to required courses, generates assignment records |
| **progress-tracker** | claude-haiku-4-5 | Fast agent — scans completion logs, calculates percentages, flags overdue items |
| **compliance-assessor** | claude-sonnet-4-6 | Deep reasoning — evaluates compliance status per employee/department, makes escalation decisions |
| **reminder-composer** | claude-haiku-4-5 | Fast agent — drafts escalating reminder messages based on overdue severity |
| **auditor** | claude-sonnet-4-6 | Deep reasoning — generates audit trails, certifies completions, produces regulatory reports |

**Model rationale:** Haiku for fast, formulaic tasks (assignments, progress math, templated reminders). Sonnet for judgment calls (compliance assessment, audit certification, regulatory report narrative).

---

## Directory Structure

```
training-compliance/
├── PLAN.md
├── README.md
├── CLAUDE.md
├── .ao/workflows/
│   ├── agents.yaml
│   ├── phases.yaml
│   ├── workflows.yaml
│   ├── schedules.yaml
│   └── mcp-servers.yaml
├── config/
│   ├── roles.yaml              # Role definitions with required training
│   ├── courses.yaml            # Course catalog with deadlines/renewal periods
│   ├── regulations.yaml        # OSHA/HIPAA/SOX requirements mapping
│   └── escalation-policy.yaml  # Reminder escalation tiers and thresholds
├── scripts/
│   ├── calc-completion.sh      # Calculate completion percentages per employee/dept
│   └── check-deadlines.sh      # Flag items approaching or past deadline
├── data/
│   ├── employees.json          # Employee roster with roles and departments
│   ├── assignments.json        # Current course assignments (generated)
│   ├── completions.json        # Completion log (employee + course + date)
│   ├── compliance-status.json  # Latest compliance assessment results
│   └── reminders/              # Queued reminder messages
└── output/
    ├── audit-trail.json        # Timestamped audit log of all actions
    ├── dashboard.md            # Human-readable compliance dashboard
    ├── reports/                # Generated regulatory reports
    │   ├── osha-report.md
    │   ├── hipaa-report.md
    │   └── sox-report.md
    └── certificates/           # Completion certificates per employee
```

---

## Workflows

### Workflow 1: `daily-compliance-check` (primary, scheduled)

Runs daily. Scans all employees, updates compliance status, sends reminders, certifies completions, and updates the dashboard.

**Phases:**

1. **`sync-assignments`** (agent: assignment-manager)
   - Read `config/roles.yaml` and `config/courses.yaml`
   - Read `data/employees.json`
   - Generate/update `data/assignments.json` — map each employee to their required courses based on role
   - Handle new hires (employees without existing assignments) and role changes
   - Write changes to `data/audit-trail.json`

2. **`check-deadlines`** (command)
   - Run `scripts/check-deadlines.sh`
   - Parse `data/assignments.json` and `data/completions.json`
   - Output `data/deadline-status.json` with days-remaining/overdue for each assignment
   - Flag items within 7 days, 3 days, overdue, severely overdue (30+ days)

3. **`track-progress`** (agent: progress-tracker)
   - Read `data/completions.json` and `data/assignments.json`
   - Calculate completion rates per employee, per department, per course
   - Update `data/compliance-status.json` with current metrics
   - Tag each employee: compliant / at-risk / non-compliant

4. **`assess-compliance`** (agent: compliance-assessor, decision phase)
   - Read `data/compliance-status.json` and `config/escalation-policy.yaml`
   - Use sequential-thinking MCP for complex multi-factor analysis
   - Determine escalation level for each non-compliant/at-risk employee
   - Decision contract: `{ verdict: "all-clear" | "escalate" | "critical", reasoning, escalation_actions[] }`
   - On `all-clear` → skip to `generate-dashboard`
   - On `escalate` → proceed to `send-reminders`
   - On `critical` → proceed to `send-reminders` (with urgency flag)

5. **`send-reminders`** (agent: reminder-composer)
   - Read escalation actions from previous phase
   - Read `config/escalation-policy.yaml` for message templates and tiers
   - Tier 1 (7 days before): Friendly reminder to employee
   - Tier 2 (at deadline): Urgent notice to employee + CC manager
   - Tier 3 (7 days overdue): Manager escalation with compliance risk flag
   - Tier 4 (30+ days overdue): Director/HR notification, access-block recommendation
   - Write reminder records to `data/reminders/` with timestamps
   - Log all reminder actions to `data/audit-trail.json`

6. **`certify-completions`** (agent: auditor)
   - Read new entries in `data/completions.json` since last run
   - Validate completion evidence (course ID, date, employee match)
   - Generate completion certificates in `output/certificates/`
   - Update `data/audit-trail.json` with certification records
   - Mark certified courses in `data/assignments.json`

7. **`generate-dashboard`** (agent: auditor)
   - Read all data files
   - Generate `output/dashboard.md` — org-wide compliance snapshot
   - Include: overall rate, department breakdown, at-risk list, overdue list, upcoming deadlines
   - Update `data/audit-trail.json`

### Workflow 2: `monthly-regulatory-report` (scheduled monthly)

Generates formal regulatory compliance reports.

**Phases:**

1. **`calc-completion-stats`** (command)
   - Run `scripts/calc-completion.sh`
   - Aggregate monthly statistics from `data/completions.json`
   - Output `data/monthly-stats.json`

2. **`generate-reports`** (agent: auditor)
   - Read `config/regulations.yaml` for framework-specific requirements
   - Read `data/monthly-stats.json` and `data/audit-trail.json`
   - Use sequential-thinking MCP for structured regulatory analysis
   - Generate framework-specific reports:
     - `output/reports/osha-report.md` — workplace safety training compliance
     - `output/reports/hipaa-report.md` — healthcare privacy training compliance
     - `output/reports/sox-report.md` — financial controls training compliance
   - Each report includes: compliance percentage, gaps, remediation timeline, certification log

3. **`review-reports`** (agent: compliance-assessor, decision phase)
   - Review generated reports for completeness and accuracy
   - Cross-reference against `config/regulations.yaml` requirements
   - Decision contract: `{ verdict: "approve" | "rework" | "fail", reasoning, issues[] }`
   - On `rework` → back to `generate-reports`
   - On `approve` → done, reports are final

---

## Schedules

| Schedule | Cron | Workflow |
|---|---|---|
| `daily-check` | `0 8 * * *` | `daily-compliance-check` |
| `monthly-report` | `0 6 1 * *` | `monthly-regulatory-report` |

---

## Decision Contracts

### assess-compliance
```json
{
  "verdict": "all-clear | escalate | critical",
  "reasoning": "string — explanation of compliance state",
  "escalation_actions": [
    {
      "employee_id": "string",
      "course_id": "string",
      "tier": 1-4,
      "action": "remind | notify-manager | notify-director | block-access"
    }
  ]
}
```

### review-reports
```json
{
  "verdict": "approve | rework | fail",
  "reasoning": "string — assessment of report quality",
  "issues": ["string — specific issue to fix"]
}
```

---

## MCP Servers

| Server | Package | Purpose |
|---|---|---|
| filesystem | `@modelcontextprotocol/server-filesystem` | Read/write all data, config, and output files |
| sequential-thinking | `@modelcontextprotocol/server-sequential-thinking` | Complex compliance assessment and regulatory analysis |

---

## Config File Specs

### config/roles.yaml
```yaml
roles:
  nurse:
    department: clinical
    required_courses: [hipaa-basics, hipaa-advanced, osha-workplace, bloodborne-pathogens]
    renewal_cycle_months: 12
  financial-analyst:
    department: finance
    required_courses: [sox-compliance, insider-trading, data-privacy]
    renewal_cycle_months: 12
  warehouse-worker:
    department: operations
    required_courses: [osha-workplace, forklift-safety, hazmat-handling]
    renewal_cycle_months: 6
```

### config/escalation-policy.yaml
```yaml
tiers:
  - level: 1
    trigger_days_before: 7
    action: remind
    target: employee
  - level: 2
    trigger_days_before: 0
    action: remind
    target: [employee, manager]
  - level: 3
    trigger_days_after: 7
    action: notify-manager
    target: [manager, hr]
  - level: 4
    trigger_days_after: 30
    action: block-access
    target: [director, hr, compliance-officer]
```

---

## Key Design Decisions

1. **Local-first**: All data in JSON/YAML files — no database needed. Filesystem MCP handles all I/O.
2. **Escalating reminders**: Four-tier escalation mirrors real corporate compliance workflows.
3. **Multi-regulation**: Supports OSHA, HIPAA, and SOX simultaneously — shows AO handling domain complexity.
4. **Audit trail**: Every action logged with timestamps — critical for compliance use cases.
5. **Separation of assessment and action**: compliance-assessor decides *what* to do, reminder-composer and auditor *execute* — clean agent boundaries.
6. **Two workflows**: Daily operational loop + monthly reporting cycle demonstrates AO's multi-workflow capability.
7. **Command phases for math**: Deadline calculations and stats aggregation are better as deterministic scripts than LLM inference.

---

## AO Features Demonstrated

- Scheduled workflows (daily + monthly cron)
- Multi-agent pipeline (5 specialized agents)
- Decision contracts with routing (all-clear skips reminders, rework loops on reports)
- Command phases mixed with agent phases
- Phase routing with on_verdict targets
- Audit trail / output contracts
- Multiple workflows in a single project
- Model variety (Haiku for speed, Sonnet for judgment)
