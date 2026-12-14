options(stringsAsFactors = FALSE)

project_root <- normalizePath(
  "C:/Users/86182/Documents/Codex/2026-12-14/qi",
  winslash = "/",
  mustWork = TRUE
)
.libPaths(c(file.path(project_root, "work/runtime/R-library"), .libPaths()))

suppressPackageStartupMessages({
  library(vegan)
  library(ggplot2)
  library(dplyr)
  library(tidyr)
})

set.seed(123)
theme_set(theme_bw(base_size = 11))

out_root <- file.path(project_root, "outputs/vegan_example_analysis")
dirs <- c(
  "00_provenance", "01_preprocessing", "02_exploration",
  "03_beta_ordination", "04_environment", "05_integration", "06_report"
)
for (d in dirs) dir.create(file.path(out_root, d), recursive = TRUE, showWarnings = FALSE)

write_table <- function(x, relative_path, row.names = TRUE) {
  utils::write.csv(
    as.data.frame(x),
    file.path(out_root, relative_path),
    row.names = row.names,
    na = ""
  )
}

capture_text <- function(x, relative_path) {
  writeLines(capture.output(x), file.path(out_root, relative_path), useBytes = TRUE)
}

save_ggplot <- function(plot, relative_path, width = 8, height = 6, dpi = 300) {
  ggplot2::ggsave(
    filename = file.path(out_root, relative_path),
    plot = plot,
    width = width,
    height = height,
    dpi = dpi,
    bg = "white"
  )
}

save_base_plot <- function(relative_path, width = 1800, height = 1200, res = 220, expr) {
  grDevices::png(
    filename = file.path(out_root, relative_path),
    width = width,
    height = height,
    res = res,
    bg = "white"
  )
  on.exit(grDevices::dev.off(), add = TRUE)
  force(expr)
}

writeLines(capture.output(sessionInfo()), file.path(out_root, "00_provenance/sessionInfo.txt"))

data(varespec)
data(varechem)

grazing <- factor(
  c(rep(1, 16), rep(2, 8)),
  labels = c("grazed", "ungrazed")
)

site_meta <- data.frame(
  Site = rownames(varespec),
  Grazing = grazing,
  TotalCover = rowSums(varespec),
  Observed = specnumber(varespec),
  Shannon = diversity(varespec, index = "shannon"),
  Simpson = diversity(varespec, index = "simpson"),
  InvSimpson = diversity(varespec, index = "invsimpson"),
  stringsAsFactors = FALSE
)
site_meta$Pielou <- site_meta$Shannon / log(site_meta$Observed)

raw_summary <- data.frame(
  metric = c(
    "samples", "species", "environment_variables", "identical_sample_order",
    "missing_values", "negative_values", "zeros", "zero_percent",
    "site_total_cover_min", "site_total_cover_median", "site_total_cover_max",
    "species_total_cover_min", "species_total_cover_median", "species_total_cover_max",
    "grazed_sites", "ungrazed_sites"
  ),
  value = c(
    nrow(varespec),
    ncol(varespec),
    ncol(varechem),
    identical(rownames(varespec), rownames(varechem)),
    sum(is.na(varespec)) + sum(is.na(varechem)),
    sum(varespec < 0, na.rm = TRUE),
    sum(varespec == 0),
    100 * mean(varespec == 0),
    min(rowSums(varespec)),
    median(rowSums(varespec)),
    max(rowSums(varespec)),
    min(colSums(varespec)),
    median(colSums(varespec)),
    max(colSums(varespec)),
    sum(grazing == "grazed"),
    sum(grazing == "ungrazed")
  )
)
write_table(raw_summary, "01_preprocessing/dataset_summary.csv", row.names = FALSE)

