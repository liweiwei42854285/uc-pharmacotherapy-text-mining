[![DOI](https://zenodo.org/badge/1471926083.svg)](https://doi.org/10.5281/zenodo.24547281)
# Bibliometric Analysis of the Evolution of Pharmacological Treatments for Ulcerative Colitis

This repository contains R scripts and data dictionaries for analyzing the evolution of pharmacological treatments for **Ulcerative Colitis (UC)**. Using bibliometric methods, this project tracks treatment trends, classifies drugs by generation, and visualizes the changing landscape of UC research.

## 📖 Overview

Pharmacological treatment of ulcerative colitis has evolved significantly over the past decades—from conventional aminosalicylates and corticosteroids, to immunomodulators, and now to biologics and small-molecule targeted therapies. By applying bibliometric analysis, this project quantifies publication and citation patterns in the literature, revealing how research attention toward different drug generations has shifted over time.

Key features:

- Count and visualize **annual publication output** and **cumulative citations** over time.
- Process tagged data by drug generation and produce a **stacked area chart** showing the evolution of research activity across generations.
- Provide a **custom stopword list** and a **synonym dictionary** tailored to medical bibliometric analysis, ensuring accurate keyword extraction and frequency analysis.

## 📂 Repository Structure

```
.
├── stopword_UC.txt                                      # Custom stopword list
├── synonyms_UC.txt                                      # Synonym dictionary
├── 1_R_code_for_annual_publication output _and_ cumulative_total_citations.R
└── 2_R_code_for_drug_generation_trends.R
```

## 📄 File Descriptions

### Dictionaries

- **`stopword_UC.txt`**
  A **custom stopword list** tailored for medical bibliometric analysis. It is used to filter out irrelevant terms (e.g., generic or non-discriminative words) during keyword extraction, improving the quality and readability of downstream analysis.

- **`synonyms_UC.txt`**
  A **synonym dictionary** that maps equivalent terms to a canonical form (e.g., unifying variants, abbreviations, and translations of "inflammatory bowel disease"). This ensures that frequency analysis is performed on a consistent basis, avoiding statistical bias caused by inconsistent terminology.

### R Scripts

- **`1_R_code_for_annual_publication output _and_ cumulative_total_citations.R`**
  A visualization script for **annual output and cumulative citations**. It produces a **dual-axis plot**: one axis shows the number of publications per year, and the other shows cumulative citations, intuitively illustrating the long-term trends in research output and academic impact.

- **`2_R_code_for_drug_generation_trends.R`**
  The **main script** for **drug generation trend** analysis. It reads and processes **tagged data** to generate a **stacked area chart**, illustrating how different drug generations have evolved over time. This is the key visualization for depicting shifts in the UC treatment landscape.

## 🚀 Usage

### Requirements

- R (≥ 4.0 recommended)
- Common data-processing and visualization packages, such as `ggplot2`, `dplyr`, `tidyr`, `readr`, etc. (refer to the `library()` calls in the scripts)

### Steps

1. Clone this repository:

   ```bash
   git clone https://github.com/<your-username>/<repo-name>.git
   cd <repo-name>
   ```

2. Place your bibliographic data (e.g., exported from Web of Science, Scopus, or PubMed) in the appropriate directory as expected by the scripts.

3. Run the scripts in R or RStudio:

   ```r
   # Dual-axis plot of annual publications and cumulative citations
   source("1_R_code_for_annual_publication output _and_ cumulative_total_citations.R")

   # Stacked area chart of drug generation trends
   source("2_R_code_for_drug_generation_trends.R")
   ```

4. Use `stopword_UC.txt` and `synonyms_UC.txt` as needed to clean and normalize keywords.

## 📊 Output

Running the scripts produces the following visualizations:

- **Dual-axis plot**: combined bar/line chart of annual publication counts and cumulative citations.
- **Stacked area chart**: changing proportion of research across drug generations over time.

## 🗒️ Notes

- Drug "generation" classification in this project is based on drug names and mechanisms of interest as tagged in the literature. Please refer to the scripts and tagged data for specific classification rules.
- The stopword list and synonym dictionary can be extended over time to accommodate literature from different sources.

## 📄 License

This project is released under the [MIT License](./LICENSE) (modify as needed if you use a different license).

## 🤝 Contributing

Issues and pull requests are welcome—for example, adding stopwords, improving synonym mappings, or refining visualization styles.

## 📮 Contact

For questions or suggestions, please feel free to reach out via GitHub Issues.
