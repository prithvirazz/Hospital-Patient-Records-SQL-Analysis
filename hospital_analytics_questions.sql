-- Method 1: Basic Query
-- Method 2: Aggregate Query (plus additional metrics).
-- Method 3: Subquery / Derived Table.
-- Method 4: CTE.
-- Methods 1, 3 and 4 return the same core columns; Method 2 adds columns.
-- ============================================================================
USE hospital_db;

-- OBJECTIVE 1: ENCOUNTERS OVERVIEW

-- ============================================================================
-- Q01. How many total encounters occurred each year?
-- Count by encounter start year. Enhanced: unique patients and claim costs.
-- ============================================================================

-- Q01 | Method 1: Basic Query
SELECT YEAR(`START`) AS encounter_year,
       COUNT(*) AS total_encounters
FROM encounters
GROUP BY YEAR(`START`)
ORDER BY encounter_year;

-- Q01 | Method 2: Aggregate / Enhanced Query
SELECT YEAR(`START`) AS encounter_year,
       COUNT(*) AS total_encounters,
       COUNT(DISTINCT PATIENT) AS unique_patients,
       ROUND(SUM(TOTAL_CLAIM_COST), 2) AS total_claim_cost,
       ROUND(AVG(TOTAL_CLAIM_COST), 2) AS avg_claim_cost
FROM encounters
GROUP BY YEAR(`START`)
ORDER BY encounter_year;

-- Q01 | Method 3: Subquery / Derived Table
SELECT *
FROM (
    SELECT YEAR(`START`) AS encounter_year,
           COUNT(*) AS total_encounters
    FROM encounters
    GROUP BY YEAR(`START`)
) AS annual_summary
ORDER BY encounter_year;

-- Q01 | Method 4: CTE (Common Table Expression)
WITH annual_summary AS (
    SELECT YEAR(`START`) AS encounter_year,
           COUNT(*) AS total_encounters
    FROM encounters
    GROUP BY YEAR(`START`)
)
SELECT *
FROM annual_summary
ORDER BY encounter_year;

-- ============================================================================
-- Q02. For each year, what percentage of all encounters belonged to each encounter class?
-- Denominator = all encounters in the same year. A window SUM keeps the
-- direct query simple. Observed classes only. Enhanced: unique patients and
-- average claim cost per class/year.
-- ============================================================================

-- Q02 | Method 1: Basic Query
SELECT YEAR(`START`) AS encounter_year,
       ENCOUNTERCLASS AS encounter_class,
       COUNT(*) AS class_encounters,
       ROUND(100.0 * COUNT(*) /
             NULLIF(SUM(COUNT(*)) OVER (PARTITION BY YEAR(`START`)), 0), 2) AS percentage
FROM encounters
GROUP BY YEAR(`START`), ENCOUNTERCLASS
ORDER BY encounter_year, encounter_class;

-- Q02 | Method 2: Aggregate / Enhanced Query
SELECT YEAR(`START`) AS encounter_year,
       ENCOUNTERCLASS AS encounter_class,
       COUNT(*) AS class_encounters,
       ROUND(100.0 * COUNT(*) /
             NULLIF(SUM(COUNT(*)) OVER (PARTITION BY YEAR(`START`)), 0), 2) AS percentage,
       COUNT(DISTINCT PATIENT) AS unique_patients,
       ROUND(AVG(TOTAL_CLAIM_COST), 2) AS avg_claim_cost
FROM encounters
GROUP BY YEAR(`START`), ENCOUNTERCLASS
ORDER BY encounter_year, encounter_class;

-- Q02 | Method 3: Subquery / Derived Table
SELECT encounter_year,
       encounter_class,
       class_encounters,
       ROUND(100.0 * class_encounters /
             NULLIF(SUM(class_encounters) OVER (PARTITION BY encounter_year), 0), 2) AS percentage
FROM (
    SELECT YEAR(`START`) AS encounter_year,
           ENCOUNTERCLASS AS encounter_class,
           COUNT(*) AS class_encounters
    FROM encounters
    GROUP BY YEAR(`START`), ENCOUNTERCLASS
) AS class_summary
ORDER BY encounter_year, encounter_class;

-- Q02 | Method 4: CTE (Common Table Expression)
WITH class_summary AS (
    SELECT YEAR(`START`) AS encounter_year,
           ENCOUNTERCLASS AS encounter_class,
           COUNT(*) AS class_encounters
    FROM encounters
    GROUP BY YEAR(`START`), ENCOUNTERCLASS
)
SELECT encounter_year,
       encounter_class,
       class_encounters,
       ROUND(100.0 * class_encounters /
             NULLIF(SUM(class_encounters) OVER (PARTITION BY encounter_year), 0), 2) AS percentage
FROM class_summary
ORDER BY encounter_year, encounter_class;

-- ============================================================================
-- Q03. What percentage of encounters lasted more than 24 hours versus 24 hours or less?
-- Exactly 24 hours belongs to the at-most-24h group. Denominator = all
-- encounters. Enhanced: average and maximum encounter duration (hours).
-- ============================================================================

-- Q03 | Method 1: Basic Query
SELECT COUNT(*) AS total_encounters,
       COUNT(CASE WHEN `STOP` <= DATE_ADD(`START`, INTERVAL 24 HOUR) THEN 1 END) AS at_most_24h,
       COUNT(CASE WHEN `STOP` > DATE_ADD(`START`, INTERVAL 24 HOUR) THEN 1 END) AS over_24h,
       ROUND(100.0 * COUNT(CASE WHEN `STOP` <= DATE_ADD(`START`, INTERVAL 24 HOUR) THEN 1 END) /
             NULLIF(COUNT(*), 0), 2) AS pct_at_most_24h,
       ROUND(100.0 * COUNT(CASE WHEN `STOP` > DATE_ADD(`START`, INTERVAL 24 HOUR) THEN 1 END) /
             NULLIF(COUNT(*), 0), 2) AS pct_over_24h
FROM encounters;

