#!/usr/bin/env Rscript
# -*- coding: utf-8 -*-
# ============================================================================
# 溃疡性结肠炎 20 种药物按 4 个代际归类：年度发文量堆叠面积图 + 100% 相对占比图
# 依赖：ggplot2、openxlsx
# ============================================================================

suppressPackageStartupMessages(library(ggplot2))
options(stringsAsFactors = FALSE)

## ------------------------------ 1. 路径与参数 ------------------------------
wos_file  <- "E:/暂存文档/朱主任-文献计量学/药理学档案再投稿/wos_8216/筛选结果/final/WoS_final_6953.txt"
dict_file <- "E:/暂存文档/朱主任-文献计量学/药理学档案再投稿/新建 XLSX 工作表.xlsx"
out_dir   <- "E:/暂存文档/朱主任-文献计量学/药理学档案再投稿/wos_8216/筛选结果/final/Drug_Generation_发文趋势_结果"

# 匹配字段：TI 标题，AB 摘要，DE 作者关键词，ID Keywords Plus
MATCH_FIELDS  <- c("TI", "AB", "DE", "ID")
# 常用缩写词仅在标题/关键词中匹配，避免摘要中的 ADA=anti-drug antibodies 等误判
ABBREV_FIELDS <- intersect(c("TI", "DE", "ID"), MATCH_FIELDS)

# 同一文献提到多代药物时：
#   "any_generation"     : 每一代各计 1 次（默认；百分比以当年四代合计为分母）
#   "highest_generation" : 只按所提最高代（G4 > G3 > G2 > G1）归类 1 次
#   "lowest_generation"  : 只按所提最低代（G1 > G2 > G3 > G4）归类 1 次
COUNT_MODE <- "any_generation"

# 年份范围：NA 表示自动取有匹配记录年份的最小/最大值
YEAR_MIN <- NA
YEAR_MAX <- NA

SHOW_TITLE      <- TRUE
SHOW_SUBTITLE   <- FALSE
PLOT_XLAB       <- "Publication year"
PLOT_YLAB_ABS   <- "Number of publications"
PLOT_YLAB_PROP  <- "Relative share of publications"
PLOT_FILL_LAB   <- "Drug generation"
PLOT_TITLE_ABS  <- "Absolute publication volume by drug generation"
PLOT_TITLE_PROP <- "Relative publication share by drug generation (100%)"
GEN_COLORS      <- c("#56B4E9", "#0072B2", "#009E73", "#D55E00", "#CC79A7", "#E69F00")

FIG_WIDTH  <- 10.5
FIG_HEIGHT <- 6.6
FIG_DPI    <- 300

GEN_LABEL_EN <- c(
  "G1" = "G1 Traditional immunosuppressants",
  "G2" = "G2 Anti-TNF biologics",
  "G3" = "G3 Selective biologics",
  "G4" = "G4 Oral targeted small molecules"
)

dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

## ------------------------------ 2. 工具函数 ------------------------------
read_utf8_lines <- function(path) {
  con <- file(path, open = "r", encoding = "UTF-8")
  on.exit(close(con), add = TRUE)
  x <- readLines(con, warn = FALSE)
  if (length(x) > 0) x[1] <- sub("^\ufeff", "", x[1])
  x
}

norm_text <- function(x) {
  x[is.na(x)] <- ""
  x <- gsub("<[^>]*>", " ", x)
  x <- toupper(x)
  x <- gsub("[^A-Z0-9]+", " ", x)
  trimws(gsub("\\s+", " ", x))
}

# 拆分词典单元格；逗号若位于数字之间（如 CP-690,550）不拆分
split_alias_cell <- function(x) {
  if (length(x) == 0 || is.na(x)) return(character(0))
  x <- gsub("[\r\n]+", ";", as.character(x))
  parts <- strsplit(x, "(?<![0-9]),|,(?=[^0-9])|[;，；|]", perl = TRUE)[[1]]
  parts <- trimws(parts)
  parts[nzchar(parts)]
}

extract_year <- function(x) {
  x <- as.character(x)
  suppressWarnings(as.integer(sub("^.*?((?:19|20)[0-9]{2}).*$", "\\1", x, perl = TRUE)))
}

