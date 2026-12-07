-- 05 · Top problems by first-hand people, with how concentrated each is in one thread.
-- Window functions: share of a problem's people who came from its single biggest thread,
-- and the problem's rank inside its own theme (which exposes label fragmentation, e.g. MOQ).
WITH per_thread AS (
    SELECT problem_id, thread_id, count(DISTINCT author_id) AS people_in_thread
    FROM mentions
    WHERE NOT is_deleted_account
    GROUP BY problem_id, thread_id
),
concentration AS (
    SELECT problem_id,
           count(*)                                                    AS threads,
           max(people_in_thread)                                       AS biggest_thread_people,
           round(max(people_in_thread) * 1.0 / sum(people_in_thread), 2) AS biggest_thread_share
    FROM per_thread
    GROUP BY problem_id
),
scored AS (
    SELECT p.problem_id, p.label, p.theme, p.severity,
           count(*)                       AS people_joined_in,
           count(*) FILTER (WHERE has_it) AS first_hand,
           count(*) FILTER (WHERE solved) AS said_solved
    FROM person_problem pp
    JOIN problems p USING (problem_id)
    GROUP BY p.problem_id, p.label, p.theme, p.severity
)
SELECT
    row_number() OVER (ORDER BY s.first_hand DESC, s.people_joined_in DESC) AS overall_rank,
    s.label, s.theme, s.first_hand, s.people_joined_in, s.said_solved,
    round(100.0 * s.first_hand / s.people_joined_in) AS first_hand_pct,
    c.threads, c.biggest_thread_share,
    c.threads = 1                                     AS single_thread,
    dense_rank() OVER (PARTITION BY s.theme ORDER BY s.first_hand DESC) AS rank_in_theme,
    count(*) OVER (PARTITION BY s.theme)              AS problems_in_theme
FROM scored s
JOIN concentration c USING (problem_id)
ORDER BY overall_rank
LIMIT 25;
