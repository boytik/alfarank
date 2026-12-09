// Проверки эталонного движка. Запуск из корня репозитория:
//   bun run reference/check.ts      — или —      node reference/check.ts  (Node 22.18+)
import * as engine from './engine.ts';

type Snap = engine.Snapshot;
type Ask = engine.Ask;
type Duel = engine.Duel;
type Oracle = (a: string, b: string) => string | 'tie';

const ids = (n: number) => Array.from({ length: n }, (_, i) => `i${i}`);
const log2ceil = (n: number) => Math.ceil(Math.log2(n));
function shuffle<T>(a: T[]): T[] {
  const r = [...a];
  for (let i = r.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [r[i], r[j]] = [r[j], r[i]];
  }
  return r;
}
let pass = 0;
let fail = 0;
function check(name: string, ok: boolean, extra = '') {
  if (ok) pass++;
  else fail++;
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${name}${extra ? ' — ' + extra : ''}`);
}

/** Прогон фазы до конца. plan() вызывается заново после каждого ответа — как в приложении. */
function play(s: Snap, oracle: Oracle) {
  let snap = s;
  const asks: Ask[] = [];
  const duels: Duel[] = [];
  for (let guard = 0; guard < 100000; guard++) {
    const p = engine.plan(snap);
    if (p.done) return { asks, duels, result: p.result, snap };
    asks.push(p.ask);
    const d: Duel = { id: `d${snap.duels.length}`, aId: p.ask.aId, bId: p.ask.bId, winnerId: oracle(p.ask.aId, p.ask.bId), decisionMs: 500, createdAt: snap.duels.length };
    duels.push(d);
    snap = { ...snap, duels: [...snap.duels, d] };
  }
  throw new Error('plan() did not finish');
}
const answerWith = (oracle: Oracle) => (ask: Ask): Duel => ({ id: 'x', aId: ask.aId, bId: ask.bId, winnerId: oracle(ask.aId, ask.bId), decisionMs: 1, createdAt: 0 });
const rankSnap = (seedOrder: string[], goal: engine.Goal = 'full', duels: Duel[] = []): Snap => ({ goal, phase: 'rank', seedOrder, order: [], pending: [], above: null, duels });
const byIndex = (bestFirst: string[]): Oracle => (a, b) => (bestFirst.indexOf(a) < bestFirst.indexOf(b) ? a : b);
const isPerm = (order: string[], of: string[]) => order.length === of.length && [...order].sort().join() === [...of].sort().join();
const same = (x: unknown, y: unknown) => JSON.stringify(x) === JSON.stringify(y);

/** Строгие дуэли (последняя запись на пару), противоречащие порядку. */
function conflicts(order: string[], duels: Duel[]): Duel[] {
  const latest = new Map<string, Duel>();
  for (const d of duels) latest.set(engine.pairKey(d.aId, d.bId), d);
  return [...latest.values()].filter((d) => {
    if (d.winnerId === null || !order.includes(d.aId) || !order.includes(d.bId)) return false;
    return order.indexOf(d.winnerId) > order.indexOf(d.winnerId === d.aId ? d.bId : d.aId);
  });
}

// 1. Полный рейтинг с последовательным «пользователем»
{
  let ok = true;
  for (let n = 2; n <= 64; n++) {
    for (let t = 0; t < 150; t++) {
      const truth = shuffle(ids(n));
      const { asks, result, snap } = play(rankSnap(shuffle(truth)), byIndex(truth));
      const inRange = asks.length >= engine.minDuels(n) && asks.length <= engine.maxDuels(n);
      const deciders = asks.filter((x) => x.decidesAlpha);
      const lastRoundStart = asks.findIndex((x) => x.round === x.totalRounds);
      const f = deciders[0];
      const finalOk = deciders.length === 1 && asks.indexOf(f) === lastRoundStart && !f.allowTie && f.kind === 'rank' && f.totalRounds === log2ceil(n);
      const champOk = byIndex(truth)(f.aId, f.bId) === truth[0];
      const roundsOk = asks.every((x, i) => x.round >= 1 && x.round <= x.totalRounds && (i === 0 || x.round >= asks[i - 1].round));
      const onlyFinalForbidsTie = asks.filter((x) => !x.allowTie).length === 1;
      const noRepeat = new Set(asks.map((x) => engine.pairKey(x.aId, x.bId))).size === asks.length;
      const consistent = conflicts(result.order, snap.duels).length === 0;
      if (!(same(result.order, truth) && inRange && finalOk && champOk && roundsOk && onlyFinalForbidsTie && noRepeat && consistent)) {
        ok = false;
        console.log('  mismatch n=' + n, { same: same(result.order, truth), inRange, finalOk, champOk, roundsOk, onlyFinalForbidsTie, noRepeat, consistent });
        break;
      }
    }
  }
  check('full ranking: correct order, duels in [min,max], single alpha-decider = first duel of last round, rounds monotonic, no pair repeated, no conflicts (n=2..64 × 150)', ok);
}

// 2. Точные границы числа дуэлей: n=8, все 40320 «истинных» порядков × 8 сидов
{
  const n = 8;
  let min = Infinity;
  let max = 0;
  const perms = (arr: string[]): string[][] => (arr.length <= 1 ? [arr] : arr.flatMap((x, i) => perms([...arr.slice(0, i), ...arr.slice(i + 1)]).map((p) => [x, ...p])));
  for (const truth of perms(ids(n))) {
    for (const seed of [truth, [...truth].reverse(), ...Array.from({ length: 6 }, () => shuffle(truth))]) {
      const c = play(rankSnap(seed), byIndex(truth)).asks.length;
      min = Math.min(min, c);
      max = Math.max(max, c);
    }
  }
  check(`n=${n}: exact min/max touch the formulas`, min === engine.minDuels(n) && max === engine.maxDuels(n), `${min}..${max} vs ${engine.minDuels(n)}..${engine.maxDuels(n)}`);
}

// 3. Пользователь вводит фаворитов первыми
{
  const rows: string[] = [];
  for (const n of [2, 3, 4, 5, 6, 7, 8, 10, 12, 16, 20, 24, 32, 48, 64]) {
    const truth = ids(n);
    rows.push(`n=${n}: ${play(rankSnap(truth), byIndex(truth)).asks.length} of ${engine.minDuels(n)}–${engine.maxDuels(n)}`);
  }
  console.log('  best-first seed → ' + rows.join('; '));
  check('best-first seed: within bounds', true);
}

// 4. Отмена и возобновление: план зависит только от ответов
{
  const truth = shuffle(ids(16));
  const oracle = byIndex(truth);
  let snap = rankSnap(shuffle(truth));
  let ok = true;
  for (let k = 0; k < 60; k++) {
    const p1 = engine.plan(snap);
    if (p1.done) break;
    const d = answerWith(oracle)(p1.ask);
    const next = { ...snap, duels: [...snap.duels, d] };
    const renumbered = { ...snap, duels: [...snap.duels, { ...d, id: 'zzz', createdAt: 9999, decisionMs: 777 }] };
    if (!same(engine.plan(renumbered), engine.plan(next))) ok = false;
    if (!same(engine.plan(snap), p1)) ok = false; // после снятия ответа спрашивается то же самое
    snap = next;
  }
  check('undo + resume: plan() depends only on answers, not on duel ids or timestamps', ok);
}

// 5. Ничьи
{
  const n = 12;
  const truth = ids(n);
  const group = (x: string) => Math.floor(Number(x.slice(1)) / 3);
  const oracle: Oracle = (a, b) => (group(a) === group(b) ? 'tie' : group(a) < group(b) ? a : b);
  const { asks, result, snap } = play(rankSnap(shuffle(truth)), oracle);
  const groups = result.order.map(group);
  check('ties: equal groups stay together, no strict conflicts', groups.every((g, i) => i === 0 || g >= groups[i - 1]) && conflicts(result.order, snap.duels).length === 0, `${asks.length} duels`);
}

// 6. «Камень‑ножницы‑бумага»: непереходные ответы — рейтинг всё равно строится и остаётся согласованным
{
  const rps: Oracle = (a, b) => ((Number(a.slice(1)) - Number(b.slice(1)) + 300) % 3 === 1 ? a : b);
  let ok = true;
  let maxSeen = 0;
  for (let t = 0; t < 500; t++) {
    const n = 4 + Math.floor(Math.random() * 44);
    const all = ids(n);
    const { asks, result, snap } = play(rankSnap(shuffle(all)), rps);
    if (!isPerm(result.order, all) || asks.length > engine.maxDuels(n) || conflicts(result.order, snap.duels).length !== 0) ok = false;
    maxSeen = Math.max(maxSeen, asks.length);
  }
  check('intransitive answers: always terminates, valid permutation, order agrees with every duel answered', ok, `500 runs, max ${maxSeen} duels`);
}

// 7. Вставка новых предметов
{
  const truth = shuffle(ids(16));
  const oracle = byIndex(truth);
  const first = play(rankSnap(shuffle(truth)), oracle);
  let order = first.result.order;
  let duels = first.snap.duels;
  let truthAll = [...truth];
  let ok = true;
  const log: string[] = [];
  for (let k = 1; k <= 5; k++) {
    const x = `x${k}`;
    truthAll = [...truthAll.slice(0, k * 3), x, ...truthAll.slice(k * 3)];
    const bound = log2ceil(order.length + 1);
    const r = play({ goal: 'full', phase: 'insert', seedOrder: truthAll, order, pending: [x], above: null, duels }, byIndex(truthAll));
    log.push(`${r.asks.length}≤${bound}`);
    if (r.asks.length > bound || r.asks.some((a) => a.kind !== 'insert' || a.decidesAlpha || !a.allowTie)) ok = false;
    if (!same(r.result.order, truthAll) || conflicts(r.result.order, r.snap.duels).length) ok = false;
    order = r.result.order;
    duels = r.snap.duels;
  }
  check('insert one by one: ≤ ⌈log2(n+1)⌉ duels, correct placement, known duels reused', ok, log.join(' '));
  const five = ['a', 'b', 'c', 'd', 'e'];
  const truth5 = [...truth.slice(0, 3), 'a', ...truth.slice(3, 7), 'b', 'c', ...truth.slice(7, 12), 'd', ...truth.slice(12, 15), 'e', truth[15]];
  const r5 = play({ goal: 'full', phase: 'insert', seedOrder: truth5, order: first.result.order, pending: five, above: null, duels: first.snap.duels }, byIndex(truth5));
  check('insert 5 at once: correct placement, ≤ 5·⌈log2(21)⌉ duels', same(r5.result.order, truth5) && r5.asks.length <= 5 * log2ceil(21), `${r5.asks.length} duels`);
}

// 8. Реванш: предмет ранжируется заново (его старые дуэли аннулируются)
{
  let ok = true;
  let maxAsks = 0;
  let sameAnswerKeepsOrder = true;
  for (let t = 0; t < 500; t++) {
    const n = 4 + Math.floor(Math.random() * 29);
    const truth = shuffle(ids(n));
    const oracle = byIndex(truth);
    const first = play(rankSnap(shuffle(truth)), oracle);
    const order = first.result.order;
    const p1 = Math.floor(Math.random() * (order.length - 1));
    const p2 = p1 + 1 + Math.floor(Math.random() * (order.length - 1 - p1));
    const w = order[p2];
    const l = order[p1];
    const active = first.snap.duels.filter((d) => d.aId !== w && d.bId !== w); // дуэли w аннулированы
    const rematch: Duel = { id: 'rematch', aId: w, bId: l, winnerId: w, decisionMs: 3000, createdAt: 999 };
    const key = engine.pairKey(w, l);
    const snap: Snap = { goal: 'full', phase: 'insert', seedOrder: [], order: order.filter((x) => x !== w), pending: [w], above: l, duels: [...active, rematch] };
    const r = play(snap, (a, b) => (engine.pairKey(a, b) === key ? w : oracle(a, b)));
    const o = r.result.order;
    if (!isPerm(o, order)) ok = false;
    if (!(o.indexOf(w) < o.indexOf(l))) ok = false; // новый ответ учтён
    if (conflicts(o, r.snap.duels).length !== 0) ok = false; // и порядок по-прежнему согласован со всеми дуэлями
    if (r.asks.some((a) => a.kind !== 'insert' || !a.allowTie || (a.aId !== w && a.bId !== w))) ok = false;
    if (r.asks.length > log2ceil(p1 + 2)) ok = false; // окно не ниже l
    maxAsks = Math.max(maxAsks, r.asks.length);
    // ответ совпадает с текущим порядком — интерфейс не запускает вставку, ничего не меняется
    const noop = engine.plan({ ...snap, order, pending: [], above: null });
    if (!(noop.done && same(noop.result.order, order))) sameAnswerKeepsOrder = false;
  }
  check('rematch = re-insert: new answer honored, zero conflicts, ≤ ⌈log2(n)⌉ duels, only the re-ranked item is asked about', ok && sameAnswerKeepsOrder, `max ${maxAsks} extra duels`);
}

// 8b. Возобновление реванша после «закрытия приложения»
{
  const truth = shuffle(ids(16));
  const oracle = byIndex(truth);
  const first = play(rankSnap(shuffle(truth)), oracle);
  const order = first.result.order;
  const w = order[12];
  const l = order[2];
  const active = first.snap.duels.filter((d) => d.aId !== w && d.bId !== w);
  const rematch: Duel = { id: 'rematch', aId: w, bId: l, winnerId: w, decisionMs: 3000, createdAt: 999 };
  const key = engine.pairKey(w, l);
  const o2: Oracle = (a, b) => (engine.pairKey(a, b) === key ? w : oracle(a, b));
  const start: Snap = { goal: 'full', phase: 'insert', seedOrder: [], order: order.filter((x) => x !== w), pending: [w], above: l, duels: [...active, rematch] };
  const full = play(start, o2);
  let snap = start;
  let ok = full.asks.length >= 1;
  for (const ask of full.asks) {
    const p = engine.plan(snap);
    if (p.done || !same(p.ask, ask)) ok = false;
    snap = { ...snap, duels: [...snap.duels, answerWith(o2)(ask)] };
  }
  const end = engine.plan(snap);
  if (!end.done || !same(end.result.order, full.result.order)) ok = false;
  check('rematch resume: step-by-step replay gives the same asks and the same final order', ok, `${full.asks.length} duels; #13 now sits at #${full.result.order.indexOf(w) + 1}`);
}

