# Script: 02_two_elevation_figures.R
# Source: Table1_evidence_synthesis_v2.xlsx (Table 1 only)

suppressPackageStartupMessages({
  library(readxl)
  library(dplyr)
  library(tidyr)
  library(stringr)
  library(ggplot2)
  library(scales)
  library(patchwork)
})

input_file <- "PROCCESSED/Table1_evidence_synthesis_v2.xlsx"
output_dir <- "figures"
dir.create(output_dir, showWarnings = FALSE, recursive = TRUE)

dat <- read_excel(input_file, sheet = "Table 1") %>%
  mutate(across(where(is.character), str_squish)) %>%
  mutate(
    Reference = str_remove(Reference, "\\.$"),
    Evidence_area = coalesce(`Evidence area`, "Not classified"),
    Elevation_role = coalesce(`Elevation role`, "Not reported"),
    finding = coalesce(`Main finding`, ""),
    method = coalesce(Method, ""),
    elevation_effect = coalesce(`Elevation effect (as extracted)`, "")
  )

ink <- "#203747"
muted <- "#647785"
palette_evidence <- c(
  "Human epidemiology" = "#287C8E",
  "Climate and environment" = "#D49A42",
  "Modelling" = "#647FA3",
  "Molecular and virological" = "#A4779B",
  "Vector ecology" = "#5D927A",
  "Population immunity" = "#C87558",
  "Not classified" = "#AAB4BA"
)

theme_review <- theme_minimal(base_size = 10, base_family = "sans") +
  theme(
    plot.title = element_text(size = 16, face = "bold", colour = ink),
    plot.subtitle = element_text(size = 9.5, colour = muted),
    plot.caption = element_text(size = 8, colour = muted, hjust = 0),
    axis.text = element_text(colour = ink),
    panel.grid.minor = element_blank(),
    panel.grid.major.y = element_blank()
  )

# FIGURE 1. Evidence represented across reported elevations ----------------

# Parse only explicit numeric elevations. Broad national topographic ranges
# (60/70–8,848 m) and categorical-only bands are not converted into site ranges.
parse_bounds <- function(x) {
  nums <- str_extract_all(str_replace_all(x, ",", ""), "\\d+(?:\\.\\d+)?")[[1]]
  nums <- as.numeric(nums)
  if (!length(nums)) return(c(NA_real_, NA_real_))
  if (length(nums) == 1) return(c(nums[1], nums[1]))
  c(min(nums), max(nums))
}

elev_numeric <- dat %>%
  filter(
    !is.na(`Elevation (m a.s.l.)`),
    !str_detect(`Elevation (m a.s.l.)`, "8848|8,848"),
    !str_detect(str_to_lower(`Elevation (m a.s.l.)`),
                "three elevation categories|lowland|highland|low\\s*<|high\\s*>")
  ) %>%
  rowwise() %>%
  mutate(bounds = list(parse_bounds(`Elevation (m a.s.l.)`)),
         low = bounds[[1]], high = bounds[[2]]) %>%
  ungroup() %>%
  select(-bounds) %>%
  filter(!is.na(low), !is.na(high))

# Keep the two Ecuadorian cantons as separate observations, not one continuous range.
quintero_base <- elev_numeric %>%
  filter(str_detect(Reference, "Quintero")) %>%
  slice(1)

quintero <- bind_rows(
  quintero_base %>% mutate(low = 425, high = 425, site = "Macará"),
  quintero_base %>% mutate(low = 2060, high = 2060, site = "Loja")
)

other_elev <- elev_numeric %>%
  filter(!str_detect(Reference, "Quintero")) %>%
  mutate(site = "")

plot_data <- bind_rows(other_elev, quintero) %>%
  mutate(
    label = if_else(site == "", Reference, paste0(Reference, " — ", site)),
    Evidence_area = factor(Evidence_area, levels = names(palette_evidence))
  ) %>%
  arrange(low, high) %>%
  mutate(label = factor(label, levels = rev(unique(label))))

p1 <- ggplot(plot_data, aes(y = label, colour = Evidence_area)) +
  geom_vline(xintercept = 1500, linetype = "dashed",
             linewidth = 0.55, colour = "#9AA8B1") +
  geom_segment(
    data = filter(plot_data, high > low),
    aes(x = low, xend = high, yend = label),
    linewidth = 2.4, lineend = "round"
  ) +
  geom_point(
    data = filter(plot_data, high == low),
    aes(x = low), size = 2.8
  ) +
  scale_colour_manual(values = palette_evidence, drop = FALSE,
                      name = "Evidence area") +
  scale_x_continuous(
    breaks = seq(0, 4500, 500),
    labels = label_comma(),
    limits = c(0, 4500),
    expand = expansion(mult = c(0, 0.02))
  ) +
  labs(
    title = "Evidence across the elevational gradient",
    subtitle = "Reported numeric elevations, grouped by the evidence area in the synthesis table",
    x = "Elevation (m above sea level)", y = NULL,
    caption = paste(
      "Each segment represents the numeric range reported in Table S5.",
      "The dashed line marks 1,500 m as a review reference, not a biological threshold.",
      "Broad national topographic ranges and categorical-only elevation bands are not plotted."
    )
  ) +
  theme_review +
  theme(
    axis.text.y = element_text(size = 8),
    legend.position = "bottom",
    panel.grid.major.x = element_line(colour = "#E8EDF0", linewidth = 0.35),
    plot.margin = margin(8, 12, 8, 8),
    plot.caption = element_text(hjust = 1)
  )

