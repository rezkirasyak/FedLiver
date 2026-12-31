# FedLiver

Reproducible data preparation pipeline, federated learning client partitions, and GitHub deployment helper for the **FedLiver** project.

## Data Availability

Because the full processed datasets exceed GitHub's file size limits, they are permanently archived on **Zenodo** under the **Creative Commons Attribution 4.0 International (CC BY 4.0)** license:

* **Zenodo Record:** [https://zenodo.org/records/25825145](https://zenodo.org/records/25825145)
* **Files included on Zenodo:**
  * `FedLiver_expression.csv`
  * `FedLiver_merged_data.csv`

All **10 pre-generated federated client partitions** (`client_iid_1.csv`–`client_iid_5.csv` and `client_non_iid_1.csv`–`client_non_iid_5.csv`, ~2.33 MiB total) are already bundled inside the `data/` directory of this repository.

## Repository Structure

```text
FedLiver/
├── .gitignore
├── README.md
├── requirements.txt
├── data/
│   ├── .gitkeep
│   ├── README.md
│   ├── client_iid_1.csv ... client_iid_5.csv
│   └── client_non_iid_1.csv ... client_non_iid_5.csv
├── models/
│   └── .gitkeep
├── src/
│   └── .gitkeep
└── scripts/
    └── push_to_github.sh
```

## Setup & Usage

1. **Add your local analysis & model scripts (not included in this package):**
   * Place your R preprocessing scripts (`1_script_downloading_data.R`, `2_convert_ensembl_to_genesymbol_multiple_database.R`, `3_script_merged_data_and_separate_feature.R`, `4_script_extraction_feature_for_training.R`) in the root `FedLiver/` directory.
   * Place any Python (`.py`) or Jupyter Notebook (`.ipynb`) federated learning scripts in the root `FedLiver/` directory or inside `src/`.

2. **Download the full datasets from Zenodo (optional, needed to regenerate client splits):**
   Download `FedLiver_expression.csv` and `FedLiver_merged_data.csv` from [https://zenodo.org/records/25825145](https://zenodo.org/records/25825145) and place them directly in the root `FedLiver/` directory. They are automatically ignored by `.gitignore`.

3. **Push to GitHub:**
   First create an empty repository named `FedLiver` at [https://github.com/new](https://github.com/new) (no README or `.gitignore`), then run:
   ```bash
   bash scripts/push_to_github.sh https://github.com/YOUR_USERNAME/FedLiver.git
   ```
   On future updates, the `origin` remote is already saved, so simply run:
   ```bash
   bash scripts/push_to_github.sh
   ```

## License

Datasets archived on Zenodo are licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
