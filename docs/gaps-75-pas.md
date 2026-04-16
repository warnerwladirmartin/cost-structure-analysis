# Gaps: 75 PAs Without BOM Structure

## Overview

Of the 537 active PAs in RESULTADO, 75 have no BOM structure registered in ESTRUTURA_PAs. These products show blank `custo_producao` and cannot be priced by the engine until their structures are resolved.

The 75 PAs are divided into three groups based on their situation:

---

## Group 1 — 34 PAs: Historical cost exists, no BOM

These products have a `custo_anterior` value from a previous pricing cycle but no component structure in the current workbook.

**Possible causes**:
- BOM exists in the ERP (DAGDA) but was not extracted in the initial data pull
- BOM was deleted or archived in the ERP at some point
- Structure was maintained in a separate legacy spreadsheet

**Required action**: Consult DAGDA for the current BOM. Query `est_estrutura_produto` or equivalent ERP table for each of these codes. If found, import into ESTRUTURA_PAs. If the ERP structure is absent, reconstruct from the R&D formulation records.

**Interim workaround**: Use `custo_anterior` as a placeholder cost while the BOM is being recovered. Flag the product in the `situacao` column as "SEM_ESTRUTURA".

---

## Group 2 — 17 PAs: Base oils / bulk Energy Petro products

These are base oils or bulk lubricants sold under the Energy Petro brand, typically in large containers (IBC, 1000L, drums).

**Open question**: Is the cost a direct purchase price (MP-style), or does the product have its own multi-component structure?

**Decision required**:
- If cost is direct (purchased as-is or repackaged without formulation): add the product to CUSTOS_MP with cost entered manually, and create a single-line ESTRUTURA_PAs entry with `tipo = MP` and `quantidade = 1`
- If cost requires a formulation: extract the structure from DAGDA and add to ESTRUTURA_PEs / PE_RESUMO, then link from ESTRUTURA_PAs

**Contact**: Procurement team or the responsible product manager for Energy Petro private-label items.

---

## Group 3 — 24 PAs: New products, no history

These are recently created products with no `custo_anterior` and no BOM. They exist in the product master but have never been through a full costing cycle.

**Required action**: Full BOM registration is needed from scratch. Steps:
1. Obtain the formulation from R&D / product development
2. Register all component MPs in CUSTOS_MP (if not already present)
3. Register the PE formulation in ESTRUTURA_PEs (if applicable)
4. Add the PE to PE_RESUMO
5. Register the PA structure in ESTRUTURA_PAs
6. RESULTADO will auto-calculate once the structure is in place

**Priority**: These products cannot be included in any pricing cycle until their BOM is complete. Coordinate with R&D for each new product's recipe and packaging specification.

---

## Impact on Pricing Engine

The 75 PAs without BOM structure show blank `custo_c_oluc` in RESULTADO column H. The EP_MOTOR pricing engine reads this column via `lerCustos_()`. When cost is blank, the `CUSTO_PROD` field in TABELA_NOVA will be empty for those SKUs, which means:
- No `PRECO_SUGERIDO` can be calculated
- `MARGEM_REAL` will be meaningless
- The `ALERTA` column may flag these as anomalies

Resolving Group 1 (34 PAs with historical cost) should be prioritized as these likely represent active products that are currently being sold.
