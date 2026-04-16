# Manufacturing Cost Structure — BOM Cascade with Regulatory Surcharge

Google Sheets workbook that calculates production cost for a lubricant manufacturer. Maps the full cost cascade from raw materials through semi-finished bulk formulations to finished packaged products, with automatic application of the OLUC regulatory surcharge.

## Overview

The company's ERP stores component structures at three levels: raw materials (MP), semi-finished bulk formulations (PE), and finished packaged products (PA). This project extracts the BOM from the ERP, validates it, and loads it into an 8-tab Google Sheets workbook where costs cascade automatically — changing a single MP cost reajuste propagates through all downstream PEs and PAs.

## Key Highlights

- **3-level BOM cascade**:
  - Raw Materials (MP): 721 items — 712 purchased externally, 9 produced internally
  - Semi-Finished / Bulk (PE): 400 formulations — cost calculated via XLOOKUP into MP costs
  - Finished Products (PA): 537 active PAs in RESULTADO (464 total in BOM, 75 without complete structure)
- **Auto-recalculation**: changing one MP `reajuste` column cascades through ESTRUTURA_PEs → PE_RESUMO → ESTRUTURA_PAs → RESULTADO without any manual step
- **OLUC integration**: 12% ANP regulatory surcharge applied automatically based on `ies_disp_coleta` flag from the ERP's `obr_produto_anp` table — 735 items mapped, 240 subject to OLUC
- **Pricing engine integration**: RESULTADO column H (`custo_c_oluc`) feeds directly into EP_MOTOR v3.0 via `lerCustos_()` function
- **75 PAs without BOM structure** identified across 3 groups — documented in `docs/gaps-75-pas.md`

## Formula Cascade

```
CUSTOS_MP       (manual reajuste input)
    → ESTRUTURA_PEs  (XLOOKUP from CUSTOS_MP, preco_final = qty * unit_price)
    → PE_RESUMO      (SUMIFS from ESTRUTURA_PEs — one row per PE)
    → ESTRUTURA_PAs  (XLOOKUP from CUSTOS_MP or PE_RESUMO)
    → RESULTADO      (SUMIFS from ESTRUTURA_PAs + OLUC surcharge)
```

## OLUC Surcharge

OLUC (Obrigacao de Coleta de Oleo Usado Lubrificante) is a 12% surcharge mandated by Brazil's ANP on certain lubricant products. Composed of 11% (oleo) + 1% (frascos). Applicability is derived from the ERP's `obr_produto_anp` table: `ies_disp_coleta = 'N'` means not exempt (OLUC applies); `'S'` means exempt.

```
PA product
    │
    │  XLOOKUP into OLUC tab (populated from ERP anp_mapping.sql)
    ▼
ies_disp_coleta flag
    │
    │  'N' (not dispensed) → custo_oluc = custo_producao * 12%
    │  'S' (dispensed)     → custo_oluc = 0
    ▼
custo_c_oluc = custo_producao + custo_oluc
```

## Repository Structure

```
cost-structure-analysis/
├── sql/
│   └── anp_mapping.sql             # Query to extract ANP classification from ERP (feeds OLUC tab)
├── docs/
│   ├── structure.md                # All 8 tabs: columns, formulas, row counts
│   ├── bom-structure.md            # MP → PE → PA cascade with data volumes
│   ├── oluc-rules.md               # OLUC calculation rules and applicability
│   ├── gaps-75-pas.md              # 75 PAs without BOM structure — 3 groups
│   └── integration.md              # How RESULTADO feeds EP_MOTOR pricing engine
├── analysis/
│   └── cost-cascade-example.md     # Worked example: one product end-to-end
├── .gitignore
└── README.md
```

## Technology Stack

| Layer | Technology |
|---|---|
| Source data | PostgreSQL (DAGDA ERP) |
| Data extraction | SQL queries |
| Cost modeling | Google Sheets (formula-driven, 8 tabs) |
| Pricing engine | EP_MOTOR_PRECIFICACAO v3.0 (Google Apps Script) |
| Regulatory compliance | ANP/Brazil OLUC rules |

## 8-Tab Workbook Structure

| Tab | Records | Purpose |
|---|---|---|
| CONFIG | 5 params | Global parameters: OLUC rates, data_referencia, versao |
| CUSTOS_MP | 721 items | Raw material costs — manual reajuste input |
| ESTRUTURA_PEs | 2,161 lines | PE component breakdown (MP quantities + costs) |
| PE_RESUMO | 400 PEs | Total cost per PE (SUMIFS) |
| ESTRUTURA_PAs | 2,806 lines | PA component breakdown (GRANEL + BALDE + MP aux) |
| OLUC | 735 items | ANP classification and OLUC flag per item |
| RESULTADO | 537 PAs | Final production cost per PA with OLUC applied |
| HISTORICO | (empty) | Future: cost snapshots via Apps Script |

## Data Volumes

| Level | Items | Description |
|---|---|---|
| MP | 721 | Raw materials (712 purchased, 9 produced) |
| PE | 400 | Bulk formulations / semi-finished |
| PA in BOM | 464 | Finished products with at least partial structure |
| PA in RESULTADO | 537 | Active PAs with calculated cost |
| PA without BOM | 75 | Identified gaps — see docs/gaps-75-pas.md |
| ANP classified | 735 | Products with regulatory code (OLUC tab) |
| OLUC applicable | 240 | Subject to 12% surcharge (ies_disp_coleta = 'N') |
| OLUC exempt | 59 | Explicitly exempt (ies_disp_coleta = 'S') |
| ESTRUTURA_PAs MP lines | 2,231 | Direct MP components in PA structures |
| ESTRUTURA_PAs GRANEL lines | 456 | PE/bulk components in PA structures |
| ESTRUTURA_PAs BALDE lines | 119 | Sub-assembly components in PA structures |
