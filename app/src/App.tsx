import {useCallback, useEffect, useMemo, useRef, useState} from "react";
import {erp, everything, Refusal, type Everything} from "./erp";
import {Level} from "./Level";
import {actionsOf, Sell} from "./Next";
import {Papers} from "./Papers";
import {Rows} from "./Rows";
import {Shelf} from "./Shelf";
import {STATION, storyOf} from "./story";
import {money, rowsByStep, sen, sidesOf, worldAfter} from "./world";

/** how long you see the company as it was, before the step happens */
const PAUSE = 700;

export function App() {
  const [data, setData] = useState<Everything>();
  const [chosen, setChosen] = useState(0);
  const [happened, setHappened] = useState(true);
  const [busy, setBusy] = useState(false);
  const [problem, setProblem] = useState<{refused: boolean; text: string}>();
  const [selling, setSelling] = useState(false);
  /** an order picked by hand; otherwise it is the one of the latest step */
  const [picked, setPicked] = useState<string>();
  const current = useRef<HTMLLIElement>(null);
  const timer = useRef<ReturnType<typeof setTimeout>>(undefined);

  /** shows a step: first the company before it, then what it did */
  const play = useCallback((index: number) => {
    clearTimeout(timer.current);
    setChosen(index);
    setHappened(false);
    timer.current = setTimeout(() => setHappened(true), PAUSE);
  }, []);

  const load = useCallback(async () => {
    const fresh = await everything();
    setData(fresh);
    return fresh;
  }, []);

  useEffect(() => {
    load().then((fresh) => setChosen(fresh.steps.length - 1),
      (error: Error) => setProblem({refused: false, text: error.message}));
    return () => clearTimeout(timer.current);
  }, [load]);

  const rows = useMemo(() => {
    const byStep = rowsByStep(data?.changes ?? []);
    return (data?.steps ?? []).map((step) => byStep.get(step.Step) ?? []);
  }, [data]);

  /** one scale and one shelf for all steps, so that they can be compared */
  const frame = useMemo(() => {
    let highest = 1;
    const most = new Map<string, number>();
    for (let i = 1; i <= rows.length; i++) {
      const world = worldAfter(rows, i);
      highest = Math.max(highest, sidesOf(world).debitTotal, sidesOf(world).creditTotal);
      world.stock.forEach((units, material) => most.set(material, Math.max(units, most.get(material) ?? 0)));
    }
    return {highest, most};
  }, [rows]);

  useEffect(() => {
    current.current?.scrollIntoView({block: "nearest", inline: "center"});
  }, [chosen, data]);

  const run = useCallback(async (action: () => Promise<unknown>) => {
    const stepsBefore = data?.steps.length ?? 0;
    setBusy(true);
    setProblem(undefined);
    try {
      await action();
      const fresh = await load();
      setSelling(false);
      setPicked(undefined);
      play(fresh.steps.length - 1);
    } catch (error) {
      if (error instanceof Refusal) {
        // do not claim it: look whether anything was written
        const fresh = await load().catch(() => undefined);
        const wrote = fresh ? fresh.steps.length - stepsBefore : 0;
        setProblem({refused: true, text: `${error.message}. ${wrote === 0 ? "No row was written." : ""}`});
      } else {
        setProblem({refused: false, text: (error as Error).message});
      }
    } finally {
      setBusy(false);
    }
  }, [data, load, play]);

  if (!data) {
    return <main className="waiting">{problem
      ? <p role="alert">{problem.text}</p>
      : <p>Opening the books{"\u2026"}</p>}</main>;
  }

  const step = data.steps[chosen];
  const last = data.steps.length - 1;
  const latest = data.steps[last];
  const before = worldAfter(rows, chosen);
  const world = happened ? worldAfter(rows, chosen + 1) : before;
  const story = storyOf(step, rows[chosen]);
  const names = new Map(data.accounts.map((account) => [account.Account, account.Name]));
  const order = picked ?? latest.SalesOrder;
  const {next, cheat, stuck} = actionsOf(data, order);
  const others = data.orders.filter((o) => o.SalesOrder !== order && o.NextStep !== "DONE");
  const offerSale = selling || !next;
  const trial = (side: "Debit" | "Credit") => data.accounts.reduce((sum, account) => sum + sen(account[side]), 0);
  const drawn = worldAfter(rows, rows.length);
  const agrees = data.accounts.every((account) =>
    (drawn.accounts.get(account.Account) ?? 0) === sen(account.Debit) - sen(account.Credit));

  return (
    <main>
      <header>
        <h1>What changed?</h1>
        <p>HomeCrew sells air-cons. Run a step and see what it does to documents, stock and money.</p>
        <nav>
          <a href="../flp.html#ErpSalesOrder-manage">Do it in the Fiori apps</a>
          <a href="https://github.com/fullstacksap/mini-erp">Source</a>
          <button className="quiet" disabled={busy} onClick={() => run(erp.startOver)}>Start over</button>
        </nav>
      </header>

      <ol className="line" aria-label="Steps so far">
        {data.steps.map((s, i) => (
          <li key={s.Step} ref={i === chosen ? current : undefined}>
            <button aria-current={i === chosen ? "step" : undefined} title={s.Text} onClick={() => play(i)}>
              <i>{i}</i>{STATION[s.StepType]}</button>
          </li>
        ))}
      </ol>

      <div className="told">
        <div className="story" aria-live="polite">
          <h2>{story.title}</h2>
          <p>{story.text}</p>
          <p className="ledger">{story.ledger}</p>
          <button className="quiet" onClick={() => play(chosen)}>Watch it again</button>
        </div>
        <div className="next">
          {chosen !== last && <button className="quiet" onClick={() => play(last)}>Back to the latest step</button>}
          {chosen === last && stuck && <p className="stuck">{stuck}</p>}
          {chosen === last && offerSale && <Sell data={data} busy={busy} run={run}/>}
          {chosen === last && next && !selling && <button className="go" disabled={busy} onClick={() => run(next.run)}>{next.label}</button>}
          {chosen === last && next && <button className="quiet" onClick={() => setSelling(!selling)}>
            {selling ? "Go on with this order" : "Take another order"}</button>}
          {chosen === last && cheat && !selling && <button className="cheat" disabled={busy} onClick={() => run(cheat.run)}>
            Try to cheat: {cheat.label.toLowerCase()}</button>}
          {chosen === last && others.length > 0 && <p className="others">Also open:
            {others.slice(0, 5).map((o) => <button className="quiet" key={o.SalesOrder}
              onClick={() => { setPicked(o.SalesOrder); setSelling(false); setProblem(undefined); }}>
              {o.SalesOrder}, {o.NextStepText.toLowerCase()}</button>)}</p>}
          {problem && <p role="alert" className={problem.refused ? "refused" : "broken"}>
            {problem.refused && <b>Refused</b>}{problem.text}</p>}
        </div>
      </div>

      <div className="picture">
        <Papers world={world} order={chosen === last ? order : step.SalesOrder} step={happened ? chosen : -1}/>
        <Shelf world={world} most={frame.most} materials={data.materials}/>
        <Level world={world} before={before} scale={frame.highest} names={names}/>
      </div>

      <Rows rows={rows[chosen]}/>

      <footer>
        <p>{agrees
          ? `Checked: the picture after the latest step matches the ERP's own trial balance, ${money(trial("Debit"))} on both sides.`
          : "The picture and the ERP's trial balance differ. Please report this."}</p>
        <p>HomeCrew is fictional. This project is not affiliated with SAP.</p>
      </footer>
    </main>
  );
}