species_summary <- data.frame(
  Species = colnames(varespec),
  TotalCover = colSums(varespec),
  MeanCover = colMeans(varespec),
  OccurrenceSites = colSums(varespec > 0),
  OccurrencePercent = 100 * colMeans(varespec > 0),
  row.names = NULL
)
species_summary <- species_summary[order(-species_summary$TotalCover), ]
write_table(species_summary, "01_preprocessing/species_summary.csv", row.names = FALSE)
write_table(site_meta, "01_preprocessing/site_summary.csv", row.names = FALSE)
write_table(varechem, "01_preprocessing/environmental_data.csv", row.names = TRUE)

varespec_hel <- decostand(varespec, method = "hel")
varespec_wis <- wisconsin(varespec)
write_table(varespec_hel, "01_preprocessing/varespec_hellinger.csv", row.names = TRUE)
write_table(varespec_wis, "01_preprocessing/varespec_wisconsin.csv", row.names = TRUE)

top_species_plot <- species_summary %>%
  slice_head(n = 15) %>%
  mutate(Species = factor(Species, levels = rev(Species)))

save_ggplot(
  ggplot(top_species_plot, aes(x = TotalCover, y = Species)) +
    geom_col(fill = "#0f766e", alpha = 0.9) +
    labs(title = "Top 15 species by total cover", x = "Total cover", y = NULL) +
    theme(panel.grid.major.y = element_blank()),
  "02_exploration/top15_species_cover.png",
  width = 8,
  height = 6
)

save_ggplot(
  ggplot(site_meta, aes(x = reorder(Site, TotalCover), y = TotalCover, fill = Grazing)) +
    geom_col() +
    scale_fill_manual(values = c(grazed = "#d97706", ungrazed = "#2563eb")) +
    labs(title = "Total vegetation cover by site", x = "Site", y = "Total cover") +
    theme(axis.text.x = element_text(angle = 60, hjust = 1, size = 7)),
  "02_exploration/site_total_cover.png",
  width = 10,
  height = 5.5
)

alpha_metrics <- c("Observed", "Shannon", "Simpson", "Pielou")
alpha_summary <- site_meta %>%
  group_by(Grazing) %>%
  summarise(
    n = n(),
    across(all_of(alpha_metrics), list(mean = mean, sd = sd, median = median), .names = "{.col}_{.fn}"),
    .groups = "drop"
  )
write_table(alpha_summary, "02_exploration/alpha_summary_by_grazing.csv", row.names = FALSE)

alpha_tests <- lapply(alpha_metrics, function(metric) {
  test <- wilcox.test(site_meta[[metric]] ~ site_meta$Grazing, exact = FALSE)
  data.frame(
    Metric = metric,
    Method = "Wilcoxon rank sum test",
    W = unname(test$statistic),
    p_value = test$p.value
  )
}) %>% bind_rows() %>% mutate(p_adjusted = p.adjust(p_value, method = "BH"))
write_table(alpha_tests, "02_exploration/alpha_wilcoxon_tests.csv", row.names = FALSE)

alpha_long <- site_meta %>%
  select(Site, Grazing, all_of(alpha_metrics)) %>%
  pivot_longer(cols = all_of(alpha_metrics), names_to = "Metric", values_to = "Value") %>%
  mutate(Metric = factor(Metric, levels = alpha_metrics))

save_ggplot(
  ggplot(alpha_long, aes(Grazing, Value, fill = Grazing)) +
    geom_boxplot(width = 0.55, outlier.shape = NA, alpha = 0.45) +
    geom_jitter(width = 0.12, size = 2, alpha = 0.8) +
    facet_wrap(~ Metric, scales = "free_y", ncol = 2) +
    scale_fill_manual(values = c(grazed = "#d97706", ungrazed = "#2563eb")) +
    labs(title = "Alpha diversity by grazing status", x = NULL, y = "Metric value") +
    theme(legend.position = "none"),
  "02_exploration/alpha_diversity_by_grazing.png",
  width = 8,
  height = 6.5
)

bray <- vegdist(varespec, method = "bray")
write_table(as.matrix(bray), "03_beta_ordination/bray_curtis_distance.csv", row.names = TRUE)

