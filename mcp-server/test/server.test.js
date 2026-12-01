// Spins up a fake GraphQL API and talks to the MCP server through an
// in-memory transport, so the tools can be tested without Rails running.
import { test, before, after } from "node:test";
import assert from "node:assert/strict";
import http from "node:http";
import { Client } from "@modelcontextprotocol/sdk/client/index.js";
import { InMemoryTransport } from "@modelcontextprotocol/sdk/inMemory.js";

const employees = [
  { id: "1", fullName: "Aisha Bello", title: "Barista", payType: "hourly", ptoBalanceHours: 16 },
  { id: "2", fullName: "Maria Lopez", title: "Store Manager", payType: "salary", ptoBalanceHours: 64 },
];

let fakeApi;
let client;

before(async () => {
  fakeApi = http.createServer((req, res) => {
    let raw = "";
    req.on("data", (chunk) => (raw += chunk));
    req.on("end", () => {
      const { query, variables } = JSON.parse(raw);
      let data;
      if (query.includes("approveTimeOff")) {
        data = variables.id === "7"
          ? { approveTimeOff: { errors: ["Hours exceed the available PTO balance of 4.0 hours"], timeOffRequest: null } }
          : { approveTimeOff: { errors: [], timeOffRequest: { status: "approved", employee: { fullName: "Aisha Bello", ptoBalanceHours: 4 } } } };
      } else if (query.includes("payRuns")) {
        data = { payRuns: [{ periodStart: "2026-11-02", periodEnd: "2026-11-15", payDate: "2026-11-20", totalGrossCents: 512345, totalNetCents: 410000,
          paystubs: [{ employee: { fullName: "Aisha Bello" }, grossCents: 117300, netCents: 95000, overtimeHours: 2 }] }] };
      } else {
        data = { employees };
      }
      res.setHeader("Content-Type", "application/json");
      res.end(JSON.stringify({ data }));
    });
  });
  await new Promise((resolve) => fakeApi.listen(0, resolve));
  process.env.PAYROLL_API_URL = `http://127.0.0.1:${fakeApi.address().port}/graphql`;

  const { createServer } = await import("../dist/index.js");
  const [clientTransport, serverTransport] = InMemoryTransport.createLinkedPair();
  await createServer().connect(serverTransport);
  client = new Client({ name: "test", version: "1.0.0" });
  await client.connect(clientTransport);
});

after(async () => {
  await client?.close();
  fakeApi?.close();
});

const call = async (name, args = {}) => client.callTool({ name, arguments: args });

test("exposes the payroll tools", async () => {
  const { tools } = await client.listTools();
  assert.deepEqual(tools.map((t) => t.name).sort(), [
    "get_pto_balance", "latest_payroll_summary", "list_employees", "list_time_off_requests", "review_time_off_request",
  ]);
});

test("get_pto_balance matches part of a name", async () => {
  const result = await call("get_pto_balance", { name: "aisha" });
  assert.equal(result.content[0].text, "Aisha Bello has 16 hours of PTO.");
});

test("get_pto_balance reports no match", async () => {
  const result = await call("get_pto_balance", { name: "Nobody" });
  assert.match(result.content[0].text, /No active employee/);
});

test("review_time_off_request approves", async () => {
  const result = await call("review_time_off_request", { id: "3", decision: "approve" });
  assert.match(result.content[0].text, /now approved\. Remaining PTO: 4 hrs/);
  assert.ok(!result.isError);
});

test("review_time_off_request surfaces validation errors", async () => {
  const result = await call("review_time_off_request", { id: "7", decision: "approve" });
  assert.equal(result.isError, true);
  assert.match(result.content[0].text, /PTO balance/);
});

test("latest_payroll_summary formats money", async () => {
  const result = await call("latest_payroll_summary");
  assert.match(result.content[0].text, /Total gross: \$5,123\.45/);
  assert.match(result.content[0].text, /2 hrs overtime/);
});
