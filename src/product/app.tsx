import type { Address } from "viem";
import { Crown } from "lucide-react";
import { useEffect, useRef, useState } from "react";
import { PrefectChampionsc301Abi, PrefectChampionsc301Address } from "../contracts";
import { chain, publicClient } from "../lib/chain";
import { P, T, left, many, none, same, who, type Ctx, type Product, type View } from "../studio/kit";
import { Bars } from "../studio/scenes";

const address = PrefectChampionsc301Address[chain.id];
const load = (user: Address) => publicClient.readContract({ address: address!, abi: PrefectChampionsc301Abi, functionName: "look", args: [user], authorizationList: undefined });
type Data = Awaited<ReturnType<typeof load>>;
const NOBODY = "0x" + "0".repeat(40) as Address;
const sample: Data = { time: T, runs: 316n, joined: true, myReflex: 742n, count: 24n, games: [{ at: P(9), name: "Quick hands", record: 801n, holder: P(2) }, { at: P(8), name: "Danfo Dash", record: 1240n, holder: P(1) }, { at: P(7), name: "Block Stack", record: 88n, holder: P(3) }],
  players: [{ who: P(1), name: "Ada", best: [742n, 1240n, 61n], points: 261n }, { who: P(2), name: "Bola", best: [801n, 910n, 70n], points: 252n }, { who: P(3), name: "Chidi", best: [690n, 402n, 88n], points: 218n }, { who: P(4), name: "Efe", best: [710n, 0n, 40n], points: 133n }] };

function Reflex({ best, save }: { best: number; save: (score: number) => void }) {
  const [stage, setStage] = useState<"start" | "wait" | "now" | "early" | number>("start"), timer = useRef(0), lit = useRef(0), pressed = useRef(false);
  useEffect(() => () => clearTimeout(timer.current), []);
  const tap = () => {
    if (stage === "wait") { clearTimeout(timer.current); setStage("early"); }
    else if (stage === "now") setStage(Math.max(100, Math.round(performance.now() - lit.current)));
    else { setStage("wait"); timer.current = window.setTimeout(() => { lit.current = performance.now(); setStage("now"); }, 1200 + Math.random() * 2600); }
  };
  // A round is timed from the press, not the release, so the click that ends that same press is left out.
  const done = typeof stage === "number", score = done ? 1000 - stage : 0;
  return <><button type="button" className={"reflex " + (stage === "wait" || stage === "now" ? stage : "")} onPointerDown={() => { pressed.current = stage === "now" || stage === "wait"; if (pressed.current) tap(); }} onPointerCancel={() => { pressed.current = false; }}
    onClick={(e) => { const counted = pressed.current && e.detail > 0; pressed.current = false; if (!counted) tap(); }}>
    {stage === "wait" ? "Wait for green" : stage === "now" ? "Tap!" : stage === "early" ? "Too early" : done ? stage + " ms" : "Quick hands"}<small>{done ? "Tap to try again" : stage === "early" ? "Tap to try again" : stage === "start" ? "Tap to start" : "Don’t blink"}</small></button>
    {done && score > best && score > 0 && <button type="button" className="first" onClick={() => save(score)}>Save {score} points</button>}</>;
}

function view({ d, me, boss, go }: Ctx<Data>): View {
  const table = [...d.players].sort((a, b) => Number(b.points - a.points)), place = table.findIndex((p) => same(p.who, me)) + 1, mine = table[place - 1], games = d.games.filter((g) => g.at !== NOBODY && !none(g.at));
  const free = d.games.findIndex((g, i) => i > 0 && none(g.at));
  return {
    scene: <><Reflex best={Number(d.myReflex)} save={(score) => go({ label: "Save my score", done: "Saved", method: "saveReflex", args: () => [BigInt(score)] })} /><div className="games">{d.games.map((g, i) => <span key={i}>{none(g.at) ? "Open slot" : g.name}<b>{g.record ? String(g.record) : "No record"}</b></span>)}</div><Bars empty="The table fills as people join." rows={table.slice(0, 5).map((p) => ({ name: p.name, value: Number(p.points), show: String(p.points), mine: same(p.who, me) }))} /></>,
    stats: [["Players", String(d.count)], ["Games linked", String(games.length)], ["Your points", String(mine?.points ?? 0)]],
    title: !d.joined ? "Join the table" : place === 1 ? "You lead the league" : "You’re number " + place, text: !d.joined ? "Your best scores from every linked game are read in one go." : "Beat your best in any linked game, then come back and update your line.",
    acts: [!d.joined && { label: "Join the league", done: "You’re on the table", method: "join", fields: [{ key: "name", label: "Your name", kind: "text", hint: "Ada" }], args: (f) => [f.text("name")] }, d.joined && { label: "Update my scores", done: "Your line is fresh", method: "refresh", args: () => [me] }, boss && free > 0 && { label: "Link another game", done: "Game linked", method: "addGame", say: "Paste the address of a GoodBuild game that shares best scores, like Danfo Dash.", fields: [{ key: "name", label: "Game name", kind: "text", hint: "Danfo Dash" }, { key: "at", label: "Its address (starts with 0x)", kind: "address" }], args: (f) => [BigInt(free), f.text("name"), f.address("at")] }],
    list: { title: "The table", empty: "Nobody yet. Be the first name.", cards: table.map((p, i) => ({ id: p.who, title: i + 1 + ". " + p.name, value: p.points + " points", note: d.games.map((g, k) => none(g.at) ? "" : g.name + " " + p.best[k]).filter(Boolean).join(" · "), tag: d.games.some((g) => same(g.holder, p.who)) ? many(d.games.filter((g) => same(g.holder, p.who)).length, "crown") : undefined, tone: "good" as const })) },
  };
}

export const product: Product<Data> = { address, abi: PrefectChampionsc301Abi, icon: Crown, load, sample, view,
  layout: [["field",["picture","scene"]],["board",["stats","next","extra"]],["stand",["words","list","how"]]],
  how: [
  "The first game is built in: tap as fast as you can when the light turns green.",
  "The owner can add two more games made on GoodBuild, as long as they share their best scores.",
  "Join with your name. Your best in each game is read straight from that game.",
  "The record holder in a game gets 100 points. Everyone else gets their share of that.",
  "It’s for bragging rights. There’s no prize money."
] };
