#!/usr/bin/env node
// MCP server that lets an AI assistant answer payroll and PTO
// questions by calling the Rails GraphQL API, e.g. "How much PTO does Aisha
// have left?" or "Approve Sam's time-off request."
import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import { z } from "zod";

const API_URL = process.env.PAYROLL_API_URL ?? "http://localhost:3000/graphql";

interface Employee {
  id: string;
  fullName: string;
  title: string | null;
  payType: "hourly" | "salary";
  ptoBalanceHours: number;
}

interface TimeOffRequest {
  id: string;
  startDate: string;
  endDate: string;
  hours: number;
  status: string;
  reason: string | null;
  employee: { fullName: string; ptoBalanceHours: number };
}

interface PayRun {
  periodStart: string;
  periodEnd: string;
  payDate: string;
  totalGrossCents: number;
  totalNetCents: number;
  paystubs: { employee: { fullName: string }; grossCents: number; netCents: number; overtimeHours: number }[];
}

async function graphql<T>(query: string, variables: Record<string, unknown> = {}): Promise<T> {
  const response = await fetch(API_URL, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ query, variables }),
  });
  if (!response.ok) throw new Error(`Payroll API returned HTTP ${response.status}`);

  const body = (await response.json()) as { data?: T; errors?: { message: string }[] };
  if (body.errors?.length) throw new Error(body.errors.map((e) => e.message).join(", "));
  return body.data as T;
}

const money = (cents: number) =>
  (cents / 100).toLocaleString("en-US", { style: "currency", currency: "USD" });

const text = (value: string) => ({ content: [{ type: "text" as const, text: value }] });

const errorText = (error: unknown) => ({
  ...text(`Error: ${error instanceof Error ? error.message : String(error)}`),
  isError: true,
});

async function findEmployee(name: string): Promise<Employee[]> {
  const { employees } = await graphql<{ employees: Employee[] }>(
    `{ employees { id fullName title payType ptoBalanceHours } }`,
  );
  const needle = name.trim().toLowerCase();
  return employees.filter((e) => e.fullName.toLowerCase().includes(needle));
}

export function createServer() {
  const server = new McpServer({ name: "payroll-lite", version: "0.1.0" });

  server.registerTool(
    "list_employees",
    {
      title: "List employees",
      description: "List all active employees with their title, pay type and PTO balance.",
      annotations: { readOnlyHint: true },
    },
    async () => {
      try {
        const { employees } = await graphql<{ employees: Employee[] }>(
          `{ employees { id fullName title payType ptoBalanceHours } }`,
        );
        const lines = employees.map(
          (e) => `- ${e.fullName} (id ${e.id}), ${e.title ?? "no title"}, ${e.payType}, ${e.ptoBalanceHours} hrs PTO`,
        );
        return text(lines.join("\n") || "No employees found.");
      } catch (error) {
        return errorText(error);
      }
    },
  );

  server.registerTool(
    "get_pto_balance",
    {
      title: "Get PTO balance",
      description: "Look up how many hours of paid time off an employee has left. Matches on part of their name.",
      inputSchema: { name: z.string().min(1).describe("Full or partial employee name, e.g. 'Aisha'") },
      annotations: { readOnlyHint: true },
    },
    async ({ name }) => {
      try {
        const matches = await findEmployee(name);
        if (matches.length === 0) return text(`No active employee matches "${name}".`);
        return text(matches.map((e) => `${e.fullName} has ${e.ptoBalanceHours} hours of PTO.`).join("\n"));
      } catch (error) {
        return errorText(error);
      }
    },
  );

  server.registerTool(
    "list_time_off_requests",
    {
      title: "List time-off requests",
      description: "List time-off requests, optionally filtered by status (pending, approved, denied).",
      inputSchema: { status: z.enum(["pending", "approved", "denied"]).optional() },
      annotations: { readOnlyHint: true },
    },
    async ({ status }) => {
      try {
        const { timeOffRequests } = await graphql<{ timeOffRequests: TimeOffRequest[] }>(
          `query($status: String) {
            timeOffRequests(status: $status) {
              id startDate endDate hours status reason employee { fullName ptoBalanceHours }
            }
          }`,
          { status: status ?? null },
        );
        if (timeOffRequests.length === 0) return text("No matching time-off requests.");
        const lines = timeOffRequests.map(
          (r) =>
            `- #${r.id} ${r.employee.fullName}: ${r.hours} hrs, ${r.startDate} to ${r.endDate}, ${r.status}` +
            `${r.reason ? ` ("${r.reason}")` : ""}. Balance: ${r.employee.ptoBalanceHours} hrs`,
        );
        return text(lines.join("\n"));
      } catch (error) {
        return errorText(error);
      }
    },
  );

  server.registerTool(
    "review_time_off_request",
    {
      title: "Approve or deny time off",
      description:
        "Approve or deny a pending time-off request by id. Approving deducts the hours from the employee's PTO balance. " +
        "Confirm with the user before calling this.",
      inputSchema: {
        id: z.string().describe("Time-off request id, from list_time_off_requests"),
        decision: z.enum(["approve", "deny"]),
      },
      annotations: { readOnlyHint: false, destructiveHint: false, idempotentHint: false },
    },
    async ({ id, decision }) => {
      const field = decision === "approve" ? "approveTimeOff" : "denyTimeOff";
      try {
        const data = await graphql<Record<string, { errors: string[]; timeOffRequest: TimeOffRequest | null }>>(
          `mutation($id: ID!) {
            ${field}(id: $id) {
              errors
              timeOffRequest { status employee { fullName ptoBalanceHours } }
            }
          }`,
          { id },
        );
        const payload = data[field];
        if (payload.errors.length) return { ...text(`Could not ${decision}: ${payload.errors.join(", ")}`), isError: true };

        const request = payload.timeOffRequest!;
        return text(
          `Request #${id} for ${request.employee.fullName} is now ${request.status}. ` +
            `Remaining PTO: ${request.employee.ptoBalanceHours} hrs.`,
        );
      } catch (error) {
        return errorText(error);
      }
    },
  );

  server.registerTool(
    "latest_payroll_summary",
    {
      title: "Latest payroll summary",
      description: "Summarize the most recent payroll run: totals plus each employee's gross pay, net pay and overtime.",
      annotations: { readOnlyHint: true },
    },
    async () => {
      try {
        const { payRuns } = await graphql<{ payRuns: PayRun[] }>(
          `{
            payRuns(limit: 1) {
              periodStart periodEnd payDate totalGrossCents totalNetCents
              paystubs { employee { fullName } grossCents netCents overtimeHours }
            }
          }`,
        );
        const run = payRuns[0];
        if (!run) return text("No payroll has been run yet.");

        const lines = run.paystubs.map(
          (p) =>
            `- ${p.employee.fullName}: gross ${money(p.grossCents)}, net ${money(p.netCents)}` +
            (p.overtimeHours > 0 ? `, ${p.overtimeHours} hrs overtime` : ""),
        );
        return text(
          `Pay period ${run.periodStart} to ${run.periodEnd} (paid ${run.payDate})\n` +
            `Total gross: ${money(run.totalGrossCents)} | Total net: ${money(run.totalNetCents)}\n` +
            lines.join("\n"),
        );
      } catch (error) {
        return errorText(error);
      }
    },
  );

  return server;
}

// Only start the stdio transport when run directly (not when imported by tests).
if (import.meta.url === `file://${process.argv[1]}` || process.argv[1]?.endsWith("payroll-lite-mcp")) {
  const transport = new StdioServerTransport();
  await createServer().connect(transport);
  console.error(`payroll-lite MCP server running (API: ${API_URL})`);
}