-- Q03 | Method 2: Aggregate / Enhanced Query
SELECT COUNT(*) AS total_encounters,
       COUNT(CASE WHEN `STOP` <= DATE_ADD(`START`, INTERVAL 24 HOUR) THEN 1 END) AS at_most_24h,
       COUNT(CASE WHEN `STOP` > DATE_ADD(`START`, INTERVAL 24 HOUR) THEN 1 END) AS over_24h,
       ROUND(100.0 * COUNT(CASE WHEN `STOP` <= DATE_ADD(`START`, INTERVAL 24 HOUR) THEN 1 END) /
             NULLIF(COUNT(*), 0), 2) AS pct_at_most_24h,
       ROUND(100.0 * COUNT(CASE WHEN `STOP` > DATE_ADD(`START`, INTERVAL 24 HOUR) THEN 1 END) /
             NULLIF(COUNT(*), 0), 2) AS pct_over_24h,
       ROUND(AVG(TIMESTAMPDIFF(SECOND, `START`, `STOP`)) / 3600.0, 2) AS avg_duration_hours,
       ROUND(MAX(TIMESTAMPDIFF(SECOND, `START`, `STOP`)) / 3600.0, 2) AS max_duration_hours
FROM encounters;

-- Q03 | Method 3: Subquery / Derived Table
SELECT total_encounters,
       at_most_24h,
       over_24h,
       ROUND(100.0 * at_most_24h / NULLIF(total_encounters, 0), 2) AS pct_at_most_24h,
       ROUND(100.0 * over_24h / NULLIF(total_encounters, 0), 2) AS pct_over_24h
FROM (
    SELECT COUNT(*) AS total_encounters,
           COUNT(CASE WHEN `STOP` <= DATE_ADD(`START`, INTERVAL 24 HOUR) THEN 1 END) AS at_most_24h,
           COUNT(CASE WHEN `STOP` > DATE_ADD(`START`, INTERVAL 24 HOUR) THEN 1 END) AS over_24h
    FROM encounters
) AS duration_summary;

-- Q03 | Method 4: CTE (Common Table Expression)
WITH duration_summary AS (
    SELECT COUNT(*) AS total_encounters,
           COUNT(CASE WHEN `STOP` <= DATE_ADD(`START`, INTERVAL 24 HOUR) THEN 1 END) AS at_most_24h,
           COUNT(CASE WHEN `STOP` > DATE_ADD(`START`, INTERVAL 24 HOUR) THEN 1 END) AS over_24h
    FROM encounters
)
SELECT total_encounters,
       at_most_24h,
       over_24h,
       ROUND(100.0 * at_most_24h / NULLIF(total_encounters, 0), 2) AS pct_at_most_24h,
       ROUND(100.0 * over_24h / NULLIF(total_encounters, 0), 2) AS pct_over_24h
FROM duration_summary;

-- OBJECTIVE 2: COST & COVERAGE INSIGHTS

-- ============================================================================
-- Q04. How many encounters had zero payer coverage, and what percentage of total encounters does this represent?
-- Zero recorded coverage does not necessarily mean no insurance. Claim costs
-- are not actual patient payments. Enhanced: positive coverage count, total
-- and average claim costs for zero coverage encounters.
-- ============================================================================

-- Q04 | Method 1: Basic Query
SELECT COUNT(*) AS total_encounters,
       COUNT(CASE WHEN PAYER_COVERAGE = 0 THEN 1 END) AS zero_coverage_encounters,
       ROUND(100.0 * COUNT(CASE WHEN PAYER_COVERAGE = 0 THEN 1 END) /
             NULLIF(COUNT(*), 0), 2) AS zero_coverage_pct
FROM encounters;

-- Q04 | Method 2: Aggregate / Enhanced Query
SELECT COUNT(*) AS total_encounters,
       COUNT(CASE WHEN PAYER_COVERAGE = 0 THEN 1 END) AS zero_coverage_encounters,
       ROUND(100.0 * COUNT(CASE WHEN PAYER_COVERAGE = 0 THEN 1 END) /
             NULLIF(COUNT(*), 0), 2) AS zero_coverage_pct,
       COUNT(CASE WHEN PAYER_COVERAGE > 0 THEN 1 END) AS positive_coverage_encounters,
       ROUND(SUM(CASE WHEN PAYER_COVERAGE = 0 THEN TOTAL_CLAIM_COST ELSE 0 END), 2) AS zero_coverage_claim_cost,
       ROUND(AVG(CASE WHEN PAYER_COVERAGE = 0 THEN TOTAL_CLAIM_COST END), 2) AS avg_zero_coverage_claim_cost
FROM encounters;

-- Q04 | Method 3: Subquery / Derived Table
SELECT total_encounters,
       zero_coverage_encounters,
       ROUND(100.0 * zero_coverage_encounters / NULLIF(total_encounters, 0), 2) AS zero_coverage_pct
FROM (
    SELECT COUNT(*) AS total_encounters,
           COUNT(CASE WHEN PAYER_COVERAGE = 0 THEN 1 END) AS zero_coverage_encounters
    FROM encounters
) AS coverage_summary;

-- Q04 | Method 4: CTE (Common Table Expression)
WITH coverage_summary AS (
    SELECT COUNT(*) AS total_encounters,
           COUNT(CASE WHEN PAYER_COVERAGE = 0 THEN 1 END) AS zero_coverage_encounters
    FROM encounters
)
SELECT total_encounters,
       zero_coverage_encounters,
       ROUND(100.0 * zero_coverage_encounters / NULLIF(total_encounters, 0), 2) AS zero_coverage_pct
FROM coverage_summary;

-- ============================================================================
-- Q05. What are the top 10 most frequent procedures and the average base cost for each?
-- Rank by frequency, not cost. Use code and description to identify each
-- procedure and break ties consistently. Enhanced: total, minimum and maximum
-- base cost.
-- ============================================================================

-- Q05 | Method 1: Basic Query
SELECT CODE AS procedure_code,
       DESCRIPTION AS procedure_description,
       COUNT(*) AS procedure_count,
       ROUND(AVG(BASE_COST), 2) AS avg_base_cost
