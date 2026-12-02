################################################################################
# Script: 02_combine_and_deduplicate.R
# Author: Daniela A. Puentes Herrera
# Project: Dengue-Elevation-Review
# Purpose: Create screening proccess dataset 
################################################################################


library(tidyverse)
setwd("/Users/mac/Desktop/ELIMINAR/def-review/DATA/PROCESSED/")

pubmed_master <- read.csv("PUBMED/pubmed_master.csv")
wos_master <- read.csv("WOS/wos_master.csv")
scielo_master <- read.csv("SCIELO/scielo_master.csv")

# 1. Load and combine databases
records <- bind_rows(pubmed_master, wos_master, scielo_master)

# 2. Remove records without abstracts
records <- records %>%
  mutate(abstract = str_squish(abstract)) %>%
  filter(!is.na(abstract), abstract != "")

# 3. Remove duplicates by DOI
records <- records %>%
  mutate(doi_key = str_to_lower(str_trim(doi))) %>%
  arrange(is.na(doi_key), database) %>%
  filter(is.na(doi_key) | !duplicated(doi_key))

# 4. Remove remaining duplicates by title
records <- records %>%
  mutate(title_key = title %>%
           str_to_lower() %>%
           str_replace_all("[[:punct:]]", " ") %>%
           str_squish()) %>%
  arrange(database) %>%
  distinct(title_key, .keep_all = TRUE) %>%
  select(record_id, database, title, authors, abstract, year, doi)

# 5. Export master database
write_csv(records, "../../SCREENING/records_dengue_database.csv")
