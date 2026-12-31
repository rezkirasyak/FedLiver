# ============================================
# FEDLIVER - DATA MERGING AND PREPARATION
# ============================================

setwd("D:/binus/FedLiv")

# Load your files
expression_data <- read.csv("TCGA_LIHC_expression_matrix_symbols.csv", check.names = FALSE)
metadata <- read.csv("TCGA_LIHC_sample_metadata.csv", check.names = FALSE)

# View structures
cat("Expression data dimensions:", dim(expression_data), "\n")
cat("Metadata dimensions:", dim(metadata), "\n")

# Transpose expression data (genes as rows → samples as rows)
gene_names <- expression_data[, 1]  # First column = gene symbols
expression_matrix <- expression_data[, -1]  # Remove gene column

expression_t <- t(expression_matrix)
expression_df <- as.data.frame(expression_t)
colnames(expression_df) <- gene_names

# Add sample ID as column (clean up row names)
expression_df$sample_id <- gsub("\\.", "-", rownames(expression_df))  # Convert dots to dashes
rownames(expression_df) <- NULL

# Reorder to put sample_id first
expression_df <- expression_df[, c("sample_id", gene_names)]

cat("Transposed expression data:", dim(expression_df), "\n")

# Prepare metadata
metadata$sample_id <- metadata$barcode

# Create binary labels (1 = HCC/Tumor, 0 = Normal)
metadata$label <- ifelse(metadata$sample_type == "Primary Tumor", 1, 0)

# Keep relevant columns
metadata_clean <- metadata[, c("sample_id", "label", "sample_type", 
                               "age_at_diagnosis", "gender", 
                               "ajcc_pathologic_stage", "vital_status")]

# Merge expression with labels
merged_data <- merge(expression_df, metadata_clean, by = "sample_id")

# Remove samples with missing labels
merged_data <- merged_data[!is.na(merged_data$label), ]

cat("\n=== RESULTS ===\n")
cat("Merged data dimensions:", dim(merged_data), "\n")
cat("HCC samples (label=1):", sum(merged_data$label == 1), "\n")
cat("Normal samples (label=0):", sum(merged_data$label == 0), "\n")

# Save files
write.csv(merged_data, file = "FedLiver_merged_data.csv", row.names = FALSE)
write.csv(merged_data[, c("sample_id", gene_names)], file = "FedLiver_expression.csv", row.names = FALSE)
write.csv(merged_data[, c("sample_id", "label")], file = "FedLiver_labels.csv", row.names = FALSE)

cat("\n✅ Files saved to:", getwd(), "\n")
cat("  - FedLiver_merged_data.csv (", nrow(merged_data), "samples x ", ncol(merged_data), "columns)\n")
cat("  - FedLiver_expression.csv\n")
cat("  - FedLiver_labels.csv\n")