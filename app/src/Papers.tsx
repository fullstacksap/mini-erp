import type {World} from "./world";

const CHAIN = ["Sales order", "Delivery", "Invoice", "Payment"] as const;

export function Papers({world, order, step}: {world: World; order: string; step: number}) {
  const papers = world.papers.filter((paper) => paper.order === order && order !== "");
  return (
    <section className="papers" aria-label="Documents">
      <h2>Documents <span>{order === "" ? "the desk" : `order ${order}`}</span></h2>
      <ol>
        {CHAIN.map((kind) => {
          const found = papers.filter((paper) => paper.kind === kind);
          if (found.length === 0) {
            return <li key={kind} className="missing">{kind}</li>;
          }
          return found.map((paper) => (
            <li key={paper.kind + paper.id} className={paper.touched === step ? "paper touched" : "paper"}>
              <span className="kind">{paper.kind}</span>
              <span className="number">{paper.id}</span>
              {paper.lines.map(([name, value]) => <span className="line" key={name}>{name} <b>{value}</b></span>)}
            </li>
          ));
        })}
      </ol>
    </section>
  );
}
