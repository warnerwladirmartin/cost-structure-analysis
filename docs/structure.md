# Workbook Structure — Custos_Estrutura_Panther_v2

8-tab Google Sheets workbook. Data flows left to right: CONFIG → CUSTOS_MP → ESTRUTURA_PEs → PE_RESUMO → ESTRUTURA_PAs → OLUC → RESULTADO → HISTORICO.

```
CONFIG
  └─ CUSTOS_MP (manual input)
       └─ ESTRUTURA_PEs (XLOOKUP)
            └─ PE_RESUMO (SUMIFS)
                 └─ ESTRUTURA_PAs (XLOOKUP)
                      └─ RESULTADO (SUMIFS + OLUC)
                                        └─ HISTORICO (future snapshots)
```

---

## Tab 1: CONFIG

**Purpose**: Global parameters referenced by all formula tabs.

| Parameter | Value |
|---|---|
| OLUC_TOTAL | 12% |
| OLUC_OLEO | 11% |
| OLUC_FRASCOS | 1% |
| data_referencia | current pricing cycle date |
| versao | workbook version string |

---

## Tab 2: CUSTOS_MP

**Purpose**: Raw material costs. The only manual-input tab. Analyst updates `reajuste_pct` each pricing cycle; all downstream costs recalculate automatically.

**Rows**: 721 items

| Column | Name | Description |
|---|---|---|
| A | cod_item | MP code |
| B | descricao | MP description |
| C | unid | Unit of measure |
| D | tipo | C (purchased) or P (produced internally) |
| E | custo_anterior | Cost from previous cycle |
| F | custo_corrigido_sem_ipi | Corrected cost excluding IPI tax |
| G | custo_corrigido_com_ipi | Corrected cost including IPI tax |
| H | reajuste_pct | **Manual input** — adjustment percentage for this cycle |
| I | custo_ajustado | `= F * (1 + H)` — final adjusted cost |
| J | ipi | IPI tax rate |

**Formula**: `I = F * (1 + H)`

---

## Tab 3: ESTRUTURA_PEs

**Purpose**: Component breakdown for each PE (semi-finished/bulk formulation). Lists every MP that goes into each PE with quantities and unit costs.

**Rows**: 2,161 lines

| Column | Name | Description |
|---|---|---|
| A | cod_item_pai | PE parent code |
| B | descricao_pai | PE parent description |
| C | componente | MP component code |
| D | descricao_componente | MP component description |
| E | quantidade | Quantity of component per unit of PE |
| F | preco | `= XLOOKUP(C, CUSTOS_MP[cod_item], CUSTOS_MP[custo_ajustado])` |
| G | preco_final | `= E * F` — extended line cost |

**Formulas**:
- `F = XLOOKUP` from `CUSTOS_MP` by component code → unit cost
- `G = E * F`

---

## Tab 4: PE_RESUMO

**Purpose**: One row per PE with total calculated cost. Intermediate summary used by ESTRUTURA_PAs.

**Rows**: 400 PEs

| Column | Name | Description |
|---|---|---|
| A | cod_pe | PE code |
| B | custo_total | `= SUMIFS(ESTRUTURA_PEs[preco_final], ESTRUTURA_PEs[cod_item_pai], A)` |

**Formula**: `B = SUMIFS` from `ESTRUTURA_PEs`

---

## Tab 5: ESTRUTURA_PAs

**Purpose**: Component breakdown for each PA (finished packaged product). Each PA is composed of GRANEL (bulk PE), BALDE (sub-assembly PE), and MP auxiliaries such as packaging.

**Rows**: 2,806 lines
- 2,231 MP component lines
- 456 GRANEL (bulk formulation) component lines
- 119 BALDE (sub-assembly) component lines

| Column | Name | Description |
|---|---|---|
| A | cod_item_pai | PA parent code |
| B | descricao_pai | PA parent description |
| C | componente | Component code (MP or PE) |
| D | descricao_componente | Component description |
| E | tipo | MP, GRANEL, or BALDE |
| F | quantidade | Quantity of component per unit of PA |
| G | preco_unit | `= XLOOKUP` from `CUSTOS_MP` or `PE_RESUMO` depending on tipo |
| H | preco_total | `= F * G` |

**Formula**: `G = XLOOKUP` — resolves from `CUSTOS_MP[custo_ajustado]` for MPs, or from `PE_RESUMO[custo_total]` for GRANEL/BALDE components

---

## Tab 6: OLUC

**Purpose**: ANP regulatory classification and OLUC flag per item. Populated from `sql/anp_mapping.sql` extract against the ERP's `obr_produto_anp` table.

**Rows**: 735 items

| Column | Name | Description |
|---|---|---|
| A | cod_item | Item code |
| B | descricao | Item description |
| C | cod_anp | ANP 9-digit code |
| D | descricao_anp | ANP classification description |
| E | un_anp | ANP unit (L for oils, KG for greases) |
| F | disp_coleta | `S` = dispensed (no OLUC) / `N` = not dispensed (OLUC applies) |
| G | aplica_oluc | `SIM` or `NAO` — derived from disp_coleta |

**OLUC applicability**:
- `disp_coleta = 'N'` → `aplica_oluc = 'SIM'` (majority of lubricating oils)
- `disp_coleta = 'S'` → `aplica_oluc = 'NAO'` (greases, 2-stroke, chain oils, extenders, etc.)

---

## Tab 7: RESULTADO

**Purpose**: Final production cost per PA product with OLUC surcharge applied. This is the primary output tab. Column H feeds the pricing engine.

**Rows**: 537 active PAs

| Column | Name | Description |
|---|---|---|
| A | cod_item | PA code |
| B | descricao | PA description |
| C | unid | Unit of measure |
| D | custo_producao | `= SUMIFS(ESTRUTURA_PAs[preco_total], ESTRUTURA_PAs[cod_item_pai], A)` |
| E | situacao | Status flag |
| F | custo_anterior | Cost from previous cycle (reference) |
| G | oluc_flag | `= XLOOKUP(A, OLUC[cod_item], OLUC[aplica_oluc])` |
| H | oluc_valor | `= IF(G = "SIM", D * CONFIG!OLUC_TOTAL, 0)` |
| I | custo_c_oluc | `= D + H` — **final cost with OLUC; read by EP_MOTOR** |

**Formulas**:
- `D = SUMIFS` from `ESTRUTURA_PAs`
- `G = XLOOKUP` from `OLUC` tab
- `H = IF(oluc_flag = "SIM", D * 12%, 0)`
- `I = D + H`

---

## Tab 8: HISTORICO

**Purpose**: Time-series snapshots of production costs per PA. Empty as of v2 — future implementation via Apps Script.

**Planned columns**:

| Column | Name | Description |
|---|---|---|
| A | data_snapshot | Date of the snapshot |
| B | cod_item | PA code |
| C | custo_total | Production cost at snapshot date |
| D | custo_c_oluc | Cost with OLUC at snapshot date |

**Future implementation**: Apps Script will copy RESULTADO values (paste-as-values) into HISTORICO at the end of each pricing cycle, producing an immutable cost history.
