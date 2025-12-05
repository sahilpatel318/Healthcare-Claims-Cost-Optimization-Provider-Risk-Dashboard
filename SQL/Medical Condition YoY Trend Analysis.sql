CREATE OR REPLACE VIEW MEDI_CLAIMS.PUBLIC.YOY_MEDICAL_CONDITION_GROWTH_ANALYSIS AS

WITH yearly_condition AS (
    SELECT
        MEDICAL_CONDITION,
        EXTRACT(YEAR FROM date_of_admission) AS yr,
        ROUND(MEDIAN(COST_PER_DAY)) AS avg_cost_per_day
    FROM MEDI_CLAIMS.PUBLIC.prod_claims
    GROUP BY MEDICAL_CONDITION, EXTRACT(YEAR FROM date_of_admission)
),

yearly_pivot as (
SELECT *
FROM yearly_condition
PIVOT (
    MEDIAN(avg_cost_per_day)      -- aggregation inside the pivot
    FOR yr IN (2019, 2020, 2021, 2022, 2023, 2024)
)
ORDER BY MEDICAL_CONDITION
)

SELECT *, 
ROUND( ("2020" - "2019") / NULLIF("2019",0) * 100 , 2 ) AS rate_2019_2020,
ROUND( ("2021" - "2020") / NULLIF("2020",0) * 100 , 2 ) AS rate_2020_2021,
ROUND( ("2022" - "2021") / NULLIF("2021",0) * 100 , 2 ) AS rate_2021_2022,
ROUND( ("2023" - "2022") / NULLIF("2022",0) * 100 , 2 ) AS rate_2022_2023,
ROUND( ("2024" - "2023") / NULLIF("2023",0) * 100 , 2 ) AS rate_2023_2024
FROM yearly_pivot


