options(stringsAsFactors = FALSE)

project_root <- normalizePath(
  "C:/Users/86182/Documents/Codex/2026-12-14/qi",
  winslash = "/",
  mustWork = TRUE
)
.libPaths(c(file.path(project_root, "work/runtime/R-library"), .libPaths()))

report_dir <- file.path(project_root, "outputs/vegan_example_analysis")
md_path <- file.path(report_dir, "analysis_report.md")
html_path <- file.path(report_dir, "analysis_report.html")

md <- paste(readLines(md_path, encoding = "UTF-8", warn = FALSE), collapse = "\n")
fragment <- commonmark::markdown_html(
  md,
  hardbreaks = FALSE,
  smart = FALSE,
  footnotes = TRUE,
  extensions = TRUE
)

image_pattern <- '<img src="([^"]+)" alt="([^"]*)" />'
tags <- regmatches(fragment, gregexpr(image_pattern, fragment, perl = TRUE))[[1]]
for (tag in unique(tags)) {
  src <- sub(image_pattern, "\\1", tag, perl = TRUE)
  image_path <- file.path(report_dir, src)
  if (file.exists(image_path)) {
    encoded <- base64enc::base64encode(image_path)
    replacement <- sub(
      'src="[^"]+"',
      paste0('src="data:image/png;base64,', encoded, '"'),
      tag,
      perl = TRUE
    )
    fragment <- sub(tag, replacement, fragment, fixed = TRUE)
  }
}

