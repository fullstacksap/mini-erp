// The rows themselves, one grid per table, the way a data browser shows them.
import type {Row} from "./world";

function Grid({rows}: {rows: Row[]}) {
  const [first] = rows;
  const count = rows.length === 1 ? "1 row" : `${rows.length} rows`;
  return (
    <div className="grid">
      <h3>{first.table} <span>{first.text}</span> <em>{count} {first.changed ? "changed" : "new"}</em>
        <small>On an SAP system: {first.sapName}</small></h3>
      <div className="scroll" tabIndex={0} role="region" aria-label={`Rows of ${first.table}`}>
        <table>
          <thead>
            <tr>{first.fields.map((field) =>
              <th key={field.name} scope="col" className={field.key ? "key" : ""}>{field.name}<span>{field.text}</span></th>)}</tr>
          </thead>
          <tbody>
            {rows.map((row, i) => (
              <tr key={i}>{row.fields.map((field) => {
                const changed = row.changed && field.before !== field.now;
                return (
                  <td key={field.name} className={changed ? "changed" : ""}>
                    {changed && <><del>{field.before || "empty"}</del> <span aria-hidden="true">{"\u2192"}</span> </>}
                    {changed ? <ins>{field.now}</ins> : field.now}
                  </td>
                );
              })}</tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}

export function Rows({rows}: {rows: Row[]}) {
  const groups = new Map<string, Row[]>();
  for (const row of rows) {
    const key = row.table + row.changed;
    groups.set(key, [...(groups.get(key) ?? []), row]);
  }
  const all = [...groups.values()];
  const numbers = all.filter(([row]) => row.table === "ZNRLV").flat();
  const telling = all.filter(([row]) => row.table !== "ZNRLV");
  const tables = new Set(rows.map((row) => row.table)).size;
  return (
    <section className="rows" aria-label="Table rows">
      <h2>The rows this step wrote <span>{rows.length} rows in {tables} tables</span></h2>
      <p className="hint">Everything above is drawn from these rows. Underlined fields are the key of their table.</p>
      {telling.map((group) => <Grid key={group[0].table + group[0].changed} rows={group}/>)}
      {numbers.length > 0 && <details>
        <summary>Bookkeeping of the system itself: the last number used in {numbers.length} number range{numbers.length === 1 ? "" : "s"}</summary>
        {[true, false].map((changed) => numbers.filter((row) => row.changed === changed))
          .filter((group) => group.length > 0).map((group) => <Grid key={String(group[0].changed)} rows={group}/>)}
      </details>}
    </section>
  );
}
