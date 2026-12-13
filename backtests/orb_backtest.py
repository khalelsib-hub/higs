"""Backtest of the Options Day Trading Strategy: 15-minute opening range breakout,
3-minute confirmation with EMA9, same-day (0DTE) options on SPY, QQQ and IWM.

Uses Alpaca's historical stock and options data. Needs ALPACA_API_KEY and
ALPACA_SECRET_KEY in the environment (the secret may be a placeholder when a proxy
adds it). Places no orders.

    python3 orb_backtest.py 2026-10-12 2026-12-11 --cash 250 --out backtests/

Variants:
  PLAIN    first 3-min close outside the range on the EMA9 side; entries until 15:00.
  LESSONS  same, but the breakout must hold outside the range at both the 10:00 and
           10:15 15-min closes, and no new entries after 10:30.
"""
import argparse, csv, datetime as dt, json, os, ssl, time, urllib.error, urllib.parse, urllib.request
from collections import Counter, defaultdict

DATA = "https://data.alpaca.markets"
TRADE = "https://paper-api.alpaca.markets"
TICKERS = ["SPY", "QQQ", "IWM"]
MIN_PREMIUM, MAX_PREMIUM = 0.10, 2.00   # premium plus slippage, per share
OTM_STEPS = 2                            # step at most two strikes out of the money
MAX_RANGE_PCT = 3.0                      # skip opening ranges wider than this
SLIP = 0.02                              # per side
MAX_TRADES, DAILY_LOSS_CAP = 2, 50.0

_ca = "/root/.ccr/ca-bundle.crt"
CTX = ssl.create_default_context(cafile=_ca if os.path.exists(_ca) else None)
_cache = {}


def get(base, path, **q):
    url = base + path + "?" + urllib.parse.urlencode(q)
    if url in _cache:
        return _cache[url]
    req = urllib.request.Request(url, headers={
        "APCA-API-KEY-ID": os.environ["ALPACA_API_KEY"],
        "APCA-API-SECRET-KEY": os.environ["ALPACA_SECRET_KEY"]})
    for attempt in range(8):
        try:
            with urllib.request.urlopen(req, context=CTX, timeout=60) as r:
                _cache[url] = json.load(r)
            return _cache[url]
        except urllib.error.HTTPError as e:
            if e.code != 429 or attempt == 7:
                raise
            time.sleep(min(60, 5 * 2 ** attempt))  # free data plan: about 200 requests a minute


def paged(base, path, key, **q):
    out, tok = None, None
    while True:
        if tok:
            q["page_token"] = tok
        r = get(base, path, **q)
        v = r.get(key) or ([] if key != "bars" or "symbols" not in q else {})
        if isinstance(v, dict):
            out = out or {}
            for k, b in v.items():
                out.setdefault(k, []).extend(b)
        else:
            out = (out or []) + v
        tok = r.get("next_page_token")
        if not tok:
            return out


def offset(day):  # ET offset from UTC: -4 before Nov 1 2026 (DST end), -5 after
    return 4 if day < "2026-11-01" else 5


def utc(day, hhmm):
    h, m = map(int, hhmm.split(":"))
    return f"{day}T{h + offset(day):02d}:{m:02d}:00Z"


def et(ts):
    t = dt.datetime.fromisoformat(ts.replace("Z", "+00:00"))
    return (t - dt.timedelta(hours=offset(t.strftime("%Y-%m-%d")))).strftime("%H:%M")


def add_min(hhmm, m):
    t = int(hhmm[:2]) * 60 + int(hhmm[3:]) + m
    return f"{t // 60:02d}:{t % 60:02d}"


def ema(vals, n=9):
    k, e, out = 2 / (n + 1), None, []
    for v in vals:
        e = v if e is None else v * k + e * (1 - k)
        out.append(e)
    return out


