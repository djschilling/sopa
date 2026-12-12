"""Run from ios/ with Python 3 to verify optimal targets and rebuild the offline hints."""
import json
from collections import Counter
from itertools import product
from operator import itemgetter
from pathlib import Path

LEVELS = Path("SOPA/levels")
DIRECTIONS = [(1, 0), (0, 1), (-1, 0), (0, -1)]
PIPES = {"a": (0, 2), "c": (1, 2), "u": (0, 1), "i": (1, 3), "g": (2, 3), "e": (0, 3)}
CELLS = range(4)


def shifts():
    for line in CELLS:
        for arrow, (dx, dy) in zip("RDLU", DIRECTIONS):
            indices = [(x - dx) % 4 + 4 * ((y - dy) % 4) if (y if dx else x) == line else x + y * 4
                       for y in CELLS for x in CELLS]
            yield str(line + 1) + arrow, itemgetter(*indices)


MOVES = dict(shifts())


def solutions(rows, board, length):
    """Enumerate all simple paths using exactly the available pieces."""
    gates = {}
    for x, y in product(CELLS, repeat=2):
        for direction, (dx, dy) in enumerate(DIRECTIONS):
            tile = rows[1 + y + dy][1 + x + dx]
            if tile in "sf":
                gates[tile] = x, y, direction

    grid = ["o"] * 16
    remaining = Counter(board)

    def visit(x, y, entry, left):
        index = x + 4 * y
        if x not in CELLS or y not in CELLS or grid[index] != "o":
            return
        for shape, ends in PIPES.items():
            if not remaining[shape] or entry not in ends:
                continue
            exit_dir = sum(ends) - entry
            dx, dy = DIRECTIONS[exit_dir]
            grid[index] = shape
            remaining[shape] -= 1
            if left == 1:
                if (x, y, exit_dir) == gates["f"]:
                    yield tuple(grid)
            else:
                yield from visit(x + dx, y + dy, (exit_dir + 2) % 4, left - 1)
            remaining[shape] += 1
            grid[index] = "o"

    yield from visit(*gates["s"], length)


def distances(starts, depth):
    fringe = list(starts)
    seen = {board: 0 for board in fringe}
    for distance in range(1, depth + 1):
        queue = []
        for board in fringe:
            for move in MOVES.values():
                after = move(board)
                if after not in seen:
                    seen[after] = distance
                    queue.append(after)
        fringe = queue
    return seen


def hints(file):
    level_id, target, count, _, *rows = file.read_text().strip().splitlines()
    if file.stem != level_id:
        raise ValueError(f"{file}: mismatched file ID {level_id}")
    target = int(target)
    board = tuple("".join(row[1:-1] for row in rows[1:-1]))
    assert len(board) == 16 and 16 - board.count("o") == int(count)
    # Meet in the middle: shifts are reversible, so we only need up to
    # three layers from either end to check all paths of length <= 6.
    front = distances([board], target // 2)
    goals = list(solutions(rows, board, int(count)))
    back = distances(goals, (target + 1) // 2)
    best = min((front[b] + back[b] for b in front.keys() & back.keys()), default=None)
    if best != target:
        raise ValueError(f"{file}: expected {target}, found {best or 'no solution in budget'}")
    steps = {}

    def walk(current, left):
        if left == 0:
            return current in back and back[current] == 0
        key = "".join(current)
        if key in steps:
            return True
        for name, shift in MOVES.items():
            after = shift(current)
            if left - 1 <= (target + 1) // 2:
                if back.get(after) != left - 1:
                    continue
            elif front.get(after) != target - left + 1:
                continue
            if walk(after, left - 1):
                steps.setdefault(key, name)
        return key in steps

    assert walk(board, target)
    return level_id, steps, ["".join(goal) for goal in goals]


if __name__ == "__main__":
    files = sorted(LEVELS.glob("*.lv"), key=lambda f: int(f.stem))
    boards = {tuple(f.read_text().splitlines()[4:]) for f in files}
    if len(boards) != len(files):
        raise ValueError("Duplicate puzzle")
    puzzles = [hints(f) for f in files]
    result = {key: steps for key, steps, _ in puzzles}
    goals = {key: boards for key, _, boards in puzzles}
    (LEVELS / "goals.json").write_text(json.dumps(goals, indent=2) + "\n")
    (LEVELS / "hints.json").write_text(json.dumps(result, indent=2) + "\n")
    print(f"Verified {len(files)} levels, {sum(map(len, result.values()))} positions")