FROM procedures
GROUP BY CODE, DESCRIPTION
ORDER BY procedure_count DESC, procedure_code, procedure_description
LIMIT 10;

-- Q05 | Method 2: Aggregate / Enhanced Query
SELECT CODE AS procedure_code,
       DESCRIPTION AS procedure_description,
       COUNT(*) AS procedure_count,
       ROUND(AVG(BASE_COST), 2) AS avg_base_cost,
       ROUND(SUM(BASE_COST), 2) AS total_base_cost,
       ROUND(MIN(BASE_COST), 2) AS min_base_cost,
       ROUND(MAX(BASE_COST), 2) AS max_base_cost
FROM procedures
GROUP BY CODE, DESCRIPTION
ORDER BY procedure_count DESC, procedure_code, procedure_description
LIMIT 10;

-- Q05 | Method 3: Subquery / Derived Table

SELECT *
FROM (
    SELECT CODE AS procedure_code,
           DESCRIPTION AS procedure_description,
           COUNT(*) AS procedure_count,
           ROUND(AVG(BASE_COST), 2) AS avg_base_cost
    FROM procedures
    GROUP BY CODE, DESCRIPTION
) AS procedure_summary
ORDER BY procedure_count DESC, procedure_code, procedure_description
LIMIT 10;
	
-- Q05 | Method 4: CTE (Common Table Expression)
WITH procedure_summary AS (
    SELECT CODE AS procedure_code,
           DESCRIPTION AS procedure_description,
           COUNT(*) AS procedure_count,
           ROUND(AVG(BASE_COST), 2) AS avg_base_cost
    FROM procedures
    GROUP BY CODE, DESCRIPTION
)
SELECT *
FROM procedure_summary
ORDER BY procedure_count DESC, procedure_code, procedure_description
LIMIT 10;

-- ============================================================================
-- Q06. What is the average total claim cost for encounters, broken down by payer?
-- Include payers with encounters, including NO_INSURANCE if present. Claim
-- costs are not insurer payments. Enhanced: total, min and max claim cost,
-- average recorded coverage.
-- ============================================================================

-- Q06 | Method 1: Basic Query
SELECT p.Id AS payer_id,
       p.NAME AS payer_name,
       COUNT(*) AS encounter_count,
       ROUND(AVG(e.TOTAL_CLAIM_COST), 2) AS avg_claim_cost
FROM encounters e
JOIN payers p ON e.PAYER = p.Id
GROUP BY p.Id, p.NAME
ORDER BY avg_claim_cost DESC, payer_id;

-- Q06 | Method 2: Aggregate / Enhanced Query
SELECT p.Id AS payer_id,
       p.NAME AS payer_name,
       COUNT(*) AS encounter_count,
       ROUND(AVG(e.TOTAL_CLAIM_COST), 2) AS avg_claim_cost,
       ROUND(SUM(e.TOTAL_CLAIM_COST), 2) AS total_claim_cost,
       ROUND(AVG(e.PAYER_COVERAGE), 2) AS avg_payer_coverage,
       ROUND(MIN(e.TOTAL_CLAIM_COST), 2) AS min_claim_cost,
       ROUND(MAX(e.TOTAL_CLAIM_COST), 2) AS max_claim_cost
FROM encounters e
JOIN payers p ON e.PAYER = p.Id
GROUP BY p.Id, p.NAME
ORDER BY avg_claim_cost DESC, payer_id;

-- Q06 | Method 3: Subquery / Derived Table
SELECT *
FROM (
    SELECT p.Id AS payer_id,
           p.NAME AS payer_name,
           COUNT(*) AS encounter_count,
           ROUND(AVG(e.TOTAL_CLAIM_COST), 2) AS avg_claim_cost
    FROM encounters e
    JOIN payers p ON e.PAYER = p.Id
    GROUP BY p.Id, p.NAME
) AS payer_summary
ORDER BY avg_claim_cost DESC, payer_id;

-- Q06 | Method 4: CTE (Common Table Expression)
WITH payer_summary AS (
    SELECT p.Id AS payer_id,
           p.NAME AS payer_name,
           COUNT(*) AS encounter_count,
           ROUND(AVG(e.TOTAL_CLAIM_COST), 2) AS avg_claim_cost
    FROM encounters e
    JOIN payers p ON e.PAYER = p.Id
    GROUP BY p.Id, p.NAME
)
SELECT *
FROM payer_summary
ORDER BY avg_claim_cost DESC, payer_id;

-- OBJECTIVE 3: PATIENT BEHAVIOR ANALYSIS

-- ============================================================================
-- Q07. How many unique patients were admitted each quarter over time?
-- Admissions = inpatient encounters only. Each patient counted once per
-- calendar quarter. Additional admissions = total admissions minus unique
-- patients, not a clinical readmission rate. Empty quarters not shown.
-- ============================================================================

-- Q07 | Method 1: Basic Query
SELECT YEAR(`START`) AS admission_year,
       QUARTER(`START`) AS admission_quarter,
       COUNT(DISTINCT PATIENT) AS unique_patients
FROM encounters
WHERE ENCOUNTERCLASS = 'inpatient'
GROUP BY YEAR(`START`), QUARTER(`START`)
ORDER BY admission_year, admission_quarter;

-- Q07 | Method 2: Aggregate / Enhanced Query
SELECT YEAR(`START`) AS admission_year,
       QUARTER(`START`) AS admission_quarter,
       COUNT(DISTINCT PATIENT) AS unique_patients,
       COUNT(*) AS total_inpatient_admissions,
       COUNT(*) - COUNT(DISTINCT PATIENT) AS additional_admissions,
       ROUND(AVG(TOTAL_CLAIM_COST), 2) AS avg_claim_cost
FROM encounters
WHERE ENCOUNTERCLASS = 'inpatient'
GROUP BY YEAR(`START`), QUARTER(`START`)
ORDER BY admission_year, admission_quarter;

