################################################################################
# Script: 01_create_full_text_database.R
# Project: Dengue Elevation Scoping Review
# Author: Daniela A. Puentes Herrera
# Purpose: Prepare full-text extraction database and export an editable Excel workbook.
################################################################################

library(tidyverse) ; library(openxlsx)

setwd("/Users/mac/Desktop/ELIMINAR/def-review")

before_screening <- read.csv("SCREENING/RAW/records_dengue_database.csv")
after_screening <- readxl::read_excel("SCREENING/PROCESSED/dengue_manual_review_56_papers.xlsx") |>
  filter(Manual_Review_Status == "Include")

# 1. Select records retained after human review
full_text_database <- before_screening %>%
  semi_join(after_screening %>% select(record_id), by = "record_id") %>%
  mutate(location = NA_character_, elevation_m = NA_character_,
         elevation_role = NA_character_, evidence_area = NA_character_,
         main_finding = NA_character_, evidence_limit = NA_character_) %>%
  select(record_id, database, title, authors, abstract, year, doi,
         location, elevation_m, elevation_role, evidence_area,
         main_finding, evidence_limit)

# 2. Create workbook
dir.create("FULL-TEXT/RAW", recursive = TRUE, showWarnings = FALSE)
wb <- createWorkbook()
addWorksheet(wb, "Full-text extraction")
writeData(wb, 1, full_text_database)
freezePane(wb, 1, firstRow = TRUE)
addFilter(wb, 1, rows = 1, cols = 1:13)

# 3. Add dropdowns
dataValidation(wb, 1, cols = 10, rows = 2:(nrow(full_text_database) + 1),
               type = "list",
               value = '"Directly analyzed,Study context only,Not reported"')

dataValidation(wb, 1, cols = 11, rows = 2:(nrow(full_text_database) + 1),
               type = "list",
               value = '"Human epidemiology,Vector ecology,Climate and environment,Molecular and virological,Population immunity,Modelling"')

# 4. Export
saveWorkbook(wb, "FULL-TEXT/RAW/full_text_database.xlsx", overwrite = TRUE)

# 5. Check
nrow(full_text_database)