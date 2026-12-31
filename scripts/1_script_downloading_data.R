# ============================================================
# COMPLETE TCGA-LIHC DOWNLOAD SCRIPT - FULLY RESOLVED
# ============================================================

# ── 0. Setup ─────────────────────────────────────────────────
setwd("D:/binus/FedLiv")
cat("Working directory:", getwd(), "\n")

# Define a single shared directory used by BOTH download & prepare
GDC_DIR <- "GDCdata"

# ── 1. Install BiocManager ────────────────────────────────────
if (!requireNamespace("BiocManager", quietly = TRUE)) {
  install.packages("BiocManager")
}

# ── 2. Install required packages ─────────────────────────────
required_pkgs <- c("TCGAbiolinks", "SummarizedExperiment", "BiocParallel")
for (pkg in required_pkgs) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    BiocManager::install(pkg, update = FALSE, ask = FALSE)
  }
}

# ── 3. Load libraries ─────────────────────────────────────────
library(TCGAbiolinks)
library(SummarizedExperiment)
library(BiocParallel)

cat("TCGAbiolinks version:", as.character(packageVersion("TCGAbiolinks")), "\n")

# ── 4. Query TCGA-LIHC ────────────────────────────────────────
cat("\n[Step 1/4] Querying GDC database...\n")

query <- GDCquery(
  project       = "TCGA-LIHC",
  data.category = "Transcriptome Profiling",
  data.type     = "Gene Expression Quantification",
  workflow.type = "STAR - Counts"
)

cat("Query complete. Total files found:", nrow(getResults(query)), "\n")

# ── 5. Download (API method, explicit directory) ──────────────
cat("\n[Step 2/4] Downloading data (~1.8 GB, this may take a while)...\n")

# Check if already downloaded to avoid re-downloading
already_downloaded <- dir.exists(file.path(GDC_DIR, "TCGA-LIHC"))

if (!already_downloaded) {
  tryCatch({
    GDCdownload(
      query,
      method          = "api",       # More reliable than "client"
      files.per.chunk = 10,          # Avoid timeout on large batches
      directory       = GDC_DIR      # ← explicit output folder
    )
    cat("Download complete.\n")
  }, error = function(e) {
    cat("ERROR during download:", conditionMessage(e), "\n")
    cat("Tip: Check your internet connection or reduce files.per.chunk to 5.\n")
    stop(e)
  })
} else {
  cat("Files already present in", GDC_DIR, "— skipping download.\n")
}

# ── 6. Verify downloaded files exist ─────────────────────────
cat("\n[Step 3/4] Verifying downloaded files...\n")

downloaded_dirs <- list.dirs(
  path      = file.path(GDC_DIR, "TCGA-LIHC"),
  recursive = TRUE,
  full.names = TRUE
)

rna_files <- list.files(
  path       = file.path(GDC_DIR, "TCGA-LIHC"),
  pattern    = "\\.counts$|\\.tsv$|\\.txt$",
  recursive  = TRUE,
  full.names = TRUE
)

cat("Subdirectories found:", length(downloaded_dirs), "\n")
cat("Data files found    :", length(rna_files), "\n")

if (length(rna_files) == 0) {
  stop(
    "No data files found in '", GDC_DIR, "/TCGA-LIHC'.\n",
    "Please re-run GDCdownload() or check the directory path."
  )
}

# ── 7. Prepare SummarizedExperiment ──────────────────────────
cat("\n[Step 4/4] Preparing SummarizedExperiment object...\n")

tcga_data <- tryCatch({
  GDCprepare(
    query,
    directory       = GDC_DIR,   # ← must match GDCdownload directory
    save            = TRUE,       # saves .RData cache for faster reloads
    save.filename   = "TCGA_LIHC_SE.RData"
  )
}, error = function(e) {
  cat("ERROR during GDCprepare:", conditionMessage(e), "\n")
  cat("\nDebug info:\n")
  cat("  Directory used    :", GDC_DIR, "\n")
  cat("  Contents of dir   :\n")
  print(list.dirs(GDC_DIR, recursive = FALSE))
  stop(e)
})

cat("SummarizedExperiment created successfully.\n")
cat("  Genes  :", nrow(tcga_data), "\n")
cat("  Samples:", ncol(tcga_data), "\n")


#########Troubleshoot#########
# ── Rebuild tcga_data from downloaded files ───────────────────
setwd("D:/binus/FedLiv")
GDC_DIR <- "GDCdata"

library(TCGAbiolinks)
library(SummarizedExperiment)

# First verify downloaded files exist
rna_files <- list.files(
  path      = GDC_DIR,
  recursive = TRUE,
  full.names = TRUE
)
cat("Total files in GDCdata:", length(rna_files), "\n")

# If files exist, re-run GDCprepare (no re-download needed)
if (length(rna_files) > 0) {
  
  # Re-create the query (just metadata, no download)
  query <- GDCquery(
    project       = "TCGA-LIHC",
    data.category = "Transcriptome Profiling",
    data.type     = "Gene Expression Quantification",
    workflow.type = "STAR - Counts"
  )
  
  # Prepare from existing local files
  tcga_data <- GDCprepare(
    query,
    directory     = GDC_DIR,
    save          = TRUE,                      # save cache this time
    save.filename = "TCGA_LIHC_SE.RData"
  )
  
  cat("Class  :", class(tcga_data), "\n")
  cat("Genes  :", nrow(tcga_data), "\n")
  cat("Samples:", ncol(tcga_data), "\n")
  cat("Assays :", paste(assayNames(tcga_data), collapse = ", "), "\n")
  
} else {
  cat("ERROR: No files found in GDCdata/\n")
  cat("You need to re-download. Run:\n")
  cat('  GDCdownload(query, method="api", files.per.chunk=10, directory="GDCdata")\n')
}








# ── Step 8: Extract expression matrix ────────────────────────
expression_matrix <- assay(tcga_data, assayNames(tcga_data)[1])
expression_df     <- as.data.frame(expression_matrix)
expression_df     <- cbind(gene_id = rownames(expression_df), expression_df)

write.csv(expression_df,
          file      = "TCGA_LIHC_expression_matrix.csv",
          row.names = FALSE)
cat("Saved: TCGA_LIHC_expression_matrix.csv\n")

# ── Step 9: Save metadata (FIXED) ────────────────────────────
sample_metadata <- as.data.frame(colData(tcga_data))

# Flatten any list-type columns to character strings
list_cols <- sapply(sample_metadata, is.list)
cat("List columns found:", sum(list_cols), "\n")
cat("Columns:", paste(names(list_cols[list_cols]), collapse = ", "), "\n")

sample_metadata[list_cols] <- lapply(
  sample_metadata[list_cols],
  function(col) sapply(col, function(x) paste(unlist(x), collapse = ";"))
)

write.csv(sample_metadata,
          file      = "TCGA_LIHC_sample_metadata.csv",
          row.names = TRUE)
cat("Saved: TCGA_LIHC_sample_metadata.csv\n")

# ── Step 10: Create labels ────────────────────────────────────
sample_labels <- data.frame(
  sample_id   = rownames(sample_metadata),
  tissue_type = sample_metadata$definition,
  label       = ifelse(sample_metadata$definition == "Primary solid Tumor", 1, 0)
)
print(table(sample_labels$tissue_type))
write.csv(sample_labels,
          file      = "TCGA_LIHC_labels.csv",
          row.names = FALSE)
cat("Saved: TCGA_LIHC_labels.csv\n")

cat("\n============================================\n")
cat("ALL DONE! Files saved to:", getwd(), "\n")
cat("============================================\n")