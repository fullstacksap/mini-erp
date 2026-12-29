import type {Material} from "./erp";
import type {World} from "./world";

/** a wall unit, seen from the front */
function Unit({state}: {state: "here" | "aside" | "gone"}) {
  return (
    <svg className={`unit ${state}`} viewBox="0 0 64 30" aria-hidden="true">
      <path className="body" d="M3 2h58v17l-5 7H8l-5-7z"/>
      <path className="louver" d="M9 20h46M12 23h40"/>
      <circle className="lamp" cx="54" cy="8" r="1.6"/>
      {state === "aside" && <path className="tag" d="M20 6h15l4 4-4 4H20z"/>}
    </svg>
  );
}

export function Shelf({world, most, materials}: {world: World; most: Map<string, number>; materials: Material[]}) {
  return (
    <section className="store" aria-label="Stock">
      <h2>Stock <span>the store room</span></h2>
      {[...most].map(([material, slots]) => {
        const stock = world.stock.get(material) ?? 0;
        const aside = world.aside.get(material) ?? 0;
        return (
          <div key={material}>
            <div className="shelf">
              {Array.from({length: slots}, (_, i) =>
                <Unit key={i} state={i >= stock ? "gone" : i >= stock - aside ? "aside" : "here"}/>)}
            </div>
            <p className="count"><b>{stock}</b> {materials.find((m) => m.Material === material)?.Description ?? material}
              {aside > 0 && <span>, {aside} set aside</span>}</p>
          </div>
        );
      })}
    </section>
  );
}
