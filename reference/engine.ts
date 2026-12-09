// Alpha Rank — эталонная реализация движка (чистый TypeScript, без зависимостей).
// Порядок везде «лучший первый». Дерево сортировки статическое, поэтому состояние
// полностью восстанавливается из лога дуэлей: plan() — чистая функция.

export type ID = string;
export type Goal = 'full' | 'top1' | 'podium';
export type Tier = 'S' | 'A' | 'B' | 'C';
export type AskKind = 'rank' | 'bracket' | 'insert';

export interface Duel {
  id: ID;
  aId: ID;
  bId: ID;
  winnerId: ID | null; // null = ничья («слишком близко»)
  decisionMs: number;
  createdAt: number;
}

export interface Ask {
  aId: ID;
  bId: ID;
  kind: AskKind;
  round: number; // 1..totalRounds; имеет смысл для kind = 'rank' | 'bracket'
  totalRounds: number;
  decidesAlpha: boolean; // победитель этого дуэля — №1
  allowTie: boolean; // в дуэле за Альфу и в турнире ничья запрещена
}

export interface Snapshot {
  goal: Goal;
  phase: 'rank' | 'insert';
  seedOrder: ID[]; // phase 'rank': активные предметы в порядке добавления
  order: ID[]; // phase 'insert': порядок без вставляемых предметов
  pending: ID[]; // phase 'insert': вставляемые предметы в порядке добавления
  above: ID | null; // phase 'insert': первый из pending встаёт не ниже этого предмета (реванш)
  duels: Duel[]; // активные дуэли, старые вперед; последняя запись на пару побеждает
}

export interface Done {
  order: ID[]; // 'full': весь список; 'top1' / 'podium': только призёры
  champion?: ID;
  podium?: ID[];
}

export type Plan = { done: true; result: Done } | { done: false; ask: Ask };

interface Ctx {
  store: Map<string, ID | null>;
  kind: AskKind;
  round: number;
  totalRounds: number;
  decidesAlpha: boolean;
}

// ── Оценка числа дуэлей ─────────────────────────────────────────────────────
export const pairKey = (a: ID, b: ID): string => (a < b ? `${a}|${b}` : `${b}|${a}`);

export function maxDuels(n: number): number {
  if (n < 2) return 0;
  const k = Math.ceil(Math.log2(n));
  return n * k - 2 ** k + 1;
}

export function minDuels(n: number): number {
  if (n < 2) return 0;
  return minDuels(Math.floor(n / 2)) + minDuels(Math.ceil(n / 2)) + Math.floor(n / 2);
}

export const totalRounds = (n: number): number => (n < 2 ? 0 : Math.ceil(Math.log2(n)));

// ── Планировщик: следующий дуэль либо готовый результат ─────────────────────
export function plan(s: Snapshot): Plan {
  const store = new Map<string, ID | null>();
  for (const d of s.duels) store.set(pairKey(d.aId, d.bId), d.winnerId);
  const ctx: Ctx = {
    store,
    kind: 'rank',
    round: 0,
    totalRounds: s.phase === 'rank' ? totalRounds(s.seedOrder.length) : 0,
    decidesAlpha: false,
  };
  const step = run(s, ctx).next();
  return step.done ? { done: true, result: step.value } : { done: false, ask: step.value };
}

function* run(s: Snapshot, ctx: Ctx): Generator<Ask, Done> {
  if (s.phase === 'rank') return yield* rank(s.seedOrder, s.goal, ctx);
  let order = s.order;
  let above = s.above;
  for (const x of s.pending) {
    order = yield* insert(order, x, above, s.goal, { ...ctx, kind: 'insert' });
    above = null; // ограничение «не ниже» относится только к первому предмету (реванш)
  }
  return { order };
}

function* rank(ids: ID[], goal: Goal, ctx: Ctx): Generator<Ask, Done> {
  if (goal === 'full') return { order: yield* mergeSort(ids, ctx) };
  const ko = yield* bracket(ids, ctx);
  const podium: (ID | undefined)[] = [ko.champ];
  if (goal === 'podium') {
    // Серебро — лучший из тех, кто проиграл чемпиону; бронза — лучший из тех,
    // кто проиграл чемпиону или серебряному.
    const lost = ko.lostTo.get(ko.champ!) ?? [];
    const second = yield* bracket(lost, { ...ctx, totalRounds: totalRounds(lost.length) });
    podium.push(second.champ);
    const pool = [...new Set([...lost, ...(second.champ ? ko.lostTo.get(second.champ) ?? [] : [])])].filter((x) => x !== second.champ);
    podium.push((yield* bracket(pool, { ...ctx, totalRounds: totalRounds(pool.length) })).champ);
  }
  const placed = podium.filter((x): x is ID => x !== undefined);
  return { order: placed, champion: ko.champ, podium: placed };
}

