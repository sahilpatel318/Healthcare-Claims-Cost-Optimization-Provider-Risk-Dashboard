CREATE OR REPLACE VIEW MEDI_CLAIMS.PUBLIC.COST_SAVING AS

WITH ENCOUNTER_SAVING AS (
 SELECT
        f.PROVIDER_NAME,
        f.INSURANCE_PROVIDER,
        f.MEDICAL_CONDITION,
        f.ADMISSION_TYPE,
        f.cost_per_day,
        b.MEDIAN_COST_PER_DAY AS benchmark_cost_per_day,
        CASE
            WHEN f.cost_per_day > b.MEDIAN_COST_PER_DAY
            THEN ROUND(
                (f.cost_per_day - b.MEDIAN_COST_PER_DAY)
                * f.LENGTH_OF_STAY,2)
            ELSE 0
        END AS potential_savings
    FROM MEDI_CLAIMS.PUBLIC.PROD_CLAIMS f
    JOIN MEDI_CLAIMS.PUBLIC.USUAL_COST_BY_ILLNESS b
      ON f.MEDICAL_CONDITION = b.MEDICAL_CONDITION
     AND f.ADMISSION_TYPE   = b.ADMISSION_TYPE
)


SELECT
    PROVIDER_NAME,
    INSURANCE_PROVIDER,
    ROUND(SUM(potential_savings),2) AS total_potential_savings,
    ROUND(AVG(cost_per_day),2) AS avg_actual_cost_per_day,
    ROUND(AVG(benchmark_cost_per_day),2) AS avg_benchmark_cost_per_day,
    COUNT(*) AS encounter_count
FROM ENCOUNTER_SAVING
GROUP BY PROVIDER_NAME, INSURANCE_PROVIDER
ORDER BY total_potential_savings DESC;


