"""Generate the shared, ordered daily catalogue. Preserve published entries across releases."""
import json
from random import Random
from BuildHints import LEVELS, MOVES, distances, solutions

rng = Random(20261212)
sources = []
used = set()
for file in sorted(LEVELS.glob("*.lv")):
    _, _, count, _, *rows = file.read_text().splitlines()
    board = tuple("".join(row[1:-1] for row in rows[1:-1]))
    used.add("".join(rows))
    solved = list(solutions(rows, board, int(count)))
    if 6 <= int(count) <= 12:
        sources.append((rows, solved))


def puzzle(target):
    while True:
        rows, solved = rng.choice(sources)
        board = rng.choice(solved)
        for _ in range(target):
            board = rng.choice(list(MOVES.values()))(board)
        field = rows[0] + "".join(row[0] + "".join(board[4*i:4*i+4]) + row[-1]
                                  for i, row in enumerate(rows[1:-1])) + rows[-1]
        if field in used:
            continue
        # The scramble proves the upper bound. Exclude every shorter solution.
        depth = target - 1
        left = distances([board], depth // 2)
        right = distances(solved, depth - depth // 2)
        if left.keys().isdisjoint(right):
            used.add(field)
            return str(target) + field


# Jan 1, 2026 was a Thursday. Keep complete weeks for the repeat cycle.
pattern = [4, 4, 5, 5, 3, 3, 4]
entries = [puzzle(pattern[i % 7]) for i in range(156 * 7)]
file = LEVELS / "daily.json"
if file.exists() and json.loads(file.read_text()) != entries:
    raise ValueError("Existing calendar differs. Do not silently change published daily puzzles.")
file.write_text(json.dumps(entries, indent=2) + "\n")
print(f"{len(entries)} unique puzzles verified")
