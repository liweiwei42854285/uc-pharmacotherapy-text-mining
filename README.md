[![DOI](https://zenodo.org/badge/1471926083.svg)](https://doi.org/10.5281/zenodo.24547281)
# 溃疡性结肠炎药物治疗演变的文献计量分析

本仓库包含用于分析**溃疡性结肠炎（Ulcerative Colitis, UC）药物治疗演变**的 R 脚本与数据词典。项目通过文献计量学方法追踪治疗趋势，按"世代（generation）"对药物进行分类，并可视化 UC 研究领域不断变化的格局。

## 📖 项目简介

溃疡性结肠炎的药物治疗在过去数十年间经历了显著演变——从传统的氨基水杨酸类、糖皮质激素，到免疫抑制剂，再到生物制剂与小分子靶向药物。本项目借助文献计量学（bibliometric analysis）手段，对相关文献的发表与引用情况进行量化分析，揭示不同药物世代的研究热度随时间的变化趋势。

主要功能包括：

- 统计并可视化**每年发文量**与**累计被引量**的变化；
- 按药物世代对标记数据进行处理，绘制**堆叠面积图**，展示各世代药物研究热度的演化；
- 提供面向医学文献计量分析的**自定义停词表**与**同义词典**，以保证关键词提取与词频统计的准确性。

## 📂 仓库结构

```
.
├── stopword_UC.txt                                      # 自定义停词表
├── synonyms_UC.txt                                      # 同义词典
├── 1_R_code_for_annual_publication output _and_ cumulative_total_citations.R
└── 2_R_code_for_drug_generation_trends.R
```

## 📄 文件说明

### 词典文件

- **`stopword_UC.txt`**
  为医学领域文献计量分析量身定制的**自定义停词列表**。用于在关键词提取过程中过滤无关术语（如通用词、无区分度的词汇），从而提升后续分析的质量与可读性。

- **`synonyms_UC.txt`**
  一个**同义词典**，用于将等效词汇进行合并归一（例如统一"炎症性肠病"及其各种中英文变体、缩写等）。该映射可确保词频统计在统一口径下进行，避免因表述差异造成的统计偏差。

### R 脚本

- **`1_R_code_for_annual_publication output _and_ cumulative_total_citations.R`**
  用于**年度产出与累计引用**的可视化脚本。它生成一张**双轴图**：一个轴展示每年的发文量，另一个轴展示累计被引量，直观呈现研究产出规模与学术影响力的长期走势。

- **`2_R_code_for_drug_generation_trends.R`**
  用于**药物世代趋势**分析的主脚本（核心脚本）。它读取并**处理标记数据（tagged data）**，生成**堆叠面积图（stacked area chart）**，以展示不同药物世代随时间的演化趋势，是呈现 UC 药物治疗格局变迁的关键可视化。

## 🚀 使用方法

### 环境要求

- R（建议 ≥ 4.0）
- 常用可视化与数据处理包，例如 `ggplot2`、`dplyr`、`tidyr`、`readr` 等（请以脚本中 `library()` 调用为准）

### 运行步骤

1. 克隆本仓库：

   ```bash
   git clone https://github.com/<your-username>/<repo-name>.git
   cd <repo-name>
   ```

2. 将文献数据（如从 Web of Science、Scopus 或 PubMed 导出的原始数据）按脚本要求放置在相应目录。

3. 在 R 或 RStudio 中依次运行脚本：

   ```r
   # 年度发文量与累计被引量双轴图
   source("1_R_code_for_annual_publication output _and_ cumulative_total_citations.R")

   # 药物世代趋势堆叠面积图
   source("2_R_code_for_drug_generation_trends.R")
   ```

4. 根据需要，使用 `stopword_UC.txt` 与 `synonyms_UC.txt` 对关键词进行清洗与归一化处理。

## 📊 输出示例

脚本运行后将生成以下可视化结果（示意）：

- **双轴图**：柱状/折线结合的年度发文量与累计被引量走势；
- **堆叠面积图**：不同药物世代研究占比随时间变化的堆叠面积图。

## 🗒️ 说明

- 本项目的药物"世代"分类基于文献中出现的药物名称及其作用机制进行标记与归类，具体分类规则请以脚本及标记数据为准。
- 停词表与同义词典可按实际数据持续扩充，以适应不同来源的文献数据。

## 📄 许可证

本项目采用 [MIT License](./LICENSE) 开源（如需其他许可证，请自行修改）。

## 🤝 贡献

欢迎通过 Issue 或 Pull Request 提供改进建议，例如补充停词、完善同义词映射、优化可视化样式等。

## 📮 联系方式

如有问题或建议，欢迎通过 GitHub Issue 进行交流。
