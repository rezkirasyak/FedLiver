# ============================================
# SCRIPT 2: CLIENT CREATION (FULLY FIXED)
# Loads your already-processed CSV files
# ============================================

rm(list = ls())
setwd("D:/binus/FedLiv")

cat("\n", paste(rep("=", 60), collapse = ""), "\n")
cat("SCRIPT 2: CLIENT CREATION FOR FEDERATED LEARNING (FULLY FIXED)\n")
cat("(Loading your processed CSV files)\n")
cat(paste(rep("=", 60), collapse = ""), "\n")

# ============================================
# LOAD YOUR PROCESSED DATA
# ============================================

cat("\n📂 Loading your processed data files...\n")

merged_data <- read.csv("FedLiver_merged_data.csv", check.names = FALSE)

cat("  ✅ Loaded FedLiver_merged_data.csv\n")
cat("     Dimensions:", dim(merged_data), "\n")
cat("     HCC (label=1):", sum(merged_data$label == 1), "\n")
cat("     Normal (label=0):", sum(merged_data$label == 0), "\n")

# ============================================
# IDENTIFY GENE COLUMNS
# ============================================

metadata_cols <- c("sample_id", "label", "sample_type", 
                   "age_at_diagnosis", "gender", 
                   "ajcc_pathologic_stage", "vital_status")

gene_columns <- setdiff(names(merged_data), metadata_cols)

cat("\n📊 Data Summary:\n")
cat("  Total samples:", nrow(merged_data), "\n")
cat("  Total genes:", length(gene_columns), "\n")

# ============================================
# FEATURE SELECTION (Top variable genes)
# ============================================

cat("\n🔬 Selecting most variable genes...\n")

gene_matrix <- merged_data[, gene_columns]
gene_matrix <- as.matrix(sapply(gene_matrix, as.numeric))
gene_variance <- apply(gene_matrix, 2, var, na.rm = TRUE)

non_constant <- gene_variance > 0
gene_variance <- gene_variance[non_constant]
gene_columns <- gene_columns[non_constant]

cat("  Genes with zero variance removed:", sum(!non_constant), "\n")
cat("  Remaining genes:", length(gene_variance), "\n")

top_n <- 500
top_genes <- names(sort(gene_variance, decreasing = TRUE)[1:min(top_n, length(gene_variance))])

cat("  ✅ Selected top", length(top_genes), "most variable genes\n")

reduced_data <- merged_data[, c("sample_id", "label", top_genes)]

# ============================================
# CREATE CLIENT SPLITS (SIMPLER & RELIABLE)
# ============================================

cat("\n🏥 Creating client splits...\n")

set.seed(42)

hcc_samples <- reduced_data[reduced_data$label == 1, "sample_id"]
normal_samples <- reduced_data[reduced_data$label == 0, "sample_id"]

total_hcc <- length(hcc_samples)
total_normal <- length(normal_samples)

cat("  HCC samples:", total_hcc, "\n")
cat("  Normal samples:", total_normal, "\n")

n_clients <- 5

# ============================================
# IID partition (Balanced - works fine)
# ============================================

create_iid_clients <- function(hcc_ids, normal_ids, n_clients) {
  hcc_shuffled <- sample(hcc_ids)
  normal_shuffled <- sample(normal_ids)
  
  hcc_per_client <- floor(length(hcc_ids) / n_clients)
  hcc_remainder <- length(hcc_ids) - (hcc_per_client * n_clients)
  normal_per_client <- floor(length(normal_ids) / n_clients)
  normal_remainder <- length(normal_ids) - (normal_per_client * n_clients)
  
  clients <- list()
  hcc_idx <- 1
  normal_idx <- 1
  
  for (i in 1:n_clients) {
    n_hcc <- hcc_per_client + ifelse(i <= hcc_remainder, 1, 0)
    n_normal <- normal_per_client + ifelse(i <= normal_remainder, 1, 0)
    
    hcc_part <- if(n_hcc > 0) hcc_shuffled[hcc_idx:(hcc_idx + n_hcc - 1)] else character(0)
    normal_part <- if(n_normal > 0) normal_shuffled[normal_idx:(normal_idx + n_normal - 1)] else character(0)
    
    clients[[i]] <- c(hcc_part, normal_part)
    
    hcc_idx <- hcc_idx + n_hcc
    normal_idx <- normal_idx + n_normal
  }
  return(clients)
}

