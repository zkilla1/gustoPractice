import { payRate } from "../format";
import { useEmployees } from "../useEmployees";

export default function EmployeesPage() {
  const { employees, loading, error } = useEmployees();

  if (loading) return <p className="muted">Loading team…</p>;
  if (error) return <p className="error">{error}</p>;

  return (
    <section>
      <h1>Team</h1>
      <p className="muted">{employees.length} active employees</p>
      <div className="card">
        <table>
          <thead>
            <tr>
              <th>Name</th>
              <th>Title</th>
              <th>Pay</th>
              <th className="num">PTO balance</th>
            </tr>
          </thead>
          <tbody>
            {employees.map((e) => (
              <tr key={e.id}>
                <td className="strong">{e.fullName}</td>
                <td>{e.title}</td>
                <td>
                  <span className={`pill ${e.payType}`}>{e.payType}</span> {payRate(e.payRateCents, e.payType)}
                </td>
                <td className="num">{e.ptoBalanceHours} hrs</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </section>
  );
}
