import { useCallback, useEffect, useState, type FormEvent } from "react";
import { graphql } from "../api";
import { shortDate } from "../format";
import type { TimeOffRequest } from "../types";
import { useEmployees } from "../useEmployees";

const REQUEST_FIELDS = `
  id startDate endDate hours status reason
  employee { id fullName ptoBalanceHours }
`;

const TIME_OFF_QUERY = `query { timeOffRequests { ${REQUEST_FIELDS} } }`;

const mutationFor = (name: "approveTimeOff" | "denyTimeOff") => `
  mutation($id: ID!) {
    ${name}(id: $id) { timeOffRequest { ${REQUEST_FIELDS} } errors }
  }
`;

const REQUEST_MUTATION = `
  mutation($employeeId: ID!, $startDate: ISO8601Date!, $endDate: ISO8601Date!, $hours: Float!, $reason: String) {
    requestTimeOff(employeeId: $employeeId, startDate: $startDate, endDate: $endDate, hours: $hours, reason: $reason) {
      timeOffRequest { ${REQUEST_FIELDS} }
      errors
    }
  }
`;

interface MutationPayload {
  timeOffRequest: TimeOffRequest | null;
  errors: string[];
}

export default function TimeOffPage() {
  const { employees } = useEmployees();
  const [requests, setRequests] = useState<TimeOffRequest[]>([]);
  const [message, setMessage] = useState<{ kind: "error" | "ok"; text: string } | null>(null);
  const [form, setForm] = useState({ employeeId: "", startDate: "", endDate: "", hours: 8, reason: "" });

  const load = useCallback(async () => {
    const data = await graphql<{ timeOffRequests: TimeOffRequest[] }>(TIME_OFF_QUERY);
    setRequests(data.timeOffRequests);
  }, []);

  useEffect(() => {
    load().catch((e) => setMessage({ kind: "error", text: e.message }));
  }, [load]);

  const review = async (id: string, action: "approveTimeOff" | "denyTimeOff") => {
    try {
      const data = await graphql<Record<string, MutationPayload>>(mutationFor(action), { id });
      const payload = data[action];
      if (payload.errors.length) {
        setMessage({ kind: "error", text: payload.errors.join(", ") });
      } else {
        setMessage({ kind: "ok", text: `Request ${action === "approveTimeOff" ? "approved" : "denied"}.` });
      }
      await load();
    } catch (e) {
      setMessage({ kind: "error", text: e instanceof Error ? e.message : "Something went wrong" });
    }
  };

  const submit = async (event: FormEvent) => {
    event.preventDefault();
    const data = await graphql<{ requestTimeOff: MutationPayload }>(REQUEST_MUTATION, {
      ...form,
      reason: form.reason || null,
    });
    if (data.requestTimeOff.errors.length) {
      setMessage({ kind: "error", text: data.requestTimeOff.errors.join(", ") });
    } else {
      setMessage({ kind: "ok", text: "Request submitted." });
      setForm({ ...form, startDate: "", endDate: "", reason: "" });
      await load();
    }
  };

  const pending = requests.filter((r) => r.status === "pending");
  const reviewed = requests.filter((r) => r.status !== "pending");

  return (
    <section>
      <h1>Time off</h1>
      {message && <p className={message.kind === "error" ? "error" : "success"}>{message.text}</p>}

      <h2>Waiting for approval ({pending.length})</h2>
      {pending.length === 0 ? (
        <p className="muted">Nothing to review.</p>
      ) : (
        <div className="card">
          <table>
            <thead>
              <tr>
                <th>Employee</th>
                <th>Dates</th>
                <th className="num">Hours</th>
                <th className="num">Balance</th>
                <th>Reason</th>
                <th />
              </tr>
            </thead>
            <tbody>
              {pending.map((r) => (
                <tr key={r.id}>
                  <td className="strong">{r.employee.fullName}</td>
                  <td>
                    {shortDate(r.startDate)}
                    {r.endDate !== r.startDate && ` – ${shortDate(r.endDate)}`}
                  </td>
                  <td className="num">{r.hours}</td>
                  <td className={`num ${r.hours > r.employee.ptoBalanceHours ? "error-text" : ""}`}>
                    {r.employee.ptoBalanceHours}
                  </td>
                  <td>{r.reason}</td>
                  <td>
                    <div className="actions">
                      <button className="primary small" onClick={() => review(r.id, "approveTimeOff")}>
                        Approve
                      </button>
                      <button className="secondary small" onClick={() => review(r.id, "denyTimeOff")}>
                        Deny
                      </button>
                    </div>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      <h2>Request time off</h2>
      <form className="card form" onSubmit={submit}>
        <div className="row">
          <label>
            Employee
            <select
              value={form.employeeId}
              onChange={(e) => setForm({ ...form, employeeId: e.target.value })}
              required
            >
              <option value="">Choose…</option>
              {employees.map((e) => (
                <option key={e.id} value={e.id}>
                  {e.fullName} ({e.ptoBalanceHours} hrs left)
                </option>
              ))}
            </select>
          </label>
          <label>
            Start
            <input type="date" value={form.startDate} onChange={(e) => setForm({ ...form, startDate: e.target.value })} required />
          </label>
          <label>
            End
            <input type="date" value={form.endDate} onChange={(e) => setForm({ ...form, endDate: e.target.value })} required />
          </label>
          <label>
            Hours
            <input
              type="number"
              min={0.25}
              step={0.25}
              value={form.hours}
              onChange={(e) => setForm({ ...form, hours: Number(e.target.value) })}
              required
            />
          </label>
        </div>
        <label>
          Reason (optional)
          <input value={form.reason} onChange={(e) => setForm({ ...form, reason: e.target.value })} />
        </label>
        <button className="primary">Submit request</button>
      </form>

      {reviewed.length > 0 && (
        <>
          <h2>History</h2>
          <div className="card">
            <table>
              <tbody>
                {reviewed.map((r) => (
                  <tr key={r.id}>
                    <td className="strong">{r.employee.fullName}</td>
                    <td>{shortDate(r.startDate)}</td>
                    <td className="num">{r.hours} hrs</td>
                    <td>
                      <span className={`pill ${r.status}`}>{r.status}</span>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </>
      )}
    </section>
  );
}
