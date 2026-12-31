
export function Bars({ rows, empty }: { rows: { name: string; value: number; show: string; mine?: boolean }[]; empty: string }) {
  const top = Math.max(1, ...rows.map((r) => r.value));
  return rows.length ? <ol className="bars">{rows.map((r, i) => <li key={i} className={r.mine ? "mine" : ""}><i style={{ width: Math.max(14, r.value / top * 100) + "%", animationDelay: i * 70 + "ms" }} /><span>{r.name}</span><b>{r.show}</b></li>)}</ol>
    : <p className="empty">{empty}</p>;
}
