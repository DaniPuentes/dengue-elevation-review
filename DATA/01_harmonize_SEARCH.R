################################################################################
# Script: 01_harmonize_SEARCH.R
# Author: Daniela A. Puentes Herrera
# Project: Dengue-Elevation-Review
# Purpose: Match PubMed abstracts to CSV records
################################################################################

library(tidyverse)
setwd("/Users/mac/Desktop/ELIMINAR/def-review")

# PUBMED #######################################################################
CSV_FILE <- "DATA/RAW/pubmed/csv-43075477-set.csv"
TXT_FILE <- "DATA/RAW/pubmed/pubmed-DengueMeSH-set.txt"
OUTPUT_DIR <- "DATA/PROCESSED/PUBMED"

dir.create(OUTPUT_DIR, recursive = TRUE, showWarnings = FALSE)

# 1. READ CSV
pubmed_csv <- read_csv(CSV_FILE, show_col_types = FALSE) %>%
  mutate(PMID = as.character(PMID))

# 2. PARSE MEDLINE EXPORT
lines <- readLines(TXT_FILE, encoding = "UTF-8", warn = FALSE)
starts <- which(str_detect(lines, "^PMID-\\s+"))

records <- map(seq_along(starts), function(i) {
  from <- starts[i]
  to <- if (i < length(starts)) starts[i + 1] - 1 else length(lines)
  lines[from:to]
})

parse_abstract <- function(x) {
  start <- which(str_detect(x, "^AB\\s+-"))
  if (length(start) == 0) return(NA_character_)
  
  end <- which(str_detect(x, "^[A-Z]{2,4}\\s+-") & seq_along(x) > start[1])
  end <- if (length(end) == 0) length(x) else end[1] - 1
  
  x[start[1]:end] %>%
    str_replace("^AB\\s+-\\s*", "") %>%
    str_replace("^\\s{6}", "") %>%
    str_trim() %>%
    paste(collapse = " ") %>%
    str_squish()
}

abstracts <- map_dfr(records, ~ tibble(
  PMID = str_extract(.x[1], "\\d+"),
  abstract = parse_abstract(.x)
))

# 3. MATCH ABSTRACTS
pubmed <- pubmed_csv %>%
  left_join(abstracts, by = "PMID")

# 4. QUALITY CONTROL
qc <- tibble(
  metric = c("CSV records", "TXT records", "Matched records",
             "Missing abstracts", "Unmatched CSV records",
             "Unmatched TXT records"),
  n = c(
    nrow(pubmed_csv), nrow(abstracts),
    sum(!is.na(pubmed$abstract)),
    sum(is.na(pubmed$abstract)),
    sum(!pubmed_csv$PMID %in% abstracts$PMID),
    sum(!abstracts$PMID %in% pubmed_csv$PMID)
  )
)

# 6. STANDARDIZED EXPORT
pubmed_master <- pubmed %>%
  rename(year = `Publication Year` ) %>%
  rename_with(str_to_lower) %>%
  mutate(record_id = paste0("PUBMED_", row_number()), database = "PubMed") %>%
  select(record_id, database, title, authors, abstract, year, doi)


write_csv(pubmed_master, file.path(OUTPUT_DIR, "pubmed_master.csv"))
rm(list = ls())


# WOS ##########################################################################

wos_raw <- readxl::read_excel("DATA/RAW/WOS/savedrecs.xls")

# 1. STANDARDIZE WOS
wos_master <- wos_raw %>%
  transmute(record_id = paste0("WOS_", row_number()), database = "WoS",
    title = `Article Title`, authors = Authors, abstract = Abstract, 
    year = as.integer(`Publication Year`), doi = DOI ) %>%
  rename_with(str_to_lower)

OUTPUT_DIR <- "DATA/PROCESSED/WOS"
dir.create(OUTPUT_DIR, recursive = TRUE, showWarnings = FALSE)

# 2. EXPORT
write_csv(wos_master, "DATA/PROCESSED/WOS/wos_master.csv")

rm(list = ls())


# SCIELO #######################################################################

scielo_raw <-read_csv("DATA/RAW/SCIELO/export_20261129.csv")


