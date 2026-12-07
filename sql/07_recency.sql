-- 07 · Recency: does the share of first-hand pain depend on when the thread was posted?
-- The crawl searched recent posts first, so 2025-26 dominate; this shows whether that skews the mix.
WITH thread_year AS (
    SELECT thread_id,
           CASE WHEN year(posted_at) <= 2020 THEN '2010-2020'
                WHEN year(posted_at) <= 2022 THEN '2021-2022 (chip shortage)'
                WHEN year(posted_at) <= 2024 THEN '2023-2024'
                ELSE '2025-2026' END AS period
    FROM threads
    WHERE analysed AND posted_at IS NOT NULL
),
labelled AS (
    SELECT ty.period, p.theme, m.label
    FROM mentions m
    JOIN thread_year ty USING (thread_id)
    JOIN problems p USING (problem_id)
    WHERE NOT m.is_deleted_account
),
threads_per_period AS (
    SELECT period, count(*) AS threads_read FROM thread_year GROUP BY period
)
SELECT l.period,
       tp.threads_read,
       count(*)                                                           AS mentions,
       count(*) FILTER (WHERE l.label = 'has_it')                         AS first_hand,
       round(100.0 * count(*) FILTER (WHERE l.label = 'has_it') / count(*), 1) AS first_hand_pct,
       round(100.0 * count(*) FILTER (WHERE l.label = 'has_it' AND l.theme IN ('shortage & obsolescence','lead times','allocation'))
             / nullif(count(*) FILTER (WHERE l.label = 'has_it'), 0), 1)  AS availability_share,
       round(100.0 * count(*) FILTER (WHERE l.label = 'has_it' AND l.theme IN ('pricing','MOQ & volume','payment terms'))
             / nullif(count(*) FILTER (WHERE l.label = 'has_it'), 0), 1)  AS small_buyer_share
FROM labelled l
JOIN threads_per_period tp USING (period)
GROUP BY l.period, tp.threads_read
ORDER BY l.period;