# 解析 WoS 纯文本：记录以 "PT " 开始，续行前 3 字符为空格并继承上一行标签
parse_wos <- function(path, fields) {
  D <- read_utf8_lines(path)
  D <- D[nchar(trimws(D)) > 0]
  cont <- grepl("^   ", D)
  tag <- rep(NA_character_, length(D))
  tag[!cont] <- substr(D[!cont], 1, 2)
  if (any(cont)) {
    idx <- which(cont)
    for (i in idx) if (i > 1) tag[i] <- tag[i - 1]
  }
  content <- substr(D, 4, nchar(D))
  paper <- cumsum(!cont & substr(D, 1, 2) == "PT")
  keep <- paper > 0 & tag %in% fields
  rec <- data.frame(Rec = seq_len(max(paper)), stringsAsFactors = FALSE)
  for (tg in fields) {
    ii <- which(keep & tag == tg)
    rec[[tg]] <- NA_character_
    if (length(ii)) {
      sp <- split(content[ii], paper[ii])
      rec[[tg]][as.integer(names(sp))] <- vapply(sp, function(z) paste(z, collapse = " "), character(1), USE.NAMES = FALSE)
    }
  }
  rec
}

make_sheet <- function(wb, name, df) {
  openxlsx::addWorksheet(wb, name)
  openxlsx::writeData(wb, name, df, headerStyle = header_style, keepNA = FALSE)
  openxlsx::freezePane(wb, name, firstRow = TRUE)
  if (ncol(df) > 0) {
    widths <- vapply(seq_along(df), function(j) {
      vals <- c(names(df)[j], as.character(df[[j]]))
      min(max(max(nchar(vals, type = "width"), na.rm = TRUE) + 2, 10), 60)
    }, numeric(1))
    openxlsx::setColWidths(wb, name, cols = seq_along(df), widths = widths)
    openxlsx::addFilter(wb, name, row = 1, cols = seq_along(df))
  }
}

save_plot <- function(p, name, width = FIG_WIDTH, height = FIG_HEIGHT) {
  png_path <- file.path(out_dir, paste0(name, ".png"))
  pdf_path <- file.path(out_dir, paste0(name, ".pdf"))
  ggsave(png_path, plot = p, width = width, height = height, dpi = FIG_DPI, bg = "white")
  ggsave(pdf_path, plot = p, width = width, height = height, bg = "white",
         device = if (isTRUE(capabilities("cairo"))) cairo_pdf else NULL)
  cat("Saved:", png_path, "\nSaved:", pdf_path, "\n")
}

## ------------------------------ 3. 读取词典与 WoS ------------------------------
message("Reading dictionary: ", dict_file)
dict_raw <- openxlsx::read.xlsx(dict_file, sheet = 1, check.names = FALSE)
if (ncol(dict_raw) < 5) stop("词典至少需要 5 列：药名、分类、常用缩写词、原研药商品名、主要别名/变体形式")
dict <- data.frame(
  Drug       = trimws(as.character(dict_raw[[1]])),
  Generation = trimws(as.character(dict_raw[[2]])),
  Abbrev     = dict_raw[[3]],
  Brand      = dict_raw[[4]],
  Alias      = dict_raw[[5]],
  stringsAsFactors = FALSE
)
dict <- dict[!is.na(dict$Drug) & nzchar(dict$Drug) & !is.na(dict$Generation) & nzchar(dict$Generation), , drop = FALSE]

gen_info <- data.frame(Generation = unique(dict$Generation), stringsAsFactors = FALSE)
gen_info$Code   <- sub("^(G[0-9]+).*$", "\\1", gen_info$Generation)
gen_info$GenNum <- suppressWarnings(as.integer(sub("^G", "", gen_info$Code)))
if (any(is.na(gen_info$GenNum))) stop("分类列必须形如 G1传统免疫抑制剂、G2抗TNF生物制剂 ...")
gen_info <- gen_info[order(gen_info$GenNum), , drop = FALSE]
gen_levels <- gen_info$Generation
gen_code_map <- setNames(gen_info$Code, gen_info$Generation)
gen_label_en <- setNames(
  ifelse(gen_info$Code %in% names(GEN_LABEL_EN), GEN_LABEL_EN[gen_info$Code], gen_info$Generation),
  gen_info$Generation
)
gen_colors <- setNames(rep(GEN_COLORS, length.out = length(gen_levels)), gen_levels)