# ============================================
# Non-IID partition (SIMPLER FOOLPROOF METHOD)
# ============================================

create_non_iid_clients <- function(hcc_ids, normal_ids, n_clients) {
  set.seed(42)
  
  # Shuffle samples
  hcc_shuffled <- sample(hcc_ids)
  normal_shuffled <- sample(normal_ids)
  
  total_hcc <- length(hcc_ids)
  total_normal <- length(normal_ids)
  
  # Define target HCC percentages for each client
  target_hcc_pct <- c(0.85, 0.70, 0.55, 0.40, 0.25)
  
  # FIRST: Distribute Normal samples evenly across ALL clients
  # This is the key fix - ensure every client gets Normals
  normal_per_client <- floor(total_normal / n_clients)
  normal_remainder <- total_normal - (normal_per_client * n_clients)
  
  normal_allocation <- list()
  normal_idx <- 1
  
  for (i in 1:n_clients) {
    n_norm <- normal_per_client + ifelse(i <= normal_remainder, 1, 0)
    normal_allocation[[i]] <- normal_shuffled[normal_idx:(normal_idx + n_norm - 1)]
    normal_idx <- normal_idx + n_norm
  }
  
  # SECOND: Calculate how many HCC samples each client needs
  hcc_allocation <- list()
  hcc_idx <- 1
  
  for (i in 1:n_clients) {
    n_normal <- length(normal_allocation[[i]])
    
    # Calculate total samples needed based on target HCC percentage
    # total = n_normal / (1 - target_hcc_pct)
    if (target_hcc_pct[i] < 1) {
      target_total <- round(n_normal / (1 - target_hcc_pct[i]))
      n_hcc <- target_total - n_normal
    } else {
      n_hcc <- 0
    }
    
    # Ensure we don't exceed available HCC
    remaining_hcc <- total_hcc - hcc_idx + 1
    n_hcc <- min(n_hcc, remaining_hcc)
    
    # Get HCC samples
    if (n_hcc > 0) {
      hcc_allocation[[i]] <- hcc_shuffled[hcc_idx:(hcc_idx + n_hcc - 1)]
      hcc_idx <- hcc_idx + n_hcc
    } else {
      hcc_allocation[[i]] <- character(0)
    }
  }
  
  # THIRD: Distribute any remaining HCC samples to clients
  if (hcc_idx <= total_hcc) {
    remaining_hcc <- hcc_shuffled[hcc_idx:total_hcc]
    # Distribute remaining to first few clients
    for (i in 1:length(remaining_hcc)) {
      client_idx <- ((i - 1) %% n_clients) + 1
      hcc_allocation[[client_idx]] <- c(hcc_allocation[[client_idx]], remaining_hcc[i])
    }
  }
  
  # Combine allocations
  clients <- list()
  for (i in 1:n_clients) {
    clients[[i]] <- c(hcc_allocation[[i]], normal_allocation[[i]])
  }
  
  return(clients)
}

# Create both partitions
iid_clients <- create_iid_clients(hcc_samples, normal_samples, n_clients)
non_iid_clients <- create_non_iid_clients(hcc_samples, normal_samples, n_clients)

# Display IID distribution
cat("\n📊 IID Client Distribution (Balanced):\n")
cat("  ", paste(rep("-", 50), collapse = ""), "\n")
for (i in 1:n_clients) {
  n_hcc <- sum(iid_clients[[i]] %in% hcc_samples)
  n_normal <- sum(iid_clients[[i]] %in% normal_samples)
  total <- n_hcc + n_normal
  hcc_pct <- if(total > 0) round(100 * n_hcc / total, 1) else 0
  cat(sprintf("  Client %d: %3d HCC, %3d Normal (Total: %3d samples, %.1f%% HCC)\n", 
              i, n_hcc, n_normal, total, hcc_pct))
}

# Display Non-IID distribution
cat("\n📊 Non-IID Client Distribution (Skewed - FULLY FIXED):\n")
cat("  ", paste(rep("-", 50), collapse = ""), "\n")
for (i in 1:n_clients) {
  n_hcc <- sum(non_iid_clients[[i]] %in% hcc_samples)
  n_normal <- sum(non_iid_clients[[i]] %in% normal_samples)
  total <- n_hcc + n_normal
  hcc_pct <- if(total > 0) round(100 * n_hcc / total, 1) else 0
  cat(sprintf("  Client %d: %3d HCC, %3d Normal (Total: %3d samples, %.1f%% HCC)\n", 
              i, n_hcc, n_normal, total, hcc_pct))
}