// ── Вставка предмета в готовый порядок ──────────────────────────────────────
// Окно вставки сужается известными дуэлями и ограничением «не ниже above»,
// внутри окна — бинарный поиск, поэтому спрашиваются только новые пары.
function* insert(order: ID[], x: ID, above: ID | null, goal: Goal, ctx: Ctx): Generator<Ask, ID[]> {
  if (goal !== 'full') {
    // «Альфа» / «Пьедестал»: новичок вызывает призёров сверху вниз, максимум 3 дуэли
    const places = goal === 'top1' ? 1 : 3;
    for (let p = 0; p < Math.min(places, order.length); p++) {
      const r = yield* compare(x, order[p], ctx);
      if (r > 0) return [...order.slice(0, p), x, ...order.slice(p)].slice(0, places);
    }
    return [...order, x].slice(0, places);
  }
  let lo = 0;
  let hi = order.length;
  if (above !== null && order.includes(above)) hi = order.indexOf(above);
  const free = hi; // запасной верх окна на случай противоречивой истории
  for (let p = 0; p < order.length; p++) {
    const r = ctx.store.get(pairKey(x, order[p]));
    if (r === undefined || r === null) continue;
    if (r === x) hi = Math.min(hi, p); // x побеждал order[p] — встаёт выше него
    else lo = Math.max(lo, p + 1); // x проигрывал — встаёт ниже
  }
  if (lo > hi) hi = free;
  while (lo < hi) {
    const mid = (lo + hi) >> 1;
    const r = yield* compare(x, order[mid], ctx);
    if (r > 0) hi = mid;
    else lo = mid + 1; // при ничьей x встаёт ниже равного
  }
  return [...order.slice(0, lo), x, ...order.slice(lo)];
}

// ── Статическое дерево: развилки на середине, уровни снизу вверх ────────────
interface Node {
  depth: number;
  left?: Node;
  right?: Node;
  sorted: ID[]; // mergeSort: отсортированный забег
  winner?: ID; // bracket: победитель поддерева
}

function build(ids: ID[], depth: number): Node {
  if (ids.length <= 1) return { depth, sorted: ids, winner: ids[0] };
  const mid = ids.length >> 1;
  return { depth, left: build(ids.slice(0, mid), depth + 1), right: build(ids.slice(mid), depth + 1), sorted: [] };
}

function levelsOf(root: Node): Node[][] {
  const levels: Node[][] = [];
  const collect = (n: Node) => {
    if (!n.left) return;
    (levels[n.depth] ??= []).push(n);
    collect(n.left);
    collect(n.right);
  };
  collect(root);
  return levels;
}

// ── Полный рейтинг: сортировка слиянием «лучший первый» ─────────────────────
// Первый дуэль корневого слияния — лучший слева против лучшего справа, поэтому
// он всегда решает, кто Альфа.
function* mergeSort(ids: ID[], ctx: Ctx): Generator<Ask, ID[]> {
  if (ids.length <= 1) return ids;
  const levels = levelsOf(build(ids, 0));
  for (let d = levels.length - 1; d >= 0; d--) {
    for (const n of levels[d]) {
      n.sorted = yield* merge(n.left!.sorted, n.right!.sorted, { ...ctx, round: ctx.totalRounds - d }, d === 0);
    }
  }
  return levels[0][0].sorted;
}

function* merge(L: ID[], R: ID[], ctx: Ctx, isRoot: boolean): Generator<Ask, ID[]> {
  const out: ID[] = [];
  let i = 0;
  let j = 0;
  while (i < L.length && j < R.length) {
    const r = yield* compare(L[i], R[j], { ...ctx, decidesAlpha: isRoot && i === 0 && j === 0 });
    if (r >= 0) out.push(L[i++]);
    else out.push(R[j++]); // ничья: первым уходит левый (устойчиво)
  }
  return out.concat(L.slice(i), R.slice(j));
}

// ── Турнир «на вылет»: по одному дуэлю на узел дерева, ровно n − 1 дуэль ─────
function* bracket(ids: ID[], ctx: Ctx): Generator<Ask, { champ?: ID; lostTo: Map<ID, ID[]> }> {
  const lostTo = new Map<ID, ID[]>();
  if (ids.length <= 1) return { champ: ids[0], lostTo };
  const levels = levelsOf(build(ids, 0));
  for (let d = levels.length - 1; d >= 0; d--) {
    for (const n of levels[d]) {
      const a = n.left!.winner!;
      const b = n.right!.winner!;
      const r = yield* compare(a, b, { ...ctx, kind: 'bracket', round: ctx.totalRounds - d, decidesAlpha: d === 0 });
      const w = r > 0 ? a : b;
      n.winner = w;
      lostTo.set(w, [...(lostTo.get(w) ?? []), w === a ? b : a]);
    }
  }
  return { champ: levels[0][0].winner, lostTo };
}

// 1 = «a» лучше, -1 = «b» лучше, 0 = ничья. Берёт ответ из хранилища или спрашивает.
function* compare(a: ID, b: ID, ctx: Ctx): Generator<Ask, number> {
  let winner = ctx.store.get(pairKey(a, b));
  if (winner === undefined) {
    const ans: ID | 'tie' = yield {
      aId: a,
      bId: b,
      kind: ctx.kind,
      round: ctx.round,
      totalRounds: ctx.totalRounds,
      decidesAlpha: ctx.decidesAlpha,
      allowTie: !ctx.decidesAlpha && ctx.kind !== 'bracket',
    };
    winner = ans === 'tie' ? null : ans;
  }
  return winner === null ? 0 : winner === a ? 1 : -1;
}

// ── Тиры по позициям: S 20% · A 30% · B 30% · C 20% (с округлением) ─────────
export function tierCounts(n: number): Record<Tier, number> {
  if (n <= 0) return { S: 0, A: 0, B: 0, C: 0 };
  if (n === 1) return { S: 1, A: 0, B: 0, C: 0 };
  if (n === 2) return { S: 1, A: 1, B: 0, C: 0 };
  if (n === 3) return { S: 1, A: 1, B: 1, C: 0 };
  const s = Math.max(1, Math.round(n * 0.2));
  const a = Math.max(1, Math.round(n * 0.3));
  let b = Math.max(1, Math.round(n * 0.3));
  let c = n - s - a - b;
  if (c < 1) {
    b -= 1;
    c += 1;
  }
  return { S: s, A: a, B: b, C: c };
}
