# Run from any working directory. Paths are pinned to this project.
project_root <- normalizePath(
  "C:/Users/86182/Documents/Codex/2026-12-14/qi",
  winslash = "/",
  mustWork = TRUE
)

source(file.path(project_root, "work/run_vegan_example.R"), chdir = TRUE)
source(file.path(project_root, "work/render_vegan_report_html.R"), chdir = TRUE)
