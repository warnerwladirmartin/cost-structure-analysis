# Integration: Cost Structure → Pricing Engine

## Overview

The cost workbook (Custos_Estrutura_Panther_v2) is the upstream data source for the pricing engine (EP_MOTOR_PRECIFICACAO v3.0). Costs flow one-way: cost workbook calculates → pricing engine reads.

```
Custos_Estrutura_Panther_v2
  RESULTADO tab, column H (custo_c_oluc)
       │
       │  Apps Script lerCustos_() function
       │  reads by SKU code
       ▼
EP_MOTOR_PRECIFICACAO v3.0
  TABELA_NOVA tab, column F (CUSTO PROD)
       │
       │  drives CUSTO_TOTAL%, MARGEM_MIN, MARGEM_ALVO,
       │  PRECO_MINIMO, PRECO_SUGERIDO
       ▼
  Exported price tables (Google Drive)
```

---

## Data Flow Detail

### Source: RESULTADO tab, column H (custo_c_oluc)

- 537 PA rows with calculated cost
- Column H = `custo_producao + oluc_valor` (final production cost including OLUC surcharge)
- Indexed by `cod_item` in column A (PA code, e.g. PA00400)

### Consumer: EP_MOTOR `lerCustos_()` function

The Apps Script function reads from the cost workbook by Sheet ID. The ID is configured in EP_MOTOR's CONFIG tab, cell B5.

```javascript
// Conceptual flow of lerCustos_() in EP_MOTOR v3.0:
// 1. Opens Custos_Estrutura_Panther_v2 by Sheet ID (CONFIG!B5)
// 2. Reads RESULTADO tab columns A (cod_item) and H (custo_c_oluc)
// 3. Builds a lookup map: cod_item → custo_c_oluc
// 4. For each row in TABELA_NOVA, writes matched cost into column F (CUSTO_PROD)
```

### Destination: TABELA_NOVA, column F (CUSTO PROD)

- Once CUSTO_PROD is populated, the engine computes:
  - `CUSTO_TOTAL%` (col K) = CUSTO_PROD + FRETE% + COMISSAO% + IMPOSTOS% + CUSTO_FINANCEIRO%
  - `PRECO_MINIMO` (col N) = CUSTO_PROD / (1 - CUSTO_TOTAL% - MARGEM_MIN%)
  - `PRECO_SUGERIDO` (col O) = CUSTO_PROD / (1 - CUSTO_TOTAL% - MARGEM_ALVO%)
  - `MARGEM_REAL%` (col V) and `MARGEM_REAL R$` (col W) from actual prices

---

## Configuration

| Setting | Location | Value |
|---|---|---|
| Cost workbook Sheet ID | EP_MOTOR CONFIG!B5 | `1H2BLC0djM_KLk_skdRaKJx48hlQvHk0CURw-_k9VWnc` |
| Source tab | hardcoded in lerCustos_() | `RESULTADO` |
| Source column (code) | hardcoded in lerCustos_() | A |
| Source column (cost) | hardcoded in lerCustos_() | H (custo_c_oluc) |

---

## Coverage

| Situation | Count | Behavior in EP_MOTOR |
|---|---|---|
| PA with complete cost | 537 | CUSTO_PROD populated; full margin calculation available |
| PA without BOM structure | 75 | CUSTO_PROD blank; PRECO_SUGERIDO not calculable |

The 75 PAs without BOM structure (see `docs/gaps-75-pas.md`) will have no `custo_c_oluc` in RESULTADO, causing blank `CUSTO_PROD` in the motor for those SKUs.

---

## Recalculation Cycle

When the analyst updates MP costs in the cost workbook:

1. Analyst updates `reajuste_pct` for changed MPs in `CUSTOS_MP`
2. Google Sheets recalculates automatically — entire cascade updates in seconds
3. RESULTADO column H reflects new costs immediately
4. In EP_MOTOR: run "Recalcular Margens" (or equivalent trigger for `lerCustos_()`)
5. TABELA_NOVA column F updates with new costs
6. All margin and price columns recalculate

No manual data transfer between spreadsheets is needed. The Apps Script reads the live RESULTADO tab each time it runs.

---

## Notes

- Both workbooks live in Google Drive; no file download/upload step is required
- If Custos_Estrutura_Panther_v2 is renamed or its ID changes, CONFIG!B5 in EP_MOTOR must be updated
- The HISTORICO tab (currently empty) is planned to store timestamped snapshots of RESULTADO — once implemented via Apps Script, it will provide audit trails for each pricing cycle
