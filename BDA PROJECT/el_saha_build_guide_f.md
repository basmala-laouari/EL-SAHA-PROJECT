# README — Script Execution Order & User Guide

This is the operational README — the one a reader follows to rebuild the project from scratch. It lists every script in execution order, the user to run it as, the site to run it on, and the expected output. It is different from the main project README (which contains the narrative report); this one is the "how to build it" guide.

## EL_SAHA — Build From Scratch

* **Last updated:** 2026-11-25
* **Purpose:** Reproduce the EL_SAHA distributed database in the correct order.
* **Author:** Student
* **Institution:** USTO-MB — Master I Advanced Databases

### Environment prerequisites

| Site | IP | DB name | Instance |
| :--- | :--- | :--- | :--- |
| SITE_CENTRAL | 192.168.56.101 | ORCL | orcl |
| SITE_SOINS | 192.168.56.102 | ORCL | orcl |
| SITE_LABO | 192.168.56.103 | ORCL | orcl |

Before starting, verify:

*  Oracle 10g installed on all 3 VMs
*  Listeners running on all 3 VMs (`lsnrctl status` -> shows `HOST=192.168.56.10X`, `PORT=1521`)
* `tnsnames.ora` on all 3 VMs has `CENTRAL_DB`, `SOINS_DB`, `LABO_DB` aliases
* `tnsping SOINS_DB` and `tnsping LABO_DB` return `OK` from CENTRAL
*  Firewall rules opened (ICMP + TCP 1521 + Oracle executables) — see §2.3 of the main README
*  All 3 VMs ping each other on `192.168.56.10X`
*  Folder `C:\EL_SAHA\` exists on all 3 VMs with all `.sql` files

### Accounts used across the project

| Account | Where | Purpose | Password |
| :--- | :--- | :--- | :--- |
| SYS (as SYSDBA) | All 3 VMs | One-time install & DBID change | (install-time) |
| SYSTEM | All 3 VMs | Admin (roles, users, grants) | (install-time) |
| ELSAHA_ADMIN | All 3 VMs | Application schema owner | [PASSWORD] |
| ELSAHA_GLOBAL | CENTRAL only | Full co-located schema | [PASSWORD] |
| LNK_CENTRAL | SOINS, LABO | DB Link minimal-priv account | [PASSWORD] |
| TEST_USER_A | SOINS, LABO | Lot 5 concurrency tests | [PASSWORD] |
| TEST_USER_B | SOINS, LABO | Lot 5 concurrency tests | [PASSWORD] |
| USR_* (7 users) | CENTRAL | Lot 6 security tests | [PASSWORD], etc. |


---

## Full execution plan

The order matters. Each script depends on the ones before it.

### Phase 0 — Infrastructure (one-time, all 3 VMs)

| Step | On | As | Action |
| :--- | :--- | :--- | :--- |
| 0.1 | All 3 VMs | SYS | Configure `listener.ora` with the correct IP  |
| 0.2 | All 3 VMs | SYS | Configure `tnsnames.ora` with `CENTRAL_DB`, `SOINS_DB`, `LABO_DB` (see main README §4.2) |
| 0.3 | SOINS, LABO | SYS | Change DBID with `nid` if clones of CENTRAL (see main README §3) |
| 0.4 | All 3 VMs | Admin prompt | Add firewall rules for ICMP + port 1521 + Oracle executables |
| 0.5 | CENTRAL | Admin prompt | `tnsping SOINS_DB` and `tnsping LABO_DB` -> both must return `OK` |

No SQL scripts in this phase. All configuration is done via Oracle Net files and Windows firewall rules.(see infrastructure document for details and help if needed)

### Phase 1 — Lot 1: Schema + data + validation

#### Step 1.1 — Create the application schema on ALL 3 VMs

| On | As | Action |
| :--- | :--- | :--- |
| CENTRAL, SOINS, LABO | SYS AS SYSDBA | Run the block below (once per site) |

```sql
CREATE USER ELSAHA_ADMIN IDENTIFIED BY "[PASSWORD]"
  DEFAULT TABLESPACE USERS QUOTA UNLIMITED ON USERS;