-- Q07 | Method 3: Subquery / Derived Table
SELECT *
FROM (
    SELECT YEAR(`START`) AS admission_year,
           QUARTER(`START`) AS admission_quarter,
           COUNT(DISTINCT PATIENT) AS unique_patients
    FROM encounters
    WHERE ENCOUNTERCLASS = 'inpatient'
    GROUP BY YEAR(`START`), QUARTER(`START`)
) AS quarterly_summary
ORDER BY admission_year, admission_quarter;

-- Q07 | Method 4: CTE (Common Table Expression)
WITH quarterly_summary AS (
    SELECT YEAR(`START`) AS admission_year,
           QUARTER(`START`) AS admission_quarter,
           COUNT(DISTINCT PATIENT) AS unique_patients
    FROM encounters
    WHERE ENCOUNTERCLASS = 'inpatient'
    GROUP BY YEAR(`START`), QUARTER(`START`)
)
SELECT *
FROM quarterly_summary
ORDER BY admission_year, admission_quarter;

-- ============================================================================
-- Q08. How many unique patients returned within 30 days of a previous encounter?
-- A later distinct encounter starts after the earlier start, at or after its
-- stop, and within 30 days of its stop (inclusive). All encounter classes
-- count. This is a return-visit metric, not formal inpatient readmission.
-- Enhanced: counts of distinct qualifying return and earlier encounters; no
-- inflated pair counts.
-- ============================================================================

-- Q08 | Method 1: Basic Query
SELECT COUNT(DISTINCT later_e.PATIENT) AS patients_returned_within_30_days
FROM encounters earlier_e
JOIN encounters later_e
    ON earlier_e.PATIENT = later_e.PATIENT
   AND earlier_e.Id <> later_e.Id
   AND later_e.`START` > earlier_e.`START`
   AND later_e.`START` >= earlier_e.`STOP`
   AND later_e.`START` <= DATE_ADD(earlier_e.`STOP`, INTERVAL 30 DAY);

-- Q08 | Method 2: Aggregate / Enhanced Query
SELECT COUNT(DISTINCT later_e.PATIENT) AS patients_returned_within_30_days,
       COUNT(DISTINCT later_e.Id) AS qualifying_return_encounters,
       COUNT(DISTINCT earlier_e.Id) AS earlier_encounters_with_return
FROM encounters earlier_e
JOIN encounters later_e
    ON earlier_e.PATIENT = later_e.PATIENT
   AND earlier_e.Id <> later_e.Id
   AND later_e.`START` > earlier_e.`START`
   AND later_e.`START` >= earlier_e.`STOP`
   AND later_e.`START` <= DATE_ADD(earlier_e.`STOP`, INTERVAL 30 DAY);

-- Q08 | Method 3: Subquery / Derived Table
SELECT COUNT(*) AS patients_returned_within_30_days
FROM (
    SELECT DISTINCT later_e.PATIENT AS patient_id
    FROM encounters earlier_e
    JOIN encounters later_e
        ON earlier_e.PATIENT = later_e.PATIENT
       AND earlier_e.Id <> later_e.Id
       AND later_e.`START` > earlier_e.`START`
       AND later_e.`START` >= earlier_e.`STOP`
       AND later_e.`START` <= DATE_ADD(earlier_e.`STOP`, INTERVAL 30 DAY)
) AS returning_patients;

-- Q08 | Method 4: CTE (Common Table Expression)
WITH returning_patients AS (
    SELECT DISTINCT later_e.PATIENT AS patient_id
    FROM encounters earlier_e
    JOIN encounters later_e
        ON earlier_e.PATIENT = later_e.PATIENT
       AND earlier_e.Id <> later_e.Id
       AND later_e.`START` > earlier_e.`START`
       AND later_e.`START` >= earlier_e.`STOP`
       AND later_e.`START` <= DATE_ADD(earlier_e.`STOP`, INTERVAL 30 DAY)
)
SELECT COUNT(*) AS patients_returned_within_30_days
FROM returning_patients;

-- ============================================================================
-- Q09. What is the average encounter duration for each encounter class?
-- Duration in hours, calculated from seconds to avoid truncation.
-- Enhanced: minimum, maximum and total duration. Not bed occupancy.
-- ============================================================================

-- Q09 | Method 1: Basic Query
SELECT ENCOUNTERCLASS AS encounter_class,
       COUNT(*) AS total_encounters,
       ROUND(AVG(TIMESTAMPDIFF(SECOND, `START`, `STOP`)) / 3600.0, 2) AS avg_duration_hours
FROM encounters
GROUP BY ENCOUNTERCLASS
ORDER BY avg_duration_hours DESC, encounter_class;

-- Q09 | Method 2: Aggregate / Enhanced Query
SELECT ENCOUNTERCLASS AS encounter_class,
       COUNT(*) AS total_encounters,
       ROUND(AVG(TIMESTAMPDIFF(SECOND, `START`, `STOP`)) / 3600.0, 2) AS avg_duration_hours,
       ROUND(MIN(TIMESTAMPDIFF(SECOND, `START`, `STOP`)) / 3600.0, 2) AS min_duration_hours,
       ROUND(MAX(TIMESTAMPDIFF(SECOND, `START`, `STOP`)) / 3600.0, 2) AS max_duration_hours,
       ROUND(SUM(TIMESTAMPDIFF(SECOND, `START`, `STOP`)) / 3600.0, 2) AS total_duration_hours
FROM encounters
GROUP BY ENCOUNTERCLASS
ORDER BY avg_duration_hours DESC, encounter_class;

-- Q09 | Method 3: Subquery / Derived Table
SELECT *
FROM (
    SELECT ENCOUNTERCLASS AS encounter_class,
           COUNT(*) AS total_encounters,
           ROUND(AVG(TIMESTAMPDIFF(SECOND, `START`, `STOP`)) / 3600.0, 2) AS avg_duration_hours
    FROM encounters
    GROUP BY ENCOUNTERCLASS
) AS duration_by_class
ORDER BY avg_duration_hours DESC, encounter_class;

-- Q09 | Method 4: CTE (Common Table Expression)
WITH duration_by_class AS (
    SELECT ENCOUNTERCLASS AS encounter_class,
           COUNT(*) AS total_encounters,
           ROUND(AVG(TIMESTAMPDIFF(SECOND, `START`, `STOP`)) / 3600.0, 2) AS avg_duration_hours
    FROM encounters
    GROUP BY ENCOUNTERCLASS
)
SELECT *
FROM duration_by_class
ORDER BY avg_duration_hours DESC, encounter_class;

