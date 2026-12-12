import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { intro, dayNumber, dailyPuzzle, shift, trace, hint, starsFor } from "../src/game/puzzle.ts";

const catalog = JSON.parse(readFileSync("../ios/SOPA/levels/daily.json", "utf8"));

test("UTC rollover and wrap match the iOS catalog", () => {
  assert.equal(dayNumber(Date.parse("2026-01-01T00:00:00Z")), 1);
  assert.equal(dayNumber(Date.parse("2026-12-12T23:59:59Z")), 346);
  assert.equal(dayNumber(Date.parse("2026-12-13T00:00:00Z")), 347);
  assert.deepEqual(dailyPuzzle(catalog, 1 + catalog.length), dailyPuzzle(catalog, 1));
  assert.deepEqual(dailyPuzzle(catalog, 346), {
    board: "ieoooiacoooooioo", start: [1, 0, 3], end: [3, 3, 1], target: 5,
  });
});

test("intro and disconnected pipe rule", () => {
  assert.equal(trace(intro, intro.board).solved, false);
  assert.equal(trace(intro, shift(intro.board, { line: 2, direction: 2 })).solved, true);
  assert.equal(trace({ ...intro, end: [3, 0, 0] }, "aaaaoooioooooooo").solved, false);
});

test("every daily board is reversible, with hints reaching the published target", () => {
  for (let day = 1; day <= catalog.length; day++) {
    const puzzle = dailyPuzzle(catalog, day);
    let { board, target } = puzzle;
    assert.match(board, /^[acuegio]{16}$/);
    for (let left = target; left; left--) {
      assert.equal(trace(puzzle, board).solved, false);
      const move = hint(puzzle, board, left);
      assert.ok(move, "Missing hint for day " + day);
      const next = shift(board, move);
      assert.equal(shift(next, { line: move.line, direction: (move.direction + 2) % 4 }), board);
      board = next;
    }
    assert.equal(trace(puzzle, board).solved, true);
  }
});

test("iOS move thresholds and distinct hint limits", () => {
  assert.deepEqual([3, 4, 5].map(moves => starsFor(moves, 3, 0)), [3, 2, 1]);
  assert.deepEqual([5, 6, 8, 9].map(moves => starsFor(moves, 5, 0)), [3, 2, 2, 1]);
  assert.deepEqual([0, 1, 2, 3].map(hints => starsFor(5, 5, hints)), [3, 2, 1, 1]);
  assert.equal(starsFor(7, 5, 1), 2);
  assert.equal(starsFor(10, 5, 1), 1);
});