set.seed(123)
nmds <- metaMDS(
  varespec,
  distance = "bray",
  k = 2,
  trymax = 100,
  trace = FALSE
)

nmds_sites <- as.data.frame(scores(nmds, display = "sites"))
nmds_sites$Site <- rownames(nmds_sites)
nmds_sites$Grazing <- grazing
write_table(nmds_sites, "03_beta_ordination/nmds_site_scores.csv", row.names = FALSE)

nmds_species <- as.data.frame(scores(nmds, display = "species"))
write_table(nmds_species, "03_beta_ordination/nmds_species_scores.csv", row.names = TRUE)

nmds_summary <- data.frame(
  metric = c("stress", "converged", "tries", "transform"),
  value = c(
    nmds$stress,
    nmds$converged,
    nmds$tries,
    "sqrt + Wisconsin double standardization (metaMDS defaults)"
  )
)
write_table(nmds_summary, "03_beta_ordination/nmds_summary.csv", row.names = FALSE)

save_base_plot(
  "03_beta_ordination/nmds_stressplot.png",
  expr = stressplot(nmds, main = "NMDS stressplot (Bray-Curtis)")
)

save_ggplot(
  ggplot(nmds_sites, aes(NMDS1, NMDS2, color = Grazing, shape = Grazing)) +
    geom_point(size = 3.2, alpha = 0.9) +
    stat_ellipse(type = "t", level = 0.68, linewidth = 0.8, show.legend = FALSE) +
    scale_color_manual(values = c(grazed = "#d97706", ungrazed = "#2563eb")) +
    labs(
      title = "NMDS ordination of 24 sites",
      subtitle = paste0("Bray-Curtis; stress = ", round(nmds$stress, 3))
    ),
  "03_beta_ordination/nmds_ordination.png",
  width = 7.5,
  height = 5.5
)

set.seed(123)
adonis_res <- adonis2(
  varespec ~ Grazing,
  data = site_meta,
  method = "bray",
  permutations = 999
)
write_table(as.data.frame(adonis_res), "03_beta_ordination/adonis2_grazing.csv", row.names = TRUE)

set.seed(123)
anosim_res <- anosim(bray, grazing, permutations = 999)
anosim_table <- data.frame(
  statistic = unname(anosim_res$statistic),
  permutations = 999,
  p_value = anosim_res$signif
)
write_table(anosim_table, "03_beta_ordination/anosim_grazing.csv", row.names = FALSE)
capture_text(summary(anosim_res), "03_beta_ordination/anosim_summary.txt")

betadisper_res <- betadisper(bray, grazing)
betadisper_distances <- data.frame(
  Site = names(betadisper_res$distances),
  Grazing = betadisper_res$group,
  DistanceToMedian = as.numeric(betadisper_res$distances),
  row.names = NULL
)
write_table(betadisper_distances, "03_beta_ordination/betadisper_distances.csv", row.names = FALSE)

betadisper_mean <- aggregate(
  DistanceToMedian ~ Grazing,
  data = betadisper_distances,
  FUN = mean
)
write_table(betadisper_mean, "03_beta_ordination/betadisper_mean_distance.csv", row.names = FALSE)

betadisper_anova <- anova(betadisper_res)
write_table(as.data.frame(betadisper_anova), "03_beta_ordination/betadisper_anova.csv", row.names = TRUE)

set.seed(123)
betadisper_perm <- permutest(betadisper_res, permutations = 99, pairwise = TRUE)
write_table(as.data.frame(betadisper_perm$tab), "03_beta_ordination/betadisper_permutest.csv", row.names = TRUE)
capture_text(betadisper_perm, "03_beta_ordination/betadisper_permutest_full.txt")

betadisper_hsd <- TukeyHSD(betadisper_res)
write_table(as.data.frame(betadisper_hsd$group), "03_beta_ordination/betadisper_tukey_hsd.csv", row.names = TRUE)

