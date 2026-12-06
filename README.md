# phastCons_visualizer

一个用于**提取并可视化基因组区间周围 phastCons 保守性分数**的命令行工具包，面向启动子、增强子、peak 等任意 BED 区间的平均保守性曲线与热图分析，功能设计参考 deepTools 的 `computeMatrix` / `plotProfile` / `plotHeatmap`。

该工具包面向软著登记整理，包含三个核心脚本与一个统一入口：

| 组件 | 语言 | 作用 |
|------|------|------|
| `phastCons_split.pl` | Perl | 将全基因组 phastCons wig / bigWig 拆分为逐染色体文件，降低后续分析内存占用 |
| `phastCons_extract.pl` | Perl | 按 BED 区间中心提取上下游指定长度的逐碱基 phastCons 值，输出 `.cns` / `.ave` |
| `phastCons_plot.R` | R (base R) | 由 `.cns` / `.ave` 绘制平均曲线、热图，或二者整合图；支持多文件叠加对比 |
| `phastCons_visualizer` | Bash | 统一命令行入口，通过子命令调用以上三个工具 |

## 目录结构

```
phastCons_visualizer/
├── README.md                      本说明文档
├── LICENSE                        MIT 许可证
├── CHANGELOG.md                   版本历史
├── .gitignore
├── bin/
│   ├── phastCons_visualizer       统一入口（split / extract / plot）
│   ├── phastCons_split.pl         步骤一：拆分 phastCons 数据
│   ├── phastCons_extract.pl       步骤二：提取区间周围分数
│   └── phastCons_plot.R           步骤三：可视化
├── examples/
│   ├── run_pipeline.sh            端到端示例流程
│   └── data/
│       └── example_regions.bed    示例 BED 文件
└── docs/
    └── 用户手册.md                  中文用户手册（软著登记用）
```

## 分析流程

```
[UCSC phastCons wig / bigWig]
          │  phastCons_split.pl
          ▼
[逐染色体 wig 目录 phastCons.hg38/]
          │  phastCons_extract.pl  +  BED 区间
          ▼
[*.cns 逐区间矩阵]   [*.ave 平均曲线]
          │  phastCons_plot.R
          ▼
[profile 曲线 / heatmap 热图 / both 整合图]
```

## 环境依赖

- **Perl 5**（含核心模块 `Getopt::Long`）——运行两个 `.pl` 脚本；
- **R ≥ 3.5**（仅需 base R，不依赖任何第三方包）——运行 `phastCons_plot.R`；
- `bigWigToWig`（UCSC Genome Browser utilities）——**仅当输入为 bigWig 时需要**，可从 <https://hgdownload.cse.ucsc.edu/admin/exe/> 下载；
- `gzip/zcat`——当逐染色体文件为 `.gz` 压缩格式时自动调用。

无需安装任何 R 包；调色板优先使用 `grDevices::hcl.colors()`，并对常见名称提供内置兜底，兼容较旧版本 R。

## 快速开始

```bash
# 将 bin 加入 PATH（也可直接用绝对路径调用）
export PATH=/path/to/phastCons_visualizer/bin:$PATH

# 1) 拆分全基因组 phastCons 数据（bigWig 会自动转 wig）
phastCons_visualizer split hg38.phastCons30way.bw phastCons.hg38

# 2) 提取启动子中心上下游 5 kb 的分数
phastCons_visualizer extract --flank 5000 --prefix hsa.promoter \
    hsa.promoter.bed phastCons.hg38

# 3) 画出整合图：上方平均曲线 + 下方热图
phastCons_visualizer plot -i hsa.promoter.cns -p both \
    -o hsa.promoter.both.png \
    --width 5 --height 12 --sort-regions mean --profile-height 0.6
```

亦可绕过统一入口，直接调用各脚本，例如 `perl bin/phastCons_extract.pl ...`、`Rscript bin/phastCons_plot.R ...`。

## 各工具用法

### 1. phastCons_split.pl

按 `fixedStep` 数据块中的染色体名，把 wig/bigWig 拆成逐染色体文件。输入格式由文件后缀自动判断：`.bw` / `.bigWig` 视为 bigWig，`.wig` 视为 wig。

