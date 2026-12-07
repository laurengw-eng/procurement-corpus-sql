#!/usr/bin/env python3
"""Run every query in sql/ against data/corpus.duckdb, print the results,
and check the numbers the published study quotes."""
import glob, os, sys
import duckdb
HERE = os.path.dirname(os.path.abspath(__file__))
con = duckdb.connect(os.path.join(HERE, "data", "corpus.duckdb"))
results = {}
for f in sorted(glob.glob(os.path.join(HERE, "sql", "*.sql"))):
    name = os.path.basename(f)[:-4]
    sql = open(f).read()
    rel = con.sql(sql)
    if rel is None:
        print(f"\n== {name}: view created"); continue
    df = rel.df(); results[name] = df
    print(f"\n== {name}"); print(df.to_string(index=False, max_colwidth=48))
h = results["01_headline_counts"].iloc[0]
checks = {  # what the published page says
    "threads_captured": 700, "threads_read_in_full": 319, "comments_captured": 15622,
    "subreddits": 17, "problems": 354,
}
bad = [(k, int(h[k]), v) for k, v in checks.items() if int(h[k]) != v]
print("\nPUBLISHED-FIGURE CHECK:", "all match" if not bad else bad)


def export(path):
    """Write each query's SQL and result as JSON for the portfolio's /study/data page."""
    import json, math
    out = []
    for f in sorted(glob.glob(os.path.join(HERE, "sql", "*.sql"))):
        name = os.path.basename(f)[:-4]
        sql = open(f).read()
        lines = sql.splitlines()
        title = lines[0].lstrip("- ").split("·", 1)[-1].strip()
        notes = " ".join(l.lstrip("- ").strip() for l in lines[1:] if l.startswith("--"))
        body = "\n".join(l for l in lines if not l.startswith("--")).strip()
        item = {"id": name, "title": title, "notes": notes, "sql": body}
        if name in results:
            df = results[name]
            item["columns"] = list(df.columns)
            item["rows"] = [[(None if (isinstance(v, float) and math.isnan(v)) else (v.item() if hasattr(v, "item") else v))
                             for v in row] for row in df.itertuples(index=False)]
        out.append(item)
    json.dump({"generated": __import__("datetime").date.today().isoformat(), "queries": out}, open(path, "w"), indent=1, default=str)
    print("exported", len(out), "queries to", path)


if len(sys.argv) > 2 and sys.argv[1] == "--export":
    export(sys.argv[2])

sys.exit(1 if bad else 0)
