# EL_SAHA — Distributed Health Information System

[![Oracle](https://img.shields.io/badge/Oracle-10g%20Enterprise-red)](https://www.oracle.com/database/)
[![Platform](https://img.shields.io/badge/Platform-Windows%2010%20(32--bit)-blue)](https://www.microsoft.com/windows)
[![VirtualBox](https://img.shields.io/badge/Virtualization-VirtualBox-blueviolet)](https://www.virtualbox.org/)
[![SQL](https://img.shields.io/badge/SQL-SQL3%20(Object--Relational)-informational)](#)
[![License](https://img.shields.io/badge/License-Academic-lightgrey)](#license)
[![Extra Drive](https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQEmm8TBnIAclZ7qsQsU5TiVvy47SvTAVaE_IsTLkpFvg&s)](https://drive.google.com/drive/folders/1ZdPsfOXagV7sjsMEm394koQ8bc92GydC?usp=drive_link)

> **A 3-site distributed Oracle database built from a centralized relational schema, demonstrating object-relational modeling, fragmentation, distributed queries, role-based security, and transaction management on Oracle Database 10g.**

---

##  Table of Contents

- [Overview](#-overview)
- [Architecture](#-architecture)
- [The Seven Lots](#-the-seven-lots)
- [Repository Structure](#-repository-structure)
- [Quick Start](#-quick-start)
- [Detailed Setup](#-detailed-setup)
- [Key Technical Decisions](#-key-technical-decisions)
- [Results and Findings](#-results-and-findings)
- [Technologies](#-technologies)
- [Documentation](#-documentation)
- [Lessons Learned](#-lessons-learned)
- [Authors](#-authors)
- [License](#-license)

---

## Overview

**EL_SAHA** (الصحة — "health" in Arabic) is a distributed database project developed as part of the **Master I in Advanced Databases** at **USTO-MB** (University of Science and Technology Mohamed Boudiaf).

The project starts from a classic 18-table relational schema modeling a healthcare network (clinics, patients, doctors, consultations, prescriptions, laboratory analyses, and billing). It then progressively transforms this schema into a **distributed, object-relational, secure, and optimized database across three independent Oracle Database 10g sites**.

The work is organized into **seven lots**, each addressing one major topic of the Advanced Databases curriculum:

| Lot | Topic |
|-----|-------|
| 1 | Relational schema analysis and validation |
| 2 | Object-relational model and SQL3 |
| 3 | Horizontal and derived-horizontal fragmentation |
| 4 | Distributed implementation via database links |
| 5 | Transactions, concurrency, and ACID |
| 6 | Role-based security and audit |
| 7 | Performance measurement and optimization |

**What this project demonstrates:**
- Working with **three independent Oracle 10g instances** (not one schema with linked tables — three separate database instances with distinct DBIDs).
- **Derived horizontal fragmentation** by parent period (`DEMANDE_ANALYSE`, `FACTURE`, `PAIEMENT` split by consultation date).
- **Lossless reconstruction** proven by bidirectional `MINUS` against a co-located reference schema.
- **Strict least-privilege security** with role-based access, view-only data access, and audit triggers.
- **Performance diagnosis** showing that a 50× distributed penalty on aggregation queries was caused by stale optimizer statistics — not by distribution itself — and fixing it in two steps.

---

## Architecture

The system is deployed across **three independent Oracle Database 10g sites**, each running on its own Windows 10 (32-bit) virtual machine:

```text
┌────────────────────────────────────────────────────────────────┐
│                                                                │
│  SITE_CENTRAL — 192.168.56.101                                 │
│  Administration, identity, billing, reference data             │
│                                                                │
│  CLINIQUE  SERVICE  MEDECIN  CHAMBRE  PATIENT                  │
│  FACTURE.Recent  PAIEMENT.Recent  DEMANDE_ANALYSE.Archive      │
│  + Object-relational tables (PATIENT_OBJ, MEDECIN_OBJ, ...)    │
│                                                                │
└────────────┬───────────────────────────────────────┬───────────┘
             │ LINK_SOINS                            │ LINK_LABO
             │ (LNK_CENTRAL)                         │ (LNK_CENTRAL)
             ▼                                       ▼
┌────────────────────────────┐         ┌────────────────────────────┐
│ SITE_SOINS — 192.168.56.102│         │ SITE_LABO — 192.168.56.103 │
│ Consultations, RDV,        │         │ Laboratory, pharmacy       │
│ prescriptions,             │         │                            │
│ hospitalizations           │         │ MEDICAMENT  ACTE           │
│                            │◄────────┤ ANALYSE                    │
│ RENDEZ_VOUS  CONSULTATION  │ replica │ DEMANDE_ANALYSE.Recent     │
│ ORDONNANCE   PRESCRIPTION  │         │                            │
│ HOSPITALISATION            │         │                            │
│ FACTURE.Archive            │         │                            │
│ PAIEMENT.Archive           │         │                            │
└────────────────────────────┘         └────────────────────────────┘
```

**Key properties:**
- **Three distinct DBIDs** (`1776818890`, `1776945790`, `1776936057`) — obtained by running Oracle's `nid` utility on cloned VMs to ensure independent database identities.
- **Two DB Links:** `LINK_SOINS` and `LINK_LABO`, both using a dedicated minimal-privilege remote account `LNK_CENTRAL` (never `SYS` or `SYSTEM`).
- **Global reconstruction views** (`V_GLOBAL_CONSULTATION`, `V_GLOBAL_FULL_CONSULTATION`, etc.) reassemble the original relational schema on demand.
- **`INSTEAD OF` trigger** on `V_PATIENT_CONSULT_EDITABLE` supports atomic distributed DML across two sites.

---

##  The Seven Lots

### Lot 1 — Analysis and Validation
Validated the existing 18-table relational schema:
- **Row counts:** 821 rows across 18 tables
- **Referential integrity:** 0 orphans across 8 FK relationships
- **Data classification:** 155 columns classified into 5 sensitivity categories (Personal, Medical, Financial, Reference, Technical)
- **Access matrix:** 7 functional actors × operations × data
- **Representative queries:** 10 queries covering the principal business requirements

### Lot 2 — Object-Relational Model
Migrated three entities to Oracle's object-relational model:
- **8 object types:** `ADRESSE_T`, `PERSONNE_T`, `PATIENT_T`, `MEDECIN_T`, `LIGNE_ORDONNANCE_T`, `TAB_LIGNE_ORDONNANCE_T`, `ORDONNANCE_T`
- **Inheritance:** `PATIENT_T` and `MEDECIN_T` under `PERSONNE_T`
- **Nested collection:** `TAB_LIGNE_ORDONNANCE_T` (prescription lines)
- **4 member methods:** `describe()`, `age()`, `display()`, `total_cost()`
- **3 object tables:** `PATIENT_OBJ`, `MEDECIN_OBJ`, `ORDONNANCE_OBJ`
- **Lossless migration:** 50 patients, 15 doctors, 50 ordonnances, 109 prescription lines (matched by counts)
- **10 SQL3 queries** using `TREAT`, `VALUE`, `TABLE()`, and `CARDINALITY`

### Lot 3 — Fragmentation and Distribution
Three types of fragmentation implemented:
- **Horizontal (whole-table):** 10 tables placed on their natural site
- **Derived horizontal:** `DEMANDE_ANALYSE`, `FACTURE`, `PAIEMENT` split by parent consultation date
- **Selective replication:** `MEDICAMENT` catalog replicated read-only on `SITE_SOINS`

Formal proofs of all four required properties:

| Property | Evidence |
|----------|----------|
| **Completeness** | 24 + 36 = 60 (`DEMANDE_ANALYSE`), 40 + 40 = 80 (`FACTURE`), 30 + 32 = 62 (`PAIEMENT`) |
| **Disjunction** | `INTERSECT` returns 0 rows for all three fragmented tables |
| **Reconstruction** | Views return 60, 80, and 62 rows respectively |
| **Allocation** | Fragment-site matrix documented |

**Defragmentation proof:** Bidirectional `MINUS` between fragments and a co-located reference schema (`ELSAHA_GLOBAL`) returns **0 rows in both directions** — mathematical proof of zero data loss.

### Lot 4 — Distributed Implementation
- **2 database links** with minimal-privilege remote accounts
- **10 synonyms** hiding remote object locations
- **4 global reconstruction views** spanning sites
- **5 distributed queries** with `DRIVING_SITE` hints and aggregation pushdown
- **1 `INSTEAD OF` trigger** for atomic distributed `INSERT`/`UPDATE`/`DELETE`
- **Graceful degradation test:** Local queries continue working during remote site failure; remote queries fail with clear `ORA-12170`/`ORA-12541` errors and recover automatically when the site restarts

### Lot 5 — Transactions and Concurrency
Three scenarios executed, one designed and deferred:

| Scenario | Mechanism | Result |
|----------|-----------|--------|
| **Concurrent slot booking** | Row lock + unique constraint | `ORA-00001` on `UQ_RDV_MEDECIN_CRENEAU` |
| **Distributed read consistency** | Read-committed isolation via DB Link | 70 → 70 (isolation) → 71 (atomicity) |
| **Concurrent stock update** | Row lock + `SAVEPOINT` | `MEDICAMENT` #1: 250 → 235, #2: 100 (rollback preserved) |
| **2PC site failure** *(designed, deferred)* | Two-phase commit + `DBA_2PC_PENDING` | Documented in `51_tx_distributed.sql` |

### Lot 6 — Security and Audit
- **7 functional roles:** `ROLE_ADMIN_TECH`, `ROLE_SECRETARIAT`, `ROLE_MEDECIN`, `ROLE_LABO`, `ROLE_PHARMACIE`, `ROLE_FACTURATION`, `ROLE_ANALYSTE_RO`
- **Strict least-privilege:** Only `CREATE SESSION` as system privilege; no `DBA`, `RESOURCE`, or `CONNECT`
- **7 masking views** hiding sensitive columns
- **Case A strict posture:** Restricted roles have **no direct `SELECT` on base tables** — only on views (stronger than column-level masking)
- **3 audit triggers** on `PATIENT`, `FACTURE`, and `MEDICAMENT.STOCK`
- **11 security tests** (5 positive, 6 negative) — all pass

### Lot 7 — Performance and Optimization
5 queries benchmarked across 2 environments (fragmented `CENTRAL` vs co-located `ELSAHA_GLOBAL`):

| Query | CENTRAL | GLOBAL | Ratio |
|-------|---------|--------|-------|
| Q1 — Patients over 60 | 65 ms | 7 ms | 9.3× |
| Q2 — Count consultations | 8 ms | less than 1 ms | (sub-precision) |
| Q3 — Distributed join | 17 ms | 7 ms | 2.4× |
| **Q4 — Revenue aggregation** | **103 ms** | **2 ms** | **~50×** |
| Q5 — Top 10 patients | 13 ms | less than 1 ms | (sub-precision) |

**Q4 case study:** The 50× gap on Q4 was diagnosed as **stale optimizer statistics on `FACTURE`**, causing `NESTED LOOPS + REMOTE` per row (40+ round-trips). Fixed in two steps:
1. `DBMS_STATS.GATHER_TABLE_STATS` → execution plan changed to `MERGE JOIN` + one remote call
2. `DRIVING_SITE` hint → entire query executes on `SITE_SOINS` (`SELECT STATEMENT REMOTE`)

Result: Within 2× of the co-located baseline, with identical query results.

**Index test (negative result):** An index on `PATIENT(DATE_NAISSANCE)` was correctly rejected by the optimizer at 50 rows — proving that indexing is not a universal optimization on small datasets.

---

## Repository Structure(might not be accurate for some changes)

```text
EL_SAHA/
├── README.md                              ← this file
├── LICENSE                                ← academic license
│
├── docs/
│   ├── BDA_ELSAHA_Report.pdf              ← main project report 
│   ├── Lot2_ObjectRelational.pdf          ← detailed Lot 2 report
│   ├── Infrastructure_Guide.pdf           ← VM setup, Oracle install, networking
│   └──drow io file                        ←some explanatory diagrams 
│
├── scripts/
│   ├── central/                          
│   │   ├── 00_lot1_checks.sql
│   │   ├── 01_creation_EL_SAHA_v2.sql
│   │   ├── 02_peupler_EL_SAHA_v2.sql
│   │   ├── 10_types.sql
│   │   ├── 11_objtables.sql
│   │   ├── 12_methods.sql
│   │   ├── 13_sql3_queries.sql
│   │   ├── 14_migration.sql
│   │   ├── 20_fragment_central.sql
│   │   ├── 21_lot3_proofs.sql
│   │   ├── 23_fragment_demande_analyse.sql
│   │   ├── 24_fragment_facture.sql
│   │   ├── 25_fragment_views.sql
│   │   ├── 26_global_proofs.sql
│   │   ├── 32_global_views.sql
│   │   ├── 33_distributed_queries.sql
│   │   ├── 34_insteadof_trigger.sql
│   │   ├── 60_roles.sql
│   │   ├── 61_views_masked.sql
│   │   ├── 62_audit.sql
│   │   ├── 63_security_tests.sql
│   │   ├── 70_perf_before.sql
│   │   └── 71_perf_global.sql
│   ├── soins/                             
│   │   ├── 01_creation_EL_SAHA_v2.sql
│   │   ├── 02_peupler_EL_SAHA_v2.sql
│   │   ├── 22_fragment_soins.sql
│   │   ├── 31_synonyms_remote.sql
│   │   └── 50_tx_slot.sql
│   ├── labo/                              
│   │   ├── 01_creation_EL_SAHA_v2.sql
│   │   ├── 02_peupler_EL_SAHA_v2.sql
│   │   ├── 31_synonyms_remote.sql
│   │   └── 52_tx_stock.sql
│   └──                            
│       ├── 51_tx_read_consistency.sql
│       └── 72_perf_cross_site.sql
│
├── spools/                                
│   ├── infra_spool.log
│   ├── lot1_spool.log
│   ├── lot2_spool.log
│   ├── lot3_spool.log
│   ├── lot4_spool.log
│   ├── lot5_spool.log
│   ├── lot6_spool.log
│   ├── lot7_spool.log
│   └── lot7_optimization_case_study.log
│
└──
```

---

## Quick Start

If you already have the three VMs configured and running Oracle 10g:

```bash
# 1. Clone this repository
git clone https://github.com/basmala-laouari/EL_SAHA-PROJECT.git
cd EL_SAHA_PROJECT

# 2. Review the infrastructure guide and execution order
# Open docs/Infrastructure_Guide.pdf

# 3. Connect via SQL*Plus to each site and run scripts in numerical order (00 -> 72)
sqlplus el_saha_admin@SITE_CENTRAL @scripts/central/00_lot1_checks.sql
```

If you are starting from scratch or restoring from `.dmp` files, see the [Detailed Setup](#-detailed-setup) section below.

---

## Detailed Setup

1. **Virtualization & Networking:**
   - Provision 3 VirtualBox VMs running Windows 10 (32-bit) with a Host-Only Network (`192.168.56.0/24`).
   - Assign static IPs: `192.168.56.101` (`SITE_CENTRAL`), `192.168.56.102` (`SITE_SOINS`), and `192.168.56.103` (`SITE_LABO`).
2. **Oracle 10g & DBID Reset:**
   - Install Oracle Database 10g Enterprise Edition on the base VM, clone twice, and run `nid TARGET=SYS/password DBNAME=NEWNAME` on the clones to guarantee unique DBIDs.
   - Configure `listener.ora` and `tnsnames.ora` across all three nodes (full templates in `docs/Infrastructure_Guide.pdf`).
3. **Database Restoration (Fast Track) or Script Execution:**
   - **Option A (From Scratch):** Execute the SQL scripts in `scripts/central/`, `scripts/soins/`, and `scripts/labo/` following the prefix numbering (`00` through `72`).
   - there was initially option B but that was removed due to bugs, problems and risks on the devices(apologies for the mislead).

---

##  Key Technical Decisions

- **Derived Horizontal Fragmentation over Vertical:** Splitting `FACTURE`, `PAIEMENT`, and `DEMANDE_ANALYSE` by consultation date keeps active operational records co-located with their respective clinical/lab workflows (`SITE_SOINS` / `SITE_LABO`) while archiving historical records on `SITE_CENTRAL`.
- **Dedicated Link Accounts (`LNK_CENTRAL`):** Database links authenticate to restricted remote schemas granted only the minimum required object privileges rather than `DBA` accounts.
- **View-Only Security Posture (Case A):** Application roles cannot query base tables directly; all access is mediated through masking views, preventing unauthorized column exposure even via ad-hoc SQL.

---

##  Results and Findings

- **Mathematical Integrity:** Bidirectional `MINUS` verification confirmed 100% lossless reconstruction across all 821 records after fragmentation.
- **Optimizer Awareness:** Distributed query latency is often dominated by missing local/remote statistics rather than network overhead; gathering stats and pushing execution via `DRIVING_SITE` reduced Q4 latency from **103 ms to ~4 ms**.
- **Fault Isolation:** Stopping `SITE_LABO` did not interrupt patient admissions or billing workflows on `SITE_CENTRAL` and `SITE_SOINS`.

---

##  Technologies

- **DBMS:** Oracle Database 10g Enterprise Edition (Release 10.2)
- **Languages:** SQL, PL/SQL, SQL3 (Object-Relational extensions)
- **Virtualization:** Oracle VM VirtualBox
- **Operating System:** Windows 10 (32-bit)
- **Tools:** SQL*Plus, Oracle `nid` (DBNEWID), Oracle `exp`/`imp`

---

##  Documentation

- **[Main Project Report (`docs/BDA_ELSAHA_Report.pdf`)](docs/BDA_ELSAHA_Report.pdf):** Complete theoretical background, SQL listings, execution plans, and proofs across all 7 lots.
- **[Lot 2 Object-Relational Report (`docs/Lot2_ObjectRelational.pdf`)](docs/Lot2_ObjectRelational.pdf):** Deep dive into UDTs, inheritance hierarchies, and nested tables.
- **[Infrastructure Guide (`docs/Infrastructure_Guide.pdf`)](docs/Infrastructure_Guide.pdf):** Step-by-step VM cloning, `nid` reconfiguration, and Oracle Net Services setup.

---

##  Lessons Learned

- **Cloning Oracle VMs requires `nid`:** Without changing the DBID, RMAN and certain distributed operations conflict across nodes.
- **Statistics matter more in distributed setups:** An outdated row-count estimate triggers row-by-row remote loops over DB links, multiplying network latency by $N$ rows.
- **Indexes are not free:** On small lookup tables (e.g., 50 patients), full table scans outperform index range scans, and Oracle's CBO rightly ignores forced or suboptimal indexes.

---

## Authors
- **LAOUARI BASMALA**
- **Master I — DATA SCEINCE**  
- **University of Science and Technology Mohamed Boudiaf (USTO-MB)**, Oran, Algeria
- **MODULE : ADVANCED DATABASES (BDA)**

---

##  License

This project is released under an **Academic License** (see [LICENSE](LICENSE) for details) for educational and research purposes.