-- ============================================================================
-- Q10. What is the average number of medical procedures performed per encounter for each encounter class?
-- Include encounters with no procedures (zero count). LEFT JOIN preserves them.
-- ============================================================================

-- Q10 | Method 1: Basic Query
SELECT e.ENCOUNTERCLASS AS encounter_class,
       COUNT(DISTINCT e.Id) AS total_encounters,
       COUNT(p.ENCOUNTER) AS total_procedures,
       ROUND(1.0 * COUNT(p.ENCOUNTER) / NULLIF(COUNT(DISTINCT e.Id), 0), 2) AS avg_procedures_per_encounter
FROM encounters e
LEFT JOIN procedures p ON e.Id = p.ENCOUNTER
GROUP BY e.ENCOUNTERCLASS
ORDER BY avg_procedures_per_encounter DESC, encounter_class;

-- Q10 | Method 2: Aggregate / Enhanced Query
SELECT e.ENCOUNTERCLASS AS encounter_class,
       COUNT(DISTINCT e.Id) AS total_encounters,
       COUNT(p.ENCOUNTER) AS total_procedures,
       ROUND(1.0 * COUNT(p.ENCOUNTER) / NULLIF(COUNT(DISTINCT e.Id), 0), 2) AS avg_procedures_per_encounter,
       COUNT(DISTINCT p.ENCOUNTER) AS encounters_with_procedures,
       COUNT(DISTINCT e.Id) - COUNT(DISTINCT p.ENCOUNTER) AS encounters_without_procedures
FROM encounters e
LEFT JOIN procedures p ON e.Id = p.ENCOUNTER
GROUP BY e.ENCOUNTERCLASS
ORDER BY avg_procedures_per_encounter DESC, encounter_class;

-- Q10 | Method 3: Subquery / Derived Table
SELECT encounter_class,
       COUNT(*) AS total_encounters,
       SUM(procedure_count) AS total_procedures,
       ROUND(AVG(procedure_count), 2) AS avg_procedures_per_encounter
FROM (
    SELECT e.Id AS encounter_id,
           e.ENCOUNTERCLASS AS encounter_class,
           COUNT(p.ENCOUNTER) AS procedure_count
    FROM encounters e
    LEFT JOIN procedures p ON e.Id = p.ENCOUNTER -- included all encounters, even if no medical procedures were performed during some encounters.
    GROUP BY e.Id, e.ENCOUNTERCLASS
) AS encounter_procedures
GROUP BY encounter_class
ORDER BY avg_procedures_per_encounter DESC, encounter_class;

-- Q10 | Method 4: CTE (Common Table Expression)
WITH encounter_procedures AS (
    SELECT e.Id AS encounter_id,
           e.ENCOUNTERCLASS AS encounter_class,
           COUNT(p.ENCOUNTER) AS procedure_count
    FROM encounters e
    LEFT JOIN procedures p ON e.Id = p.ENCOUNTER
    GROUP BY e.Id, e.ENCOUNTERCLASS
)
SELECT encounter_class,
       COUNT(*) AS total_encounters,
       SUM(procedure_count) AS total_procedures,
       ROUND(AVG(procedure_count), 2) AS avg_procedures_per_encounter
FROM encounter_procedures
GROUP BY encounter_class
ORDER BY avg_procedures_per_encounter DESC, encounter_class;

-- ============================================================================
-- Q11. What percentage of the total claim cost is covered by each insurance payer?
-- ============================================================================

-- Q11 | Method 1: Basic Query
SELECT p.Id AS payer_id,
       p.NAME AS payer_name,
       ROUND(SUM(e.TOTAL_CLAIM_COST), 2) AS total_claim_cost,
       ROUND(SUM(e.PAYER_COVERAGE), 2) AS total_payer_coverage,
       ROUND(100.0 * SUM(e.PAYER_COVERAGE) / NULLIF(SUM(e.TOTAL_CLAIM_COST), 0), 2) AS coverage_pct
FROM encounters e
JOIN payers p ON e.PAYER = p.Id
WHERE e.TOTAL_CLAIM_COST IS NOT NULL AND e.PAYER_COVERAGE IS NOT NULL
GROUP BY p.Id, p.NAME
ORDER BY coverage_pct DESC, payer_id;

-- Q11 | Method 2: Aggregate / Enhanced Query
SELECT p.Id AS payer_id,
       p.NAME AS payer_name,
       ROUND(SUM(e.TOTAL_CLAIM_COST), 2) AS total_claim_cost,
       ROUND(SUM(e.PAYER_COVERAGE), 2) AS total_payer_coverage,
       ROUND(100.0 * SUM(e.PAYER_COVERAGE) / NULLIF(SUM(e.TOTAL_CLAIM_COST), 0), 2) AS coverage_pct,
       COUNT(*) AS encounter_count,
       ROUND(AVG(e.PAYER_COVERAGE), 2) AS avg_payer_coverage,
       ROUND(SUM(e.TOTAL_CLAIM_COST - e.PAYER_COVERAGE), 2) AS total_uncovered_claim_cost
FROM encounters e
JOIN payers p ON e.PAYER = p.Id
WHERE e.TOTAL_CLAIM_COST IS NOT NULL AND e.PAYER_COVERAGE IS NOT NULL
GROUP BY p.Id, p.NAME
ORDER BY coverage_pct DESC, payer_id;

-- Q11 | Method 3: Subquery / Derived Table
SELECT payer_id,
       payer_name,
       total_claim_cost,
       total_payer_coverage,
       ROUND(100.0 * total_payer_coverage / NULLIF(total_claim_cost, 0), 2) AS coverage_pct
