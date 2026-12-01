export type PayType = "hourly" | "salary";

export interface Employee {
  id: string;
  fullName: string;
  title: string | null;
  payType: PayType;
  payRateCents: number;
  ptoBalanceHours: number;
}

export type TimeOffStatus = "pending" | "approved" | "denied";

export interface TimeOffRequest {
  id: string;
  startDate: string;
  endDate: string;
  hours: number;
  status: TimeOffStatus;
  reason: string | null;
  employee: { id: string; fullName: string; ptoBalanceHours: number };
}

// REST responses from Rails use snake_case.
export interface Paystub {
  id: number;
  employee_id: number;
  employee_name: string;
  regular_hours: number;
  overtime_hours: number;
  gross_cents: number;
  federal_withholding_cents: number;
  social_security_cents: number;
  medicare_cents: number;
  net_cents: number;
}

export interface PayRun {
  id: number;
  period_start: string;
  period_end: string;
  pay_date: string;
  status: "draft" | "processed";
  total_gross_cents: number;
  total_net_cents: number;
  paystubs?: Paystub[];
}
