# Payroll Lite

A small payroll and time-off app for small businesses, built to learn the Ruby on Rails + React + GraphQL stack.

A manager at a coffee shop can:

- **Run payroll** for a biweekly pay period. Hourly employees' hours are entered per week, and the app calculates gross pay, overtime, federal withholding, Social Security and Medicare, then saves a paystub for each employee.
- **Manage time off.** Employees request PTO, and the manager approves or denies it. Approved hours come out of the employee's PTO balance.
- **Ask an AI assistant** ("How much PTO does Aisha have?", "Approve Sam's request") through an MCP server that wraps the GraphQL API.

| Part | Stack |
| --- | --- |
| `backend/` | Ruby on Rails 8 (API mode), SQLite, graphql-ruby, RSpec, FactoryBot |
| `frontend/` | React 19, TypeScript, Vite |
| `mcp-server/` | Node.js, TypeScript, Model Context Protocol SDK |

## Running it locally

You need Ruby 3.2+ and Node 22+.

```bash
# 1. API (http://localhost:3000)
cd backend
bin/setup          # installs gems, creates the database, loads demo data
bin/rails server

# 2. Frontend (http://localhost:5173), in a second terminal
cd frontend
npm install
npm run dev
```

The Vite dev server forwards `/api` and `/graphql` to Rails, so no CORS setup is needed.

### Tests

```bash
cd backend && bundle exec rspec       # models, services, REST + GraphQL request specs
cd mcp-server && npm test             # MCP tools against a fake API
```

GitHub Actions runs all three suites on every push (`.github/workflows/ci.yml`).

### Connecting the MCP server to an AI assistant

```bash
cd mcp-server && npm install && npm run build
```

Then add it to your MCP client's config (most desktop AI apps and editors that support MCP use this format), with the real path:

```json
{
  "mcpServers": {
    "payroll-lite": {
      "command": "node",
      "args": ["/absolute/path/to/payroll-lite/mcp-server/dist/index.js"],
      "env": { "PAYROLL_API_URL": "http://localhost:3000/graphql" }
    }
  }
}
```

Tools: `list_employees`, `get_pto_balance`, `list_time_off_requests`, `review_time_off_request`, `latest_payroll_summary`.

## Design decisions

**Money is stored as integer cents.** Floating-point math can't represent most decimal amounts exactly (`0.1 + 0.2 == 0.30000000000000004`). The calculator keeps intermediate values as `Rational` and rounds once, to the cent, at the end.

**Overtime is calculated per workweek, not per pay period.** Under the FLSA, an hourly employee who works 45 hours one week and 38 the next is owed 5 hours of overtime, even though the two-week total (83) is only 3 hours over 80. There's a spec for this exact case.

**Social Security stops at the annual wage base.** For 2026 that's $184,500. The calculator takes year-to-date wages from earlier pay runs and only taxes the part of each check under the cap. Medicare has no cap.

**The payroll math is a plain Ruby object.** `PayrollCalculator` has no Rails or database dependencies, so its tests are fast and focused. `PayRunProcessor` handles the database side.

**Payroll runs in one transaction.** If any employee's paycheck fails, nobody's paystub is saved and the pay run stays a draft. The pay run row is locked, so the same period can't be processed twice even with two simultaneous requests, and a unique index on the pay period backs that up.

**PTO approval locks both rows.** Approving a request locks the request and the employee, so two managers approving at once can't overdraw a balance.

**REST and GraphQL.** Employee management and payroll runs use REST endpoints. Reads and the time-off workflow use GraphQL, which lets the React app and the MCP server each ask for exactly the fields they need. GraphQL mutations return an `errors` array for validation problems, so clients don't have to parse exceptions.

## Simplifications

This is a learning project, not real payroll software:

- **Federal income tax is a flat 12%.** Real withholding uses each employee's W-4 and the IRS Publication 15-T tables. That's the obvious next step.
- No state or local taxes, no Additional Medicare Tax over $200k, and no pre-tax deductions (401(k), health insurance).
- Biweekly pay periods only.
- One company and no authentication. A real version would need multi-tenancy and role-based access (employee vs. manager).
- PTO doesn't accrue automatically.

## Project layout

```
backend/
  app/services/payroll_calculator.rb   # the paycheck math (start here)
  app/services/pay_run_processor.rb    # runs payroll for all employees
  app/models/time_off_request.rb       # approve!/deny! with row locking
  app/graphql/                         # schema, types, mutations
  app/controllers/api/                 # REST endpoints
  spec/                                # RSpec tests
frontend/src/
  pages/                               # Team, Run payroll, Time off
mcp-server/src/index.ts                # MCP tools
```