page <- paste0(
'<!doctype html>
<html lang="zh-CN">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Vegan Official Example Analysis Report</title>
  <style>
    :root {
      --ink:#162033; --muted:#5f687a; --line:#dce3ec; --paper:#fff;
      --brand:#166534; --brand2:#14532d; --accent:#ca8a04;
      --shadow:0 14px 38px rgba(15,23,42,.08);
    }
    *{box-sizing:border-box} html{scroll-behavior:smooth}
    body{margin:0;color:var(--ink);line-height:1.72;font-family:"Segoe UI","Microsoft YaHei UI","PingFang SC",system-ui,sans-serif;
      background:radial-gradient(circle at 8% 0%,rgba(22,101,52,.13),transparent 30rem),linear-gradient(180deg,#f8faf7,#eff5ef)}
    .hero{padding:42px clamp(20px,5vw,72px) 30px;color:#fff;background:linear-gradient(125deg,#143a2a 0%,#166534 52%,#3f6212 100%);box-shadow:var(--shadow)}
    .hero-inner{max-width:1440px;margin:auto}.eyebrow{font-size:12px;letter-spacing:.18em;text-transform:uppercase;opacity:.78;font-weight:700}
    .hero h1{margin:8px 0 6px;font-size:clamp(28px,4vw,48px);line-height:1.15;letter-spacing:-.02em}
    .hero p{margin:0;max-width:920px;color:rgba(255,255,255,.85)}
    .chips{display:flex;flex-wrap:wrap;gap:10px;margin-top:22px}.chip{padding:7px 12px;border:1px solid rgba(255,255,255,.24);border-radius:999px;background:rgba(255,255,255,.09);font-size:13px}
    .layout{max-width:1440px;margin:auto;display:grid;grid-template-columns:minmax(210px,270px) minmax(0,1fr);gap:28px;padding:30px clamp(16px,3vw,42px) 64px;align-items:start}
    aside{position:sticky;top:18px;max-height:calc(100vh - 36px);overflow:auto;padding:18px 14px;background:rgba(255,255,255,.9);border:1px solid var(--line);border-radius:18px;box-shadow:var(--shadow);backdrop-filter:blur(12px)}
    .toc-title{margin:0 8px 10px;color:var(--brand2);font-size:13px;font-weight:800;letter-spacing:.11em;text-transform:uppercase}
    #toc{display:grid;gap:3px}#toc a{display:block;padding:6px 9px;color:var(--muted);text-decoration:none;border-left:2px solid transparent;border-radius:6px;font-size:13px;line-height:1.35}
    #toc a:hover{color:var(--brand);background:#edf7ef;border-left-color:var(--brand)}#toc a.H3{padding-left:22px;font-size:12px}
    article{background:var(--paper);border:1px solid var(--line);border-radius:22px;padding:clamp(24px,4vw,54px);box-shadow:var(--shadow)}
    article h1{display:none}article h2{margin:2.5rem 0 1rem;padding-top:.45rem;color:var(--brand2);border-top:1px solid var(--line);font-size:clamp(22px,2.4vw,31px);line-height:1.25}
    article h2:first-of-type{margin-top:0;border-top:0;padding-top:0}article h3{margin:1.7rem 0 .7rem;color:#2f6b3f;font-size:20px}
    article p{margin:.75rem 0}article a{color:#166534;text-decoration-thickness:1px;text-underline-offset:3px}article a:hover{color:#a16207}
    article ul,article ol{padding-left:1.35rem}article li{margin:.35rem 0}article strong{color:#111827}
    article code{padding:.14em .38em;border-radius:5px;background:#eef3ed;color:#9f1239;font-family:Consolas,monospace;font-size:.92em}
    article pre{overflow:auto;padding:16px;border-radius:10px;background:#111827;color:#e5e7eb}article pre code{padding:0;background:transparent;color:inherit}
    article table{width:100%;margin:1.15rem 0 1.5rem;border-collapse:separate;border-spacing:0;overflow:hidden;border:1px solid var(--line);border-radius:11px;font-size:.94rem}
    article th,article td{padding:10px 12px;border-bottom:1px solid var(--line);text-align:left;vertical-align:top}article th{color:#fff;background:#2f6b3f;font-weight:650}
    article tr:nth-child(even) td{background:#f8faf7}article tr:last-child td{border-bottom:0}
    article img{display:block;width:auto;max-width:100%;max-height:760px;margin:1.4rem auto 1.8rem;padding:8px;border:1px solid var(--line);border-radius:14px;background:#fff;box-shadow:0 8px 26px rgba(15,23,42,.09)}
    footer{max-width:1440px;margin:auto;padding:0 clamp(16px,3vw,42px) 34px;color:var(--muted);font-size:13px;text-align:center}
    @media(max-width:980px){.layout{grid-template-columns:1fr}aside{position:static;max-height:none}#toc{grid-template-columns:repeat(auto-fit,minmax(180px,1fr))}}
    @media print{body{background:#fff}.hero{color:var(--ink);background:#fff;box-shadow:none;border-bottom:2px solid var(--brand)}.hero p,.eyebrow{color:var(--muted)}.chip{color:var(--ink);border-color:var(--line);background:#fff}.layout{display:block;padding:18px}aside,footer{display:none}article{border:0;box-shadow:none;padding:0}article h2{break-after:avoid}article img,article table{break-inside:avoid}}
  </style>
</head>
<body>
  <header class="hero"><div class="hero-inner">
    <div class="eyebrow">Community Ecology - Built-in Official Example</div>
    <h1>Vegan Official Example Analysis Report</h1>
    <p>Preprocessing, diversity, NMDS, PERMANOVA, PERMDISP, CCA and variance partitioning using the built-in vegan varespec and varechem data.</p>
    <div class="chips">
      <span class="chip">vegan 2.7-8</span><span class="chip">R 4.6.2</span>
      <span class="chip">24 sites</span><span class="chip">44 species</span><span class="chip">14 environmental variables</span>
    </div>
  </div></header>
  <div class="layout">
    <aside><div class="toc-title">Contents</div><nav id="toc" aria-label="Table of contents"></nav></aside>
    <main><article id="content">',
fragment,
'    </article></main>
  </div>
  <footer>Generated from analysis_report.md · Figures are embedded directly in this HTML file.</footer>
  <script>
    const toc=document.getElementById("toc");
    document.querySelectorAll("#content h2,#content h3").forEach((h,i)=>{
      const id="section-"+(i+1);h.id=id;const a=document.createElement("a");
      a.href="#"+id;a.textContent=h.textContent;a.className=h.tagName;toc.appendChild(a);
    });
  </script>
</body></html>'
)

writeLines(page, html_path, useBytes = TRUE)
cat("VEGAN_HTML_REPORT_WRITTEN=", html_path, "\n", sep = "")