# 构建药物-别名长表
alias_list <- list()
add_aliases <- function(drug, gen, cell, type) {
  if (length(cell) == 0 || is.na(cell) || !nzchar(trimws(as.character(cell)))) return(invisible(NULL))
  vals <- split_alias_cell(as.character(cell))
  for (a in vals) {
    na_txt <- norm_text(a)
    if (!nzchar(na_txt)) next
    alias_list[[length(alias_list) + 1]] <<- data.frame(
      Drug = drug, Generation = gen, AliasType = type, Alias = a,
      Alias_Normalized = na_txt, Variant = "standard", stringsAsFactors = FALSE
    )
    # 6-MP -> 同时匹配 6MP；6-TG -> 6TG
    if (grepl("^[0-9]+ [A-Z0-9]{1,5}$", na_txt)) {
      alias_list[[length(alias_list) + 1]] <<- data.frame(
        Drug = drug, Generation = gen, AliasType = type, Alias = a,
        Alias_Normalized = gsub(" ", "", na_txt), Variant = "no-space", stringsAsFactors = FALSE
      )
    }
  }
}
for (i in seq_len(nrow(dict))) {
  add_aliases(dict$Drug[i], dict$Generation[i], dict$Drug[i], "通用名")
  add_aliases(dict$Drug[i], dict$Generation[i], dict$Abbrev[i], "常用缩写词")
  add_aliases(dict$Drug[i], dict$Generation[i], dict$Brand[i], "原研药商品名")
  add_aliases(dict$Drug[i], dict$Generation[i], dict$Alias[i], "主要别名/变体形式")
}
alias_tbl <- do.call(rbind, alias_list)
alias_tbl <- alias_tbl[!duplicated(paste(alias_tbl$Drug, alias_tbl$Alias_Normalized, sep = "\r")), , drop = FALSE]
alias_tbl$Generation_Code <- unname(gen_code_map[alias_tbl$Generation])
alias_tbl$Search_Fields <- ifelse(
  alias_tbl$AliasType == "常用缩写词",
  paste(ABBREV_FIELDS, collapse = ","),
  paste(MATCH_FIELDS, collapse = ",")
)

message("Reading WoS file: ", wos_file)
wos_raw <- parse_wos(wos_file, unique(c("UT", "PY", MATCH_FIELDS)))
n_wos_raw <- nrow(wos_raw)

# 按 UT 去重
ut_upper <- toupper(trimws(ifelse(is.na(wos_raw$UT), "", wos_raw$UT)))
dup_ut <- nzchar(ut_upper) & duplicated(ut_upper)
wos <- wos_raw[!dup_ut, , drop = FALSE]
record_info <- data.frame(
  Rec     = seq_len(nrow(wos)),
  UT      = wos$UT,
  Year    = extract_year(wos$PY),
  stringsAsFactors = FALSE
)
rec_norm <- setNames(lapply(MATCH_FIELDS, function(f) norm_text(wos[[f]])), MATCH_FIELDS)

## ------------------------------ 4. 词典匹配 ------------------------------
make_pattern <- function(norm_alias) {
  toks <- strsplit(norm_alias, " ", fixed = TRUE)[[1]]
  paste0("(?<![A-Z0-9])", paste(toks, collapse = "\\s+"), "(?![A-Z0-9])")
}

messages <- list()
for (i in seq_len(nrow(alias_tbl))) {
  pat <- make_pattern(alias_tbl$Alias_Normalized[i])
  flds <- intersect(strsplit(alias_tbl$Search_Fields[i], ",", fixed = TRUE)[[1]], MATCH_FIELDS)
  for (fld in flds) {
    hit <- grepl(pat, rec_norm[[fld]], perl = TRUE)
    if (any(hit)) {
      messages[[length(messages) + 1]] <- data.frame(
        Rec = which(hit), Drug = alias_tbl$Drug[i], Generation = alias_tbl$Generation[i],
        Generation_Code = alias_tbl$Generation_Code[i], AliasType = alias_tbl$AliasType[i],
        Alias = alias_tbl$Alias[i], Field = fld, stringsAsFactors = FALSE
      )
    }
  }
}
if (!length(messages)) stop("没有任何 WoS 记录匹配到词典中的药物，请检查词典与匹配字段。")
matches_long <- do.call(rbind, messages)
matches_long$UT   <- record_info$UT[matches_long$Rec]
matches_long$Year <- record_info$Year[matches_long$Rec]