# 1. FILTER RECORDS
scielo_filtered <- scielo_raw %>%
  filter(
    `Language(s)` %in% c("Inglês", "Espanhol"),
    as.integer(`Publication year`) >= 2016
  )

# 2. STANDARDIZE SCIELO
scielo_master <- scielo_filtered %>%
  transmute(
    record_id = paste0("SCIELO_", row_number()),
    database = "SciELO",
    title = Title,
    authors = `Author(s)`,
    abstract = NA_character_,
    year = as.integer(`Publication year`),
    doi = NA_character_
  )



# 1. ADD ABSTRACTS AND DOIs
scielo_metadata <- tribble(
  ~record_id, ~doi, ~abstract,
  "SCIELO_1", NA_character_, NA_character_,
  "SCIELO_2", "10.24875/gmm.20000105", 
  "Abstract Introduction: Clinical distinction between arbovirus infections and those caused by rickettsia is crucial to initiate appropriate medical treatment. Objective: To compare the differences between Rocky Mountain spotted fever (RMSF) and other vector-borne diseases (dengue and chikungunya) with similar clinical presentation, and to identify data that could aid rapid diagnosis of these diseases. Methods: Sociodemographic, clinical and laboratory data of 399 patients from five hospitals and clinics of Sonora, Mexico, with laboratory-confirmed diagnosis of RMSF, dengue, or chikungunya between 2004 and 2016 were evaluated. Results: The RMSF group had the highest lethality (49/63 deaths, 77.8 %), followed by the chikungunya group (3/161, 1.9 %) and the dengue group (3/161, 1.9 %). Clinical differences included the presence of rash, edema, and pruritus; in addition, differences in multiple biomarkers such as platelets, hemoglobin, indirect bilirubin, and serum sodium levels were documented. Conclusion: Rash on the palms and soles, edema and absence of pruritus, together with high levels of direct bilirubin and severe thrombocytopenia could be useful indicators to differentiate patients at RMSF advanced stages from those with dengue and chikungunya.",
  "SCIELO_3", "10.1590/1516-3180.2020.0111.R1.24092020",
  "BACKGROUND: Dengue is an arbovirus that has caused serious problem in Brazil, putting the public health system under severe stress. Understanding its incidence and spatial distribution is essential for disease control and prevention. OBJECTIVE: To perform an analysis on dengue incidence and spatial distribution in a medium-sized, cool-climate and high-altitude city. DESIGN AND SETTING: Ecological study carried out in a public institution in the city of Garanhuns, Pernambuco, Brazil. METHODS: Secondary data provided by specific agencies in each area were used for spatial analysis and elaboration of kernel maps, incidence calculations, correlations and percentages of dengue occurrence. The Geocentric Reference System for the Americas (SIRGAS), 2000, was the software of choice. RESULTS: Between 2010 and 2019, there were 6,504 cases and the incidence was 474.92 per 100,000 inhabitants. The highest incidence occurred in 2015–2019, with 5,435 cases and an incidence of 748.65. Population density and the interaction between atypical temperature above 31 °C and relative humidity above 31.4% contributed to the peak incidence, although these variables were not statistically significant (P > 0.05). CONCLUSION: Dengue incidence and spatial distribution reflected virus and vector adjustment to the local climate. However, there was no correlation between climatic factors and dengue occurrence in this city.",
  "SCIELO_4", "10.37757/MR2020.V22.N2.13",
  "Dr Durán is a native of eastern Santiago de Cuba and his early medical career began in this mountainous region, where he also headed provincial prevention and treatment of HIV/AIDS. He went on to become rector of the Medical University of Santiago de Cuba and provincial health director. Later in Havana, Dr Durán was director of medical education and vice minister at the Ministry of Public Health (MINSAP). Abroad, he served as advisor to Angola’s Minister of Health, and on his return, as deputy director of Cuba’s Pedro Kourí Tropical Medicine Institute (IPK). He has been involved in stemming dengue epidemics and other infectious disease outbreaks. This MEDICC Review interview took place on April 10, 2020, during the COVID-19 pandemic.",
  "SCIELO_5", "10.5935/0004-2749.20170065",
  "We report the case of a 46-year-old female patient who presented with bilateral acute angle closure during the course of dengue infection. Dengue diagnosis was confirmed by serological tests. The patient had plateau iris configuration identified by ultrasound biomicroscopy. This is the second reported case with this condition during dengue fever and the first to describe the characteristics of the angle.",
  "SCIELO_6", "10.15517/rbt.v65i2.23535",
  "Dengue fever is perhaps the most important viral re-emergent disease especially in tropical and sub-tropical countries, affecting about 50 million people around the world every year. In the Central Highlands regions of Vietnam, dengue fever remains a major public health issue. In this study, DENV-2 isolated from dengue patients during the 2010–2012 epidemics was amplified and sequenced with E gene. Phylogenetic analysis revealed that Asian genotype 1 is currently circulating locally in the Central Highlands region. Isolates were closely related to viruses from Thailand, Laos, and Cambodia, suggesting possible introduction from neighboring Southeast Asian countries.",
  "SCIELO_7", "10.5546/aap.2017.e5",
  "Rocky Mountain spotted fever is a disease caused by Rickettsia rickettsii, a bacteria transmitted by infected ticks. It is characterized by fever, exanthema, arthralgias and myalgias; but sometimes its clinical presentation is non specific. Due to its similarities with other exanthematic diseases like dengue or chikungunya, Rocky Mountain spotted fever is not a first line diagnosis, even though countries like Mexico show the ecologic and socioeconomic characteristics that favor its transmission, with a 30% mortality rate among pediatric patients. This mortality rate has been associated to a delayed diagnosis and therapy, due to a poor knowledge among physicians regarding the disease. The objective of this work is to describe a fulminant case of Rocky Mountain spotted fever, expecting that this disease could be considered among the differential diagnosis.",
  "SCIELO_8", "10.26633/RPSP.2017.162",
  "Objectives: To develop and demonstrate the use of a new method for epidemiological surveillance of dengue. Methods: This was a retrospective cohort study using data from the Health Department of São José do Rio Preto, Brazil. Geographical coordinates were obtained using QGIS, based on patient addresses. SaTScan was used to identify statistically significant space-time clusters of dengue. Results: More clusters were detected when the maximum number of households per cluster was set to 10% (11 clusters) rather than 50% (8 clusters). Cluster radius varied from 0.18–2.04 km and the period from 6 days–6 months. Conclusions: This methodology may be useful for optimizing dengue surveillance systems, especially in countries where resources are scarce.",
  "SCIELO_9", "10.7705/biomedica.v36i2.3301",
  "Introduction: Aedes aegypti is the main vector of urban yellow fever, dengue, chikungunya and Zika viruses. Objective: To evaluate the presence of A. aegypti and its natural infection with dengue virus at altitudes above 1,800 meters above sea level in two municipalities of Valle de Aburrá, Antioquia, Colombia. Methods: Twenty-one ovitraps were set in Bello and San Pedro de los Milagros, at altitudes ranging from 1,882 to 2,659 masl. Adults were tested by RT-PCR for dengue virus detection. Results: We collected 367 A. aegypti adults, seven of which were found at 2,302 masl. We detected dengue virus serotype 2 in 12 specimens collected at 1,984 masl. Conclusion: We recorded A. aegypti at 2,302 masl, the highest altitudinal record in Colombia at the time. Mosquitoes collected at 1,984 masl were positive for dengue virus."
)

# 2. UPDATE MASTER
scielo_master <- scielo_master %>%
  left_join(scielo_metadata, by = "record_id", suffix = c("", "_new")) %>%
  mutate(
    doi = coalesce(doi_new, doi),
    abstract = coalesce(abstract_new, abstract)
  ) %>%
  select(-doi_new, -abstract_new)


OUTPUT_DIR <- "DATA/PROCESSED/SCIELO"
dir.create(OUTPUT_DIR, recursive = TRUE, showWarnings = FALSE)


# 3. EXPORT
write_csv(scielo_master, "DATA/PROCESSED/SCIELO/scielo_master.csv")
rm(list = ls())