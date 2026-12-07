-- 00 · One row per person: the base view every other count builds on.
-- A "person" is a Reddit account (pseudonymised). Deleted accounts are excluded
-- because "[deleted]" is many people, not one.
CREATE OR REPLACE VIEW person_problem AS
SELECT
    m.author_id,
    m.problem_id,
    -- a person can be counted in several threads for one problem; they are one
    -- person-problem pair, and they "have it" if any of their comments says so
    bool_or(m.label = 'has_it')  AS has_it,
    bool_or(m.label = 'solved')  AS solved,
    bool_or(m.label = 'advice')  AS advice,
    count(DISTINCT m.thread_id)  AS threads
FROM mentions m
WHERE NOT m.is_deleted_account
GROUP BY m.author_id, m.problem_id;
