WITH CPT_VALS AS (
            SELECT DISTINCT A.* FROM (
                VALUES ('6304522600'), -- 22600 + 63045, two level, reordered based on 2024B RVU
                        ('6304522600'), -- 22600 + 63045, three level, reordered based on 2024B RVU
                        ('2261263047'), -- 22612 + 63047
                        ('2261263047'), -- 22612 + 63047 + 63048; top two retained
                        ('2285200000'),
                        ('6472100000'),
                        ('6471800000'),
                        ('2098200000'),
                        ('6462800000'),
                        ('6462864629'),
                        ('6455500000'),
                        ('2201500000'),
                        ('1202000000')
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
    WHERE A.ZIP IN ('67201')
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
 CPT_STRING, MATCHSTRING, most_common_site, client_facing_bm, msa_bm_all, msa_bm_asc, msa_bm_op, msa_ip_bm, procedure_description, ZIP_MSA 
FROM MATCHES A LEFT JOIN BM_DATA B ON A.MATCHSTRING = B.IDENTIFIER
Order by ZIP_MSA, MATCHSTRING
;
