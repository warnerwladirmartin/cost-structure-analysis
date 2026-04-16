# BOM Structure: MP → PE → PA

## Overview

The bill of materials has three levels. Costs flow downward: raw material costs are the input, and finished product costs are the output.

```
Level 1: MP (Raw Materials)         721 items  (712 purchased, 9 produced internally)
         ↓ formulation recipes (2,161 component lines)
Level 2: PE (Semi-Finished/Bulk)    400 formulations
         ↓ packaging recipes (2,806 component lines)
Level 3: PA (Finished Products)     537 active in RESULTADO
                                    (464 with BOM entries, 75 with no structure)
```

## Level 1: MP — Raw Materials

- **Items**: 721 active raw materials — 712 purchased externally, 9 produced internally
- **Costs**: entered manually by the analyst each pricing cycle via the `reajuste_pct` column in `CUSTOS_MP`
- **Typical items**: base oils, performance additives, viscosity index improvers, thickeners, solvents, plastic bottles, caps, labels, cardboard packaging
- **Unit**: cost per kg or cost per liter, depending on the material

The analyst sets `reajuste_pct` for each MP that has changed. The formula `custo_ajustado = custo_corrigido_sem_ipi * (1 + reajuste_pct)` produces the current unit cost used by all downstream calculations.

## Level 2: PE — Semi-Finished / Bulk Formulations

- **Items**: 400 bulk formulations (GRANEL and BALDE types)
- **Costs**: calculated automatically from ESTRUTURA_PEs
- **Total BOM lines**: 2,161 MP-to-PE relationships
- **Formula logic**:
  ```
  PE custo_total = SUMIFS(ESTRUTURA_PEs[preco_final],
                          ESTRUTURA_PEs[cod_item_pai], cod_pe)
  ```
  where `preco_final = quantidade * XLOOKUP(componente → CUSTOS_MP[custo_ajustado])`

### Example: PE bulk formulation (illustrative)

| Component | Qty per kg | Unit Cost | Line Cost |
|---|---|---|---|
| Base Oil Group I | 0.720 kg | 4.20 | 3.024 |
| Viscosity Index Improver | 0.080 kg | 18.50 | 1.480 |
| Detergent Package | 0.150 kg | 22.00 | 3.300 |
| Pour Point Depressant | 0.050 kg | 35.00 | 1.750 |
| **Total (1.000 kg)** | | | **9.554** |

## Level 3: PA — Finished Packaged Products

- **Items**: 537 active PAs in RESULTADO
- **464 PAs** have at least one BOM entry in ESTRUTURA_PAs
- **75 PAs** have no BOM structure — see `docs/gaps-75-pas.md`
- **Costs**: calculated automatically from ESTRUTURA_PAs + OLUC

### Component types in ESTRUTURA_PAs (2,806 total lines)

| Type | Lines | Description |
|---|---|---|
| MP | 2,231 | Direct raw material components (packaging, auxiliaries) |
| GRANEL | 456 | Bulk PE formulation components |
| BALDE | 119 | Sub-assembly PE components |

### Formula logic:

```
PA custo_producao = SUMIFS(ESTRUTURA_PAs[preco_total],
                           ESTRUTURA_PAs[cod_item_pai], cod_pa)

where preco_total = quantidade * XLOOKUP(componente →
    IF tipo = MP:     CUSTOS_MP[custo_ajustado]
    IF tipo = GRANEL: PE_RESUMO[custo_total]
    IF tipo = BALDE:  PE_RESUMO[custo_total])
```

### Example: PA finished product (illustrative)

| Component | Type | Qty | Unit Cost | Line Cost |
|---|---|---|---|---|
| 15W-40 bulk formulation | GRANEL | 1.000 L | 9.554 | 9.554 |
| Plastic bottle 1L | MP | 1 un | 1.850 | 1.850 |
| Cap | MP | 1 un | 0.120 | 0.120 |
| Label | MP | 1 un | 0.085 | 0.085 |
| Cardboard sleeve | MP | 0.125 un | 0.240 | 0.030 |
| **Subtotal (custo_producao)** | | | | **11.639** |
| OLUC (12%, if applicable) | — | — | — | 1.397 |
| **custo_c_oluc** | | | | **13.036** |

## Cascade Diagram

```
CUSTOS_MP
  cod_item │ custo_ajustado = custo_sem_ipi * (1 + reajuste_pct)
           │
           ▼ XLOOKUP by componente code
ESTRUTURA_PEs
  cod_item_pai │ componente │ quantidade │ preco (XLOOKUP) │ preco_final = qty * preco
               │
               ▼ SUMIFS by cod_item_pai
PE_RESUMO
  cod_pe │ custo_total = SUMIFS(ESTRUTURA_PEs[preco_final])
         │
         ▼ XLOOKUP by componente code (GRANEL/BALDE → PE_RESUMO; MP → CUSTOS_MP)
ESTRUTURA_PAs
  cod_item_pai │ componente │ tipo │ quantidade │ preco_unit (XLOOKUP) │ preco_total = qty * preco
               │
               ▼ SUMIFS by cod_item_pai
RESULTADO
  cod_pa │ custo_producao = SUMIFS(ESTRUTURA_PAs[preco_total])
         │ oluc_flag = XLOOKUP(OLUC tab)
         │ oluc_valor = IF(flag="SIM", custo_producao * 12%, 0)
         │ custo_c_oluc = custo_producao + oluc_valor
```

A single change to `reajuste_pct` in CUSTOS_MP propagates through all four formula layers and updates every affected PA cost in RESULTADO automatically.
