import type { PayRun } from "./types";

export class ApiError extends Error {}

// Small GraphQL client: no Apollo needed for an app this size.
export async function graphql<T>(query: string, variables: Record<string, unknown> = {}): Promise<T> {
  const response = await fetch("/graphql", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ query, variables }),
  });
  const body = await response.json();
  if (body.errors?.length) {
    throw new ApiError(body.errors.map((e: { message: string }) => e.message).join(", "));
  }
  return body.data as T;
}

async function rest<T>(path: string, init: RequestInit = {}): Promise<T> {
  const response = await fetch(path, {
    ...init,
    headers: { "Content-Type": "application/json", ...init.headers },
  });
  const body = await response.json();
  if (!response.ok) {
    throw new ApiError((body.errors ?? ["Request failed"]).join(", "));
  }
  return body as T;
}

export const listPayRuns = () => rest<PayRun[]>("/api/pay_runs");

export const getPayRun = (id: number) => rest<PayRun>(`/api/pay_runs/${id}`);

export const runPayroll = (
  period: { period_start: string; period_end: string; pay_date: string },
  hours: Record<string, [number, number]>,
) =>
  rest<PayRun>("/api/pay_runs", {
    method: "POST",
    body: JSON.stringify({ pay_run: period, hours }),
  });