# 同一文献同一种药物只保留一条（合并匹配的别名/字段），供审计
m_key <- paste(matches_long$Rec, matches_long$Drug, matches_long$Generation, sep = "\r")
sp <- split(matches_long, m_key)
record_matches <- do.call(rbind, lapply(sp, function(d) {
  data.frame(
    Rec = d$Rec[1], UT = d$UT[1], Year = d$Year[1], Drug = d$Drug[1],
    Generation = d$Generation[1], Generation_Code = d$Generation_Code[1],
    Matched_Aliases = paste(unique(d$Alias), collapse = "; "),
    Matched_Alias_Types = paste(unique(d$AliasType), collapse = "; "),
    Matched_Fields = paste(sort(unique(d$Field)), collapse = "; "),
    stringsAsFactors = FALSE
  )
}))
record_matches <- record_matches[order(record_matches$Generation_Code, record_matches$Drug,
                                       record_matches$Year, record_matches$Rec), , drop = FALSE]

# 文献-代际（同代内多药/多别名只计 1 次）
rec_gen_any <- unique(matches_long[, c("Rec", "Generation", "Generation_Code")])
rec_gen_any$GenNum <- as.integer(sub("^G", "", rec_gen_any$Generation_Code))
rec_gen_any$Year <- record_info$Year[rec_gen_any$Rec]

gen_count <- table(rec_gen_any$Rec)
multi_rec_ids <- as.integer(names(gen_count)[gen_count > 1])
n_matched_unique <- length(unique(matches_long$Rec))

# 按 COUNT_MODE 得到参与绘图的 记录-代际 表
rec_gen <- rec_gen_any
if (COUNT_MODE == "highest_generation") {
  rec_gen <- rec_gen[order(rec_gen$Rec, -rec_gen$GenNum), , drop = FALSE]
  rec_gen <- rec_gen[!duplicated(rec_gen$Rec), , drop = FALSE]
} else if (COUNT_MODE == "lowest_generation") {
  rec_gen <- rec_gen[order(rec_gen$Rec, rec_gen$GenNum), , drop = FALSE]
  rec_gen <- rec_gen[!duplicated(rec_gen$Rec), , drop = FALSE]
} else if (COUNT_MODE != "any_generation") {
  stop("COUNT_MODE 只能是 any_generation / highest_generation / lowest_generation")
}

## ------------------------------ 5. 年度汇总表 ------------------------------
if (nrow(rec_gen) == 0 || all(is.na(rec_gen$Year))) stop("匹配记录缺少有效发表年份 PY。")
year_min <- if (is.na(YEAR_MIN)) as.integer(min(rec_gen$Year, na.rm = TRUE)) else as.integer(YEAR_MIN)
year_max <- if (is.na(YEAR_MAX)) as.integer(max(rec_gen$Year, na.rm = TRUE)) else as.integer(YEAR_MAX)
years <- seq(year_min, year_max)

rg <- rec_gen[!is.na(rec_gen$Year) & rec_gen$Year >= year_min & rec_gen$Year <= year_max, , drop = FALSE]
cnt <- as.data.frame(table(Year = rg$Year, Generation = rg$Generation), stringsAsFactors = FALSE)
names(cnt) <- c("Year", "Generation", "Publications")
cnt$Year <- as.integer(cnt$Year)