def stock_bars(sym, day, tf, close):
    return paged(DATA, f"/v2/stocks/{sym}/bars", "bars", timeframe=tf, start=utc(day, "09:30"),
                 end=utc(day, add_min(close, -1)), limit=10000, feed="sip", adjustment="raw")


def option_bars(symbols, day, start, close):
    return paged(DATA, "/v1beta1/options/bars", "bars", symbols=",".join(symbols),
                 timeframe="1Min", start=utc(day, start), end=utc(day, add_min(close, -1)),
                 limit=10000)


def contracts(sym, day, typ):
    return paged(TRADE, "/v2/options/contracts", "option_contracts", underlying_symbols=sym,
                 expiration_date=day, type=typ, status="inactive", limit=1000)


def signals(sym, day, close, variant):
    b15 = stock_bars(sym, day, "15Min", close)
    if not b15 or et(b15[0]["t"]) != "09:30":
        return []
    hi, lo = b15[0]["h"], b15[0]["l"]
    if (hi - lo) / lo * 100 > MAX_RANGE_PCT:
        return []
    c15 = {et(b["t"]): b["c"] for b in b15}
    b3 = stock_bars(sym, day, "3Min", close)
    e9 = ema([b["c"] for b in b3])
    last_entry = "10:30" if variant == "LESSONS" else "15:00"
    out = []
    for i, b in enumerate(b3):
        if et(b["t"]) < "09:45":
            continue
        t = add_min(et(b["t"]), 3)
        if t > last_entry:
            break
        side = ("call" if b["c"] > hi and b["c"] > e9[i] else
                "put" if b["c"] < lo and b["c"] < e9[i] else None)
        if not side:
            continue
        if variant == "LESSONS":
            outside = (lambda c: c > hi) if side == "call" else (lambda c: c < lo)
            if t < "10:15" or not all(k in c15 and outside(c15[k]) for k in ("09:45", "10:00")):
                continue
        out.append(dict(sym=sym, side=side, hi=hi, lo=lo, bar=i, b3=b3, e9=e9, time=t,
                        price=b["c"]))
    return out


def pick(sig, day, close):
    cs = contracts(sig["sym"], day, sig["side"])
    if not cs:
        return None, "no 0DTE contracts"
    strikes = sorted({float(c["strike_price"]) for c in cs})
    atm = min(strikes, key=lambda s: abs(s - sig["price"]))
    i = strikes.index(atm)
    step = 1 if sig["side"] == "call" else -1
    ladder = [strikes[i + step * k] for k in range(OTM_STEPS + 1) if 0 <= i + step * k < len(strikes)]
    by_strike = {float(c["strike_price"]): c["symbol"] for c in cs}
    bars = option_bars([by_strike[s] for s in ladder], day, sig["time"], close)
    for s in ladder:
        bb = bars.get(by_strike[s], [])
        if not bb or et(bb[0]["t"]) > add_min(sig["time"], 2):
            continue
        entry = round(bb[0]["o"] + SLIP, 2)
        if entry > MAX_PREMIUM:
            continue
        if entry < MIN_PREMIUM:
            return None, "premium under $0.10"
        return (s, bb, entry), None
    return None, "no strike within $2.00"


def simulate(sig, bb, entry, close):
    target, stop = round(entry * 1.40, 2), entry * 0.75
    b3, e9, hi, lo, side = sig["b3"], sig["e9"], sig["hi"], sig["lo"], sig["side"]
    checks = {}
    for i in range(sig["bar"] + 1, len(b3)):
        ct, c = add_min(et(b3[i]["t"]), 3), b3[i]["c"]
        inside = c < hi if side == "call" else c > lo
        through = c < e9[i] if side == "call" else c > e9[i]
        if inside:
            checks.setdefault(ct, "Fakeout")
        elif through:
            checks.setdefault(ct, "EMA9")
    flat = add_min(close, -5)
    for x in bb:
        t = et(x["t"])
        if t >= flat:
            return x["o"] - SLIP, t, "Time"
        if t in checks:
            return x["o"] - SLIP, t, checks[t]
        if x["h"] >= target:
            return target, t, "Profit +40%"
        if x["c"] <= stop:
            return x["c"] - SLIP, t, "Stop -25%"
    return bb[-1]["c"] - SLIP, et(bb[-1]["t"]), "Last price"