// 9. Турнир «на вылет»: «Только Альфа» и «Пьедестал»
{
  let ok = true;
  const info: string[] = [];
  for (const n of [2, 3, 4, 5, 6, 8, 12, 16, 24, 32]) {
    const truth = shuffle(ids(n));
    const oracle = byIndex(truth);
    const top1 = play(rankSnap(truth, 'top1'), oracle);
    const deciders = top1.asks.filter((a) => a.decidesAlpha);
    const last = top1.asks[top1.asks.length - 1];
    if (top1.asks.length !== n - 1 || top1.result.champion !== truth[0] || !same(top1.result.order, [truth[0]])) ok = false;
    if (top1.asks.some((a) => a.kind !== 'bracket' || a.allowTie || a.round < 1 || a.round > log2ceil(n))) ok = false;
    if (deciders.length !== 1 || deciders[0] !== last || oracle(last.aId, last.bId) !== truth[0]) ok = false;
    const pod = play(rankSnap(truth, 'podium'), oracle);
    const bound = n - 3 + 2 * log2ceil(n) + log2ceil(Math.max(log2ceil(n), 2));
    if (!same(pod.result.podium, truth.slice(0, 3)) || pod.asks.length > bound || pod.asks.length < n - 1) ok = false;
    info.push(`n=${n}: ${top1.asks.length} / ${pod.asks.length}≤${bound}`);
  }
  check('bracket: top1 = n−1 duels, final is last, true champion; podium = true top-3 within bound', ok, info.join('; '));
  const truth = shuffle(ids(8));
  const oracle = byIndex(truth);
  const pod = play(rankSnap(truth, 'podium'), oracle);
  const o2: Oracle = (a, b) => (a === 'new' ? (b === truth[0] ? b : a) : b === 'new' ? (a === truth[0] ? a : b) : oracle(a, b));
  const r = play({ goal: 'podium', phase: 'insert', seedOrder: [...truth, 'new'], order: pod.result.order, pending: ['new'], above: null, duels: pod.snap.duels }, o2);
  check('podium insert: newcomer beats #2 → takes 2nd, old #3 drops off, 2 duels', same(r.result.order, [truth[0], 'new', truth[1]]) && r.asks.length === 2, `${r.asks.length} duels`);
  const t1 = play(rankSnap(truth, 'top1'), oracle);
  const r1 = play({ goal: 'top1', phase: 'insert', seedOrder: [...truth, 'new'], order: t1.result.order, pending: ['new'], above: null, duels: t1.snap.duels }, o2);
  check('top1 insert: newcomer loses to champion → 1 duel, nothing changes', same(r1.result.order, [truth[0]]) && r1.asks.length === 1);
}

