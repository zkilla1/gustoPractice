import { useEffect, useState, type FormEvent } from "react";
import { getPayRun, listPayRuns, runPayroll } from "../api";
import { money, shortDate } from "../format";
import type { PayRun } from "../types";
import { useEmployees } from "../useEmployees";

type Hours = Record<string, [number, number]>;

export default function PayrollPage() {
  const { employees, loading } = useEmployees();
  const hourly = employees.filter((e) => e.payType === "hourly");

  const [period, setPeriod] = useState({
    period_start: "2026-11-16",
    period_end: "2026-11-29",
    pay_date: "2026-12-04",
  });
  const [hours, setHours] = useState<Hours>({});
  const [history, setHistory] = useState<PayRun[]>([]);
  const [selected, setSelected] = useState<PayRun | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);

  useEffect(() => {
    listPayRuns().then(setHistory).catch(() => setHistory([]));
  }, []);

  const hoursFor = (id: string): [number, number] => hours[id] ?? [40, 40];

  const setWeek = (id: string, week: 0 | 1, value: string) => {
    const next = [...hoursFor(id)] as [number, number];
    next[week] = Number(value);
    setHours({ ...hours, [id]: next });
  };

  const onSubmit = async (event: FormEvent) => {
    event.preventDefault();
    setSubmitting(true);
    setError(null);
    try {
      const allHours = Object.fromEntries(hourly.map((e) => [e.id, hoursFor(e.id)]));
      const run = await runPayroll(period, allHours);
      setSelected(run);
      setHistory([run, ...history]);
    } catch (e) {
      setError(e instanceof Error ? e.message : "Payroll failed");
    } finally {
      setSubmitting(false);
    }
  };

  const openRun = async (id: number) => setSelected(await getPayRun(id));

  if (loading) return <p className="muted">Loading…</p>;

  return (
    <section>
      <h1>Run payroll</h1>
      <form className="card form" onSubmit={onSubmit}>
        <div className="row">
          {(["period_start", "period_end", "pay_date"] as const).map((field) => (
            <label key={field}>
              {field.replace("_", " ")}
              <input
                type="date"
                value={period[field]}
                onChange={(e) => setPeriod({ ...period, [field]: e.target.value })}
                required
              />
            </label>
          ))}
        </div>

        <h2>Hours for hourly employees</h2>
        <p className="muted small">Overtime (1.5×) is paid for hours over 40 in each week. Salaried employees are paid automatically.</p>
        <table>
          <thead>
            <tr>
              <th>Employee</th>
              <th className="num">Week 1</th>
              <th className="num">Week 2</th>
            </tr>
          </thead>
          <tbody>
            {hourly.map((e) => (
              <tr key={e.id}>
                <td className="strong">{e.fullName}</td>
                {([0, 1] as const).map((week) => (
                  <td key={week} className="num">
                    <input
                      className="hours"
                      type="number"
                      min={0}
                      max={168}
                      step={0.25}
                      value={hoursFor(e.id)[week]}
                      onChange={(ev) => setWeek(e.id, week, ev.target.value)}
                      aria-label={`${e.fullName} week ${week + 1} hours`}
                    />
                  </td>
                ))}
              </tr>
            ))}
          </tbody>
        </table>

        {error && <p className="error">{error}</p>}
        <button className="primary" disabled={submitting}>
          {submitting ? "Running…" : "Run payroll"}
        </button>
      </form>

      {selected && <PayRunDetail run={selected} />}

      {history.length > 0 && (
        <>
          <h2>Past pay runs</h2>
          <div className="card">
            <table>
              <thead>
                <tr>
                  <th>Period</th>
                  <th>Pay date</th>
                  <th className="num">Gross</th>
                  <th className="num">Net</th>
                  <th />
                </tr>
              </thead>
              <tbody>
                {history.map((run) => (
                  <tr key={run.id}>
                    <td>
                      {shortDate(run.period_start)} – {shortDate(run.period_end)}
                    </td>
                    <td>{shortDate(run.pay_date)}</td>
                    <td className="num">{money(run.total_gross_cents)}</td>
                    <td className="num">{money(run.total_net_cents)}</td>
                    <td className="num">
                      <button className="link" onClick={() => openRun(run.id)}>
                        View
                      </button>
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

function PayRunDetail({ run }: { run: PayRun }) {
  return (
    <div className="card highlight">
      <h2>
        Pay run for {shortDate(run.period_start)} – {shortDate(run.period_end)}
      </h2>
      <div className="totals">
        <div>
          <span className="muted small">Total gross</span>
          <strong>{money(run.total_gross_cents)}</strong>
        </div>
        <div>
          <span className="muted small">Total net pay</span>
          <strong>{money(run.total_net_cents)}</strong>
        </div>
      </div>
      <table>
        <thead>
          <tr>
            <th>Employee</th>
            <th className="num">Hours (OT)</th>
            <th className="num">Gross</th>
            <th className="num">Fed</th>
            <th className="num">Soc. Sec.</th>
            <th className="num">Medicare</th>
            <th className="num">Net</th>
          </tr>
        </thead>
        <tbody>
          {run.paystubs?.map((p) => (
            <tr key={p.id}>
              <td className="strong">{p.employee_name}</td>
              <td className="num">
                {p.regular_hours}
                {p.overtime_hours > 0 && <span className="ot"> (+{p.overtime_hours})</span>}
              </td>
              <td className="num">{money(p.gross_cents)}</td>
              <td className="num">{money(p.federal_withholding_cents)}</td>
              <td className="num">{money(p.social_security_cents)}</td>
              <td className="num">{money(p.medicare_cents)}</td>
              <td className="num strong">{money(p.net_cents)}</td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
