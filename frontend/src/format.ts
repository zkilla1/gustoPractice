const usd = new Intl.NumberFormat("en-US", { style: "currency", currency: "USD" });

export const money = (cents: number) => usd.format(cents / 100);

export const payRate = (cents: number, payType: "hourly" | "salary") =>
  payType === "hourly" ? `${money(cents)}/hr` : `${money(cents)}/yr`;

export const shortDate = (iso: string) =>
  new Date(`${iso}T00:00:00`).toLocaleDateString("en-US", { month: "short", day: "numeric", year: "numeric" });