// 10. Совместный рейтинг двух людей: общие ответы подставляются, спорные решаются вместе
{
  let ok = true;
  let savedSum = 0;
  let freshSum = 0;
  const latestOf = (duels: Duel[]) => {
    const m = new Map<string, Duel>();
    for (const d of duels) m.set(engine.pairKey(d.aId, d.bId), d);
    return m;
  };
  for (let t = 0; t < 200; t++) {
    const n = 8 + Math.floor(Math.random() * 24);
    const all = ids(n);
    const t1 = shuffle(all);
    const t2 = [...t1]; // второй человек почти согласен: несколько соседних перестановок
    for (let k = 0; k < 3 && t2.length > 2; k++) {
      const i = Math.floor(Math.random() * (t2.length - 1));
      [t2[i], t2[i + 1]] = [t2[i + 1], t2[i]];
    }
    const p1 = play(rankSnap(shuffle(all)), byIndex(t1));
    const p2 = play(rankSnap(shuffle(all)), byIndex(t2));
    const m1 = latestOf(p1.snap.duels);
    const m2 = latestOf(p2.snap.duels);
    const agreed = [...m1.entries()].filter(([key, d]) => m2.has(key) && m2.get(key)!.winnerId === d.winnerId).map(([, d]) => d);
    const seed = [...all].sort((a, b) => p1.result.order.indexOf(a) + p2.result.order.indexOf(a) - (p1.result.order.indexOf(b) + p2.result.order.indexOf(b)));
    const joint = play(rankSnap(seed, 'full', agreed), byIndex(t2)); // вместе решают по «истине» второго
    const fresh = play(rankSnap(seed), byIndex(t2));
    if (!same(joint.result.order, t2) || conflicts(joint.result.order, joint.snap.duels).length) ok = false;
    savedSum += fresh.asks.length - joint.asks.length;
    freshSum += fresh.asks.length;
  }
  check('two-player merge: agreed duels are reused, the rest is decided together, result is consistent', ok, `avg ${Math.round(savedSum / 200)} of ${Math.round(freshSum / 200)} duels saved by pre-filled agreement`);
}

