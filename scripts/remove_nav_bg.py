#!/usr/bin/env python3
"""Remove cream background from bottom nav icons (make transparent)."""

from __future__ import annotations

from collections import deque
import math
import os
from pathlib import Path

from PIL import Image

NAV_DIR = Path(__file__).resolve().parent.parent / 'assets' / 'images' / 'nav'
TOLERANCE = 32


def color_dist(c1: tuple[int, ...], c2: tuple[int, ...]) -> float:
    return math.sqrt(sum((a - b) ** 2 for a, b in zip(c1[:3], c2[:3])))


def remove_bg(path: Path) -> tuple[tuple[int, int, int], int]:
    img = Image.open(path).convert('RGBA')
    data = img.load()
    w, h = img.size
    corners = [data[0, 0], data[w - 1, 0], data[0, h - 1], data[w - 1, h - 1]]
    bg = tuple(sum(c[i] for c in corners) // 4 for i in range(3))
    visited: set[tuple[int, int]] = set()
    queue: deque[tuple[int, int]] = deque()

    for x in range(w):
        for y in (0, h - 1):
            if color_dist(data[x, y], bg + (255,)) <= TOLERANCE:
                queue.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if color_dist(data[x, y], bg + (255,)) <= TOLERANCE:
                queue.append((x, y))

    while queue:
        x, y = queue.popleft()
        if (x, y) in visited:
            continue
        visited.add((x, y))
        r, g, b, _a = data[x, y]
        if color_dist((r, g, b), bg) <= TOLERANCE:
            data[x, y] = (r, g, b, 0)
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in visited:
                    queue.append((nx, ny))

    img.save(path, 'PNG')
    return bg, len(visited)


def main() -> None:
    for name in ('training.png', 'journey.png', 'settings.png'):
        path = NAV_DIR / name
        before = path.stat().st_size
        bg, count = remove_bg(path)
        after = path.stat().st_size
        print(f'{name}: bg={bg} pixels_removed={count} size {before}->{after}')


if __name__ == '__main__':
    main()