grid <- expand.grid(Year = years, Generation = gen_levels, KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
annual_long <- merge(grid, cnt, by = c("Year", "Generation"), all.x = TRUE, sort = FALSE)
annual_long$Publications[is.na(annual_long$Publications)] <- 0L
annual_long$Publications <- as.integer(annual_long$Publications)
annual_long$Generation_Code <- unname(gen_code_map[annual_long$Generation])
annual_long$GenNum <- as.integer(sub("^G", "", annual_long$Generation_Code))
annual_long$Generation_Label_EN <- unname(gen_label_en[annual_long$Generation])
annual_long <- annual_long[order(annual_long$Year, annual_long$GenNum), , drop = FALSE]
annual_long$Year_Total <- ave(annual_long$Publications, annual_long$Year, FUN = sum)
annual_long$Share <- ifelse(annual_long$Year_Total > 0, annual_long$Publications / annual_long$Year_Total, NA_real_)
annual_long$Percentage <- annual_long$Share * 100

# 每年唯一匹配文献数、多代文献数
uniq <- unique(data.frame(Year = rec_gen_any$Year, Rec = rec_gen_any$Rec))
uniq <- uniq[!is.na(uniq$Year) & uniq$Year >= year_min & uniq$Year <= year_max, , drop = FALSE]
yr_unique <- table(uniq$Year)
multi_year <- record_info$Year[multi_rec_ids]
multi_year <- multi_year[!is.na(multi_year) & multi_year >= year_min & multi_year <= year_max]
yr_multi <- table(multi_year)

annual_absolute <- data.frame(Year = years)
for (g in gen_levels) {
  idx <- match(years, annual_long$Year[annual_long$Generation == g])
  annual_absolute[[g]] <- annual_long$Publications[annual_long$Generation == g][idx]
}
annual_absolute$Total_Generation_Publications <- rowSums(annual_absolute[, gen_levels, drop = FALSE])
annual_absolute$Unique_Drug_Records <- as.integer(yr_unique[as.character(years)])
annual_absolute$Unique_Drug_Records[is.na(annual_absolute$Unique_Drug_Records)] <- 0L
annual_absolute$MultiGeneration_Records <- as.integer(yr_multi[as.character(years)])
annual_absolute$MultiGeneration_Records[is.na(annual_absolute$MultiGeneration_Records)] <- 0L

annual_percentage <- data.frame(Year = years)
for (g in gen_levels) {
  idx <- match(years, annual_long$Year[annual_long$Generation == g])
  annual_percentage[[g]] <- annual_long$Percentage[annual_long$Generation == g][idx]
}
annual_percentage$Year_Total_Count <- rowSums(annual_absolute[, gen_levels, drop = FALSE])

# 代际汇总与药物汇总
gen_summary <- data.frame(
  Generation = gen_levels,
  Code = unname(gen_info$Code),
  Label_EN = unname(gen_label_en[gen_levels]),
  Drugs = vapply(gen_levels, function(g) length(unique(dict$Drug[dict$Generation == g])), integer(1)),
  Matched_Record_Generation = as.integer(table(factor(rec_gen_any$Generation, levels = gen_levels))),
  stringsAsFactors = FALSE
)
gen_summary$Share_of_Matched_Record_Generations_Pct <- 100 * gen_summary$Matched_Record_Generation / sum(gen_summary$Matched_Record_Generation)

ud <- unique(matches_long[, c("Rec", "Drug", "Generation", "Generation_Code")])
ud$Year <- record_info$Year[ud$Rec]
sp_d <- split(ud, paste(ud$Generation, ud$Drug, sep = "\r"))
drug_summary <- do.call(rbind, lapply(sp_d, function(d) {
  yy <- d$Year[!is.na(d$Year)]
  data.frame(
    Drug = d$Drug[1], Generation = d$Generation[1], Generation_Code = d$Generation_Code[1],
    Matched_Records = length(unique(d$Rec)),
    First_Year = if (length(yy)) min(yy) else NA_integer_,
    Last_Year = if (length(yy)) max(yy) else NA_integer_,
    stringsAsFactors = FALSE
  )
}))
drug_summary <- drug_summary[order(drug_summary$Generation_Code, -drug_summary$Matched_Records), , drop = FALSE]

summary_df <- data.frame(
  Item = c(
    "WoS records (raw)", "WoS records after UT dedup", "Records with valid PY",
    "Dictionary drugs", "Dictionary generations", "Dictionary alias patterns",
    "Matched unique records", "Multi-generation records (any-generation definition)",
    "COUNT_MODE used for plots", "MATCH_FIELDS", "ABBREV_FIELDS",
    "Plot year range", "Total generation-publication pairs in plot range",
    "Unique matched records in plot range"
  ),
  Value = as.character(c(
    n_wos_raw, nrow(wos), sum(!is.na(record_info$Year)),
    length(unique(dict$Drug)), length(gen_levels), nrow(alias_tbl),
    n_matched_unique, length(multi_rec_ids), COUNT_MODE,
    paste(MATCH_FIELDS, collapse = ", "), paste(ABBREV_FIELDS, collapse = ", "),
    paste0(year_min, "-", year_max), nrow(rg), length(unique(rg$Rec))
  )),
  stringsAsFactors = FALSE
)

## ------------------------------ 6. 导出表格 ------------------------------
header_style <- openxlsx::createStyle(
  textDecoration = "bold", fgFill = "#DDEBF7",
  border = "bottom", borderStyle = "thin"
)
wb <- openxlsx::createWorkbook()
gen_info$Label_EN <- unname(gen_label_en[gen_info$Generation])
gen_info$Color <- unname(gen_colors[gen_info$Generation])

make_sheet(wb, "Summary", summary_df)
make_sheet(wb, "Generation_Levels", gen_info[, c("Generation", "Code", "GenNum", "Label_EN", "Color")])
make_sheet(wb, "Generation_Summary", gen_summary)
make_sheet(wb, "Dictionary_Used", alias_tbl[, c("Drug", "Generation", "Generation_Code", "AliasType", "Alias", "Alias_Normalized", "Variant", "Search_Fields")])
make_sheet(wb, "Drug_Summary", drug_summary)
make_sheet(wb, "Annual_Absolute", annual_absolute)
make_sheet(wb, "Annual_Percentage", annual_percentage)
make_sheet(wb, "Annual_Long", annual_long)
make_sheet(wb, "Record_Drug_Matches", record_matches)

xlsx_path <- file.path(out_dir, "DrugGeneration_Publication_Trends.xlsx")
openxlsx::saveWorkbook(wb, xlsx_path, overwrite = TRUE)
cat("Saved workbook:", xlsx_path, "\n")

write.csv(annual_absolute,  file.path(out_dir, "Annual_Absolute_By_Generation.csv"),  row.names = FALSE, fileEncoding = "UTF-8", na = "")
write.csv(annual_percentage,file.path(out_dir, "Annual_Percentage_By_Generation.csv"),row.names = FALSE, fileEncoding = "UTF-8", na = "")
write.csv(annual_long,      file.path(out_dir, "Annual_Long_By_Generation.csv"),      row.names = FALSE, fileEncoding = "UTF-8", na = "")
write.csv(drug_summary,     file.path(out_dir, "Drug_Summary.csv"),                   row.names = FALSE, fileEncoding = "UTF-8", na = "")
write.csv(gen_summary,      file.path(out_dir, "Generation_Summary.csv"),             row.names = FALSE, fileEncoding = "UTF-8", na = "")
write.csv(record_matches,   file.path(out_dir, "Record_Drug_Matches.csv"),            row.names = FALSE, fileEncoding = "UTF-8", na = "")

## ------------------------------ 7. 绘图 ------------------------------
subtitle_text <- if (isTRUE(SHOW_SUBTITLE)) {
  if (COUNT_MODE == "any_generation") {
    "A publication mentioning multiple generations is counted once in each mentioned generation; shares sum to 100% per year."
  } else {
    paste0("Each publication is assigned to its ", sub("_generation$", "", COUNT_MODE), " mentioned generation.")
  }
} else NULL

plot_data <- annual_long
plot_data$Generation <- factor(plot_data$Generation, levels = gen_levels)

base_theme <- theme_bw(base_size = 12) +
  theme(
    panel.grid.minor = element_blank(),
    panel.grid.major = element_line(colour = "#E5E5E5", linewidth = 0.35),
    panel.border = element_blank(),
    axis.line = element_line(colour = "grey25", linewidth = 0.4),
    axis.ticks = element_line(colour = "grey25", linewidth = 0.4),
    legend.position = "right",
    legend.key.size = grid::unit(0.45, "cm"),
    legend.title = element_text(face = "bold", size = 11),
    legend.text = element_text(size = 10),
    plot.title = element_text(face = "bold", size = 14, hjust = 0.5),
    plot.subtitle = element_text(colour = "grey35", size = 9.5, hjust = 0.5),
    axis.title = element_text(face = "bold", size = 12),
    axis.text = element_text(colour = "grey15", size = 10.5)
  )

p_abs <- ggplot(plot_data, aes(x = Year, y = Publications, fill = Generation)) +
  geom_area(stat = "identity", position = "stack", colour = "white", linewidth = 0.25, alpha = 0.95) +
  scale_fill_manual(values = gen_colors, breaks = gen_levels,
                    labels = unname(gen_label_en[gen_levels]), drop = FALSE) +
  scale_x_continuous(breaks = scales::pretty_breaks(n = 8),
                     expand = expansion(mult = c(0.01, 0.01))) +
  scale_y_continuous(labels = scales::comma, expand = expansion(mult = c(0, 0.06))) +
  guides(fill = guide_legend(ncol = 1)) +
  labs(title = if (isTRUE(SHOW_TITLE)) PLOT_TITLE_ABS else NULL, subtitle = subtitle_text,
       x = PLOT_XLAB, y = PLOT_YLAB_ABS, fill = PLOT_FILL_LAB) +
  base_theme

share_data <- plot_data[!is.na(plot_data$Share), , drop = FALSE]
p_prop <- ggplot(share_data, aes(x = Year, y = Share, fill = Generation)) +
  geom_area(stat = "identity", position = "stack", colour = "white", linewidth = 0.25, alpha = 0.95) +
  scale_fill_manual(values = gen_colors, breaks = gen_levels,
                    labels = unname(gen_label_en[gen_levels]), drop = FALSE) +
  scale_x_continuous(breaks = scales::pretty_breaks(n = 8),
                     expand = expansion(mult = c(0.01, 0.01))) +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1),
                     breaks = seq(0, 1, 0.2), limits = c(0, 1),
                     expand = expansion(mult = c(0, 0))) +
  guides(fill = guide_legend(ncol = 1)) +
  labs(title = if (isTRUE(SHOW_TITLE)) PLOT_TITLE_PROP else NULL, subtitle = subtitle_text,
       x = PLOT_XLAB, y = PLOT_YLAB_PROP, fill = PLOT_FILL_LAB) +
  base_theme

