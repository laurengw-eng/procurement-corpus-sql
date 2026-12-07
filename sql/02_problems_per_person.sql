-- 02 · How many problems each person is counted for (the "people-mentions are not people" caveat).
WITH per_person AS (
    SELECT author_id,
           count(*)                         AS problems_joined,
           count(*) FILTER (WHERE has_it)   AS problems_first_hand
    FROM person_problem
    GROUP BY author_id
)
SELECT least(problems_joined, 6)                       AS problems_joined_bucket,   -- 6 = six or more
       count(*)                                        AS people,
       sum(count(*)) OVER (ORDER BY least(problems_joined, 6)) AS cumulative_people,
       round(100.0 * count(*) / sum(count(*)) OVER (), 1)       AS pct_of_people
FROM per_person
GROUP BY 1
ORDER BY 1;
