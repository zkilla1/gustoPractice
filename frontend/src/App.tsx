import { useState } from "react";
import EmployeesPage from "./pages/EmployeesPage";
import PayrollPage from "./pages/PayrollPage";
import TimeOffPage from "./pages/TimeOffPage";

const TABS = [
  { id: "employees", label: "Team" },
  { id: "payroll", label: "Run payroll" },
  { id: "time-off", label: "Time off" },
] as const;

type TabId = (typeof TABS)[number]["id"];

export default function App() {
  const [tab, setTab] = useState<TabId>("employees");

  return (
    <div className="app">
      <header className="header">
        <div className="brand">
          <span className="logo" aria-hidden>
            ◎
          </span>
          Payroll Lite
          <span className="company">Sunrise Coffee Co.</span>
        </div>
        <nav className="tabs" role="tablist">
          {TABS.map((t) => (
            <button
              key={t.id}
              role="tab"
              aria-selected={tab === t.id}
              className={tab === t.id ? "tab active" : "tab"}
              onClick={() => setTab(t.id)}
            >
              {t.label}
            </button>
          ))}
        </nav>
      </header>

      <main className="content">
        {tab === "employees" && <EmployeesPage />}
        {tab === "payroll" && <PayrollPage />}
        {tab === "time-off" && <TimeOffPage />}
      </main>
    </div>
  );
}
