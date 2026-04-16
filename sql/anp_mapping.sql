-- anp_mapping.sql
-- Extracts ANP (Brazilian petroleum regulator) product classification
-- from the ERP regulatory table (obr_produto_anp).
--
-- Purpose: determine which finished products (PA) are subject to the
-- OLUC regulatory surcharge (12% on applicable lubricant products).
--
-- The result of this query is imported into the Google Sheets OLUC tab
-- (Custos_Estrutura_Panther_v2). The OLUC tab is then referenced by the
-- RESULTADO tab via XLOOKUP to apply the surcharge to each PA cost.
--
-- Source table (DAGDA ERP / PostgreSQL):
--   obr_produto_anp
--     item_dagda      -- item code (FK to product master)
--     item_anp        -- ANP 9-digit classification code
--     den_item_anp    -- ANP description
--     unid_medida_anp -- L (oils) or KG (greases)
--     ies_disp_coleta -- S = dispensed (no OLUC) / N = not dispensed (OLUC applies)
--
-- Results (current as of last import):
--   735 items mapped
--   240 with OLUC applicable (ies_disp_coleta = 'N')
--    59 without OLUC / exempt (ies_disp_coleta = 'S')
--
-- OLUC applicability:
--   'N' (not dispensed) → aplica_oluc = 'SIM' — majority of lubricating oils
--   'S' (dispensed)     → aplica_oluc = 'NAO' — greases, 2-stroke, chain oils,
--                         extenders, and other exempt categories

SELECT
    p.cod_produto                   AS product_code,
    p.des_produto                   AS product_name,
    p.tipo_produto                  AS product_type,    -- MP, PE, or PA
    a.cod_anp                       AS anp_code,
    a.des_classificacao             AS anp_description,
    a.grupo_anp                     AS anp_group,

    -- OLUC applicability determined by ANP classification group
    CASE
        WHEN r.oluc_aplicavel = 'S' THEN 'yes'
        WHEN r.oluc_aplicavel = 'N' THEN 'no'
        ELSE                              'n/a'
    END                             AS oluc_applicable,

    -- Surcharge rate (12% when applicable, 0 otherwise)
    CASE
        WHEN r.oluc_aplicavel = 'S' THEN 0.12
        ELSE                              0.00
    END                             AS oluc_rate,

    p.ativo                         AS is_active

FROM
    erp.produtos p
    JOIN erp.anp_classificacao a
        ON p.cod_anp = a.cod_anp
    LEFT JOIN erp.anp_oluc_regras r
        ON a.grupo_anp = r.grupo_anp

WHERE
    p.tipo_produto IN ('PA', 'PE')  -- finished and semi-finished only
    AND p.ativo = TRUE
    AND p.cod_anp IS NOT NULL       -- must have ANP classification

ORDER BY
    oluc_applicable DESC,           -- 'yes' first, then 'no', then 'n/a'
    p.cod_produto;

-- ── Validation query ──────────────────────────────────────────
-- Run this after the main query to verify totals match expectations:
--
-- SELECT
--     oluc_applicable,
--     COUNT(*) AS item_count
-- FROM (
--     -- paste main query here as subquery
-- ) sub
-- GROUP BY oluc_applicable
-- ORDER BY oluc_applicable;
--
-- Expected:
--   yes  → 240
--   no   → 59
--   n/a  → 436
