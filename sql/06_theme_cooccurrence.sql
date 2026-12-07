-- 06 · Which problems travel together? Theme co-occurrence per first-hand person, with lift.
-- Self-join on person; lift > 1 means people with theme A are more likely than average to also have theme B.
WITH person_theme AS (
    SELECT DISTINCT pp.author_id, p.theme
    FROM person_problem pp
    JOIN problems p USING (problem_id)
    WHERE pp.has_it
),
n AS (SELECT count(DISTINCT author_id) AS people FROM person_theme),
theme_size AS (
    SELECT theme, count(*) AS people FROM person_theme GROUP BY theme
),
pairs AS (
    SELECT a.theme AS theme_a, b.theme AS theme_b, count(*) AS people_with_both
    FROM person_theme a
    JOIN person_theme b ON a.author_id = b.author_id AND a.theme < b.theme
    GROUP BY a.theme, b.theme
)
SELECT pr.theme_a, pr.theme_b, pr.people_with_both,
       ta.people AS people_a, tb.people AS people_b,
       round(pr.people_with_both * n.people * 1.0 / (ta.people * tb.people), 2) AS lift
FROM pairs pr
JOIN theme_size ta ON ta.theme = pr.theme_a
JOIN theme_size tb ON tb.theme = pr.theme_b
CROSS JOIN n
WHERE pr.people_with_both >= 3          -- ignore pairs resting on one or two people
ORDER BY pr.people_with_both DESC, lift DESC
LIMIT 20;
