# ── Multi-database Gene Symbol Mapping (R 4.4 Compatible) ────
setwd("D:/binus/FedLiv")

if (!requireNamespace("BiocManager",        quietly = TRUE)) install.packages("BiocManager")
if (!requireNamespace("org.Hs.eg.db",       quietly = TRUE)) BiocManager::install("org.Hs.eg.db",       ask = FALSE)
if (!requireNamespace("EnsDb.Hsapiens.v79", quietly = TRUE)) BiocManager::install("EnsDb.Hsapiens.v79", ask = FALSE)
if (!requireNamespace("ensembldb",          quietly = TRUE)) BiocManager::install("ensembldb",           ask = FALSE)
if (!requireNamespace("AnnotationDbi",      quietly = TRUE)) BiocManager::install("AnnotationDbi",       ask = FALSE)

library(org.Hs.eg.db)
library(EnsDb.Hsapiens.v79)
library(ensembldb)
library(AnnotationDbi)

# ── Create explicit DB object ─────────────────────────────────
edb <- EnsDb.Hsapiens.v79

# ── Load expression matrix ────────────────────────────────────
expr_df           <- read.csv("TCGA_LIHC_expression_matrix.csv", check.names = FALSE)
ensembl_versioned <- expr_df$gene_id
ensembl_clean     <- sub("\\..*$", "", ensembl_versioned)

cat("Total genes:", length(ensembl_clean), "\n")

# ── Database 1: org.Hs.eg.db ─────────────────────────────────
cat("\n[DB 1/3] Mapping via org.Hs.eg.db...\n")
map1 <- mapIds(
  org.Hs.eg.db,
  keys      = ensembl_clean,
  column    = "SYMBOL",
  keytype   = "ENSEMBL",
  multiVals = "first"
)
cat("  Mapped:", sum(!is.na(map1) & map1 != ""), "\n")

# ── Database 2: EnsDb SYMBOL ──────────────────────────────────
cat("\n[DB 2/3] Mapping via EnsDb.Hsapiens.v79 SYMBOL...\n")
map2_raw <- AnnotationDbi::select(
  edb,
  keys    = ensembl_clean,
  columns = c("GENEID", "SYMBOL"),
  keytype = "GENEID"
)
map2_raw <- map2_raw[!duplicated(map2_raw$GENEID), ]
map2     <- setNames(map2_raw$SYMBOL, map2_raw$GENEID)
cat("  Mapped:", sum(!is.na(map2) & map2 != ""), "\n")

# ── Database 3: EnsDb GENENAME ────────────────────────────────
cat("\n[DB 3/3] Mapping via EnsDb.Hsapiens.v79 GENENAME...\n")
map3_raw <- AnnotationDbi::select(
  edb,
  keys    = ensembl_clean,
  columns = c("GENEID", "GENENAME"),
  keytype = "GENEID"
)
map3_raw <- map3_raw[!duplicated(map3_raw$GENEID), ]
map3     <- setNames(map3_raw$GENENAME, map3_raw$GENEID)
cat("  Mapped:", sum(!is.na(map3) & map3 != ""), "\n")

# ── Chain all 3 databases ─────────────────────────────────────
cat("\nChaining databases...\n")

final_symbols <- mapply(function(id, s1, s2, s3) {
  if (!is.na(s1) && s1 != "") return(s1)
  if (!is.na(s2) && s2 != "") return(s2)
  if (!is.na(s3) && s3 != "") return(s3)
  return(id)
}, ensembl_clean,
map1[ensembl_clean],
map2[ensembl_clean],
map3[ensembl_clean]
)

# ── Summary ───────────────────────────────────────────────────
still_ensembl <- sum(grepl("^ENSG", final_symbols))
resolved      <- length(final_symbols) - still_ensembl

cat("\n=== Mapping Summary ===\n")
cat("Total genes      :", length(final_symbols), "\n")
cat("Resolved symbols :", resolved, "\n")
cat("Still ENSEMBL ID :", still_ensembl, "(truly novel/uncharacterized)\n")

# ── Build final dataframe ─────────────────────────────────────
sample_cols <- setdiff(colnames(expr_df), "gene_id")

expr_final <- data.frame(
  gene_symbol = final_symbols,
  ensembl_id  = ensembl_versioned,
  expr_df[, sample_cols],
  check.names = FALSE
)

# ── Dedup: keep highest mean expression per symbol ────────────
expr_final$row_mean <- rowMeans(expr_final[, -(1:2)], na.rm = TRUE)
expr_final <- expr_final[order(expr_final$row_mean, decreasing = TRUE), ]
expr_final <- expr_final[!duplicated(expr_final$gene_symbol), ]
expr_final$row_mean <- NULL

cat("Genes after dedup:", nrow(expr_final), "\n")

# ── Save ──────────────────────────────────────────────────────
write.csv(expr_final,
          file      = "TCGA_LIHC_expression_matrix_symbols.csv",
          row.names = FALSE)
cat("\nSaved: TCGA_LIHC_expression_matrix_symbols.csv\n")

# ── Preview ───────────────────────────────────────────────────
cat("\nPreview:\n")
print(head(expr_final[, 1:5], 10))