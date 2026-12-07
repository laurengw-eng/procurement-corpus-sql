-- 04 · The study's clusters, rolled up from themes with GROUPING SETS.
-- Distinct people are recounted at every level (they are not additive across themes).
WITH cluster_map(theme, cluster) AS (
    VALUES ('pricing', 'Arithmetic of being small'), ('MOQ & volume', 'Arithmetic of being small'),
           ('payment terms', 'Arithmetic of being small'),
           ('shortage & obsolescence', 'Availability'), ('lead times', 'Availability'), ('allocation', 'Availability'),
           ('finding where to source', 'Finding'),
           ('counterfeit & quality', 'Trust'), ('supplier trust & qualification', 'Trust'), ('single-source risk', 'Trust'),
           ('engineer time', 'One person, four jobs')
),
fh AS (
    SELECT coalesce(c.cluster, 'Everything else') AS cluster, p.theme, pp.author_id
    FROM person_problem pp
    JOIN problems p USING (problem_id)
    LEFT JOIN cluster_map c USING (theme)
    WHERE pp.has_it
)
SELECT
    CASE WHEN grouping(cluster) = 1 THEN 'ALL' ELSE cluster END AS cluster,
    CASE WHEN grouping(theme) = 1 THEN '(all themes)' ELSE theme END AS theme,
    count(*)                  AS first_hand_mentions,
    count(DISTINCT author_id) AS first_hand_people
FROM fh
GROUP BY GROUPING SETS ((cluster, theme), (cluster), ())
ORDER BY grouping(cluster), cluster, grouping(theme) DESC, first_hand_mentions DESC;
