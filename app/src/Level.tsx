// The ledger as two columns. Every entry keeps them at one height.
import {money, sidesOf, spread, type World} from "./world";

const HEIGHT = 340;
const SPACE = 400;
const GAP = 36;

const COLOUR: Record<string, string> = {
  "100000": "var(--bank)", "110000": "var(--owed)", "120000": "var(--goods)", "500000": "var(--cost)",
  "300000": "var(--equity)", "400000": "var(--sales)", "220000": "var(--tax)"
};

interface Props { world: World; before: World; scale: number; names: Map<string, string> }

export function Level({world, before, scale, names}: Props) {
  const now = sidesOf(world);
  const size = (amount: number) => (amount / scale) * HEIGHT;
  const accounts = [...names.keys()].sort();

  const column = (side: "debit" | "credit") => {
    const blocks = now[side];
    // every account keeps its element, at height 0 when it is not on this side, so that it can grow
    let y = 0;
    const placed = accounts.map((account) => {
      const amount = blocks.find((block) => block.account === account)?.amount ?? 0;
      const block = {account, amount, bottom: y, height: size(amount)};
      y += block.height;
      return block;
    });
    const visible = placed.filter((block) => block.amount > 0);
    const labels = spread(visible.map((block) => SPACE - block.bottom - block.height / 2).reverse(), GAP, SPACE).reverse();
    const sign = side === "debit" ? 1 : -1;
    return (
      <div className={`column ${side}`}>
        <div className="labels" style={{height: SPACE}}>
          {visible.map((block, i) => {
            const change = block.amount - Math.max(0, sign * (before.accounts.get(block.account) ?? 0));
            return (
              <div className="label" key={block.account} style={{top: labels[i]}}>
                <span className="name">{names.get(block.account)}</span>
                <span className="amount">{money(block.amount)}
                  {change !== 0 && <b className="change">{change > 0 ? "+" : "\u2212"}{money(Math.abs(change))}</b>}
                </span>
              </div>
            );
          })}
        </div>
        <svg className="leaders" width="28" height={SPACE} aria-hidden="true">
          {visible.map((block, i) => {
            const centre = SPACE - block.bottom - block.height / 2;
            const [from, to] = side === "debit" ? [0, 28] : [28, 0];
            return <path key={block.account} d={`M${from} ${labels[i]} L${from === 0 ? 10 : 18} ${labels[i]} L${to} ${centre}`}/>;
          })}
        </svg>
        <div className="stack" style={{height: SPACE}}>
          {placed.map((block) => {
            const was = Math.max(0, sign * (before.accounts.get(block.account) ?? 0));
            return <div key={block.account} className={`block${was !== block.amount ? " moved" : ""}`}
              style={{bottom: block.bottom, height: block.height, background: COLOUR[block.account] ?? "var(--ink-soft)"}}/>;
          })}
        </div>
      </div>
    );
  };

  const level = now.debitTotal === now.creditTotal;
  return (
    <section className="money" aria-label="Money">
      <h2>Money <span>the ledger</span></h2>
      <div className="columns">
        {column("debit")}
        <div className="waterline" style={{bottom: size(now.debitTotal)}}>
          <output aria-label="Total of both sides">{money(now.debitTotal)}{level ? "" : " \u2260 " + money(now.creditTotal)}</output>
        </div>
        {column("credit")}
      </div>
      <p className="feet"><span>Debit<small>where the money is, or went</small></span><span>Credit<small>where it came from</small></span></p>
    </section>
  );
}