# Verification
cat("\n✅ Verification:\n")
all_good <- TRUE
for (i in 1:n_clients) {
  n_hcc <- sum(non_iid_clients[[i]] %in% hcc_samples)
  n_normal <- sum(non_iid_clients[[i]] %in% normal_samples)
  if(n_hcc == 0) {
    cat("  ❌ Client", i, "has 0 HCC samples!\n")
    all_good <- FALSE
  }
  if(n_normal == 0) {
    cat("  ❌ Client", i, "has 0 Normal samples!\n")
    all_good <- FALSE
  }
}
if(all_good) {
  cat("  ✅ All clients have both HCC AND Normal samples!\n")
} else {
  stop("Error: Some clients missing samples. Please check data.")
}

# ============================================
# SAVE CLIENT DATA FILES
# ============================================

cat("\n💾 Saving client data files...\n")

if(!dir.exists("data")) {
  dir.create("data")
  cat("  Created 'data' directory\n")
}

# Clear existing files
unlink("data/*.csv", recursive = FALSE)

# Save IID clients
for (i in 1:n_clients) {
  client_data <- reduced_data[reduced_data$sample_id %in% iid_clients[[i]], ]
  filename <- paste0("data/client_iid_", i, ".csv")
  write.csv(client_data, file = filename, row.names = FALSE)
  cat(sprintf("  ✅ client_iid_%d.csv (%d samples)\n", i, nrow(client_data)))
}

# Save Non-IID clients
for (i in 1:n_clients) {
  client_data <- reduced_data[reduced_data$sample_id %in% non_iid_clients[[i]], ]
  filename <- paste0("data/client_non_iid_", i, ".csv")
  write.csv(client_data, file = filename, row.names = FALSE)
  cat(sprintf("  ✅ client_non_iid_%d.csv (%d samples)\n", i, nrow(client_data)))
}

# Save labels
labels_only <- reduced_data[, c("sample_id", "label")]
write.csv(labels_only, file = "data/FedLiver_labels.csv", row.names = FALSE)
cat("  ✅ FedLiver_labels.csv\n")

# ============================================
# CREATE ZIP FILE
# ============================================

cat("\n📦 Creating zip file for Google Colab...\n")

zip_file <- "FedLiver_data.zip"
if(file.exists(zip_file)) file.remove(zip_file)

old_wd <- getwd()
setwd("data")
files_to_zip <- list.files(pattern = "*.csv")
zip(zip_file, files = files_to_zip)
file.rename(zip_file, file.path(old_wd, zip_file))
setwd(old_wd)

cat("  ✅ Created:", zip_file, "\n")
cat("  📁 File size:", round(file.info(zip_file)$size / 1024^2, 2), "MB\n")

# ============================================
# FINAL SUMMARY
# ============================================

cat("\n", paste(rep("=", 60), collapse = ""), "\n")
cat("✅ SCRIPT 2 COMPLETE!\n")
cat(paste(rep("=", 60), collapse = ""), "\n")

cat("\n📊 FINAL SUMMARY:\n")
cat("  - Total samples:", nrow(reduced_data), "\n")
cat("  - Features (genes):", ncol(reduced_data) - 2, "\n")
cat("  - HCC samples:", sum(reduced_data$label == 1), "\n")
cat("  - Normal samples:", sum(reduced_data$label == 0), "\n")
cat("  - Number of clients:", n_clients, "\n")
cat("  - Top genes selected:", length(top_genes), "\n")

cat("\n📁 Output:\n")
cat("  - Zip file:", file.path(getwd(), zip_file), "\n")
cat("  - Data folder:", file.path(getwd(), "data"), "\n")

cat("\n📋 Files in data directory:\n")
files_list <- list.files("data/", pattern = "*.csv")
for(f in files_list) {
  file_size <- round(file.info(file.path("data", f))$size / 1024, 1)
  cat(sprintf("    - %s (%.1f KB)\n", f, file_size))
}

cat("\n🚀 NEXT: Upload FedLiver_data.zip to Google Colab\n")
cat("\n🎯 Ready for federated learning!\n")