# OLUC Rules

## What is OLUC?

OLUC stands for **Obrigação de Recolhimento ao Fundo de Universalização** (Collection Obligation to the Universalization Fund). It is a 12% surcharge mandated by Brazil's **ANP** (Agência Nacional do Petróleo, Gás Natural e Biocombustíveis) on certain lubricant and oil products.

The surcharge is collected by the manufacturer and remitted to the ANP. It must be accounted for in the product cost and reflected in the transfer price.

## Rate

| Parameter | Value |
|---|---|
| Rate | 12% of the product cost |
| Base | Production cost (before commercial margin) |
| Frequency | Applied per unit produced |
| Remittance | Monthly, to ANP |

## Applicability

OLUC applicability is determined by the product's ANP classification code. Each product in the ERP is linked to an ANP code via the regulatory table.

| Classification | OLUC | Count |
|---|---|---|
| Applicable (lubricant base oils, finished lubricants) | Yes (12%) | 240 products |
| Explicitly exempt (e.g., greases, waxes) | No (0%) | 59 products |
| Not applicable (packaging, non-lubricant) | N/A | 436 products |

## Determination Logic

```sql
CASE
    WHEN anp_group IN ('OLEOS_LUBRIFICANTES', 'OLEOS_BASE') THEN 'yes'
    WHEN anp_group IN ('GRAXAS', 'CERAS')                   THEN 'no'
    ELSE                                                          'n/a'
END
```

See `sql/anp_mapping.sql` for the full extraction query.

## Spreadsheet Implementation (OLUC Tab)

The OLUC tab contains:

| Column | Description |
|---|---|
| Product Code | PA product code |
| ANP Code | Regulatory classification code |
| ANP Description | Human-readable classification |
| OLUC Applicable | yes / no / n/a |
| Base Cost | Cost before OLUC (from RESULTADO tab) |
| OLUC Amount | Base Cost × 12% (if applicable, else 0) |
| Total Cost with OLUC | Base Cost + OLUC Amount |

The RESULTADO tab references the OLUC tab to get the final cost with surcharge.

## CONFIG Tab Parameter

The OLUC rate is stored in the CONFIG tab (cell B3) so it can be updated without modifying formulas:

```
CONFIG!B3 = 0.12
```

All OLUC calculations reference this cell:

```
=IF(OLUC!D2="yes", E2 * CONFIG!$B$3, 0)
```

This means if the ANP changes the rate, a single cell update propagates to all 240 applicable products.

## Important Notes

- OLUC is applied at the **PA level** (finished product), not at the PE or MP level
- Products without an ANP classification code are treated as `n/a` (no surcharge)
- The HISTORICO tab snapshots include the OLUC rate used in each version, ensuring historical reproducibility
