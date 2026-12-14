# Vegan 官方示例数据分析报告

## 1. 分析范围与数据来源

当前项目没有真实观测数据。本分析使用 `vegan 2.7-8` 软件包自带的两个官方示例数据：

- `varespec`：24 个样点 × 44 个地衣/植被分类单元的盖度矩阵。
- `varechem`：与 24 个样点对应的 14 个环境变量，包括 N、P、K、Ca、Mg、S、Al、Fe、Mn、Zn、Mo、裸土比例、腐殖质深度和 pH。

分组严格按照官方 `betadisper` 文档示例：数据前 16 行为 `grazed`，后 8 行为 `ungrazed`。

该数据是地衣牧场植被与环境数据，不是 16S 测序数据，也不是蝶豆绿肥试验。本次结果用于验证 vegan 官方流程的完整复现和统计解释，不能用于推断蝶豆绿肥效应。

主要官方参考：

- [vegan 官方参考手册](https://cran.r-project.org/web/packages/vegan/refman/vegan.html)
- [varespec/varechem 数据说明](https://vegandevs.github.io/vegan/reference/varechem.html)
- [betadisper](https://vegandevs.github.io/vegan/reference/betadisper.html)
- [permutest.betadisper](https://vegandevs.github.io/vegan/reference/permutest.betadisper.html)
- [CCA/RDA](https://vegandevs.github.io/vegan/reference/cca.html)
- [envfit](https://vegandevs.github.io/vegan/reference/envfit.html)

## 2. 预处理

### 数据质量检查

| 指标 | 结果 |
|---|---:|
| 样点数 | 24 |
| 分类单元数 | 44 |
| 环境变量数 | 14 |
| 样点顺序一致 | 是 |
| 缺失值 | 0 |
| 负值 | 0 |
| 零值 | 442 / 1,056（41.86%） |
| 样点总盖度范围 | 64.11–125.61 |
| 分类单元总盖度范围 | 0.10–486.71 |
| grazed / ungrazed | 16 / 8 |

没有样点或物种的总盖度为 0，因此没有删除任何行或列。随后生成：

- Hellinger 转换矩阵：用于 RDA/方差分解。
- Wisconsin 双标准化矩阵：对应 `metaMDS` 默认群落数据标准化流程。
- Bray-Curtis 相异矩阵：用于 NMDS、PERMANOVA、ANOSIM 和 PERMDISP。

优势物种包括 *Cladstel*（总盖度 486.71、出现于 22 个样点）、*Cladrang*（388.71、24 个样点）和 *Pleuschr*（377.97、24 个样点）。

![总盖度最高的 15 个物种](02_exploration/top15_species_cover.png)

## 3. 数据探索

### Alpha 多样性

| 指标 | grazed 均值 | ungrazed 均值 | Wilcoxon p | BH 调整 p |
|---|---:|---:|---:|---:|
| Observed | 26.50 | 23.75 | 0.0953 | 0.1046 |
| Shannon | 1.852 | 1.556 | 0.0537 | 0.1046 |
| Simpson | 0.768 | 0.664 | 0.0809 | 0.1046 |
| Pielou | 0.565 | 0.492 | 0.1046 | 0.1046 |

grazed 样点的平均丰富度和均匀度在数值上较高，但四项指标在 BH 多重校正后均未达到 p < 0.05。Shannon 的未校正 p = 0.0537 只能视为边际信号，不能作为显著差异结论。

![Alpha diversity by grazing status](02_exploration/alpha_diversity_by_grazing.png)

## 4. Beta 多样性与放牧效应

### NMDS

使用 `metaMDS()` 默认平方根转换和 Wisconsin 双标准化，在 Bray-Curtis 相异矩阵上拟合二维 NMDS：

- Stress = 0.1843
- 收敛：是
- 尝试次数：20

Stress 小于 0.20，说明二维排序可用于探索，但中等拟合优度意味着不能只凭二维距离作精确结论。

![NMDS ordination](03_beta_ordination/nmds_ordination.png)

### PERMANOVA、ANOSIM 与离散度

**PERMANOVA (`adonis2`)：**

- `R² = 0.2563`
- `F = 7.582`
- `p = 0.001`

放牧状态解释约 25.6% 的 Bray-Curtis 群落变异。

**ANOSIM：**

- `R = 0.4483`
- `p = 0.001`

ANOSIM 与 PERMANOVA 方向一致，但 vegan 文档指出 `adonis2` 通常更稳健，且两者都可能受组内离散度影响。

**PERMDISP (`betadisper`)：**

- grazed 平均距离：0.3926
- ungrazed 平均距离：0.2706
- ANOVA `F = 4.616`，`p = 0.04295`
- 99 次置换检验 `p = 0.04`
- Tukey 差值为 `-0.12194`（95% CI：`-0.23966` 至 `-0.00423`）

这表明 grazed 样点的群落异质性显著高于 ungrazed 样点。因此 PERMANOVA 的显著结果同时包含群落位置差异与组内离散度差异，不能把 R² 全部解释为单一“均值变化”。

![Multivariate dispersion](03_beta_ordination/betadisper_pcoa.png)

## 5. 环境变量分析

### NMDS 环境向量拟合 (`envfit`)

在 999 次置换下，p ≤ 0.05 的环境变量为：

| 变量 | r² | p |
|---|---:|---:|
| Humdepth | 0.559 | 0.001 |
| Mn | 0.532 | 0.002 |
| Al | 0.516 | 0.001 |
| Fe | 0.400 | 0.007 |
| Mg | 0.349 | 0.013 |
| Ca | 0.281 | 0.037 |
| pH | 0.262 | 0.044 |

Baresoil 为边际结果（r² = 0.249，p = 0.051）；N、P、K、S、Zn、Mo 未达到 p < 0.05。

![NMDS environmental vectors](04_environment/envfit_nmds.png)

### 约束排序 CCA

严格使用官方文档当前模型：

```r
cca(varespec ~ Al + P * (K + Baresoil), data = varechem)
```

模型结果：

- 总惯量：2.083
- 约束惯量：1.046（50.2%）
- 未约束惯量：1.038（49.8%）
- 调整 R²：0.3249
- 总体模型置换检验：`F = 2.856`，`p = 0.001`

按项检验：

| 项 | F | p |
|---|---:|---:|
| Al | 4.886 | 0.001 |
| P | 3.112 | 0.001 |
| K | 2.557 | 0.006 |
| Baresoil | 1.677 | 0.080 |
| P:K | 2.760 | 0.007 |
| P:Baresoil | 2.143 | 0.019 |

Al、P、K、P:K 和 P:Baresoil 对群落约束有显著贡献；单独 Baresoil 项不显著，但其与 P 的交互项显著。

![CCA biplot](04_environment/cca_biplot_clean.png)

### 方差分解

将 Hellinger 转换后的群落变异拆分为：

- X1：土壤化学变量（N、P、K、Ca、Mg、S、Al、Fe、Mn、Zn、Mo）
- X2：地表与腐殖质变量（Baresoil、Humdepth、pH）

| 组分 | 调整 R² |
|---|---:|
| X1 唯一解释 [a] | 0.0763 |
| X2 唯一解释 [b] | 0.0290 |
| 共享解释 [c] | 0.1268 |
| 残差 [d] | 0.7678 |

控制 X2 后，X1 唯一组分检验 `p = 0.237`；控制 X1 后，X2 唯一组分检验 `p = 0.330`。两者均未显著，说明在仅有 24 个样点、14 个解释变量时，大量信号来自两组变量的共享协变，独立贡献的统计功效有限。

![Variance partitioning](05_integration/variance_partitioning.png)

## 6. 有证据支持的研究结论

1. **放牧状态与群落组成显著相关。** PERMANOVA 解释 25.6% 的 Bray-Curtis 变异（p = 0.001），ANOSIM 给出相同方向（R = 0.448，p = 0.001）。
2. **grazed 样点的群落异质性更高。** PERMDISP 显示 grazed 组平均离散度 0.3926，高于 ungrazed 的 0.2706（置换 p = 0.04），因此组间差异同时涉及离散度。
3. **Alpha 多样性没有稳健的组间差异。** grazed 的 Observed、Shannon、Simpson 和 Pielou 均值较高，但 BH 校正后 p 均大于 0.10。
4. **群落排序与环境梯度显著相关。** Humdepth、Mn、Al、Fe、Mg、Ca 和 pH 是显著环境向量，其中 Humdepth、Mn、Al 的 r² 最高。
5. **CCA 中 Al、P、K 及其交互项显著。** 完整约束模型解释 50.2% 的惯量并显著（p = 0.001）；调整 R² 为 0.325，显示模型有价值但仍有大量未解释变异。
6. **方差分解不支持强“唯一效应”结论。** 土壤化学与地表/腐殖质/pH 的唯一调整 R² 均不显著，共享组分大于任一唯一组分，反映变量间协变以及样本量限制。
7. **结果不能外推到测序微生物组或蝶豆绿肥。** 官方示例是地衣牧场盖度数据，只验证 vegan 方法学流程。

## 7. 与 vegan 官方文档的复现比较

| 项目 | 官方示例/预期 | 本次运行 | 判断 |
|---|---:|---:|---|
| 数据维度 | 24×44；24×14 | 24×44；24×14 | 完全一致 |
| metaMDS stress | 0.1843196 | 0.1843196 | 完全一致 |
| betadisper grazed 均值 | 0.3926 | 0.3926 | 完全一致 |
| betadisper ungrazed 均值 | 0.2706 | 0.2706 | 完全一致 |
| betadisper ANOVA F / p | 4.6156 / 0.04295 | 4.6156 / 0.04295 | 完全一致 |
| betadisper 99 次置换 p | 0.04 | 0.04 | 完全一致 |
| Tukey 差值 | -0.1219422 | -0.1219422 | 完全一致 |
| CCA 总惯量 | 2.083 | 2.083 | 完全一致 |
| CCA 约束比例 | 0.502 | 0.502 | 完全一致 |
| CCA 前 6 个约束特征值 | 0.3756, 0.2342, 0.1407, 0.1323, 0.1068, 0.0561 | 同左 | 完全一致 |
| envfit 主要变量 | Al、Mn、Humdepth、Fe、Mg、Ca | 同左六项 | 方向一致；r² 受随机 NMDS 解影响 |

`adonis2` 官方示例使用 `dune/dune.env`，`varpart` 官方示例使用 `mite` 系列数据；本次在 `varespec/varechem` 上使用相同官方函数与参数结构，因此属于方法复现，而非相同数据集的数值逐项比较。

## 8. 局限性

- 24 个样点对 14 个环境变量而言样本量较小，CCA 与方差分解存在过拟合风险。
- 分组由官方 `betadisper` 示例给定，不是现代随机化田间设计。
- NMDS 是随机迭代算法，不同种子或 vegan 版本可能改变轴方向与环境向量 r²，但主要显著变量和 stress 应保持稳定。
- `envfit` 和 CCA 是环境关联分析，不能单独证明因果。
- 环境变量相关且部分组合存在交互，边际 p 值和 r² 不应被当作独立因果效应。

## 9. 输出文件

所有结果表、模型输出和图片位于当前目录及其子目录；关键表格包括：

- `03_beta_ordination/adonis2_grazing.csv`
- `03_beta_ordination/betadisper_anova.csv`
- `03_beta_ordination/betadisper_permutest.csv`
- `04_environment/envfit_vectors.csv`
- `04_environment/cca_terms_anova.csv`
- `05_integration/variance_partitioning_fractions.csv`
