# An "Unexpected" Arrival: How Dengue Is Reaching Higher Elevations? A Scoping Review

Data, scripts and outputs supporting the scoping review on **dengue occurrence and its potential drivers across elevation**. This repository contains everything needed to trace the review from the raw database searches to the final tables and figures.

| | |
|---|---|
| **Databases** | PubMed, Web of Science Core Collection, SciELO |
| **Search date** | 5 November 2026 |
| **Publication window** | 1 January 2016 – 5 November 2026 |
| **Records identified** | 635 |
| **Studies included** | 28 |
| **Evidence synthesis** | Descriptive (no meta-analysis) |

---

## 1. About the review

Dengue is reaching higher elevations, but the processes that allow it to emerge and persist there remain poorly understood. This review asks:

> **What does the available evidence tell us about dengue occurrence and its potential drivers across elevation?**

Included evidence is classified into six areas: human epidemiology, vector ecology, climate and environment, molecular and virological evidence, population immunity, and modelling. We also record whether each study analyzed elevation directly or reported it only as study context.

## 2. Review flow at a glance

```mermaid
flowchart TD
    A["PubMed<br/>n = 297"] --> D
    B["Web of Science<br/>n = 329"] --> D
    C["SciELO<br/>n = 9"] --> D
    D["data/<br/>raw exports and harmonized columns<br/>635 records"] --> E
    E["screening/<br/>merge and remove duplicates<br/>375 unique records"] --> F
    F["AI-assisted title/abstract screening<br/>plus human review<br/>43 reports"] --> G
    G["fulltext/<br/>full-text assessment and data extraction<br/>28 studies included"] --> H
    H["tables/ and figures/<br/>Table 1, Figures 1 and 2"]
```

| Stage | Records |
|---|---|
| Identified (WoS 329, PubMed 297, SciELO 9) | 635 |
| Removed before screening (1 missing abstract, 259 duplicates) | 260 |
| Screened by title and abstract | 375 |
| AI preliminary classification | 29 Include · 27 Needs revision · 319 Exclude |
| Human review of the 56 Include / Needs revision records | 13 excluded · **43 retained** |
| Full texts assessed for eligibility | 43 |
| Excluded at full text | 15 (2 preprints, 13 insufficient relevant information) |
| **Included in the review** | **28** |

## 3. Repository structure

```
dengue-elevation-review/
├── data/
│   ├── pubmed/
│   │   ├── raw/          # original search export
│   │   └── processed/    # harmonized columns
│   ├── wos/
│   │   ├── raw/
│   │   └── processed/
│   └── scielo/
│       ├── raw/
│       └── processed/
├── screening/
│   ├── raw/              # the three databases merged
│   └── processed/        # deduplicated dataset for title/abstract screening
├── fulltext/
│   ├── raw/              # records selected for full-text review
│   └── processed/        # completed data extraction
├── tables/               # Table 1 and supplementary tables
├── figures/              # Figures 1, 2 and S1
├── scripts/              # R scripts for processing and visualization
└── README.md
```

## 4. Workflow by folder

### 4.1 `data/`: database searches

Each database has its own folder with two subfolders.

| Folder | Content |
|---|---|
| `raw/` | Search results exactly as exported from the database. Never edited. |
| `processed/` | The same records reduced to a common set of standardized fields. |

| Database | Filters applied | Records |
|---|---|---|
| PubMed | English language, free full text, publication date 2016/01/01–2026/11/05 | 297 |
| Web of Science Core Collection | Open access, publication date 2016-01-01 to 2026-11-05 | 329 |
| SciELO | None (English and Spanish search terms) | 9 |

The complete search strategies are reported in Tables S2–S4 of the supplementary material.

**Harmonized fields (7)**

| Column | Description |
|---|---|
| `record_id` | Unique record identifier |
| `database` | Source database (PubMed, WoS, SciELO) |
| `title` | Article title |
| `authors` | Authors |
| `abstract` | Abstract |
| `year` | Year of publication |
| `doi` | Digital Object Identifier |

### 4.2 `screening/`: merging and deduplication

- **`raw/`**: the harmonized records from the three databases combined into one file (635 records).
- **`processed/`**: one record with a missing abstract is removed, then duplicates are removed in two rounds, first by DOI and then by standardized title. The result is the dataset of **375 unique records** used for title and abstract screening (`master_dengue_database.csv`).