GRANT CONNECT, RESOURCE, CREATE VIEW, CREATE DATABASE LINK, CREATE SYNONYM TO ELSAHA_ADMIN;
GRANT EXECUTE ON DBMS_CRYPTO TO ELSAHA_ADMIN;
```

#### Step 1.2 — Load the schema and full dataset

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_ADMIN | `01_creation_EL_SAHA_v2.sql` | 18 tables created, 16 sequences, 17 indexes |
| CENTRAL | ELSAHA_ADMIN | `02_peupler_EL_SAHA_v2.sql` | 4 cliniques, 50 patients, 15 medecins, 100 RDV, 70 consultations, 50 ordonnances, 25 medicaments, 80 factures, 62 paiements, etc. |
| SOINS | ELSAHA_ADMIN | `01_creation_EL_SAHA_v2.sql` | Same 18 tables (empty) |
| SOINS | ELSAHA_ADMIN | `02_peupler_EL_SAHA_v2.sql` | Same 450+ rows (before fragmentation) |
| LABO | ELSAHA_ADMIN | `01_creation_EL_SAHA_v2.sql` | Same 18 tables (empty) |
| LABO | ELSAHA_ADMIN | `02_peupler_EL_SAHA_v2.sql` | Same 450+ rows (before fragmentation) |

#### Step 1.3 — Validate the schema (Lot 1 deliverable)

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_ADMIN | `00_lot1_checks.sql` | Row counts, 0 orphans, 10 representative queries all return data |
| CENTRAL | ELSAHA_ADMIN | `01_lot1_classification.sql` | ~150 rows classifying every column |

### Phase 2 — Lot 3: Fragmentation

#### Step 2.1 — Fragment CENTRAL

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_ADMIN | `20_fragment_central.sql` | Keeps `CLINIQUE`, `SERVICE`, `MEDECIN`, `CHAMBRE`, `PATIENT`, `FACTURE`, `PAIEMENT`. Empties all other tables. |

#### Step 2.2 — Fragment SOINS

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| SOINS | ELSAHA_ADMIN | `22_fragment_soins.sql` | Keeps `RENDEZ_VOUS`, `CONSULTATION`, `ORDONNANCE`, `PRESCRIPTION`, `HOSPITALISATION`. Empties all other tables. |

#### Step 2.3 — Fragment LABO manually (no numbered script — keep only MEDICAMENT, ACTE, ANALYSE, DEMANDE_ANALYSE, ACTE_CONSULTATION)

| On | As | Action |
| :--- | :--- | :--- |
| LABO | ELSAHA_ADMIN | Disable FKs, `DELETE FROM` `PATIENT`, `MEDECIN`, `CLINIQUE`, `SERVICE`, `CHAMBRE`, `RENDEZ_VOUS`, `CONSULTATION`, `ORDONNANCE`, `PRESCRIPTION`, `HOSPITALISATION`, `FACTURE`, `PAIEMENT`, then `ENABLE NOVALIDATE` |

#### Step 2.4 — Create the reconstruction views on CENTRAL

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_ADMIN | `25_fragment_views.sql` | `V_DEMANDE_ANALYSE_GLOBAL=60`, `V_FACTURE_GLOBAL=80`, `V_PAIEMENT_GLOBAL=62` |

#### Step 2.5 — Split DEMANDE_ANALYSE (derived horizontal by parent period)

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_ADMIN | `23_fragment_demande_analyse.sql` | `LABO=24` (recent), `CENTRAL=36` (archive), view=60 |

#### Step 2.6 — Split FACTURE + PAIEMENT (derived horizontal by parent period)

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_ADMIN | `24_fragment_facture.sql` | CENTRAL `FACTURE=40`, SOINS `FACTURE=40`, CENTRAL `PAIEMENT=30`, SOINS `PAIEMENT=32` |

#### Step 2.7 — Prove the fragmentation properties

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_ADMIN | `21_lot3_proofs.sql` | All proofs pass; `INTERSECT` returns 0 rows |

### Phase 3 — Lot 4: Distributed layer

#### Step 3.1 — Create the remote minimal-privilege account

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| SOINS | SYSTEM | `31_synonyms_remote.sql` (Part A) | `LNK_CENTRAL` created, 28 grants, 7 public synonyms |
| LABO | SYSTEM | `31_synonyms_remote.sql` (Part B) | `LNK_CENTRAL` created, 20 grants, 5 public synonyms |

#### Step 3.2 — Create links, synonyms, and 4 global views

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_ADMIN | `32_global_views.sql` | `LINK_SOINS`, `LINK_LABO`, 10 synonyms, 4 views; `V_GLOBAL_FULL_CONSULTATION=70` |

#### Step 3.3 — Run the 5 distributed queries

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_ADMIN | `33_distributed_queries.sql` | All 5 queries return data (see main README §7 for expected row counts) |

#### Step 3.4 — Create the INSTEAD OF trigger

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_ADMIN | `34_insteadof_trigger.sql` | Trigger `TRG_PATIENT_CONSULT_IOU` created, ENABLED |

### Phase 4 — Lot 2: Object-relational (order matters: types -> tables -> migration -> tests)

#### Step 4.1 — Create the object types

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_ADMIN | `10_types.sql` | 7 types created (`ADRESSE_T`, `PERSONNE_T`, `PATIENT_T`, `MEDECIN_T`, `LIGNE_ORDONNANCE_T`, `TAB_LIGNE_ORDONNANCE_T`, `ORDONNANCE_T`) with 4 method bodies |

#### Step 4.2 — Create the object tables

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_ADMIN | `11_objtables.sql` | 3 object tables (`PATIENT_OBJ`, `MEDECIN_OBJ`, `ORDONNANCE_OBJ`) with nested table storage for `LIGNES` |

#### Step 4.3 — Migrate relational data into object tables

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_ADMIN | `14_migration.sql` | `PATIENT=50`, `MEDECIN=15`, `ORDONNANCE=50`, `LIGNES=109` |

> Prerequisite: `LINK_SOINS` and `LINK_LABO` must be up. If `MEDICAMENT@LINK_LABO` returns `ORA-00942`, drop and recreate `LINK_LABO` to refresh metadata cache.

#### Step 4.4 — Test the 4 methods

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_ADMIN | `12_methods.sql` | `describe()`, `age()`, `display()`, `total_cost()` all return expected values |

#### Step 4.5 — Run the 10 SQL3 queries

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_ADMIN | `13_sql3_queries.sql` | All 10 queries return data (Q1=15, Q2=5, Q3=5, Q4=2, Q5=2, Q6=25, Q7=15, Q8=50+15, Q9=8, Q10=5) |

### Phase 5 — Global proof schema (ELSAHA_GLOBAL)

#### Step 5.1 — Create ELSAHA_GLOBAL on CENTRAL

| On | As | Action |
| :--- | :--- | :--- |
| CENTRAL | SYSTEM | `CREATE USER ELSAHA_GLOBAL IDENTIFIED BY "Global2026!" DEFAULT TABLESPACE USERS QUOTA UNLIMITED ON USERS;` then `GRANT CREATE SESSION, CREATE TABLE, CREATE SEQUENCE, CREATE VIEW, CREATE SYNONYM TO ELSAHA_GLOBAL;` |

#### Step 5.2 — Populate ELSAHA_GLOBAL with the full dataset

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_GLOBAL | `01_creation_EL_SAHA_v2.sql` | 18 tables, 16 sequences, 17 indexes |
| CENTRAL | ELSAHA_GLOBAL | `02_peupler_EL_SAHA_v2.sql` | Full 450+ rows across all tables |

#### Step 5.3 — Prove that fragments = global (Lot 3 evidence)

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_GLOBAL | `26_global_proofs.sql` (Part 1) | 8 GRANTs executed |
| CENTRAL | ELSAHA_ADMIN | `26_global_proofs.sql` (Part 2) | A1-A3 matched (80=80, 62=62, 60=60), B1-B6 = 0 rows |

### Phase 6 — Lot 6: Security & Audit

#### Step 6.1 — Create roles (as SYSTEM — needs CREATE ROLE)

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | SYSTEM | `60_roles.sql` | 7 roles created, 7 `CREATE SESSION` grants, ~26 object grants |

#### Step 6.2 — Create masking views (as ELSAHA_ADMIN — owns the base tables)

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_ADMIN | `61_views_masked.sql` | 7 views created + granted to roles |

#### Step 6.3 — Create audit triggers

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_ADMIN | `62_audit.sql` | 3 triggers created (`PATIENT`, `FACTURE`, `MEDICAMENT`), all ENABLED |
| LABO | ELSAHA_ADMIN | `62_audit.sql` (or the `MEDICAMENT` block only) | `TRG_AUDIT_MEDICAMENT` on LABO's live `MEDICAMENT` table |

#### Step 6.4 — Create 7 test users + assign roles (as SYSTEM)

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | SYSTEM | `63_security_tests.sql` | 7 users created, 7 roles assigned, 7 default roles set |

#### Step 6.5 — Run positive and negative tests (one connection per user — see main README §6.6)

No script. Manual tests as `USR_SECRETARIAT`, `USR_MEDECIN`, `USR_FACTURATION`, `USR_ANALYSTE_RO`, `USR_PHARMACIE`.

### Phase 7 — Lot 7: Performance

#### Step 7.1 — Baseline (fragmented, on CENTRAL)

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_ADMIN | `70_perf_before.sql` | Q1=65ms, Q2=8ms, Q3=17ms, Q4=77ms, Q5=13ms |

#### Step 7.2 — Co-located (on ELSAHA_GLOBAL)

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_GLOBAL | `71_perf_global.sql` | Q1=7ms, Q2=0ms, Q3=7ms, Q4=2ms, Q5=0ms |

#### Step 7.3 — Cross-site baseline (optional)

| On | As | Script | Expected output |
| :--- | :--- | :--- | :--- |
| SOINS | ELSAHA_ADMIN | `72_perf_cross_site.sql` (Part A) | SOINS-local query timings |
| LABO | ELSAHA_ADMIN | `72_perf_cross_site.sql` (Part B) | LABO-local query timings |

#### Step 7.4 — Optimization roadmap (NOT executed)

`71_perf_optim.sql` is documented as future capability in §7.9 of the main README. Do NOT run it as part of the deliverable — the 450-row dataset does not warrant the indexes, and the script contains a `BEGIN...END;` block that SQL Developer may split incorrectly.

### Phase 8 — Lot 5: Transactions (order does not matter — independent of Lots 6/7)

#### Step 8.1 — Create test users on SOINS and LABO

| On | As | Action |
| :--- | :--- | :--- |
| SOINS | SYSTEM | `CREATE USER TEST_USER_A/B` + `GRANT CREATE SESSION` + `GRANT SELECT, INSERT, UPDATE ON RENDEZ_VOUS` |
| LABO | SYSTEM | `CREATE USER TEST_USER_A/B` + `GRANT CREATE SESSION` + `GRANT SELECT, UPDATE ON MEDICAMENT` |

#### Step 8.2 — Scenario 1 (slot booking)

| On | As | Script |
| :--- | :--- | :--- |
| SOINS (2 windows) | `TEST_USER_A` + `TEST_USER_B` | `50_tx_slot.sql` |

#### Step 8.3 — Scenario 2 (distributed read consistency)

| On | As | Script |
| :--- | :--- | :--- |
| CENTRAL (2 windows) | `ELSAHA_ADMIN` + `ELSAHA_ADMIN` | `51_tx_read_consistency.sql` |

#### Step 8.4 — Scenario 3 (stock update with SAVEPOINT)

| On | As | Script |
| :--- | :--- | :--- |
| LABO (2 windows) | `TEST_USER_A` + `TEST_USER_B` | `52_tx_stock.sql` |

Alternative Scenario 2 design doc (not executed): `51_tx_distributed.sql` is preserved in the deliverables as a designed-but-deferred 2PC failure scenario.

### Phase 9 — Recovery / auxiliary scripts (as needed)

| On | As | Script | When |
| :--- | :--- | :--- | :--- |
| CENTRAL | ELSAHA_ADMIN | `05_reload_billing_central.sql` | Only if `FACTURE`/`PAIEMENT` were accidentally deleted from CENTRAL (recovery: 80 factures, 62 paiements) |
| CENTRAL | ELSAHA_ADMIN | `26_global_proofs.sql` | Only if you need to re-prove fragments = global |

---

## Quick reference — which script on which site, as which user

### On CENTRAL

| As | Scripts |
| :--- | :--- |
| SYS | `0.1`, `0.2`, `0.3`, `1.1` |
| SYSTEM | `5.1`, `6.1`, `6.4` |
| ELSAHA_ADMIN | `01_creation`, `02_peupler`, `00_lot1_checks`, `01_lot1_classification`, `20_fragment_central`, `25_fragment_views`, `23_fragment_demande_analyse`, `24_fragment_facture`, `21_lot3_proofs`, `32_global_views`, `33_distributed_queries`, `34_insteadof_trigger`, `10_types`, `11_objtables`, `14_migration`, `12_methods`, `13_sql3_queries`, `61_views_masked`, `62_audit`, `70_perf_before`, `26_global_proofs` (Part 2) |
| ELSAHA_GLOBAL | `01_creation`, `02_peupler`, `26_global_proofs` (Part 1), `71_perf_global` |

### On SOINS

| As | Scripts |
| :--- | :--- |
| SYS | `0.1`, `0.2`, `0.3` |
| SYSTEM | `3.1` (Part A), `8.1` |
| ELSAHA_ADMIN | `01_creation`, `02_peupler`, `22_fragment_soins`, `72_perf_cross_site` (Part A) |
| TEST_USER_A/B | `50_tx_slot` |

### On LABO

| As | Scripts |
| :--- | :--- |
| SYS | `0.1`, `0.2`, `0.3` |
| SYSTEM | `3.1` (Part B), `8.1` |
| ELSAHA_ADMIN | `01_creation`, `02_peupler`, fragment manually, `62_audit` (MEDICAMENT block), `72_perf_cross_site` (Part B) |
| TEST_USER_A/B | `52_tx_stock` |

---

## Full script inventory (alphabetical)

| # | Script | Site | User | Lot |
| :--- | :--- | :--- | :--- | :--- |
| — | `00_lot1_checks.sql` | CENTRAL | ELSAHA_ADMIN | 1 |
| — | `01_creation_EL_SAHA_v2.sql` | All 3 | ELSAHA_ADMIN + ELSAHA_GLOBAL | 1 |
| — | `01_lot1_classification.sql` | CENTRAL | ELSAHA_ADMIN | 1 |
| — | `02_peupler_EL_SAHA_v2.sql` | All 3 | ELSAHA_ADMIN + ELSAHA_GLOBAL | 1 |
| — | `05_reload_billing_central.sql` | CENTRAL | ELSAHA_ADMIN | Recovery |
| — | `10_types.sql` | CENTRAL | ELSAHA_ADMIN | 2 |
| — | `11_objtables.sql` | CENTRAL | ELSAHA_ADMIN | 2 |
| — | `12_methods.sql` | CENTRAL | ELSAHA_ADMIN | 2 |
| — | `13_sql3_queries.sql` | CENTRAL | ELSAHA_ADMIN | 2 |
| — | `14_migration.sql` | CENTRAL | ELSAHA_ADMIN | 2 |
| — | `20_fragment_central.sql` | CENTRAL | ELSAHA_ADMIN | 3 |
| — | `21_lot3_proofs.sql` | CENTRAL | ELSAHA_ADMIN | 3 |
| — | `22_fragment_soins.sql` | SOINS | ELSAHA_ADMIN | 3 |
| — | `23_fragment_demande_analyse.sql` | CENTRAL | ELSAHA_ADMIN | 3 |
| — | `24_fragment_facture.sql` | CENTRAL | ELSAHA_ADMIN | 3 |
| — | `25_fragment_views.sql` | CENTRAL | ELSAHA_ADMIN | 3 |
| — | `26_global_proofs.sql` | CENTRAL | ELSAHA_GLOBAL (P1), ELSAHA_ADMIN (P2) | 3 |
| — | `31_synonyms_remote.sql` | SOINS, LABO | SYSTEM | 4 |
| — | `32_global_views.sql` | CENTRAL | ELSAHA_ADMIN | 4 |
| — | `33_distributed_queries.sql` | CENTRAL | ELSAHA_ADMIN | 4 |
| — | `34_insteadof_trigger.sql` | CENTRAL | ELSAHA_ADMIN | 4 |
| — | `50_tx_slot.sql` | SOINS | TEST_USER_A, TEST_USER_B | 5 |
| — | `51_tx_read_consistency.sql` | CENTRAL | ELSAHA_ADMIN (2 windows) | 5 |
| — | `51_tx_distributed.sql` | CENTRAL | ELSAHA_ADMIN (design only) | 5 |
| — | `52_tx_stock.sql` | LABO | TEST_USER_A, TEST_USER_B | 5 |
| — | `60_roles.sql` | CENTRAL | SYSTEM | 6 |
| — | `61_views_masked.sql` | CENTRAL | ELSAHA_ADMIN | 6 |
| — | `62_audit.sql` | CENTRAL + LABO | ELSAHA_ADMIN | 6 |
| — | `63_security_tests.sql` | CENTRAL | SYSTEM | 6 |
| — | `70_perf_before.sql` | CENTRAL | ELSAHA_ADMIN | 7 |
| — | `71_perf_global.sql` | CENTRAL | ELSAHA_GLOBAL | 7 |
| — | `71_perf_optim.sql` | CENTRAL | ELSAHA_ADMIN (documented, not executed) | 7 |
| — | `72_perf_cross_site.sql` | SOINS, LABO | ELSAHA_ADMIN | 7 |
| — | `99_rebuild_all.sh` (optional) | All 3 | ELSAHA_ADMIN | — |

---

## How to verify a clean rebuild worked

After running Phases 1–7, run these sanity checks on CENTRAL as `ELSAHA_ADMIN`:

```sql
-- Fragmentation integrity
SELECT 'PATIENT'         AS T, COUNT(*) AS NB FROM PATIENT
UNION ALL SELECT 'CONSULT_DIST',     COUNT(*) FROM CONSULT_DIST
UNION ALL SELECT 'MEDICAMENT_DIST',  COUNT(*) FROM MEDICAMENT_DIST
UNION ALL SELECT 'V_FACTURE_GLOBAL', COUNT(*) FROM V_FACTURE_GLOBAL
UNION ALL SELECT 'V_PAIEMENT_GLOBAL',COUNT(*) FROM V_PAIEMENT_GLOBAL
UNION ALL SELECT 'V_DEMANDE_ANALYSE_GLOBAL', COUNT(*) FROM V_DEMANDE_ANALYSE_GLOBAL
UNION ALL SELECT 'V_GLOBAL_FULL_CONSULTATION', COUNT(*) FROM V_GLOBAL_FULL_CONSULTATION
UNION ALL SELECT 'PATIENT_OBJ',      COUNT(*) FROM PATIENT_OBJ
UNION ALL SELECT 'ORDONNANCE_OBJ',   COUNT(*) FROM ORDONNANCE_OBJ;
```

Expected:

* `PATIENT` = 50
* `CONSULT_DIST` = 70
* `MEDICAMENT_DIST` = 25
* `V_FACTURE_GLOBAL` = 80
* `V_PAIEMENT_GLOBAL` = 62
* `V_DEMANDE_ANALYSE_GLOBAL` = 60
* `V_GLOBAL_FULL_CONSULTATION` = 70
* `PATIENT_OBJ` = 50
* `ORDONNANCE_OBJ` = 50

```sql
-- Security infrastructure
SELECT COUNT(*) FROM dba_roles WHERE role LIKE 'ROLE_%';       -- expect 7
SELECT COUNT(*) FROM dba_users WHERE username LIKE 'USR_%';    -- expect 7
SELECT COUNT(*) FROM user_views WHERE view_name LIKE 'V_%';    -- expect ~12
SELECT COUNT(*) FROM user_triggers WHERE trigger_name LIKE 'TRG_AUDIT%';  -- expect 3
```

If all checks pass, the rebuild is complete and reproducible.

End of build README.