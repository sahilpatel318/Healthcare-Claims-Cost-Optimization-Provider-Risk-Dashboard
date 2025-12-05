--- Risk-Adjusted Cost Benchmarking or Case-Mix Index (CMI) analysis.


-- Step 1: Find the typical daily cost per illness i.e. by medical condition and admission type
-- We use MEDIAN(cost_per_day) instead of AVG because hospital billing data
-- is highly skewed: a few extreme bills can dramatically raise the mean.
-- Median captures the middle patient experience and gives a fairer “usual cost”
-- benchmark for comparing hospitals and insurers.

CREATE TABLE USUAL_COST_BY_ILLNESS AS
SELECT MEDICAL_CONDITION, ADMISSION_TYPE, COUNT(PATIENT_ID) AS Patient_Count,
ROUND(MAX(COST_PER_DAY),2) AS MAX_COST_PER_DAY,
ROUND(MIN(COST_PER_DAY),2) AS MIN_COST_PER_DAY,
ROUND(MEDIAN(COST_PER_DAY),2) AS MEDIAN_COST_PER_DAY,
ROUND(AVG(COST_PER_DAY),2) AS AVG_COST_PER_DAY
FROM MEDI_CLAIMS.PUBLIC.prod_claims
GROUP BY MEDICAL_CONDITION, ADMISSION_TYPE
ORDER BY 3 DESC;


-- STEP 2:  Join each patient encounter to the baseline table
--          and compute a risk_ratio for that encounter.
-- Purpose: For every hospital stay, compare the actual daily cost
--          (cost_per_day) to the “usual” daily cost for the same
--          medical condition (and admission type if used).
--          risk_ratio = cost_per_day / baseline_cost
-- Interpretation:
--   • ratio ≈ 1   → patient’s cost is about average for that condition
--   • ratio > 1   → cost is higher than expected (more expensive)
--   • ratio < 1   → cost is lower than expected (cheaper)

with Risk_Ratio_By_Illness as (
SELECT A.*,
ROUND(A.COST_PER_DAY / B.MEDIAN_COST_PER_DAY,1) AS RISK_RATIO
FROM MEDI_CLAIMS.PUBLIC.prod_claims A
JOIN MEDI_CLAIMS.PUBLIC.USUAL_COST_BY_ILLNESS B
ON A.MEDICAL_CONDITION = B.MEDICAL_CONDITION
AND A.ADMISSION_TYPE = B.ADMISSION_TYPE
),


-- STEP 3: Aggregate the encounter-level risk ratios by Hospital and Insurance Provider
-- Purpose: Combine all patient-level ratios into a single Provider Risk Score
--          for each hospital–insurer pair.
--          This score shows the average cost performance of the pair
--          after controlling for medical condition severity.
-- Details:
--   • Calculate the mean (or median) of risk_ratio for every (hospital, insurer) pair.
--   • Also count the number of encounters to ensure results are stable
--     (e.g., only keep pairs with at least 50 encounters).
-- Interpretation:
--   • Provider_Risk_Score > 1 → this hospital–insurer pair is more expensive
--                                than the expected case-mix benchmark.
--   • Provider_Risk_Score < 1 → this pair is cheaper than expected.

Provider_Risk_Score_Summary as (
select PROVIDER_NAME, INSURANCE_PROVIDER, MEDIAN(RISK_RATIO) AS Provider_Risk_Score, count(patient_id) as Encounters
from Risk_Ratio_By_Illness
group by PROVIDER_NAME, INSURANCE_PROVIDER
)
-- 133 pairs have encounters more than 5

---Creating a View where ranking the insurer + hospital by their avg risk ratio termed as provider_risk_ratio


CREATE OR REPLACE VIEW MEDI_CLAIMS.PUBLIC.V_PROVIDER_RISK_RANK AS
with Risk_Ratio_By_Illness as (
SELECT A.*,
ROUND(A.COST_PER_DAY / B.MEDIAN_COST_PER_DAY,1) AS RISK_RATIO
FROM MEDI_CLAIMS.PUBLIC.prod_claims A
JOIN MEDI_CLAIMS.PUBLIC.USUAL_COST_BY_ILLNESS B
ON A.MEDICAL_CONDITION = B.MEDICAL_CONDITION
AND A.ADMISSION_TYPE = B.ADMISSION_TYPE
),
Provider_Risk_Score_Summary as (
select PROVIDER_NAME, INSURANCE_PROVIDER, MEDIAN(RISK_RATIO) AS Provider_Risk_Score, count(patient_id) as Encounters
from Risk_Ratio_By_Illness
group by PROVIDER_NAME, INSURANCE_PROVIDER
)
SELECT DENSE_RANK() OVER(ORDER BY Provider_Risk_Score DESC, Encounters DESC) AS Risk_Rank,
PROVIDER_NAME, INSURANCE_PROVIDER, Provider_Risk_Score, Encounters FROM Provider_Risk_Score_Summary


