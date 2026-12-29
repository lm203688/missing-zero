#!/usr/bin/env python3
"""Generator and verifier for Compile Errors: The Missing Zero.

Every puzzle starts from a true, evenly spaced sequence of dates (around the
1999 -> 2000 rollover). A zero is dropped from every month/day field that can
lose one without changing its remaining digit (01..09 -> 1..9, 10 -> 1,
20 -> 2, 30 -> 3). The player restores the dropped zeros (left or right of
the short digit). A puzzle is kept only when, given the printed step and the
two column totals, there is exactly one restoration that satisfies:
  * every restored field is a valid calendar date;
  * consecutive rows are exactly `step` days apart;
  * sum(months) == msum and sum(days) == dsum.

Outputs data/levels.json with 90 campaign puzzles (6 chapters x 15) and 366
daily puzzles keyed MM-DD.
"""
import datetime as dt
import json
import random
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "data" / "levels.json"
YEAR_MIN = 1998
YEAR_MAX = 2000

CHAPTERS = [
    {"numeral": "I", "tag": "ledger", "name": "The Teller's Ledger", "family": "four rows around year end", "n": 4, "steps": [1, 2, 3, 5, 7], "amb": (1, 5)},
    {"numeral": "II", "tag": "dispatch", "name": "The Dispatch Slips", "family": "four rows, weekly and short runs", "n": 4, "steps": [1, 3, 7], "amb": (3, 4)},
    {"numeral": "III", "tag": "grid", "name": "The Grid Log", "family": "five rows across month ends", "n": 5, "steps": [1, 2, 3], "amb": (3, 5)},
    {"numeral": "IV", "tag": "wire", "name": "The Wire Copy", "family": "five rows, longer steps", "n": 5, "steps": [1, 3, 7, 10], "amb": (4, 6)},
    {"numeral": "V", "tag": "prophecy", "name": "The Prophecy", "family": "six rows, long counts to midnight", "n": 6, "steps": [3, 7, 10, 11, 13], "amb": (4, 6)},
    {"numeral": "VI", "tag": "midnight", "name": "Midnight", "family": "six or seven rows across 99-12-31", "n": 6, "steps": [1, 3, 7, 10, 11, 13], "amb": (4, 6)},
]


def display_field(v: int) -> str:
    if 1 <= v <= 9:
        return str(v)
    if v == 10:
        return "1"
    if v == 20:
        return "2"
    if v == 30:
        return "3"
    return f"{v:02d}"


def candidate_values(disp: str, is_month: bool):
    """All legal two-digit restorations of a printed field (ignoring cross-field calendar validity)."""
    if len(disp) == 2:
        return [int(disp)]
    d = int(disp)
    out = [int("0" + disp)]
    if is_month:
        if d == 1:
            out.append(10)
    else:
        if d in (1, 2, 3):
            out.append(d * 10)
    return out


def candidate_states(disp: str, is_month: bool):
    """[(state, value)] where state 1 = leading zero, 2 = trailing zero."""
    if len(disp) == 2:
        return [(0, int(disp))]
    d = int(disp)
    out = [(1, int("0" + disp))]
    if is_month:
        if d == 1:
            out.append((2, 10))
    else:
        if d in (1, 2, 3):
            out.append((2, d * 10))
    return out


def valid_date(u: dt.date) -> bool:
    return YEAR_MIN <= u.year <= YEAR_MAX


def short_row(u: dt.date):
    yy = f"{u.year % 100:02d}"
    return yy, display_field(u.month), display_field(u.day)


def row_options(row):
    """All valid dates a printed row [yy, ms, ds] can be restored to."""
    yy, ms, ds = row
    yy = int(yy)
    year = 1900 + yy if yy >= 80 else 2000 + yy
    out = []
    for m, _ms in candidate_states(ms, True):
        pass
    mvals = [v for _s, v in candidate_states(ms, True)]
    dvals = [v for _s, v in candidate_states(ds, False)]
    for m in mvals:
        for d in dvals:
            try:
                u = dt.date(year, m, d)
            except ValueError:
                continue
            if valid_date(u):
                out.append((u, m, d))
    out.sort(key=lambda t: t[0])
    return out


def evaluate_solution(rows, step, msum, dsum):
    """Return list of complete solutions (each a list of dates), capped at 2."""
    opts = [row_options(r) for r in rows]
    sols = []

    def rec(i, prev, acc):
        if len(sols) >= 2:
            return
        if i == len(rows):
            if sum(x[1] for x in acc) == msum and sum(x[2] for x in acc) == dsum:
                sols.append([x[0] for x in acc])
            return
        for (u, m, d) in opts[i]:
            if prev is not None and (u - prev).days != step:
                continue
            acc.append((u, m, d))
            rec(i + 1, u, acc)
            acc.pop()

    rec(0, None, [])
    return sols


