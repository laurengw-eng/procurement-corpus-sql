#!/usr/bin/env python3
"""Build corpus.duckdb from the raw Reddit procurement corpus.

Tables
  threads   one row per captured thread (700)
  comments  one row per captured comment (author pseudonymised)
  problems  one row per synthesised problem (354)
  mentions  one row per person x problem x thread the agents counted (1,995),
            with the 28 Nov first-hand label for that person's own words

Usernames never leave this script: every author becomes author_id, a salted hash.
The salt lives in .salt (not published), so ids are stable between rebuilds but
cannot be reversed or joined to Reddit.
"""
import datetime, glob, hashlib, json, os, secrets
import duckdb

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.environ.get("CORPUS_RAW_DIR", "../reddit-procurement/raw")
DB = os.path.join(HERE, "data", "corpus.duckdb")

salt_path = os.path.join(HERE, ".salt")
if not os.path.exists(salt_path):
    open(salt_path, "w").write(secrets.token_hex(16))
SALT = open(salt_path).read().strip()


def pid(username):
    u = (username or "").strip().lower()
    if not u or u == "[deleted]":
        return None  # deleted accounts are not one person
    return hashlib.sha256((SALT + u).encode()).hexdigest()[:12]


def ts(v):
    if v in (None, ""):
        return None
    try:
        return datetime.datetime.utcfromtimestamp(int(v))
    except (TypeError, ValueError):
        try:
            return datetime.datetime.fromisoformat(str(v).replace("+0000", "+00:00")).replace(tzinfo=None)
        except ValueError:
            return None


analysed = set(json.load(open(os.path.join(RAW, "analysed_ids.json"))))

# threads + comments: archive_threads.jsonl is the full 700; keep the richest copy of each
best = {}
for fp in [os.path.join(RAW, "archive_threads.jsonl"), os.path.join(RAW, "threads.jsonl")] + sorted(glob.glob(os.path.join(RAW, "archive_threads_w*.jsonl"))):
    for line in open(fp):
        r = json.loads(line)
        if r["id"] not in best or len(r.get("comments") or []) > len(best[r["id"]].get("comments") or []):
            best[r["id"]] = r
index = {t["id"]: t for t in json.load(open(os.path.join(RAW, "threads_index.json")))}

threads, comments = [], []
for tid, r in best.items():
    if tid not in index:
        continue  # only the 700 in the study
    url = r.get("url") or ""
    if not url.startswith("http"):
        url = "https://www.reddit.com" + url
    threads.append((tid, r.get("sub"), r.get("title"), url, ts(r.get("created")),
                    int(r.get("score") or 0), int(index[tid].get("n_comments") or 0), tid in analysed,
                    pid(r.get("author"))))
    seen = set()
    for i, c in enumerate(r.get("comments") or []):
        key = c.get("p") or f"{tid}:{i}"
        if key in seen:
            continue
        seen.add(key)
        comments.append((key, tid, pid(c.get("a")), int(c.get("d") or 0), int(c.get("s") or 0),
                         len(c.get("t") or "")))

pains = json.load(open(os.path.join(RAW, "pain_points.json")))
problems = [(i + 1, p["pain_point"], p["theme"], p["severity"], p.get("buyer_fit") or "other") for i, p in enumerate(pains)]
label_of = {}
for o in json.load(open(os.path.join(RAW, "first_hand_labels.json"))):
    label_of[(o["pain"], o["who"].strip().lower(), o["thread_id"])] = o["label"]

mentions, seen = [], set()
for i, p in enumerate(pains):
    for m in p["mentions"]:
        who = (m.get("who") or "").strip().lower()
        key = (i + 1, who, m.get("thread_id"))
        if key in seen:
            continue
        seen.add(key)
        mentions.append((i + 1, pid(who), who == "[deleted]", m.get("thread_id"),
                         label_of.get((p["pain_point"], who, m.get("thread_id")), "unlabelled")))

os.makedirs(os.path.dirname(DB), exist_ok=True)
if os.path.exists(DB):
    os.remove(DB)
con = duckdb.connect(DB)
con.execute("""CREATE TABLE threads (thread_id VARCHAR PRIMARY KEY, subreddit VARCHAR, title VARCHAR, url VARCHAR,
               posted_at TIMESTAMP, score INTEGER, n_comments INTEGER, analysed BOOLEAN, op_author_id VARCHAR)""")
con.execute("""CREATE TABLE comments (comment_id VARCHAR PRIMARY KEY, thread_id VARCHAR REFERENCES threads(thread_id),
               author_id VARCHAR, depth INTEGER, score INTEGER, body_chars INTEGER)""")
con.execute("""CREATE TABLE problems (problem_id INTEGER PRIMARY KEY, label VARCHAR, theme VARCHAR,
               severity VARCHAR, buyer_fit VARCHAR)""")
con.execute("""CREATE TABLE mentions (problem_id INTEGER REFERENCES problems(problem_id), author_id VARCHAR,
               is_deleted_account BOOLEAN, thread_id VARCHAR REFERENCES threads(thread_id), label VARCHAR)""")
con.executemany("INSERT INTO threads VALUES (?,?,?,?,?,?,?,?,?)", threads)
con.executemany("INSERT INTO comments VALUES (?,?,?,?,?,?)", comments)
con.executemany("INSERT INTO problems VALUES (?,?,?,?,?)", problems)
con.executemany("INSERT INTO mentions VALUES (?,?,?,?,?)", mentions)
for t in ("threads", "comments", "problems", "mentions"):
    print(t, con.execute(f"SELECT count(*) FROM {t}").fetchone()[0])
con.close()
