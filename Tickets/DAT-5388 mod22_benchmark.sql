DECLARE OR REPLACE VARIABLE target_cpt ARRAY<STRING> = array('58573');
DECLARE OR REPLACE VARIABLE place_of_service ARRAY<INT> = array(19, 21, 22, 24); -- https://www.cms.gov/medicare/coding-billing/place-of-service-codes/code-sets (possible marketscan uses diff codes)
DECLARE OR REPLACE VARIABLE paid_in_network STRING = 'Y'; -- 'N', 'Y'
DECLARE OR REPLACE VARIABLE facility_or_prof STRING = 'P'; -- 'P' for professional claims , 'F' for faciliy claims


CREATE OR REPLACE TEMPORARY TABLE claims_data AS 
select case when med.procmod = 22 then 'Y' else 'N' end mod22, 
med.proc1 cpt_code,
cpt.procedure_type_c cpt_description,
year(med.svcdate) service_year,
plac.description place_of_service, 
prof.description claim_type,
med.paidntwk paid_in_network,
med.pay allowed_amt
from prod.`clinical-analysis`.all_medical_claims med
inner join prod.`clinical-analysis`.lookup_2026_stdplac plac
    on med.stdplac = plac.stdplac
inner join prod.`clinical-analysis`.salesforce_cpt cpt
    on med.proc1 = cpt.cpt_code 
inner join prod.`clinical-analysis`.lookup_2026_facprof prof
    on med.facprof = prof.facprof
where array_contains(target_cpt, med.proc1)
    and ((med.procmod is null) or (med.procmod = 22)) 
    and med.paidntwk = paid_in_network -- paid INN or OON
    and med.facprof = facility_or_prof -- facility or professional claims
    and array_contains(place_of_service, med.stdplac) -- place of service filters (OP, IP, ASC etc.)
    and med.pay > 0;


WITH yearly_claims AS (
select cd.cpt_code cpt_code,
cd.service_year, 
cd.mod22, 
count(*) count,
round(avg(cd.allowed_amt), 2) avg_allowed_amt,
round(percentile(cd.allowed_amt, 0.25), 2) p25_allowed_amt,
round(percentile(cd.allowed_amt, 0.50), 2) p50_allowed_amt,
round(percentile(cd.allowed_amt, 0.75), 2) p75_allowed_amt,
round(percentile(cd.allowed_amt, 0.90), 2) p90_allowed_amt,
max(cd.cpt_description) cpt_description,
array_join(array_sort(collect_set(cd.place_of_service)), '; ') place_of_service,
max(cd.claim_type) claim_type,
max(cd.paid_in_network) paid_in_network
from claims_data cd
group by cd.mod22, cd.service_year, cd.cpt_code
order by cd.service_year, cd.mod22),

with_baseline AS (
  -- puts the same year's N (no mod 22) values on every row as the baseline
  SELECT
    yc.*,
    MAX(CASE WHEN mod22 = 'N' THEN avg_allowed_amt END) OVER (PARTITION BY cpt_code, service_year) AS n_avg,
    MAX(CASE WHEN mod22 = 'N' THEN p25_allowed_amt END) OVER (PARTITION BY cpt_code, service_year) AS n_p25,
    MAX(CASE WHEN mod22 = 'N' THEN p50_allowed_amt END) OVER (PARTITION BY cpt_code, service_year) AS n_p50,
    MAX(CASE WHEN mod22 = 'N' THEN p75_allowed_amt END) OVER (PARTITION BY cpt_code, service_year) AS n_p75,
    MAX(CASE WHEN mod22 = 'N' THEN p90_allowed_amt END) OVER (PARTITION BY cpt_code, service_year) AS n_p90
  FROM yearly_claims yc
)

SELECT
cpt_code,
service_year,
mod22,
count,
avg_allowed_amt,
CASE WHEN mod22 = 'Y' THEN ROUND(TRY_DIVIDE(avg_allowed_amt - n_avg, n_avg), 3) ELSE '' END AS avg_pct_increase,
p25_allowed_amt,
CASE WHEN mod22 = 'Y' THEN ROUND(TRY_DIVIDE(p25_allowed_amt - n_p25, n_p25), 3) ELSE '' END AS p25_pct_increase,
p50_allowed_amt,
CASE WHEN mod22 = 'Y' THEN ROUND(TRY_DIVIDE(p50_allowed_amt - n_p50, n_p50), 3) ELSE '' END AS p50_pct_increase,
p75_allowed_amt,
CASE WHEN mod22 = 'Y' THEN ROUND(TRY_DIVIDE(p75_allowed_amt - n_p75, n_p75), 3) ELSE '' END AS p75_pct_increase,
p90_allowed_amt,
CASE WHEN mod22 = 'Y' THEN ROUND(TRY_DIVIDE(p90_allowed_amt - n_p90, n_p90), 3) ELSE '' END AS p90_pct_increase,
cpt_description,
place_of_service,
claim_type,
paid_in_network
FROM with_baseline
ORDER BY cpt_code, service_year, mod22



