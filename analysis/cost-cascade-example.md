# Cost Cascade Example: One Product End-to-End

This document walks through the complete cost calculation for a hypothetical finished product, from raw materials to the final cost with the OLUC surcharge.

---

## Product: PA-1023 — Multi-grade Engine Oil 15W-40, 1-Liter Bottle

### Step 1: Raw Material Costs (MP Level)

The following raw materials are used in the bulk formulation PE-0045:

| MP Code | Material | Cost/kg |
|---|---|---|
| MP-0012 | Base Oil Group I | R$ 4.20 |
| MP-0034 | Viscosity Index Improver | R$ 18.50 |
| MP-0056 | Detergent-Dispersant Package | R$ 22.00 |
| MP-0078 | Pour Point Depressant | R$ 35.00 |
| MP-0091 | Antioxidant | R$ 28.00 |

Costs are entered in the CUSTOS_MP tab for the current pricing cycle.

---

### Step 2: Semi-Finished Formulation Cost (PE Level)

**PE-0045 — 15W-40 Bulk Formulation** (cost per 1 kg of bulk)

| MP Code | Quantity (kg) | Cost/kg | Line Cost |
|---|---|---|---|
| MP-0012 | 0.700 | R$ 4.20 | R$ 2.940 |
| MP-0034 | 0.080 | R$ 18.50 | R$ 1.480 |
| MP-0056 | 0.150 | R$ 22.00 | R$ 3.300 |
| MP-0078 | 0.040 | R$ 35.00 | R$ 1.400 |
| MP-0091 | 0.030 | R$ 28.00 | R$ 0.840 |
| **Total** | **1.000 kg** | | **R$ 9.960** |

Formula in RESULTADO tab (PE section):
```
=SUMPRODUCT(
    XLOOKUP(BOM_child_codes, CUSTOS_MP_code, CUSTOS_MP_cost, 0),
    BOM_quantities
)
```

---

### Step 3: Finished Product Cost (PA Level)

**PA-1023 — 15W-40 1L Bottle**

Uses 1.000 liter of PE-0045. Density assumed 0.875 kg/L → 0.875 kg bulk per 1L bottle.

| Component | Type | Qty | Unit Cost | Line Cost |
|---|---|---|---|---|
| PE-0045 (15W-40 Bulk) | PE | 0.875 kg | R$ 9.960 | R$ 8.715 |
| Plastic bottle 1L (HDPE) | Packaging | 1 un | R$ 1.850 | R$ 1.850 |
| Tamper-evident cap | Packaging | 1 un | R$ 0.120 | R$ 0.120 |
| Self-adhesive label | Packaging | 1 un | R$ 0.085 | R$ 0.085 |
| Cardboard display tray (1/12) | Auxiliary | 0.083 un | R$ 0.480 | R$ 0.040 |
| Stretch film (allocated) | Auxiliary | — | — | R$ 0.015 |
| **Subtotal (before OLUC)** | | | | **R$ 10.825** |

---

### Step 4: OLUC Surcharge

PA-1023 is classified under ANP code **LUBR-001** (finished automotive lubricant), which is in the OLUC-applicable group.

| Parameter | Value |
|---|---|
| ANP Code | LUBR-001 |
| ANP Group | OLEOS_LUBRIFICANTES |
| OLUC Applicable | yes |
| OLUC Rate | 12% (from CONFIG!B3) |
| Base Cost | R$ 10.825 |
| OLUC Amount | R$ 10.825 × 0.12 = **R$ 1.299** |

---

### Step 5: Final Cost

| Component | Value |
|---|---|
| Base cost (MP + PE + packaging + aux) | R$ 10.825 |
| OLUC surcharge (12%) | R$ 1.299 |
| **Total production cost per unit** | **R$ 12.124** |

---

## Summary of Cascade

```
MP costs (CUSTOS_MP tab)
    ↓ × recipe quantities
PE-0045 cost: R$ 9.960/kg
    ↓ × 0.875 kg/bottle
PA bulk cost: R$ 8.715
    + packaging + aux: R$ 2.110
    = subtotal: R$ 10.825
    + OLUC 12%: R$ 1.299
    = TOTAL: R$ 12.124 per 1L bottle
```

A change in any raw material cost (e.g., Base Oil Group I increases from R$ 4.20 to R$ 4.80/kg) automatically recalculates:
- PE-0045 cost → R$ 10.380/kg (+R$ 0.420)
- PA-1023 subtotal → R$ 11.190 (+R$ 0.368)
- OLUC → R$ 1.343 (+R$ 0.044)
- Final cost → R$ 12.533 (+R$ 0.412)

No manual recalculation needed — Sheets formulas handle the cascade.