save_base_plot(
  "03_beta_ordination/betadisper_pcoa.png",
  expr = plot(
    betadisper_res,
    ellipse = TRUE,
    hull = FALSE,
    main = "Multivariate dispersion by grazing status"
  )
)
save_base_plot(
  "03_beta_ordination/betadisper_boxplot.png",
  expr = boxplot(betadisper_res, main = "Distance to grazing-group median")
)

set.seed(123)
envfit_res <- envfit(nmds, varechem, perm = 999)
envfit_table <- data.frame(
  Variable = rownames(envfit_res$vectors$arrows),
  NMDS1 = envfit_res$vectors$arrows[, 1],
  NMDS2 = envfit_res$vectors$arrows[, 2],
  r2 = envfit_res$vectors$r,
  p_value = envfit_res$vectors$pvals,
  row.names = NULL
)
write_table(envfit_table, "04_environment/envfit_vectors.csv", row.names = FALSE)

save_base_plot(
  "04_environment/envfit_nmds.png",
  expr = {
    plot(
      nmds,
      type = "n",
      main = "NMDS with significant environmental vectors (p <= 0.05)"
    )
    points(nmds, display = "sites", pch = ifelse(grazing == "grazed", 16, 17),
           col = ifelse(grazing == "grazed", "#d97706", "#2563eb"))
    plot(envfit_res, p.max = 0.05, col = "red")
    legend("bottomright", legend = levels(grazing),
           pch = c(16, 17), col = c("#d97706", "#2563eb"), bty = "n")
  }
)

vare_cca <- cca(varespec ~ Al + P * (K + Baresoil), data = varechem)
capture_text(summary(vare_cca), "04_environment/cca_summary.txt")

cca_eigen <- data.frame(
  Axis = names(eigenvals(vare_cca)),
  Eigenvalue = as.numeric(eigenvals(vare_cca)),
  row.names = NULL
)
write_table(cca_eigen, "04_environment/cca_eigenvalues.csv", row.names = FALSE)

cca_r2 <- RsquareAdj(vare_cca)
write_table(
  data.frame(metric = names(cca_r2), value = as.numeric(cca_r2)),
  "04_environment/cca_r_squared.csv",
  row.names = FALSE
)

set.seed(123)
cca_overall <- anova(vare_cca, permutations = 999)
write_table(as.data.frame(cca_overall), "04_environment/cca_overall_anova.csv", row.names = TRUE)

set.seed(123)
cca_terms <- anova(vare_cca, permutations = 999, by = "terms")
write_table(as.data.frame(cca_terms), "04_environment/cca_terms_anova.csv", row.names = TRUE)

cca_scores <- scores(vare_cca, display = c("sites", "species", "bp"), choices = c(1, 2), scaling = "sites")
write_table(cca_scores$sites, "04_environment/cca_site_scores.csv", row.names = TRUE)
write_table(cca_scores$species, "04_environment/cca_species_scores.csv", row.names = TRUE)
write_table(cca_scores$biplot, "04_environment/cca_constraint_scores.csv", row.names = TRUE)

cca_site_plot <- data.frame(
  Site = rownames(cca_scores$sites),
  cca_scores$sites,
  Grazing = grazing,
  row.names = NULL
)
cca_bp_plot <- data.frame(
  Variable = rownames(cca_scores$biplot),
  cca_scores$biplot,
  row.names = NULL
)
cca_species_plot <- data.frame(
  Species = rownames(cca_scores$species),
  cca_scores$species,
  row.names = NULL
) %>% mutate(length = sqrt(CCA1^2 + CCA2^2)) %>% slice_max(length, n = 12)

