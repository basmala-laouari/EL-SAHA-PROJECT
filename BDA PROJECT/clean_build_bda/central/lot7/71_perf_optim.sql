-- ============================================================================
-- 71_perf_optim.sql  (SITE_CENTRAL, ELSAHA_ADMIN)
-- Lot 7 — Optimization roadmap (documented as future capability, NOT executed)
-- ============================================================================
-- These optimizations would improve latency on a production-scale dataset
-- (100,000+ rows across 5+ sites). On the current 450-row test dataset they
-- yield limited absolute gains but would still change the plans from
-- TABLE ACCESS FULL to INDEX RANGE SCAN.
--
-- To enable them uncomment and run this script on CENTRAL as ELSAHA_ADMIN.
-- To roll back drop the 3 _OPT indexes and re-gather stats.
-- ============================================================================

SET SERVEROUTPUT ON
SET TIMING ON

PROMPT ============================================================
PROMPT OPTIMIZATION 1 — Index for Q1 (patients by age)
PROMPT ============================================================
BEGIN
  EXECUTE IMMEDIATE 'DROP INDEX IDX_PATIENT_DN_OPT';
EXCEPTION WHEN OTHERS THEN NULL;
END;

CREATE INDEX IDX_PATIENT_DN_OPT ON PATIENT(DATE_NAISSANCE);

PROMPT Justification Q1 filters by age (derived from DATE_NAISSANCE).
PROMPT The index converts the TABLE ACCESS FULL into INDEX RANGE SCAN.
PROMPT Expected gain ~2× on 50 rows; 10–100× on 100k+ rows.

PROMPT ============================================================
PROMPT OPTIMIZATION 2 — Index for Q4 (revenue by date range)
PROMPT ============================================================
BEGIN
  EXECUTE IMMEDIATE 'DROP INDEX IDX_FACTURE_DATE_OPT';
EXCEPTION WHEN OTHERS THEN NULL;
END;

CREATE INDEX IDX_FACTURE_DATE_OPT ON FACTURE(DATE_FACTURE);

PROMPT Justification Q4 and any future date-filtered revenue query
PROMPT would use this index for range scans.

PROMPT ============================================================
PROMPT OPTIMIZATION 3 — Composite index for filtered patient queries
PROMPT ============================================================
BEGIN
  EXECUTE IMMEDIATE 'DROP INDEX IDX_PATIENT_VILLE_DN_OPT';
EXCEPTION WHEN OTHERS THEN NULL;
END;

CREATE INDEX IDX_PATIENT_VILLE_DN_OPT ON PATIENT(VILLE, DATE_NAISSANCE);

PROMPT Justification future queries filtering by city + age range
PROMPT (e.g. Oran patients over 60) benefit from the composite index.

PROMPT ============================================================
PROMPT OPTIMIZATION 4 — Statistics refresh
PROMPT ============================================================
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'PATIENT');
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'FACTURE');
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'MEDECIN');
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'SERVICE');
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'CLINIQUE');

PROMPT Justification fresh statistics let the cost-based optimizer
PROMPT choose better plans after data growth or index creation.

PROMPT ============================================================
PROMPT OPTIMIZATION 5 — DRIVING_SITE hint for Q3Q4
PROMPT (see 33_distributed_queries.sql for the hint applied to Q1)
PROMPT ============================================================
PROMPT The DRIVING_SITE(c) hint forces the join and aggregation to
PROMPT execute on SOINS, avoiding the NESTED LOOPS + REMOTE per-row
PROMPT plan observed for Q4. This is the most impactful optimization
PROMPT for Q4 (potential 5–10× speedup on the current dataset).

PROMPT ============================================================
PROMPT OPTIMIZATION 6 — Materialized view of CONSULTATION on CENTRAL
PROMPT (documented as future work, requires reverse LINK_SOINS - CENTRAL)
PROMPT ============================================================
PROMPT A materialized view of CONSULTATION on CENTRAL, refreshed every
PROMPT hour, would eliminate most of the network traffic for Q3-Q5.
PROMPT Trade-off refresh latency (stale data up to 1 hour).
PROMPT Out of scope for this project; documented in §6.7 and §7.10.

PROMPT ============================================================
PROMPT 71_perf_optim.sql — COMPLETE
PROMPT (Not executed on the current dataset — see §7.9.)
PROMPT ============================================================