FROM (
    SELECT p.Id AS payer_id,
           p.NAME AS payer_name,
           ROUND(SUM(e.TOTAL_CLAIM_COST), 2) AS total_claim_cost,
           ROUND(SUM(e.PAYER_COVERAGE), 2) AS total_payer_coverage
    FROM encounters e
    JOIN payers p ON e.PAYER = p.Id
    WHERE e.TOTAL_CLAIM_COST IS NOT NULL AND e.PAYER_COVERAGE IS NOT NULL
    GROUP BY p.Id, p.NAME
) AS payer_coverage_summary
ORDER BY coverage_pct DESC, payer_id;

-- Q11 | Method 4: CTE (Common Table Expression)
WITH payer_coverage_summary AS (
    SELECT p.Id AS payer_id,
           p.NAME AS payer_name,
           ROUND(SUM(e.TOTAL_CLAIM_COST), 2) AS total_claim_cost,
           ROUND(SUM(e.PAYER_COVERAGE), 2) AS total_payer_coverage
    FROM encounters e
    JOIN payers p ON e.PAYER = p.Id
    WHERE e.TOTAL_CLAIM_COST IS NOT NULL AND e.PAYER_COVERAGE IS NOT NULL
    GROUP BY p.Id, p.NAME
)
SELECT payer_id,
       payer_name,
       total_claim_cost,
       total_payer_coverage,
       ROUND(100.0 * total_payer_coverage / NULLIF(total_claim_cost, 0), 2) AS coverage_pct
FROM payer_coverage_summary
ORDER BY coverage_pct DESC, payer_id;

-- ============================================================================
-- Q12. Which encounter classes have the highest total claim costs not covered by payers?
-- ============================================================================

-- Q12 | Method 1: Basic Query
SELECT ENCOUNTERCLASS AS encounter_class,
       ROUND(SUM(TOTAL_CLAIM_COST), 2) AS total_claim_cost,
       ROUND(SUM(PAYER_COVERAGE), 2) AS total_payer_coverage,
       ROUND(SUM(TOTAL_CLAIM_COST - PAYER_COVERAGE), 2) AS total_uncovered_claim_cost,
       ROUND(AVG(TOTAL_CLAIM_COST - PAYER_COVERAGE), 2) AS avg_uncovered_claim_cost
FROM encounters
WHERE TOTAL_CLAIM_COST IS NOT NULL AND PAYER_COVERAGE IS NOT NULL
GROUP BY ENCOUNTERCLASS
ORDER BY total_uncovered_claim_cost DESC, encounter_class;

-- Q12 | Method 2: Aggregate / Enhanced Query
SELECT ENCOUNTERCLASS AS encounter_class,
       ROUND(SUM(TOTAL_CLAIM_COST), 2) AS total_claim_cost,
       ROUND(SUM(PAYER_COVERAGE), 2) AS total_payer_coverage,
       ROUND(SUM(TOTAL_CLAIM_COST - PAYER_COVERAGE), 2) AS total_uncovered_claim_cost,
       ROUND(AVG(TOTAL_CLAIM_COST - PAYER_COVERAGE), 2) AS avg_uncovered_claim_cost,
       COUNT(*) AS encounter_count,
       ROUND(100.0 * SUM(TOTAL_CLAIM_COST - PAYER_COVERAGE) / NULLIF(SUM(TOTAL_CLAIM_COST), 0), 2) AS uncovered_pct,
       ROUND(MAX(TOTAL_CLAIM_COST - PAYER_COVERAGE), 2) AS max_uncovered_claim_cost
FROM encounters
WHERE TOTAL_CLAIM_COST IS NOT NULL AND PAYER_COVERAGE IS NOT NULL
GROUP BY ENCOUNTERCLASS
ORDER BY total_uncovered_claim_cost DESC, encounter_class;

-- Q12 | Method 3: Subquery / Derived Table
SELECT encounter_class,
       ROUND(SUM(TOTAL_CLAIM_COST), 2) AS total_claim_cost,
       ROUND(SUM(PAYER_COVERAGE), 2) AS total_payer_coverage,
       ROUND(SUM(uncovered_claim_cost), 2) AS total_uncovered_claim_cost,
       ROUND(AVG(uncovered_claim_cost), 2) AS avg_uncovered_claim_cost
FROM (
    SELECT ENCOUNTERCLASS AS encounter_class,
           TOTAL_CLAIM_COST,
           PAYER_COVERAGE,
           TOTAL_CLAIM_COST - PAYER_COVERAGE AS uncovered_claim_cost
    FROM encounters
    WHERE TOTAL_CLAIM_COST IS NOT NULL AND PAYER_COVERAGE IS NOT NULL
) AS uncovered_costs
GROUP BY encounter_class
ORDER BY total_uncovered_claim_cost DESC, encounter_class;

-- Q12 | Method 4: CTE (Common Table Expression)
WITH uncovered_costs AS (
    SELECT ENCOUNTERCLASS AS encounter_class,
           TOTAL_CLAIM_COST,
           PAYER_COVERAGE,
           TOTAL_CLAIM_COST - PAYER_COVERAGE AS uncovered_claim_cost
    FROM encounters
    WHERE TOTAL_CLAIM_COST IS NOT NULL AND PAYER_COVERAGE IS NOT NULL
)
SELECT encounter_class,
       ROUND(SUM(TOTAL_CLAIM_COST), 2) AS total_claim_cost,
       ROUND(SUM(PAYER_COVERAGE), 2) AS total_payer_coverage,
       ROUND(SUM(uncovered_claim_cost), 2) AS total_uncovered_claim_cost,
       ROUND(AVG(uncovered_claim_cost), 2) AS avg_uncovered_claim_cost
FROM uncovered_costs
GROUP BY encounter_class
ORDER BY total_uncovered_claim_cost DESC, encounter_class;

-- ============================================================================
-- Q13. Which patient age groups have the highest number of hospital encounters?
-- Age is calculated at the time of each encounter, not today.
-- Exclude missing or invalid birth dates and unmatched patients.
-- A patient may be counted in different age groups over time.
-- ============================================================================