save_ggplot(
  ggplot() +
    geom_point(
      data = cca_site_plot,
      aes(CCA1, CCA2, color = Grazing, shape = Grazing),
      size = 3
    ) +
    geom_segment(
      data = cca_bp_plot,
      aes(x = 0, y = 0, xend = CCA1, yend = CCA2),
      arrow = grid::arrow(length = grid::unit(0.17, "inches")),
      color = "#b91c1c",
      linewidth = 0.75
    ) +
    ggrepel::geom_text_repel(
      data = cca_bp_plot,
      aes(CCA1, CCA2, label = Variable),
      color = "#991b1b",
      fontface = "bold",
      box.padding = 0.35,
      min.segment.length = Inf
    ) +
    geom_point(
      data = cca_species_plot,
      aes(CCA1, CCA2),
      color = "#64748b",
      alpha = 0.55,
      size = 1.3
    ) +
    ggrepel::geom_text_repel(
      data = cca_species_plot,
      aes(CCA1, CCA2, label = Species),
      color = "#475569",
      size = 3,
      box.padding = 0.25,
      max.overlaps = 30
    ) +
    scale_color_manual(values = c(grazed = "#d97706", ungrazed = "#2563eb")) +
    labs(
      title = "CCA biplot: constraints and top 12 species",
      subtitle = "Sites colored by grazing status"
    ),
  "04_environment/cca_biplot_clean.png",
  width = 9,
  height = 6.5
)

save_base_plot(
  "04_environment/cca_triplot.png",
  width = 2000,
  height = 1500,
  res = 220,
  expr = plot(
    vare_cca,
    scaling = 2,
    main = "CCA: varespec ~ Al + P * (K + Baresoil)",
    cex = 0.72
  )
)

vp <- varpart(
  varespec,
  ~ N + P + K + Ca + Mg + S + Al + Fe + Mn + Zn + Mo,
  ~ Baresoil + Humdepth + pH,
  data = varechem,
  transfo = "hel"
)
capture_text(vp, "05_integration/variance_partitioning.txt")
write_table(as.data.frame(vp$part$indfract), "05_integration/variance_partitioning_fractions.csv", row.names = TRUE)

save_base_plot(
  "05_integration/variance_partitioning.png",
  expr = {
    plot(vp, bg = c("#f59e0b", "#60a5fa"), digits = 2)
    title(main = "Variance partitioning: soil chemistry (X1) vs ground/humus/pH (X2)")
  }
)

set.seed(123)
unique_nutrient <- rda(
  decostand(varespec, "hel") ~
    N + P + K + Ca + Mg + S + Al + Fe + Mn + Zn + Mo +
    Condition(Baresoil + Humdepth + pH),
  data = varechem
)
unique_nutrient_anova <- anova(unique_nutrient, permutations = 999)
write_table(
  as.data.frame(unique_nutrient_anova),
  "05_integration/unique_nutrient_fraction_anova.csv",
  row.names = TRUE
)
write_table(
  data.frame(metric = names(RsquareAdj(unique_nutrient)), value = as.numeric(RsquareAdj(unique_nutrient))),
  "05_integration/unique_nutrient_fraction_r2.csv",
  row.names = FALSE
)

set.seed(123)
unique_ground <- rda(
  decostand(varespec, "hel") ~
    Baresoil + Humdepth + pH +
    Condition(N + P + K + Ca + Mg + S + Al + Fe + Mn + Zn + Mo),
  data = varechem
)
unique_ground_anova <- anova(unique_ground, permutations = 999)
write_table(
  as.data.frame(unique_ground_anova),
  "05_integration/unique_ground_fraction_anova.csv",
  row.names = TRUE
)
write_table(
  data.frame(metric = names(RsquareAdj(unique_ground)), value = as.numeric(RsquareAdj(unique_ground))),
  "05_integration/unique_ground_fraction_r2.csv",
  row.names = FALSE
)

writeLines(c(
  paste0("vegan version: ", as.character(packageVersion("vegan"))),
  paste0("run time: ", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")),
  "built-in data: varespec, varechem",
  "official grouping example: first 16 sites grazed, remaining 8 ungrazed",
  "official CCA formula: varespec ~ Al + P * (K + Baresoil)"
), file.path(out_root, "00_provenance/run_metadata.txt"))

cat("VEGAN_WORKFLOW_OK\n")
