# Olist 巴西电商经营分析

基于 Olist 公开历史订单数据，分析电商平台的销售表现、客户结构、热销品类与配送体验。项目以 Python 进行数据清洗与探索，以 MySQL 独立复算核心指标，并在 Power BI 中构建可交互的四页看板。

数据来源：[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)。原始订单表有 99,441 行，下单日期覆盖 2016 年 9 月至 2018 年 10 月；样本首尾并非完整月份。金额均为巴西雷亚尔（BRL）。

![经营总览：核心经营指标、月度销售趋势与各州排名](figures/powerbi/01-overview.png)

## 业务问题

- 订单与销售额如何随月份和地区变化？
- 不同 RFM 客户分层的规模和消费价值有何差异？
- 销售额最高的品类是否也是销量最高的品类？
- 配送延迟有多常见？延迟与准时订单的评分有何差异？

## Power BI 看板

报表入口：[olist_dashboard.pbip](dashboard/olist_dashboard.pbip)。可使用日期、客户所在州、商品品类或 RFM 分层切片器（按页面配置）查看对应范围。

| 页面 | 内容 |
| --- | --- |
| 经营总览 | 销售与订单 KPI、月度销售趋势、各州销售额与取消率 |
| 客户分析 | RFM 客户数量、各层消费价值与各州下单客户 |
| 商品分析 | 销售额 Top 10、销量排名、品类明细与筛选 |
| 物流与评价 | 配送天数、延迟率、各州履约表现和评分分布 |

### 客户分析

![客户分析：RFM 分层人数、人均累计消费和地区分布](figures/powerbi/02-customers.png)

### 商品分析

![商品分析：品类销售额 Top 10、销量排名和品类明细](figures/powerbi/03-products.png)

### 物流与评价

![物流与评价：月度延迟率、配送表现和评分分布](figures/powerbi/04-delivery-reviews.png)

## 三条业务发现

1. **销售集中在圣保罗州（SP）。** 该州已送达订单商品销售额约为 R$ 506.76 万，占整体 R$ 1,322.15 万的 **38.3%**，是销售额最高的州。可优先监测当地的销售和履约波动。
2. **销售额与销量的榜首不同。** `health_beauty` 商品销售额最高，为 **R$ 1,233,131.72**；`bed_bath_table` 销量最高，为 **10,953 件**。确定主推品类时，应区分销售贡献与销量表现。
3. **延迟订单的评分更低。** 在日期完整且有评分的已送达订单中，延迟组均分 **2.57/5**，准时组 **4.29/5**，相差约 **1.73 分**（按未四舍五入的均分计算）。这是描述性关联，不能据此认定延迟造成了评分下降。

## 指标口径与对账

| 指标 | 全量结果 | 口径 |
| --- | ---: | --- |
| 全部订单量 | 99,441 单 | 按订单 ID 去重，含所有状态 |
| 已送达订单量 | 96,478 单 | 状态为 `delivered`，按订单 ID 去重 |
| 商品销售额 | R$ 13,221,498.11 | 仅已送达订单，汇总商品明细价格，不含运费 |
| 含运费金额 | R$ 15,419,773.75 | 仅已送达订单，汇总商品价格与运费；不是支付表金额 |
| 平均订单金额 | R$ 159.83 | 含运费金额 ÷ 已送达订单量 |
| 取消率 | 0.63% | 625 笔取消订单 ÷ 99,441 笔全部订单 |
| 延迟率 | 8.11% | 实际送达晚于预计的 7,826 笔订单 ÷ 96,470 笔日期完整的已送达订单 |

- 总览客户数（96,096）按所有下单客户去重；RFM 客户数（93,358）是已送达客户的全期分层快照，包含高价值、潜力、普通、流失风险四类。日期切片器不会重算 RFM，“流失风险”是规则标签，不是预测。
- 商品销量按已送达商品明细行计数。一个订单可有多个品类；各品类订单量不能直接相加。评价以有有效评分的已送达订单为单位等权汇总。
- Python 与 SQL 的复算脚本和结果见[核心指标对账](reports/metric_reconciliation.md)。

## 如何复现

数据流程：原始 CSV → Python 数据检查、清洗及 RFM → MySQL 独立建模与指标复算 → Power BI 导入 CSV、建立关系和 DAX 指标。

1. 从 Kaggle 下载并解压原始 CSV 到 `data/raw/`。安装 Python 依赖：`pip install pandas matplotlib seaborn sqlalchemy pymysql jupyter`。
2. 从 `notebooks/` 按顺序运行 [01 数据体检](notebooks/01_data_understanding.ipynb)、[02 探索与清洗](notebooks/02_Python_exploration_cleaning.ipynb)、[03 探索性分析](notebooks/03_exploratory_analysis.ipynb)。第 02 步生成订单宽表、RFM 客户表及商品品类表，保存在 `data/processed/`。
3. 在本地 MySQL 新建 `olist_analysis`，从项目根目录运行 `python src/load_mysql.py` 导入原始 CSV；该脚本会替换同名表，请使用专用练习库。再依次执行 [01 建模与视图](sql/01_schema_and_views.sql)、[02 核心指标](sql/02_core_metrics.sql)。密码在运行时输入，不写入仓库；当前脚本使用 `input()`，录屏或共享控制台时不要输入密码。
4. 用 Power BI Desktop 打开 PBIP。报表直接读取 CSV，不依赖 MySQL 在线连接。换电脑后，在「转换数据」中调整四个数据源的路径：`order_fact.csv`、`customer_rfm.csv`、`products_enriched.csv`（均在 `data/processed/`），以及 `data/raw/olist_order_items_dataset.csv`，然后应用并刷新。

## 提交前检查

只把计划公开的项目文件纳入提交。检查原始和处理后数据、PBIX、`.env`、Power BI 的 `.pbi/` 缓存、本机绝对路径及任何连接凭据。对已跟踪的缓存和本机设置，`.gitignore` 不会自动取消跟踪；先用 `git ls-files -- 'dashboard/**/.pbi/*'` 核对，再按需用 `git rm --cached -- <具体文件>` 取消跟踪（保留本地文件）。提交前用 `git status --short` 和 `git diff --cached --stat` 核对范围。
