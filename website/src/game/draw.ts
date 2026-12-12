import { ends, vectors, trace, type Puzzle, type Move } from "./puzzle";

export function renderer(canvas: HTMLCanvasElement, flat: boolean) {
  const ctx = canvas.getContext("2d")!;
  ctx.setTransform(3, 0, 0, 3, 0, 0);
  const ink = "#153d35", red = "#c04829", sea = "#007e6b";

  function line(color: string, width: number) {
    ctx.lineWidth = width;
    ctx.strokeStyle = color;
    ctx.stroke();
  }
  function box(x: number, y: number, w: number, h: number, r: number, color: string) {
    ctx.beginPath();
    ctx.roundRect(x, y, w, h, r);
    ctx.fillStyle = color;
    ctx.fill();
  }
  function disc(x: number, y: number, r: number, color: string) {
    ctx.beginPath();
    ctx.arc(x, y, r, 0, Math.PI * 2);
    ctx.fillStyle = color;
    ctx.fill();
  }

  function tile(x: number, y: number, shape: string, connected: boolean) {
    const ports = ends[shape];
    const cx = x + 44, cy = y + 44;
    if (flat) {
      box(x, y, 88, 88, 0, ports ? "#fffef9" : "#f1f0e7");
      ctx.strokeStyle = "#b8c5b7";
      ctx.lineWidth = 1.6;
      ctx.strokeRect(x, y, 88, 88);
    } else {
      box(x + 1, y + 3, 86, 87, 11, "#aa7856");
      box(x + 1, y, 86, 85, 11, ports ? "#fffaf0" : "#f0d7b6");
      box(x + 3, y + 2, 82, 80, 10, ports ? "#fff7e7" : "#f7ddbc");
    }
    if (!ports) return disc(cx, cy, flat ? 3 : 5, flat ? "#c3cabc" : "#e6bf9a");
    const [a, b] = ports;
    const [ax, ay] = vectors[a], [bx, by] = vectors[b];
    const straight = (a + 2) % 4 === b;
    ctx.beginPath();
    ctx.moveTo(cx + 44 * ax, cy + 44 * ay);
    if (straight) ctx.lineTo(cx + 44 * bx, cy + 44 * by);
    else ctx.arcTo(cx, cy, cx + 44 * bx, cy + 44 * by, 31);
    if (flat) {
      line(connected ? ink : red, 12);
      if (straight) {
        disc(cx, cy, 9, ink);
        disc(cx, cy, 6, "#fffef9");
      }
    } else {
      line(connected ? "#006453" : "#b84727", 27);
      line(connected ? "#00987f" : "#ff7749", 21);
      line(connected ? "#62e3be" : "#ffbd91", 7);
    }
  }

  let frame = 0;
  return function draw(puzzle: Puzzle, board: string, cursor: number | null, move?: Move) {
    cancelAnimationFrame(frame);
    const { flow, solved } = trace(puzzle, board);
    const start = performance.now();
    const animate = move && !matchMedia("(prefers-reduced-motion: reduce)").matches;
    function paint(now: number) {
      ctx.clearRect(0, 0, 420, 420);
      if (!flat) {
        box(22, 31, 376, 376, 28, "#b67e59");
        box(22, 20, 376, 376, 28, "#edc3a0");
        box(25, 23, 370, 369, 26, "#ffe0b9");
        box(29, 27, 362, 363, 21, "#b7896a");
      }
      const offset = animate ? Math.max(0, 1 - (now - start) / 180) ** 2 : 0;
      ctx.save();
      ctx.beginPath();
      ctx.rect(33, 31, 354, 356);
      ctx.clip();
      for (let i = 0; i < board.length; i++) {
        const col = i % 4, row = Math.floor(i / 4);
        const x = 34 + col * 88, y = 32 + row * 88;
        if (offset && move && (move.direction % 2 ? col : row) === move.line) {
          const [dx, dy] = vectors[move.direction];
          // Draw the wrapping tile at both edges during the slide.
          for (const delta of [-offset * 88, 352 - offset * 88]) {
            tile(x + dx * delta, y + dy * delta, board[i], flow.has(i));
          }
        } else tile(x, y, board[i], flow.has(i));
        if (cursor === i) {
          ctx.beginPath();
          ctx.roundRect(x + 5, y + 5, 78, 78, 8);
          line("#6037b3", 5);
        }
      }
      ctx.restore();
      for (const [j, gate] of [puzzle.start, puzzle.end].entries()) {
        const [x, y, side] = gate;
        const tx = 78 + 88 * x + 44 * vectors[side][0];
        const ty = 76 + 88 * y + 44 * vectors[side][1];
        const color = j ? (solved ? sea : flat ? red : "#8044ca") : flat ? ink : sea;
        disc(tx, ty, flat ? 16 : 21, "#fffefa");
        disc(tx, ty, flat ? 13 : 18, color);
        disc(tx, ty, flat ? 6 : 9, "#fffefa");
        if (!j || solved) disc(tx, ty, flat ? 3 : 5, color);
      }
      if (offset) frame = requestAnimationFrame(paint);
    }
    paint(start);
    return solved;
  };
}