```bash
phastCons_split.pl [--outdir DIR] phastCons_file
```

| 参数 | 说明 | 默认值 |
|------|------|--------|
| `--outdir DIR` | 拆分结果输出目录 | `<输入文件>.cut` |
| `--help` | 打印帮助 | — |

示例：

```bash
phastCons_split.pl phastCons_hg38.wig                 # 输出到 phastCons_hg38.wig.cut/
phastCons_split.pl --outdir phastCons.hg38 phastCons_hg38.bw
```

### 2. phastCons_extract.pl

以 BED 每个区间的**中点**为中心，向两侧各延伸 `--flank` bp，提取逐碱基 phastCons 分数。BED 至少需 3 列（`chr start end`），可选第 4 列为链方向；链为 `-` 时输出列按中心对称反向排列。

```bash
phastCons_extract.pl [--flank INT] [--prefix TEXT] BED_file phastCons_dir
```

| 参数 | 说明 | 默认值 |
|------|------|--------|
| `--flank INT` | 单侧侧翼长度（bp），总跨度为 `2×flank+1` | 5000 |
| `--prefix TEXT` | 输出文件前缀 | BED 文件名 |
| `--help` | 打印帮助 | — |

输出两个文件：

- **`<prefix>.cns`**：逐区间矩阵。前 4 列为 `chr / start / end / strand`，其后为 `2×flank+1` 个分数，覆盖 `[-flank, +flank]`；缺失值记为 `NA`。
- **`<prefix>.ave`**：平均曲线。4 列为 `offset / count / sum / mean`，`count` 为该位置有效区间数，`mean = sum / count`。

示例：

```bash
phastCons_extract.pl --flank 5000 --prefix hsa.promoter \
    hsa.promoter.bed phastCons.hg38
```

### 3. phastCons_plot.R

支持三类输入：`.cns` 详细矩阵（自动识别数值列起始位置）、`.ave` 平均曲线、以及多个文件的叠加对比。

```bash
Rscript phastCons_plot.R -i INPUT [options]
```

#### 核心参数

| 参数 | 说明 | 默认值 |
|------|------|--------|
| `-i, --input FILE[,FILE...]` | 输入文件；可重复 `-i` 或用逗号分隔多个文件 | 必填 |
| `-t, --input-type` | `auto` / `matrix` / `ave` | `auto` |
| `-p, --plot` | `profile` / `heatmap` / `both`；`both` 为一张整合图（上曲线、下热图） | `profile` |
| `-o, --output FILE` | 输出路径；扩展名决定格式 | 自动 |
| `--output-type` | `png` / `pdf` / `svg` / `tiff` / `jpeg` / `eps` | `auto` |
| `--width` / `--height` | 图像宽高（英寸） | 8 / 5 |
| `--dpi` | 光栅图分辨率 | 300 |
| `--font-size` | 基础字号 | 12 |

#### 数据与区间处理

| 参数 | 说明 | 默认值 |
|------|------|--------|
| `--flank INT` | 单侧侧翼长度（bp），用于列数校验提示 | 5000 |
| `--bin-size INT` | 每个分数列代表的 bp 数 | 1 |
| `--meta-cols INT` | 矩阵前导元数据列数 | 自动 |
| `--region chr:start-end` | 仅保留与该区间重叠的区间 | — |
| `--max-regions INT` | 随机抽样至多 N 个区间 | — |
| `--seed INT` | 抽样/单条曲线随机种子 | 12345 |
| `--sort-regions` | `none` / `mean` / `center` / `hclust` | `none` |
| `--scale-regions` | `none` / `row` / `col` | `none` |

#### 曲线样式

| 参数 | 说明 | 默认值 |
|------|------|--------|
| `--profile-stat` | `mean` / `median` | `mean` |
| `--error` | `none` / `sd` / `sem` 误差带 | `none` |
| `--smooth-window INT` | 滑动平均窗口（bp） | — |
| `--smooth-spar NUM` | 样条平滑 spar（优先于滑动平均） | — |
| `--individual-lines` | 叠加各区间的单条曲线 | 关闭 |
| `--max-individual INT` | 单条曲线最多绘制条数 | 100 |
| `--individual-alpha NUM` | 单条曲线透明度 | 0.15 |
| `--y-min` / `--y-max` | y 轴范围 | 自动 |
| `--y-label TEXT` | 曲线面板 y 轴标题 | `PhastCons score` |

