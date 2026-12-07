# Procurement corpus in SQL

The Reddit procurement study (700 threads, 15,622 comments, 354 problems) rebuilt as a relational dataset, so every count in the published study comes from a query anyone can rerun.

- Published study: https://laurenwilliams.vercel.app/study
- Queries and results: https://laurenwilliams.vercel.app/study/data (generated from this folder)

## Run it

```bash
pip3 install --user duckdb pandas
python3 build_db.py                 # raw corpus -> data/corpus.duckdb
python3 run.py                      # run every query, check the published figures
python3 run.py --export ../path/to/personal_website/data/study-sql.json
```

`build_db.py` reads the raw corpus from the original workspace (`reddit-procurement/raw/`). It needs `threads_index.json`, `archive_threads*.jsonl`, `threads.jsonl`, `analysed_ids.json`, `pain_points.json` and `first_hand_labels.json`.

## Data model

| table | rows | grain |
|---|---|---|
| `threads` | 700 | one Reddit thread: subreddit, posted_at, score, n_comments, analysed (read in full or not) |
| `comments` | 15,622 | one comment: thread, author_id, depth, score, length (no text) |
| `problems` | 354 | one problem the reading agents synthesised: label, theme, severity, buyer_fit |
| `mentions` | 1,995 | one person × problem × thread the agents counted, with the 28 Nov first-hand label: `has_it`, `advice`, `solved`, `vendor`, `dismisses`, `unrelated` |

`person_problem` (in `sql/00_people.sql`) collapses `mentions` to one row per person per problem. Every count builds on that view.

## Counting rules

1. **People, not comments.** The unit is a Reddit account. Someone counted on one problem in two threads is one person-problem pair.
2. **First-hand if any of their words says so.** A person "has" a problem if at least one of their comments in that problem's threads was labelled `has_it`.
3. **Deleted accounts are excluded.** `[deleted]` is many people, not one.
4. **Distinct people don't add across themes.** Cluster totals are recounted with `GROUPING SETS`, never summed.

## Privacy

Usernames never enter the database. Each one becomes a 12-character salted SHA-256 (`author_id`), with the salt kept in `.salt`, which is never published. Comment text isn't stored. The public page only shows aggregates.

## Queries

| file | answers | SQL features |
|---|---|---|
| 00_people | base view: one row per person per problem | `bool_or`, `GROUP BY` |
| 01_headline_counts | the study's headline numbers | scalar subqueries, `COUNT(DISTINCT)`, `FILTER` |
| 02_problems_per_person | how many problems each person is counted for | CTE, cumulative `SUM() OVER (ORDER BY)`, share of total |
| 03_themes | themes: everyone who joined in vs first-hand, and spread across threads | joins, `FILTER`, `RANK() OVER`, window share |
| 04_clusters_rollup | clusters and grand total in one pass | `VALUES` mapping table, `GROUPING SETS`, `grouping()` |
| 05_top_problems_concentration | top 25 problems and how much each rests on one thread | multi-CTE, `ROW_NUMBER`, `DENSE_RANK() OVER (PARTITION BY)`, `COUNT(*) OVER (PARTITION BY)` |
| 06_theme_cooccurrence | which problems the same person has together (lift) | self-join, `CROSS JOIN`, lift |
| 07_recency | whether the findings depend on when threads were posted | `CASE` bucketing, conditional shares |

## What the rebuild changed

- People-mentions: 1,990 → **1,977**. First-hand: 671 → **665**. Distinct people: 1,295 → **1,294**. The earlier figures summed per-problem counts, which counted `[deleted]` as a person on 13 problems and counted someone twice when they raised one problem in two threads. 442 people with a first-hand problem is unchanged.
- **Robustness check:** the small-buyer cluster (price, minimums, terms) is 19–31% of first-hand pain in every period from 2010 to 2026. Availability pain was 32% in the 2021–22 chip shortage and about 13% since. The main finding isn't an artefact of the crawl favouring recent threads.
- **Lead, not a finding:** people with an MOQ problem are about twice as likely as average to also have a supplier-trust problem (lift 2.0, six people).

## Limits

The first-hand labels come from a language model reading each person's own words against a fixed rubric (`first_hand_brief.md` in the workspace), with hand spot checks. Treat them like a single coder's labels: there's no second coder, so there's no inter-rater agreement figure yet.