save_plot(p_abs, "DrugGeneration_Absolute_StackedArea")
save_plot(p_prop, "DrugGeneration_Relative100_StackedArea")

## ------------------------------ 8. 说明文件 ------------------------------
notes <- c(
  "药物代际分类发文趋势分析说明",
  "==============================",
  paste0("WoS 文件: ", wos_file),
  paste0("药物词典: ", dict_file, " (Sheet1: 药名/分类/常用缩写词/原研药商品名/主要别名/变体形式)"),
  paste0("WoS 记录数: 原始 ", n_wos_raw, " 条；按 UT 去重后 ", nrow(wos), " 条；有效 PY ", sum(!is.na(record_info$Year)), " 条"),
  paste0("词条匹配字段: ", paste(MATCH_FIELDS, collapse = ", ")),
  paste0("常用缩写词限定匹配字段: ", paste(ABBREV_FIELDS, collapse = ", "), "（减少摘要中 ADA 等缩写误判）"),
  paste0("归类模式 COUNT_MODE = ", COUNT_MODE),
  "  any_generation: 同代多药/多别名只计 1 次；跨代文献在各代分别计 1 次；100% 分母为当年各代合计；",
  "     此时 Total_Generation_Publications 可能大于 Unique_Drug_Records。",
  "  highest_generation: 每条文献只归入所提最高代（G4>G3>G2>G1）；各代合计=唯一文献数。",
  "  lowest_generation: 每条文献只归入所提最低代（G1>G2>G3>G4）。",
  paste0("绘图年份范围: ", year_min, "-", year_max, "（YEAR_MIN/YEAR_MAX 可手动指定）"),
  paste0("匹配词典药物数: ", length(unique(dict$Drug)), "；代际数: ", length(gen_levels), "；别名/缩写/商品名规则数: ", nrow(alias_tbl)),
  paste0("匹配到的唯一文献数: ", n_matched_unique, "；多代同时提到文献数(any 定义): ", length(multi_rec_ids)),
  "",
  "输出文件：",
  "- DrugGeneration_Publication_Trends.xlsx（Summary, Generation_Levels, Generation_Summary, Dictionary_Used, Drug_Summary, Annual_Absolute, Annual_Percentage, Annual_Long, Record_Drug_Matches）",
  "- Annual_Absolute_By_Generation.csv / Annual_Percentage_By_Generation.csv / Annual_Long_By_Generation.csv",
  "- Drug_Summary.csv / Generation_Summary.csv / Record_Drug_Matches.csv",
  "- DrugGeneration_Absolute_StackedArea.png/.pdf：代际绝对发文量堆叠面积图",
  "- DrugGeneration_Relative100_StackedArea.png/.pdf：代际 100% 相对占比堆叠面积图"
)
readme_con <- file(file.path(out_dir, "README_药物代际匹配说明.txt"), open = "w", encoding = "UTF-8")
writeLines(notes, con = readme_con)
close(readme_con)

cat("\n===== Generation summary =====\n")
print(gen_summary, row.names = FALSE)
cat("\n===== Annual absolute (head/tail) =====\n")
print(head(annual_absolute, 5), row.names = FALSE)
print(tail(annual_absolute, 5), row.names = FALSE)
cat("\nAll done. Outputs are in:\n", out_dir, "\n")