def run(variant, days, cash0):
    cash, trades, skipped = cash0, [], Counter()
    for day, close in days:
        sigs = sorted((s for sym in TICKERS for s in signals(sym, day, close, variant)),
                      key=lambda s: s["time"])
        busy, day_pl, n, used = "00:00", 0.0, 0, set()
        for sig in sigs:
            if n >= MAX_TRADES or day_pl <= -DAILY_LOSS_CAP:
                break
            key = (sig["sym"], sig["side"])
            if key in used or sig["time"] < busy:
                continue
            used.add(key)
            best, why = pick(sig, day, close)
            if not best:
                skipped[why] += 1
                continue
            strike, bb, entry = best
            if entry * 100 > cash:
                skipped["not enough cash"] += 1
                continue
            px, ext, rule = simulate(sig, bb, entry, close)
            px = round(max(px, 0), 2)
            pl = round((px - entry) * 100, 2)
            cash, day_pl, n, busy = cash + pl, day_pl + pl, n + 1, ext
            trades.append(dict(variant=variant, date=day, entry_time=sig["time"],
                               ticker=sig["sym"], contract=f"{strike:g} {sig['side']}",
                               entry=entry, exit=px, exit_time=ext, exit_rule=rule, pl=pl,
                               cash_after=round(cash, 2)))
    return trades, skipped, cash


def summary(variant, trades, skipped, cash0, cash):
    wins = [t["pl"] for t in trades if t["pl"] > 0]
    losses = [t["pl"] for t in trades if t["pl"] <= 0]
    peak, dd, eq = cash0, 0.0, cash0
    for t in trades:
        eq = t["cash_after"]
        peak = max(peak, eq)
        dd = max(dd, peak - eq)
    weeks = defaultdict(float)
    for t in trades:
        d = dt.date.fromisoformat(t["date"])
        weeks[(d - dt.timedelta(days=d.weekday())).isoformat()] += t["pl"]
    return dict(variant=variant, trades=len(trades),
                win_rate=round(100 * len(wins) / len(trades), 1) if trades else 0,
                total_pl=round(cash - cash0, 2), end_cash=round(cash, 2),
                max_drawdown=round(dd, 2),
                avg_win=round(sum(wins) / len(wins), 2) if wins else 0,
                avg_loss=round(sum(losses) / len(losses), 2) if losses else 0,
                exits=dict(Counter(t["exit_rule"] for t in trades)),
                skipped=dict(skipped), weekly_pl={k: round(v, 2) for k, v in sorted(weeks.items())})


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("start")
    ap.add_argument("end")
    ap.add_argument("--cash", type=float, default=250.0)
    ap.add_argument("--out", default=".")
    a = ap.parse_args()
    cal = get(TRADE, "/v2/calendar", start=a.start, end=a.end)
    days = [(d["date"], d["close"]) for d in cal]
    all_trades, out = [], {}
    for v in ("PLAIN", "LESSONS"):
        trades, skipped, cash = run(v, days, a.cash)
        all_trades += trades
        out[v] = summary(v, trades, skipped, a.cash, cash)
    os.makedirs(a.out, exist_ok=True)
    tag = f"{a.start}_to_{a.end}"
    with open(os.path.join(a.out, f"trades_{tag}.csv"), "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(all_trades[0]) if all_trades else ["variant"])
        w.writeheader()
        w.writerows(all_trades)
    with open(os.path.join(a.out, f"summary_{tag}.json"), "w") as f:
        json.dump(out, f, indent=1)
    print(json.dumps(out, indent=1))


if __name__ == "__main__":
    main()