def count_solutions(rows, step, msum, dsum):
    return len(evaluate_solution(rows, step, msum, dsum))


def make_puzzle(seq):
    rows = [list(short_row(u)) for u in seq]
    step = (seq[1] - seq[0]).days
    msum = sum(u.month for u in seq)
    dsum = sum(u.day for u in seq)
    return rows, step, msum, dsum


def analyze(seq):
    rows, step, msum, dsum = make_puzzle(seq)
    short_fields = sum(1 for _yy, ms, ds in rows for x in (ms, ds) if len(x) == 1)
    amb_fields = 0
    amb_month = 0
    amb_day = 0
    for _yy, ms, ds in rows:
        if len(candidate_states(ms, True)) > 1:
            amb_fields += 1
            amb_month += 1
        if len(candidate_states(ds, False)) > 1:
            amb_fields += 1
            amb_day += 1
    months = {u.month for u in seq}
    sols = evaluate_solution(rows, step, msum, dsum)
    return {
        "rows": rows, "step": step, "msum": msum, "dsum": dsum,
        "short_fields": short_fields, "amb_fields": amb_fields,
        "amb_month": amb_month, "amb_day": amb_day, "months": len(months),
        "unique": len(sols) == 1,
    }


def puzzle_obj(seq):
    rows, step, msum, dsum = make_puzzle(seq)
    return {
        "step": step,
        "rows": rows,
        "msum": msum,
        "dsum": dsum,
        "answer": [[u.month, u.day] for u in seq],
    }


def date_ok_for_chapter(u, chapter_idx):
    if not (dt.date(1999, 6, 1) <= u <= dt.date(2000, 3, 31)):
        return False
    return True


def sample_dates(n, step, lo, hi, rng):
    span = (hi - lo).days - (n - 1) * step
    if span < 0:
        return None
    offset = rng.randrange(0, span + 1)
    start = lo + dt.timedelta(days=offset)
    return [start + dt.timedelta(days=step * i) for i in range(n)]


def crossing_dates(n, step, rng, anchor=dt.date(1999, 12, 31)):
    """Sequence of n dates with n-1 gaps of `step` that straddles the anchor date."""
    m = rng.randrange(0, n - 1)          # last row still in 1999
    offset = rng.randrange(0, step)      # how far before Dec 31 the last 1999 row is
    last_before = anchor - dt.timedelta(days=offset)
    start = last_before - dt.timedelta(days=m * step)
    seq = [start + dt.timedelta(days=step * i) for i in range(n)]
    return seq


def find_campaign():
    rng = random.Random(20261229)
    levels = []
    sigs = set()
    for ci, ch in enumerate(CHAPTERS):
        want = 15
        got = 0
        steps = list(ch["steps"])
        attempts = 0
        step_i = 0
        while got < want and attempts < 200000:
            attempts += 1
            n = ch["n"]
            if ch["tag"] == "midnight":
                n = 6 if got < 10 else 7
                step = steps[(got + attempts) % len(steps)]
                seq = crossing_dates(n, step, rng)
                if not (seq[0].year == 1999 and seq[-1].year == 2000):
                    continue
            else:
                step = steps[step_i % len(steps)]
                step_i += 1
                if ch["tag"] == "ledger":
                    lo, hi = dt.date(1999, 12, 1), dt.date(2000, 2, 15)
                elif ch["tag"] == "dispatch":
                    lo, hi = dt.date(1999, 3, 1), dt.date(2000, 2, 15)
                elif ch["tag"] == "grid":
                    lo, hi = dt.date(1999, 4, 1), dt.date(2000, 2, 15)
                elif ch["tag"] == "wire":
                    lo, hi = dt.date(1999, 2, 1), dt.date(2000, 2, 28)
                else:  # prophecy: before midnight, 1999 only
                    lo, hi = dt.date(1999, 1, 15), dt.date(1999, 12, 20)
                seq = sample_dates(n, step, lo, hi, rng)
                if seq is None:
                    continue
                if ch["tag"] == "prophecy" and seq[-1].year != 1999:
                    continue
            if len({u.year for u in seq}) > 2:
                continue
            a = analyze(seq)
            if not a["unique"]:
                continue
            if not (ch["amb"][0] <= a["amb_fields"] <= ch["amb"][1]):
                continue
            if a["short_fields"] < 4:
                continue
            if a["months"] < 2 and ch["tag"] != "ledger":
                continue
            if ch["tag"] in ("dispatch", "grid", "wire", "prophecy", "midnight"):
                if a["amb_month"] < 1 or a["amb_day"] < 1:
                    continue
            # signature: rows + step + targets; also avoid near-duplicates with same pattern
            sig = (a["step"], tuple(tuple(r) for r in a["rows"]), a["msum"], a["dsum"])
            if sig in sigs:
                continue
            # extra diversity: for later chapters prefer more ambiguous fields
            if ch["tag"] == "wire" and a["amb_fields"] < 4:
                continue
            if ch["tag"] == "prophecy" and a["amb_fields"] < 4:
                continue
            if ch["tag"] == "midnight" and a["amb_fields"] < 4:
                continue
            sigs.add(sig)
            obj = puzzle_obj(seq)
            obj["id"] = len(levels)
            obj["chapter"] = ci
            obj["tag"] = ch["tag"]
            obj["day"] = got + 1
            levels.append(obj)
            got += 1
        if got < want:
            raise SystemExit(f"chapter {ci} only generated {got}/{want} after {attempts} attempts")
        print(f"chapter {ci} {ch['tag']}: {got} puzzles in {attempts} tries")
    return levels


