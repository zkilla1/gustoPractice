import { useCallback, useEffect, useState } from "react";
import { graphql } from "./api";
import type { Employee } from "./types";

const EMPLOYEES_QUERY = `
  query Employees {
    employees {
      id
      fullName
      title
      payType
      payRateCents
      ptoBalanceHours
    }
  }
`;

export function useEmployees() {
  const [employees, setEmployees] = useState<Employee[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const reload = useCallback(async () => {
    setLoading(true);
    try {
      const data = await graphql<{ employees: Employee[] }>(EMPLOYEES_QUERY);
      setEmployees(data.employees);
      setError(null);
    } catch (e) {
      setError(e instanceof Error ? e.message : "Could not load employees");
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void reload();
  }, [reload]);

  return { employees, loading, error, reload };
}