-- Q13 | Method 1: Basic Query
SELECT CASE
           WHEN TIMESTAMPDIFF(YEAR, p.BIRTHDATE, e.`START`) < 18 THEN '0-17'
           WHEN TIMESTAMPDIFF(YEAR, p.BIRTHDATE, e.`START`) < 36 THEN '18-35'
           WHEN TIMESTAMPDIFF(YEAR, p.BIRTHDATE, e.`START`) < 60 THEN '36-59'
           ELSE '60+'
       END AS age_group,
       COUNT(DISTINCT e.PATIENT) AS unique_patients,
       COUNT(*) AS total_encounters,
       ROUND(1.0 * COUNT(*) / NULLIF(COUNT(DISTINCT e.PATIENT), 0), 2) AS avg_encounters_per_patient
FROM encounters e
JOIN patients p ON e.PATIENT = p.Id
WHERE p.BIRTHDATE IS NOT NULL AND p.BIRTHDATE <= e.`START`
GROUP BY age_group
ORDER BY total_encounters DESC, age_group;

-- Q13 | Method 2: Aggregate / Enhanced Query
SELECT CASE
           WHEN TIMESTAMPDIFF(YEAR, p.BIRTHDATE, e.`START`) < 18 THEN '0-17'
           WHEN TIMESTAMPDIFF(YEAR, p.BIRTHDATE, e.`START`) < 36 THEN '18-35'
           WHEN TIMESTAMPDIFF(YEAR, p.BIRTHDATE, e.`START`) < 60 THEN '36-59'
           ELSE '60+'
       END AS age_group,
       COUNT(DISTINCT e.PATIENT) AS unique_patients,
       COUNT(*) AS total_encounters,
       ROUND(1.0 * COUNT(*) / NULLIF(COUNT(DISTINCT e.PATIENT), 0), 2) AS avg_encounters_per_patient,
       ROUND(AVG(e.TOTAL_CLAIM_COST), 2) AS avg_claim_cost,
       ROUND(SUM(e.TOTAL_CLAIM_COST), 2) AS total_claim_cost
FROM encounters e
JOIN patients p ON e.PATIENT = p.Id
WHERE p.BIRTHDATE IS NOT NULL AND p.BIRTHDATE <= e.`START`
GROUP BY age_group
ORDER BY total_encounters DESC, age_group;

-- Q13 | Method 3: Subquery / Derived Table
SELECT age_group,
       COUNT(DISTINCT patient_id) AS unique_patients,
       COUNT(*) AS total_encounters,
       ROUND(1.0 * COUNT(*) / NULLIF(COUNT(DISTINCT patient_id), 0), 2) AS avg_encounters_per_patient
FROM (
    SELECT e.PATIENT AS patient_id,
           CASE
               WHEN TIMESTAMPDIFF(YEAR, p.BIRTHDATE, e.`START`) < 18 THEN '0-17'
               WHEN TIMESTAMPDIFF(YEAR, p.BIRTHDATE, e.`START`) < 36 THEN '18-35'
               WHEN TIMESTAMPDIFF(YEAR, p.BIRTHDATE, e.`START`) < 60 THEN '36-59'
               ELSE '60+'
           END AS age_group
    FROM encounters e
    JOIN patients p ON e.PATIENT = p.Id
    WHERE p.BIRTHDATE IS NOT NULL AND p.BIRTHDATE <= e.`START`
) AS patient_age_groups
GROUP BY age_group
ORDER BY total_encounters DESC, age_group;

-- Q13 | Method 4: CTE (Common Table Expression)
WITH patient_age_groups AS (
    SELECT e.PATIENT AS patient_id,
           CASE
               WHEN TIMESTAMPDIFF(YEAR, p.BIRTHDATE, e.`START`) < 18 THEN '0-17'
               WHEN TIMESTAMPDIFF(YEAR, p.BIRTHDATE, e.`START`) < 36 THEN '18-35'
               WHEN TIMESTAMPDIFF(YEAR, p.BIRTHDATE, e.`START`) < 60 THEN '36-59'
               ELSE '60+'
           END AS age_group
    FROM encounters e
    JOIN patients p ON e.PATIENT = p.Id
    WHERE p.BIRTHDATE IS NOT NULL AND p.BIRTHDATE <= e.`START`
)
SELECT age_group,
       COUNT(DISTINCT patient_id) AS unique_patients,
       COUNT(*) AS total_encounters,
       ROUND(1.0 * COUNT(*) / NULLIF(COUNT(DISTINCT patient_id), 0), 2) AS avg_encounters_per_patient
FROM patient_age_groups
GROUP BY age_group
ORDER BY total_encounters DESC, age_group;

-- ============================================================================
-- Q14. How are patients distributed based on their frequency of hospital visits?
-- Count encounters per patient over the full dataset. Only patients with at least
-- one recorded encounter are included. Categories are analytical, not clinical.
-- Basic and enhanced require an initial per-patient aggregation; the derived
-- table and CTE versions separate category counting from percentage calculation.
-- Enhanced: total, average and maximum encounters per category.
-- ============================================================================

-- Q14 | Method 1: Basic Query
SELECT CASE
           WHEN visit_count = 1 THEN '1 (One-time)'
           WHEN visit_count <= 5 THEN '2-5 (Occasional)'
           WHEN visit_count <= 10 THEN '6-10 (Regular)'
           ELSE '11+ (Frequent)'
       END AS visit_category,
       COUNT(*) AS unique_patients,
       ROUND(100.0 * COUNT(*) / NULLIF(SUM(COUNT(*)) OVER (), 0), 2) AS patient_pct
FROM (
    SELECT PATIENT, COUNT(*) AS visit_count
    FROM encounters
    GROUP BY PATIENT
) AS patient_visits
GROUP BY visit_category
ORDER BY unique_patients DESC, visit_category;

-- Q14 | Method 2: Aggregate / Enhanced Query
SELECT CASE
           WHEN visit_count = 1 THEN '1 (One-time)'
           WHEN visit_count <= 5 THEN '2-5 (Occasional)'
           WHEN visit_count <= 10 THEN '6-10 (Regular)'
           ELSE '11+ (Frequent)'
       END AS visit_category,
       COUNT(*) AS unique_patients,
       ROUND(100.0 * COUNT(*) / NULLIF(SUM(COUNT(*)) OVER (), 0), 2) AS patient_pct,
       SUM(visit_count) AS total_encounters,
       ROUND(AVG(visit_count), 2) AS avg_encounters_per_patient,
       MAX(visit_count) AS max_encounters_per_patient
