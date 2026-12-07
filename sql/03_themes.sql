-- 03 · Themes: everyone who joined in vs people with it first-hand, and how widely it spreads.
-- Uses a window over the whole result for each theme's share, and RANK for the ordering.
WITH theme_pairs AS (
    SELECT p.theme, pp.author_id, pp.has_it
    FROM person_problem pp
    JOIN problems p USING (problem_id)
),
theme_threads AS (
    SELECT p.theme, count(DISTINCT m.thread_id) AS threads_with_first_hand
    FROM mentions m
    JOIN problems p USING (problem_id)
    WHERE m.label = 'has_it' AND NOT m.is_deleted_account
    GROUP BY p.theme
)
SELECT
    t.theme,
    count(*)                                              AS people_mentions,
    count(*) FILTER (WHERE t.has_it)                      AS first_hand_mentions,
    count(DISTINCT t.author_id) FILTER (WHERE t.has_it)   AS first_hand_people,
    tt.threads_with_first_hand,
    round(100.0 * count(*) FILTER (WHERE t.has_it)
          / sum(count(*) FILTER (WHERE t.has_it)) OVER (), 1) AS pct_of_first_hand,
    rank() OVER (ORDER BY count(*) FILTER (WHERE t.has_it) DESC) AS first_hand_rank,
    rank() OVER (ORDER BY count(*) DESC)                  AS engaged_rank
FROM theme_pairs t
LEFT JOIN theme_threads tt USING (theme)
GROUP BY t.theme, tt.threads_with_first_hand
ORDER BY first_hand_mentions DESC, people_mentions DESC;
