export function shiftDateKey(dateKey: string, deltaDays: number): string {
  const [y, m, d] = dateKey.split('-').map((n) => Number(n));
  const dt = new Date(Date.UTC(y, m - 1, d + deltaDays));
  const yy = dt.getUTCFullYear().toString().padStart(4, '0');
  const mm = (dt.getUTCMonth() + 1).toString().padStart(2, '0');
  const dd = dt.getUTCDate().toString().padStart(2, '0');
  return `${yy}-${mm}-${dd}`;
}

export function isoWeekRange(dateKey: string): {
  weekKey: string;
  startKey: string;
  endKey: string;
} {
  const [y, m, d] = dateKey.split('-').map(Number);
  const dt = new Date(Date.UTC(y, m - 1, d));
  const isoDay = dt.getUTCDay() === 0 ? 7 : dt.getUTCDay();
  const monday = new Date(dt.getTime() - (isoDay - 1) * 86400000);
  const sunday = new Date(monday.getTime() + 6 * 86400000);
  const thursday = new Date(monday.getTime() + 3 * 86400000);
  const yearStart = new Date(Date.UTC(thursday.getUTCFullYear(), 0, 1));
  const weekNo =
    Math.floor((thursday.getTime() - yearStart.getTime()) / (7 * 86400000)) + 1;

  const fmt = (t: Date): string =>
    `${t.getUTCFullYear().toString().padStart(4, '0')}-${(t.getUTCMonth() + 1)
      .toString()
      .padStart(2, '0')}-${t.getUTCDate().toString().padStart(2, '0')}`;

  return {
    weekKey: `${thursday.getUTCFullYear()}-W${weekNo.toString().padStart(2, '0')}`,
    startKey: fmt(monday),
    endKey: fmt(sunday),
  };
}

export function previousIsoWeekKey(dateKey: string): string {
  const { startKey } = isoWeekRange(dateKey);
  return isoWeekRange(shiftDateKey(startKey, -1)).weekKey;
}