def find_daily():
    daily = {}
    base = dt.date(2028, 1, 1)  # leap year: yields all 366 MM-DD keys including 02-29
    for i in range(366):
        d = base + dt.timedelta(days=i)
        key = f"{d.month:02d}-{d.day:02d}"
        rng = random.Random(f"missing-zero-daily-{key}")
        found = None
        for attempt in range(50000):
            n = rng.choice([4, 5, 5, 6])
            pool = [1, 2, 3, 7, 10, 11, 13]
            step = rng.choice(pool)
            if attempt % 5 == 0:
                seq = crossing_dates(n, step, rng)
            else:
                lo, hi = dt.date(1999, 9, 1), dt.date(2000, 2, 28)
                seq = sample_dates(n, step, lo, hi, rng)
                if seq is None:
                    continue
            if not (seq[0].year == 1999 and seq[-1].year <= 2000):
                continue
            a = analyze(seq)
            if not a["unique"]:
                continue
            if a["amb_fields"] < 3 or a["short_fields"] < 4:
                continue
            if a["months"] < 2:
                continue
            if a["amb_month"] < 1 or a["amb_day"] < 1:
                continue
            found = puzzle_obj(seq)
            break
        if found is None:
            raise SystemExit(f"daily {key} not found")
        daily[key] = found
    return daily


def verify(levels, daily):
    for i, lv in enumerate(levels):
        assert lv["id"] == i
        sols = evaluate_solution(lv["rows"], lv["step"], lv["msum"], lv["dsum"])
        assert len(sols) == 1, f"level {i} has {len(sols)} solutions"
        ans = [dt.date(2000 if a[0] <= 12 and False else 1, 1, 1) for a in []]  # placeholder
        # confirm stored answer is the unique solution
        got = [[u.month, u.day] for u in sols[0]]
        assert got == lv["answer"], f"level {i} answer mismatch"
        assert lv["msum"] == sum(m for m, _d in lv["answer"])
        assert lv["dsum"] == sum(d for _m, d in lv["answer"])
    for key, lv in daily.items():
        sols = evaluate_solution(lv["rows"], lv["step"], lv["msum"], lv["dsum"])
        assert len(sols) == 1, f"daily {key} has {len(sols)} solutions"
        assert [[u.month, u.day] for u in sols[0]] == lv["answer"], f"daily {key} answer mismatch"
    assert len(daily) == 366
    print(f"verified {len(levels)} campaign + {len(daily)} daily puzzles, all unique")


def main():
    levels = find_campaign()
    daily = find_daily()
    verify(levels, daily)
    out = {
        "meta": {
            "title": "The Missing Zero",
            "series": "Compile Errors · Volume II",
            "generated": "2026-12-29",
            "levels": len(levels),
            "chapters": len(CHAPTERS),
            "daily_days": len(daily),
        },
        "chapters": CHAPTERS,
        "levels": levels,
        "daily": daily,
    }
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(out, ensure_ascii=False, separators=(",", ":")), encoding="utf8")
    print("wrote", OUT, OUT.stat().st_size, "bytes")


if __name__ == "__main__":
    main()