FROM (
    SELECT PATIENT, COUNT(*) AS visit_count
    FROM encounters
    GROUP BY PATIENT
) AS patient_visits
GROUP BY visit_category
ORDER BY unique_patients DESC, visit_category;

-- Q14 | Method 3: Subquery / Derived Table
SELECT visit_category,
       unique_patients,
       ROUND(100.0 * unique_patients / NULLIF(SUM(unique_patients) OVER (), 0), 2) AS patient_pct
FROM (
    SELECT CASE
               WHEN visit_count = 1 THEN '1 (One-time)'
               WHEN visit_count <= 5 THEN '2-5 (Occasional)'
               WHEN visit_count <= 10 THEN '6-10 (Regular)'
               ELSE '11+ (Frequent)'
           END AS visit_category,
           COUNT(*) AS unique_patients
    FROM (
        SELECT PATIENT, COUNT(*) AS visit_count
        FROM encounters
        GROUP BY PATIENT
    ) AS patient_visits
    GROUP BY visit_category
) AS visit_groups
ORDER BY unique_patients DESC, visit_category;

-- Q14 | Method 4: CTE (Common Table Expression)
WITH patient_visits AS (
    SELECT PATIENT, COUNT(*) AS visit_count
    FROM encounters
    GROUP BY PATIENT
), visit_groups AS (
    SELECT CASE
           WHEN visit_count = 1 THEN '1 (One-time)'
           WHEN visit_count <= 5 THEN '2-5 (Occasional)'
           WHEN visit_count <= 10 THEN '6-10 (Regular)'
           ELSE '11+ (Frequent)'
       END AS visit_category,
           COUNT(*) AS unique_patients
    FROM patient_visits
    GROUP BY visit_category
)
SELECT visit_category,
       unique_patients,
       ROUND(100.0 * unique_patients / NULLIF(SUM(unique_patients) OVER (), 0), 2) AS patient_pct
FROM visit_groups
ORDER BY unique_patients DESC, visit_category;

-- ============================================================================
-- Q15. What are the top five most common recorded reasons for emergency encounters?
-- Only emergency encounters with a nonblank reason code and description.
-- Rank by frequency, not severity or cost; ties ordered by code and description.
-- Enhanced: total and maximum claim costs.
-- ============================================================================

-- Q15 | Method 1: Basic Query
SELECT REASONCODE AS reason_code,
       REASONDESCRIPTION AS reason_description,
       COUNT(*) AS emergency_encounters,
       COUNT(DISTINCT PATIENT) AS unique_patients,
       ROUND(AVG(TOTAL_CLAIM_COST), 2) AS avg_claim_cost
FROM encounters
WHERE ENCOUNTERCLASS = 'emergency'
  AND REASONCODE IS NOT NULL AND TRIM(REASONCODE) <> ''
  AND REASONDESCRIPTION IS NOT NULL AND TRIM(REASONDESCRIPTION) <> ''
GROUP BY REASONCODE, REASONDESCRIPTION
ORDER BY emergency_encounters DESC, reason_code, reason_description
LIMIT 5;

-- Q15 | Method 2: Aggregate / Enhanced Query
SELECT REASONCODE AS reason_code,
       REASONDESCRIPTION AS reason_description,
       COUNT(*) AS emergency_encounters,
       COUNT(DISTINCT PATIENT) AS unique_patients,
       ROUND(AVG(TOTAL_CLAIM_COST), 2) AS avg_claim_cost,
       ROUND(SUM(TOTAL_CLAIM_COST), 2) AS total_claim_cost,
       ROUND(MAX(TOTAL_CLAIM_COST), 2) AS max_claim_cost
FROM encounters
WHERE ENCOUNTERCLASS = 'emergency'
  AND REASONCODE IS NOT NULL AND TRIM(REASONCODE) <> ''
  AND REASONDESCRIPTION IS NOT NULL AND TRIM(REASONDESCRIPTION) <> ''
GROUP BY REASONCODE, REASONDESCRIPTION
ORDER BY emergency_encounters DESC, reason_code, reason_description
LIMIT 5;

-- Q15 | Method 3: Subquery / Derived Table
SELECT *
FROM (
    SELECT REASONCODE AS reason_code,
           REASONDESCRIPTION AS reason_description,
           COUNT(*) AS emergency_encounters,
           COUNT(DISTINCT PATIENT) AS unique_patients,
           ROUND(AVG(TOTAL_CLAIM_COST), 2) AS avg_claim_cost
    FROM encounters
    WHERE ENCOUNTERCLASS = 'emergency'
      AND REASONCODE IS NOT NULL AND TRIM(REASONCODE) <> ''
      AND REASONDESCRIPTION IS NOT NULL AND TRIM(REASONDESCRIPTION) <> ''
    GROUP BY REASONCODE, REASONDESCRIPTION
) AS emergency_reasons
ORDER BY emergency_encounters DESC, reason_code, reason_description
LIMIT 5;

-- Q15 | Method 4: CTE (Common Table Expression)
WITH emergency_reasons AS (
    SELECT REASONCODE AS reason_code,
           REASONDESCRIPTION AS reason_description,
           COUNT(*) AS emergency_encounters,
           COUNT(DISTINCT PATIENT) AS unique_patients,
           ROUND(AVG(TOTAL_CLAIM_COST), 2) AS avg_claim_cost
    FROM encounters
    WHERE ENCOUNTERCLASS = 'emergency'
      AND REASONCODE IS NOT NULL AND TRIM(REASONCODE) <> ''
      AND REASONDESCRIPTION IS NOT NULL AND TRIM(REASONDESCRIPTION) <> ''
    GROUP BY REASONCODE, REASONDESCRIPTION
)
SELECT *
FROM emergency_reasons
ORDER BY emergency_encounters DESC, reason_code, reason_description
LIMIT 5;