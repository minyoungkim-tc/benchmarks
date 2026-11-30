WITH CPT_VALS AS (
            SELECT DISTINCT A.* FROM (
                VALUES ('2341229822'),
                        ('2341223120'),
                        ('2341223430'),
                        ('2341223430'),
                        ('2544600000'),
                        ('2743700000'),
                        ('2982229826'),
                        ('2982329826'),
                        ('2982429823'),
                        ('2982723430'),
                        ('2987500000')
            ) AS A (CPT_STRING)
        ),
        
BM_DATA AS (
    SELECT A.HRR_MSA_NAME AS ZIP_MSA
        , A.BENCHMARK_MSA_NAME AS BENCHMARK_MSA
        , CONCAT(B.CPT01, CASE WHEN B.CPT02 IS NULL THEN '00000' ELSE B.CPT02 END) AS IDENTIFIER
        , B.*
    FROM TC_CORE.HEALTH_PLAN.MSA_REROUTE_BENCHMARK A
    LEFT JOIN TC_CORE.HEALTH_PLAN.CONTRACTING_CPT_BENCHMARK B
        ON A.BENCHMARK_MSA_CODE = B.MSA_CODE
    WHERE A.ZIP IN ('43230')
        AND B.CPT01 IN (SELECT DISTINCT LEFT(CPT_STRING, 5) FROM CPT_VALS)
        AND (B.BILATERAL IS NULL OR B.BILATERAL != 'Y')
        AND (B.TG_DIAG IS NULL OR B.TG_DIAG != 'Y')
),

BM_DATA1 AS (
    SELECT * FROM BM_DATA WHERE CPT02 IS NULL
),

BM_DATA2 AS (
    SELECT * FROM BM_DATA WHERE CPT02 IS NOT NULL
),

MATCHES AS (
    SELECT A.CPT_STRING
        , COALESCE(B.IDENTIFIER, C.IDENTIFIER) AS MATCHSTRING
    FROM CPT_VALS A
    LEFT JOIN BM_DATA2 B
        ON A.CPT_STRING = B.IDENTIFIER
    LEFT JOIN BM_DATA1 C
        ON LEFT(A.CPT_STRING,5) = LEFT(C.IDENTIFIER, 5)

)

SELECT DISTINCT 
-- *
 CPT_STRING, MATCHSTRING, most_common_site, client_facing_bm, msa_bm_all, msa_bm_asc, msa_bm_op, msa_ip_bm, procedure_description, ZIP_MSA 
FROM MATCHES A LEFT JOIN BM_DATA B ON A.MATCHSTRING = B.IDENTIFIER
Order by ZIP_MSA, MATCHSTRING

;