# FIGURE 2. How studies considered elevation -------------------------------

# Build a study-by-dimension matrix. A filled cell indicates that the synthesis
# table reports that specific analytical use of elevation for the study.
# Studies may contribute to more than one dimension.

classify_elevation <- function(role, finding, method, effect) {
  txt <- str_to_lower(paste(finding, method, effect))
  out <- character()
  
  if (role == "Study context only") {
    out <- c(out, "Geographic context only")
  }
  
  if (role == "Directly analyzed") {
    if (str_detect(txt, "modified the relationship|altitude-conditioned|interaction")) {
      out <- c(out, "Effect modifier")
    }
    
    if (str_detect(txt, "highland.*lowland|lowland.*highland|elevation bands|elevation categories|proxy for temperature")) {
      out <- c(out, "Stratification / proxy")
    }
    
    if (str_detect(txt, "suitability|vector distribution|vector abundance|climatic niche|thermal suitability")) {
      out <- c(out, "Modelled suitability / vector ecology")
    }
    
    if (str_detect(txt, "elevation|altitude") &&
        !str_detect(txt, "not evaluated as an independent|not directly tested|not tested as a determinant")) {
      out <- c(out, "Gradient / predictor")
    }
  }
  
  if (role == "Not reported" || is.na(role)) {
    out <- c(out, "Elevation not reported")
  }
  
  if (!length(out)) out <- "Direct analysis; purpose unclear"
  unique(out)
}

study_modes <- dat %>%
  rowwise() %>%
  mutate(mode = list(classify_elevation(
    Elevation_role, finding, method, elevation_effect
  ))) %>%
  ungroup() %>%
  unnest(mode) %>%
  mutate(
    mode = factor(mode, levels = c(
      "Gradient / predictor",
      "Effect modifier",
      "Stratification / proxy",
      "Modelled suitability / vector ecology",
      "Geographic context only",
      "Direct analysis; purpose unclear"    ))
  )

mode_cols <- c(
  "Gradient / predictor" = "#287C8E",
  "Effect modifier" = "#D49A42",
  "Stratification / proxy" = "#647FA3",
  "Modelled suitability / vector ecology" = "#5D927A",
  "Geographic context only" = "#C5CDD2",
  "Direct analysis; purpose unclear" = "#A4779B")

# Each row is a study and each column is a distinct way elevation was used.
# Multiple filled cells are allowed when the extracted findings support them.
study_order <- dat %>%
  arrange(Evidence_area, Reference) %>%
  pull(Reference)

heat_data <- expand_grid(
  Reference = study_order,
  mode = levels(study_modes$mode)
) %>%
  left_join(
    study_modes %>% distinct(Reference, mode) %>% mutate(present = 1L),
    by = c("Reference", "mode")
  ) %>%
  mutate(
    present = replace_na(present, 0L),
    Reference = factor(Reference, levels = rev(study_order)),
    mode = factor(mode, levels = levels(study_modes$mode))
  )

p2 <- ggplot(heat_data, aes(x = mode, y = Reference)) +
  geom_tile(
    aes(fill = if_else(present == 1L, as.character(mode), "Not applicable")),
    colour = "white", linewidth = 0.55, width = 0.94, height = 0.88
  ) +
  scale_fill_manual(
    values = c(mode_cols, "Not applicable" = "#F4F6F7"),
    breaks = names(mode_cols),
    name = "Reported use of elevation"
  ) +
  labs(
    title = "How did studies incorporate elevation?",
    subtitle = "Study-by-dimension matrix based on the extracted findings and methods",
    x = NULL, y = NULL,
    caption = paste(
      "Filled cells indicate that the synthesis table supports that use of elevation.",
      "Blank cells indicate that the corresponding use was not identified in the extracted information.",
      "Geographic context is distinguished from analytical use."
    )
  ) +
  theme_review +
  theme(
    axis.text.x = element_text(
      angle = 30, hjust = 1, vjust = 1, size = 8, colour = ink
    ),
    axis.text.y = element_text(size = 7.5, colour = ink),
    panel.grid = element_blank(),
    legend.position = "bottom",
    legend.text = element_text(size = 8),
    plot.margin = margin(8, 10, 8, 10), 
    plot.caption = element_text(hjust = 1)
  )

print(p1) ; print(p2)
