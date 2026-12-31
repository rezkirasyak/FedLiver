# FedLiver
**Privacy-Preserving Federated Learning for Hepatocellular Carcinoma Classification from Open Gene Expression Data**

Hepatocellular carcinoma (HCC) is a leading cause of cancer-related mortality worldwide, yet centralized training of machine learning models on sensitive genomic data limits hospital collaboration due to privacy regulations such as GDPR and HIPAA. **FedLiver** is a lightweight, privacy-preserving federated learning (FL) framework using Federated Averaging (FedAvg) on public TCGA-LIHC transcriptome data that enables multiple institutions to collaboratively train an accurate HCC classifier without sharing raw patient gene expression data.

## Highlights
- **Dataset:** Public TCGA-LIHC RNA-seq gene expression cohort (`n = 424` samples: **371 HCC** / `label = 1` and **53 Normal** / `label = 0`, reflecting the natural 87.5% HCC prevalence without class weighting)
- **Feature Selection:** Top **500 most variable genes** selected from 59,319 genes after removing zero-variance genes
- **Federated Simulation:** 5 virtual hospital clients evaluated under both **IID (Balanced)** and **Non-IID (Skewed: 80.0%–89.1% HCC)** data partitions
- **Lightweight Model:** Compact PyTorch neural network (`500 -> 64 -> 32 -> 1`, BatchNorm, ReLU, Dropout `0.3`/`0.2`, Sigmoid output, ~100K parameters) trained with **FedAvg** (30 communication rounds, 5 local epochs, batch size 16, Adam `lr = 0.001`)
- **Hyperparameter Optimization:** 7 configurations evaluated on IID over 15 rounds; the smaller `(64, 32)` architecture with `lr = 0.001` achieved the best accuracy-efficiency trade-off (~5 s/round)

## Results

### Centralized vs. Federated Performance
| Model | Accuracy | AUC | F1-Score | Performance Gap |
|---|---|---|---|---|
| Centralized Baseline (50 epochs) | 97.65% | 0.9988 | 0.967 | — |
| Federated (IID, 30 rounds) | 96.54% | 0.9933 | 0.954 | -1.11% |
| Federated (Non-IID, 30 rounds) | 94.16% | 0.9894 | 0.932 | -3.49% |

### Detailed Partition Metrics (No Class Weighting)
| Metric | IID Partition | Non-IID Partition |
|---|---|---|
| Accuracy | 96.54% | 94.16% |
| AUC-ROC | 0.9933 | 0.9894 |
| F1-Score | 0.954 | 0.932 |
| Sensitivity (Recall) | 0.962 | 0.938 |
| Specificity | 0.971 | 0.945 |
| Precision | 0.946 | 0.926 |

## Repository Structure
```text
FedLiver_complete/
├── README.md
├── requirements.txt
├── data/
│   ├── README.md
│   ├── client_iid_1.csv ... client_iid_5.csv
│   └── client_non_iid_1.csv ... client_non_iid_5.csv
├── notebooks/
│   └── FedLiv.ipynb
└── scripts/
    ├── push_to_github.sh
    ├── 1_script_downloading_data.R
    ├── 2_convert_ensembl_to_genesymbol_multiple_database.R
    ├── 3_script_merged_data_and_separate_feature.R
    └── 4_script_extraction_feature_for_training.R
```

## Open Data Declaration
All data are publicly available from The Cancer Genome Atlas (TCGA) Liver Hepatocellular Carcinoma (`TCGA-LIHC`) cohort via the GDC Data Portal (https://portal.gdc.cancer.gov/).

Because the full processed datasets exceed GitHub's file size limits, they are permanently archived on **Zenodo** under the **CC BY 4.0** license:
- **Zenodo Record:** https://zenodo.org/records/25825145
- **Files on Zenodo:** `FedLiver_expression.csv`, `FedLiver_merged_data.csv`
- **Bundled in `data/`:** All 10 pre-generated client partitions (`client_iid_1.csv`–`5.csv` and `client_non_iid_1.csv`–`5.csv`).

## Publication
M R Rasyak, B Pardamean, "FedLiver: Privacy-Preserving Federated Learning for Hepatocellular Carcinoma Classification from Open Gene Expression Data", *IEEE Xplore*, 2026.

- **IEEE Xplore:** https://ieeexplore.ieee.org/abstract/document/11698983
- **Scopus:** https://www.scopus.com/pages/publications/105054838591?origin=resultslist

## Citation
If you use the data or code of this research, kindly cite:

> Rasyak, M. R., & Pardamean, B. (2026). FedLiver: Privacy-Preserving Federated Learning for Hepatocellular Carcinoma Classification from Open Gene Expression Data. *IEEE Xplore*. https://ieeexplore.ieee.org/abstract/document/11698983

```bibtex
@inproceedings{rasyak2026fedliver,
  author    = {Rasyak, Muhammad Rezki and Pardamean, Bens},
  title     = {FedLiver: Privacy-Preserving Federated Learning for Hepatocellular Carcinoma Classification from Open Gene Expression Data},
  year      = {2026},
  publisher = {IEEE},
  url       = {https://ieeexplore.ieee.org/abstract/document/11698983}
}
```

## Reproduction
```bash
git clone https://github.com/rezkirasyak/FedLiver.git
cd FedLiver
python3 -m venv venv
source venv/bin/activate      # On Windows PowerShell: venv\Scripts\Activate.ps1
pip install -r requirements.txt

# Launch the federated learning notebook
jupyter notebook notebooks/FedLiv.ipynb
```

### Optional: Re-run the R Data Preparation Pipeline
To regenerate the processed datasets and client splits from scratch, update `setwd("D:/binus/FedLiv")` in each script under `scripts/` to match your local path and run them in order:
1. `1_script_downloading_data.R` — Download TCGA-LIHC STAR-Counts data via `TCGAbiolinks`.
2. `2_convert_ensembl_to_genesymbol_multiple_database.R` — Map Ensembl IDs to gene symbols via `org.Hs.eg.db` and `EnsDb.Hsapiens.v79`.
3. `3_script_merged_data_and_separate_feature.R` — Merge expression matrix with sample metadata and assign binary labels (`1` = HCC/Primary Tumor, `0` = Normal).
4. `4_script_extraction_feature_for_training.R` — Select top 500 most variable genes and generate IID and Non-IID client CSV splits.

All experiments were conducted using an NVIDIA GeForce RTX 3050 Ti GPU (4 GB VRAM) with CUDA 12.4 and PyTorch.

## Push to GitHub
Create an empty repository named `FedLiver` at https://github.com/new (no README or `.gitignore`), then run:
```bash
bash scripts/push_to_github.sh https://github.com/YOUR_USERNAME/FedLiver.git
```

## Acknowledgment
Muhammad Rezki Rasyak contributed to conceptualization, methodology, data curation, resources, original draft preparation, and supervision. Bens Pardamean contributed to supervision, funding acquisition, and manuscript review and editing.

## License
Datasets archived on Zenodo are licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
