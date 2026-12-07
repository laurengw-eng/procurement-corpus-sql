-- 01 · The headline counts in the study.
-- people-mentions = distinct (person, problem) pairs; first-hand = those whose own words show they have it.
SELECT
    (SELECT count(*) FROM threads)                                   AS threads_captured,
    (SELECT count(*) FROM threads WHERE analysed)                    AS threads_read_in_full,
    (SELECT count(*) FROM comments)                                  AS comments_captured,
    (SELECT count(DISTINCT subreddit) FROM threads)                  AS subreddits,
    (SELECT count(*) FROM problems)                                  AS problems,
    (SELECT count(*) FROM mentions)                                  AS raw_mention_rows,
    count(*)                                                         AS people_mentions,
    count(*) FILTER (WHERE has_it)                                   AS first_hand_mentions,
    round(100.0 * count(*) FILTER (WHERE has_it) / count(*), 1)      AS first_hand_pct,
    count(DISTINCT author_id)                                        AS distinct_people,
    count(DISTINCT author_id) FILTER (WHERE has_it)                  AS distinct_people_first_hand
FROM person_problem;
