// Directions follow the iOS level format, clockwise from the right.
export const vectors = [[1, 0], [0, 1], [-1, 0], [0, -1]] as const;
export const ends: Record<string, [number, number]> = {
  a: [0, 2], c: [1, 2], u: [0, 1], i: [1, 3], g: [2, 3], e: [0, 3],
};
export type Gate = [x: number, y: number, direction: number];
export type Move = { line: number; direction: number };
export type Puzzle = { board: string; start: Gate; end: Gate; target: number };

export const intro: Puzzle = {
  board: "acoooecouuageaag", start: [0, 0, 2], end: [3, 2, 0], target: 1,
};

// Match the iOS level rating. Exactly 60% efficiency earns one star.
export function starsFor(moves: number, target: number, hintedPositions: number) {
  const moveRating = moves <= target ? 3 : moves * 3 < target * 5 ? 2 : 1;
  return Math.min(moveRating, Math.max(1, 3 - hintedPositions));
}

export function dayNumber(now: number) {
  return Math.floor((now - Date.UTC(2026, 0, 1)) / 86400000) + 1;
}

export function dailyPuzzle(catalog: string[], day: number): Puzzle {
  const size = catalog.length;
  const entry = catalog[((day - 1) % size + size) % size];
  const field = entry.slice(1);
  function gate(letter: string): Gate {
    const index = field.indexOf(letter);
    const x = index % 6 - 1, y = Math.floor(index / 6) - 1;
    if (x === -1) return [0, y, 2];
    if (x === 4) return [3, y, 0];
    return y === -1 ? [x, 0, 3] : [x, 3, 1];
  }
  return {
    board: field.replace(/[nsf]/g, ""),
    start: gate("s"), end: gate("f"), target: Number(entry[0]),
  };
}

export function shift(board: string, { line, direction }: Move) {
  const [dx, dy] = vectors[direction];
  const result = board.split("");
  for (let i = 0; i < 4; i++) {
    const x = dx ? i : line, y = dy ? i : line;
    result[((y + dy + 4) % 4) * 4 + (x + dx + 4) % 4] = board[y * 4 + x];
  }
  return result.join("");
}

export function trace(puzzle: Puzzle, board: string) {
  let [x, y, incoming] = puzzle.start;
  const [ex, ey, exit] = puzzle.end;
  const flow = new Set<number>();
  while (x >= 0 && x < 4 && y >= 0 && y < 4) {
    const id = y * 4 + x;
    const pipe = ends[board[id]];
    if (!pipe?.includes(incoming) || flow.has(id)) break;
    flow.add(id);
    const out = pipe[0] + pipe[1] - incoming;
    if (x === ex && y === ey && out === exit) {
      return { flow, solved: flow.size === board.replaceAll("o", "").length };
    }
    x += vectors[out][0];
    y += vectors[out][1];
    incoming = (out + 2) % 4;
  }
  return { flow, solved: false };
}

// The daily catalog has optimal targets of 3–5. Only search on a hint request.
// Prune repeated positions, inverse moves and permutations of parallel shifts.
export function hint(puzzle: Puzzle, board: string, remaining: number): Move | undefined {
  const seen = new Map<string, number>();
  function search(state: string, depth: number, previous?: Move): Move | undefined {
    if ((seen.get(state) ?? 0) >= depth) return;
    seen.set(state, depth);
    for (let line = 0; line < 4; line++) {
      for (let direction = 0; direction < 4; direction++) {
        if (previous && direction % 2 === previous.direction % 2 &&
          (line < previous.line || (line === previous.line && direction !== previous.direction))) continue;
        const move = { line, direction };
        const next = shift(state, move);
        if (next === state) continue;
        if (depth === 1 ? trace(puzzle, next).solved : search(next, depth - 1, move)) return move;
      }
    }
  }
  return search(board, remaining);
}
