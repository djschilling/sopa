import catalog from "../../../ios/SOPA/levels/daily.json";
import { dailyPuzzle, dayNumber, hint, intro, shift, starsFor, type Move, type Puzzle } from "./puzzle";
import { renderer } from "./draw";

function bindBoard(root: HTMLElement, daily: boolean) {
  const canvas = root.querySelector("canvas")!;
  const draw = renderer(canvas);
  const controls = root.querySelector<HTMLElement>(".directions")!;
  const message = root.querySelector<HTMLElement>(daily ? ".message" : ".nudge span")!;
  const description = root.querySelector<HTMLElement>("[data-grid]")!;
  const shapes: Record<string, string> = {
    a: "waagrecht", i: "senkrecht", o: "leer", c: "links unten",
    g: "links oben", u: "rechts unten", e: "rechts oben",
  };
  const position = (i: number) => "Reihe " + (Math.floor(i / 4) + 1) + ", Spalte " + (i % 4 + 1);
  const gateName = ([x, y, d]: number[]) => position(y * 4 + x) + " " + ["rechts", "unten", "links", "oben"][d];
  const undo = root.querySelector<HTMLButtonElement>("[data-undo]");
  const reset = root.querySelector<HTMLButtonElement>("[data-reset]");
  const help = root.querySelector<HTMLButtonElement>(daily ? "[data-hint]" : ".nudge")!;
  const history: string[] = [];
  const hinted = new Set<string>();
  const confirmHint = root.querySelector<HTMLDialogElement>(".hint-confirm");
  let pending: Move | undefined;
  let puzzle: Puzzle, board: string;
  let cursor: number | null = null;
  let solved = false;

  function render(move?: Move) {
    solved = draw(puzzle, board, cursor, move);
    controls.hidden = cursor === null || solved;
    const count = history.length;
    description.textContent = board.split("").map((s, i) => position(i) + ": " + shapes[s]).join(". ");
    description.textContent += ". Start: " + gateName(puzzle.start) + ". Ziel: " + gateName(puzzle.end);
    if (!daily) {
      root.querySelector("[data-selection]")!.textContent = cursor === null ? "" : position(cursor) + " · " + shapes[board[cursor]];
      message.textContent = solved ? "Verbunden! Nochmal spielen" : count ? "Letzten Zug zurück" : "Dritte Reihe nach links";
      root.classList.toggle("won", solved);
      return;
    }
    root.querySelector("[data-moves]")!.textContent = String(count);
    undo!.disabled = !count;
    reset!.disabled = !count && !hinted.size;
    help.disabled = solved;
    help.querySelector("span")!.textContent = solved ? "Gelöst" : "Tipp";

    // An unfinished board needs at least one more move.
    const stars = starsFor(count + (solved ? 0 : 1), puzzle.target, hinted.size);
    const label = stars === 1 ? "1 Stern" : stars + " Sterne";
    const rating = root.querySelector<HTMLElement>(".stars")!;
    rating.setAttribute("aria-label", solved ? label : "Bis zu " + label);
    rating.querySelectorAll("svg").forEach((star, index) => {
      star.classList.toggle("earned", index < stars);
    });
    root.classList.toggle("won", solved);
    message.textContent = solved ? (stars === 3 ? "Perfekt! " : "Verbunden! ") + label + " in " + count + " Zügen"
      : cursor !== null ? position(cursor) + " · " + shapes[board[cursor]]
      : hinted.size ? "Mit Tipps höchstens " + label
      : "Wischen oder ein Feld antippen";
  }

  function start(next: Puzzle) {
    from = null;
    pending = undefined;
    confirmHint?.close();
    hinted.clear();
    puzzle = next;
    board = puzzle.board;
    cursor = null;
    history.length = 0;
    render();
  }

  function play(move: Move) {
    if (solved) return;
    const next = shift(board, move);
    if (next === board) {
      if (daily) message.textContent = "Hier ändert sich nichts. Wähle eine andere Reihe oder Spalte.";
      return;
    }
    history.push(board);
    board = next;
    cursor = null;
    render(move);
  }

  function back() {
    board = history.pop() ?? puzzle.board;
    cursor = null;
    render();
  }

  undo?.addEventListener("click", back);
  reset?.addEventListener("click", () => start(puzzle));
  function useHint(move: Move) {
    // Undo preserves the penalty. Asking again on the same board is free.
    hinted.add(board);
    play(move);
  }

  confirmHint?.addEventListener("close", () => {
    if (pending && confirmHint.returnValue === "confirm") useHint(pending);
    pending = undefined;
  });
  help.onclick = () => {
    if (!daily) {
      if (solved) start(intro);
      else if (history.length) back();
      else play({ line: 2, direction: 2 });
      return;
    }
    const next = hint(puzzle, board, puzzle.target - history.length);
    if (!next) {
      message.textContent = "Kein Tipp im Zugziel möglich. Gehe zurück oder starte neu.";
    } else if (hinted.size) {
      useHint(next);
    } else {
      pending = next;
      confirmHint!.returnValue = "";
      confirmHint!.showModal();
    }
  };

  function moveSelected(direction: number) {
    if (cursor === null) return;
    play({ line: direction % 2 ? cursor % 4 : Math.floor(cursor / 4), direction });
  }
  controls.querySelectorAll("button").forEach(button => {
    button.onclick = () => {
      moveSelected(Number(button.dataset.dir));
      canvas.focus({ preventScroll: true });
    };
  });

  canvas.onkeydown = event => {
    if (solved) return;
    if (event.key === "Escape") { cursor = null; render(); return; }
    const dir = ["ArrowRight", "ArrowDown", "ArrowLeft", "ArrowUp"].indexOf(event.key);
    if (dir < 0) return;
    event.preventDefault();
    cursor ??= 0;
    if (event.shiftKey) moveSelected(dir);
    else {
      const row = Math.floor(cursor / 4), col = cursor % 4;
      cursor = dir % 2
        ? ((row + (dir === 1 ? 1 : 3)) % 4) * 4 + col
        : row * 4 + (col + (dir === 0 ? 1 : 3)) % 4;
      render();
    }
  };

  // Pointer offsets are local to the canvas, including its CSS rotation.
  const point = (e: PointerEvent) => ({
    x: e.offsetX * 420 / canvas.clientWidth, y: e.offsetY * 420 / canvas.clientHeight,
  });
  let from: ReturnType<typeof point> | null = null;
  canvas.onpointerdown = e => {
    if (solved || !e.isPrimary || e.button !== 0) return;
    from = point(e);
    canvas.setPointerCapture(e.pointerId);
  };
  canvas.onpointercancel = () => { from = null; };
  canvas.onpointerup = e => {
    if (!from || !e.isPrimary || solved) return;
    const { x, y } = from;
    from = null;
    const col = Math.floor((x - 34) / 88), row = Math.floor((y - 32) / 88);
    if (col < 0 || col > 3 || row < 0 || row > 3) return;
    const end = point(e), dx = end.x - x, dy = end.y - y;
    if (Math.max(Math.abs(dx), Math.abs(dy)) < 18) {
      const index = row * 4 + col;
      cursor = cursor === index ? null : index;
      render();
    } else if (Math.abs(dx) > Math.abs(dy)) {
      play({ line: row, direction: dx < 0 ? 2 : 0 });
    } else {
      play({ line: col, direction: dy < 0 ? 3 : 1 });
    }
  };
  return start;
}

bindBoard(document.querySelector(".toy")!, false)(intro);
const daily = document.querySelector<HTMLElement>(".daily")!;
const loadPuzzle = bindBoard(daily, true);
let currentDay: number | undefined;
let timer: number;
function refresh() {
  const now = new Date();
  const midnight = Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate() + 1);
  clearTimeout(timer);
  timer = window.setTimeout(refresh, midnight - now.getTime());
  const day = dayNumber(now.getTime());
  if (currentDay === day) return;
  currentDay = day;
  const puzzle = dailyPuzzle(catalog, day);
  const time = daily.querySelector("time")!;
  time.dateTime = now.toISOString().slice(0, 10);
  time.textContent = now.toLocaleDateString("de-DE", { dateStyle: "full", timeZone: "UTC" });
  daily.querySelector("[data-number]")!.textContent = "Nr. " + day;
  daily.querySelector("[data-target]")!.textContent = String(puzzle.target);
  daily.querySelector("[data-goal]")!.textContent = "Heute reichen " + puzzle.target + "\u00a0Züge.";
  loadPuzzle(puzzle);
}
refresh();
document.addEventListener("visibilitychange", refresh);