#### 热图样式

| 参数 | 说明 | 默认值 |
|------|------|--------|
| `--palette NAME` | hcl.colors / R 内置 / RColorBrewer 名称，或逗号分隔自定义色 | `viridis` |
| `--reverse-color` | 反转调色板 | 关闭 |
| `--min` / `--max` | 色标上下限 | 自动 |
| `--quantile NUM` | 对称分位数截尾，如 `0.02` | 0 |
| `--heatmap-y-label TEXT` | 热图 y 轴（区间轴）标题，传 `''` 可隐藏 | `Genomic regions` |
| `--heatmap-label-line NUM` | 热图 y 标题距绘图区的行距 | 1 |
| `--profile-height NUM` | `both` 模式下曲线面板相对高度（热图固定为 2） | 1 |

#### 多文件对比

| 参数 | 说明 | 默认值 |
|------|------|--------|
| `--samples-label TEXT,...` | 各文件图例标签 | 文件名 |
| `--samples-color COLOR,...` | 各文件曲线颜色 | 预设高区分度色 |
| `--legend POS` | `none` / `topright` / `topleft` / `bottomright` 等 | `topright` |
| `--line-color COLOR` | 平均曲线颜色（多文件时为第一条） | `#2C7FB8` |

> 多文件模式仅支持 `--plot profile`（叠加曲线 + 图例）；不同侧翼长度的坐标会自动插值对齐。

#### 常用示例

```bash
# 平均曲线，指定 y 轴范围与平滑
Rscript bin/phastCons_plot.R -i hsa.promoter.cns -p profile \
  -o promoter.curve.pdf --y-min 0 --y-max 0.25 --smooth-window 25

# 热图，按平均信号排序，固定色标，自定义 y 轴标题
Rscript bin/phastCons_plot.R -i hsa.promoter.cns -p heatmap \
  -o promoter.heatmap.png --palette YlGnBu --sort-regions mean \
  --min 0 --max 1 --max-regions 1000 --heatmap-y-label Promoters \
  --width 5 --height 10

# 整合图：曲线在下、热图在上（降低曲线面板高度）
Rscript bin/phastCons_plot.R -i hsa.enhancer.cns -p both \
  -o enhancer.both.png --y-min 0 --y-max 0.25 \
  --width 5 --height 12 --profile-height 0.6 --heatmap-y-label Enhancers

# 多文件对比：启动子 vs 增强子
Rscript bin/phastCons_plot.R \
  -i hsa.promoter.cns -i hsa.enhancer.cns -p profile \
  -o merged.curve.pdf --y-min 0 --y-max 0.25 \
  --samples-label Promoter,Enhancer \
  --samples-color '#2C7FB8,#E6550D'
```

完整参数列表见 `Rscript bin/phastCons_plot.R --help`。

## 常见问题

- **`libXt.so.6: cannot open shared object file`**（conda 环境）：这是 R 探测 X11 模块时的无害警告，不影响 png/pdf/svg 文件输出。可用 `conda install -c conda-forge libxt` 消除。
- **`figure margins too large`**：图像尺寸过小时色标面板边距不足，增大 `--width`（≥6）即可。
- **`bigWigToWig is not detected`**：输入为 bigWig 时需按上文安装 UCSC utilities；或先用其他工具转成 wig。
- **热图文件极大**：区间数多时矢量格式（pdf/svg）体积会很大，建议改用 png，或用 `--max-regions` 抽样。

## 版本

统一工具包版本 **1.0.0**；核心脚本 `phastCons_plot.R` 版本 1.1.0。详见 [CHANGELOG.md](CHANGELOG.md)。

## 作者与许可

作者：Ming-an Sun（mingansun@gmail.com / mingansun@yzu.edu.cn）

本项目以 [MIT License](LICENSE) 发布。