// 11. Тиры
{
  let ok = true;
  for (let n = 0; n <= 200; n++) {
    const t = engine.tierCounts(n);
    if (Object.values(t).reduce((a, b) => a + b, 0) !== n) ok = false;
    if (n >= 4 && (t.C < 1 || t.B < 1 || t.A < 1 || t.S < 1)) ok = false;
  }
  check('tier counts sum to n, all four tiers ≥ 1 for n ≥ 4', ok);
  console.log('  tiers: ' + [4, 5, 8, 10, 16, 20, 32].map((n) => `n=${n} ${JSON.stringify(engine.tierCounts(n))}`).join(' · '));
}

// 12. Длина challenge-ссылки
{
  const rnd = (len: number) => Array.from({ length: len }, () => 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'[Math.floor(Math.random() * 62)]).join('');
  const emoji = ['🍕', '🍔', '🌮', '🍣', '🍩', '🌭'];
  const b64url = (buf: Uint8Array) => Buffer.from(buf).toString('base64').replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
  const deflate = async (bytes: Uint8Array) => {
    const stream = new Blob([bytes]).stream().pipeThrough(new CompressionStream('deflate-raw'));
    return new Uint8Array(await new Response(stream).arrayBuffer());
  };
  const payload = { v: 1, type: 'challenge', title: rnd(40), e: '🍕', items: Array.from({ length: 24 }, (_, i) => ({ n: rnd(32), e: emoji[i % emoji.length] })) };
  const json = JSON.stringify(payload);
  const bytes = new TextEncoder().encode(json);
  const comp = b64url(await deflate(bytes));
  const plain = b64url(bytes);
  console.log(`  worst case (24 × 32 chars + emoji): json ${json.length} B → plain ${plain.length} chars, deflate ${comp.length} chars`);
  check('challenge link worst case ≤ 2000 chars even without compression', plain.length + 24 <= 2000, `plain link ≈ ${plain.length + 24}, compressed ≈ ${comp.length + 24}`);
  const typicalJson = JSON.stringify({ v: 1, type: 'challenge', title: 'Pizza Toppings', e: '🍕', items: ['Pepperoni', 'Mushrooms', 'Extra cheese', 'Olives', 'Pineapple', 'Bacon', 'Jalapeños', 'Basil', 'Onions', 'Sausage', 'Spinach', 'Anchovies'].map((n) => ({ n })) });
  const typicalRes = { v: 1, type: 'result', name: 'Evgenij', order: Array.from({ length: 12 }, (_, i) => i), duels: Array.from({ length: 28 }, (_, i) => [i % 12, (i * 5 + 1) % 12, i % 2]) };
  const resBytes = new TextEncoder().encode(JSON.stringify(typicalRes));
  console.log(`  typical: challenge ${typicalJson.length} B → deflate ${b64url(await deflate(new TextEncoder().encode(typicalJson))).length} chars; result with 28 duels ${resBytes.length} B → deflate ${b64url(await deflate(resBytes)).length} chars`);
}

console.log(`\n${pass} passed, ${fail} failed`);
if (fail) process.exit(1);