### 4.3 AI-assisted preliminary screening

Gemini was used to classify the 375 records using the predefined eligibility criteria, and each record received one decision with a brief justification. Two columns were added to the original seven:

| Column | Values |
|---|---|
| `screening_decision` | `Include`, `Exclude`, `Needs revision` |
| `screening_reason` | Short justification based only on the title and abstract |

Outputs: `master_dengue_screened.csv` (all 375 records) and `screening_summary.xlsx` (sheets `included`, `excluded`, `need_revision`).

A human reviewer then assessed all 56 records classified as *Include* or *Needs revision*, excluded 13, and retained **43** for full-text retrieval. The AI was used for preliminary screening only; it did not perform full-text screening, and final decisions rest with the human reviewers. The full prompt is provided in the supplementary material.

Of the 319 records excluded by the AI, most addressed clinical or biomarker outcomes without ecological or elevational information (n = 247), followed by exclusively low-elevation settings (n = 46), other diseases (n = 16), ineligible publication types (n = 8) and non-English publications (n = 2).

### 4.4 `fulltext/`: full-text assessment and data extraction

- **`raw/`**: the 43 records selected for full-text review. Full texts were retrieved through a Zotero library built from their DOIs.
- **`processed/`**: the standardized data extraction for each study. Two preprints and 13 reports with insufficient relevant information were excluded, leaving **28 included studies**.

**Extracted fields**

| Field | Description |
|---|---|
| Bibliographic information | Reference details of the study |
| Geographical context | Country, region and study site |
| Elevation (m a.s.l.) | Reported elevation or range |
| Elevation role | Whether elevation was directly analyzed or reported only as study context |
| Evidence area | Human epidemiology, vector ecology, climate and environment, molecular and virological, population immunity, or modelling |
| Main finding | Key results relevant to dengue and elevation |
| Limitations | Limitations of the available evidence |

### 4.5 `tables/` and `figures/`

Built from `fulltext/processed/`.

| Output | Description |
|---|---|
| **Table 1** | Evidence synthesis of the 28 included studies |
| **Figure 1** | Evidence across the elevational gradient: numeric elevations and ranges grouped by evidence area, with a dashed line at 1,500 m a.s.l. |
| **Figure 2** | How studies considered elevation: direct analysis, modelling, proxy or stratification variable, or geographic context only |
| **Figure S1** | PRISMA flow diagram |
| **Tables S1–S4** | Eligibility criteria and the PubMed, Web of Science and SciELO search strategies |

## 5. Eligibility criteria (summary)

Full criteria are in Table S1.

| | Included | Excluded |
|---|---|---|
| **Concept** | Dengue occurrence, distribution or transmission at high elevation, or potential drivers: climate and environment, *Aedes* vectors, population susceptibility, seroprevalence, force of infection, previous exposure, serotype circulation | Low-elevation settings only; no dengue-specific findings; no relevant epidemiological, ecological, climatic, entomological or population-level information; other arboviruses only |
| **Evidence type** | Published scientific studies (original research, observational studies, reviews, meta-analyses, brief reports) | Grey literature, editorials, opinion pieces, correspondence, books and chapters |
| **Language** | English | Other languages |
| **Timeframe** | 2016–2026 | Before 2016 |
| **Location** | High-elevation settings; 1,500 m a.s.l. as a reference threshold, retaining each study's own definition | Low-elevation settings only |
| **Publication status** | Peer-reviewed publications | Preprints and manuscripts without peer review |

## 6. Reproducing the analysis

1. Place the original exports in `data/<database>/raw/`.
2. Run the R scripts to harmonize the columns into `data/<database>/processed/`.
3. Merge the databases and remove duplicates to generate `screening/`.
4. Apply the screening step and save the 43 selected records in `fulltext/raw/`.
5. Complete the data extraction in `fulltext/processed/`.
6. Run the R scripts that generate Table 1 and Figures 1 and 2 in `tables/` and `figures/`.

<!-- TODO: add script names and execution order, R version and package versions (e.g. sessionInfo() output) -->

## 7. Citation

<!-- TODO: add the full reference or DOI once the manuscript is published -->

Repository: <https://github.com/DaniPuentes/dengue-elevation-review>

## 8. License

<!-- TODO: e.g. CC BY 4.0 for data and MIT for code -->

## 9. Contact

<!-- TODO: name and email -->
