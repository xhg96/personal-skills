---
name: crypto-local-data
description: 定位和读取用户 ~/data 中的 Crypto 历史行情仓库。用于查找本地 OKX、Hyperliquid 的盘口、衍生品 ticker、结算资金费，核对标的和日期覆盖，或为研究、价差分析、回测选择数据源。
---

# Crypto 本地历史行情

本地数据根目录为 `~/data/market_dataset`，代码中用 `Path.home() / "data" / "market_dataset"`。这是用户整理的历史数据文件仓库，不是假定存在的数据库服务，也不是 NautilusTrader 原生 catalog。优先查本地现有数据，再判断是否需要补充来源。

## 目录与查找

```text
~/data/
├── market_dataset/
│   ├── README.md
│   ├── SUMMARY.json                 # 当前汇总
│   ├── VALIDATION.json              # 分组日期覆盖、缺日、校验范围
│   ├── PARQUET_USAGE.md             # 字段和时间语义
│   ├── MERGE_*.json                 # 增量合并记录
│   ├── originals/
│   │   ├── MANIFEST.json            # 原件清单，含来源和哈希
│   │   ├── README.md
│   │   └── {OKX,HYPERLIQUID}/{CXMT,UNITREE}/{原始类型}/{原始文件}
│   └── parquet/
│       ├── MANIFEST.json            # 转换产物清单
│       ├── SCHEMA.json             # 盘口和 ticker 类型定义
│       ├── README.md
│       └── {OKX,HYPERLIQUID}/{CXMT,UNITREE}/{类型}/YYYY-MM-DD.{parquet,json}
└── .merge_backups/                  # 合并时的元数据备份，不是行情输入
```

以上平台和标的是已核对的结构，后续使用时列出实际目录，勿把该列表当成永久全集。日文件按 UTC 日期命名。常规研究优先读取 `parquet/`；追溯来源或重建更深盘口时读取 `originals/`。

| 研究内容 | Parquet 类型 | 对应原始类型 |
|---|---|---|
| 买卖各五档盘口 | `book_snapshot_5` | OKX：`orderbook_400_original`；HL：`book_snapshot_5_original` |
| 指示资金费率、持仓量、标记/指数/最新价格 | `derivative_ticker` | `derivative_ticker` |
| 实际结算资金费 | `settled_funding` | `settled_funding` |

路径平台名为大写；数据列中 OKX 的 `exchange` 为 `okex-swap`，HL 为 `hyperliquid`。OKX 合约名形如 `CXMT-USDT-SWAP`、`UNITREE-USDT-SWAP`；HL 历史盘口/ticker 保留 `XYZ:CXMT`、`XYZ:UNITREE`，官方资金费/API 可用 `xyz:CXMT`。匹配时显式处理大小写及 `XYZ-`/`XYZ:` 形式，不通过文件夹名猜测原始字段值。

## 每次使用前核实

- 先读 `SUMMARY.json` 和 `VALIDATION.json`，再核实目标平台、标的、类型的实际日文件。旧 README 或示例里的总量、日期可能过时。
- `VALIDATION.json` 的 `groups` 含 `first_day`、`last_day`、`missing_dates`；分组名沿用原始类型，OKX 的 `orderbook_400_original` 对应 Parquet 的 `book_snapshot_5`。`passed` 不代表日期齐全、日内无缺口或两所同时可交易。按实际文件核对所需区间，缺日须在分析或回测中明确处理。
- `originals/MANIFEST.json` 是记录列表，其 `file` 相对 `originals/`，旧条目可能用反斜杠。`parquet/MANIFEST.json` 的 `files` 是映射，键也可能沿用原始类型名。
- 清单及日文件旁 `.json` 中的绝对路径可能来自旧 Windows 机器，属于来源记录，不应直接打开；通过当前根目录、平台、标的、类型、日期定位。旁车含 `rows`、`sha256`、`source_sha256`、`every_row_verified` 等追溯信息。读取校验报告的 `method`，区分本次复核与继承的逐行转换验证。
- 精确选择目标日文件，避免递归扫描所有 Parquet；`legacy_preservation/` 若存在，是历史中间产物，不用于正式回测。

## 字段与时间

- `book_snapshot_5` 共 25 列：`source_row`、`exchange`、`symbol`、`timestamp`、`local_timestamp`，以及 `asks[i].price/amount`、`bids[i].price/amount`（`i=0..4`）。这是 L2 价格档位聚合数据，不是 L3/MBO。
- `derivative_ticker` 在公共字段之外含 `funding_timestamp`、`funding_rate`、`predicted_funding_rate`、`open_interest`、`last_price`、`index_price`、`mark_price`；按实际非空字段使用。
- 公共时间列为 UTC `int64` 微秒。OKX 盘口原始时间只有毫秒精度，`local_timestamp=NULL`；扩成微秒不增加精度。其他供应商记录的 `local_timestamp` 是供应商接收时钟，不是本机时钟。
- 价格、数量、费率为 `decimal128(38,18)`；保留 NULL 语义，勿补零。数量沿用来源约定，接入交易引擎时仍需核对合约单位和精度。
- `source_row` 从 1 开始，CSV 不计表头；OKX 是跨归档成员的全局消息序号。保留来源顺序用于追溯，事件时间可能倒序、跨日。跨所 as-of 配对不得读取未来报价；根据可见时间、陈旧阈值与五档有限深度判断可交易性。
- `settled_funding` 用 `source_row`、`raw_json` 保留官方返回字段，先检查实际 schema，再解析。OKX 原始字段有 `fundingTime`、`fundingRate`、`realizedRate`，HL 有 `time`、`fundingRate`、`coin`；官方原始时间字段为毫秒，勿套用公共列的微秒单位。ticker 指示费率与实际结算费率分开处理，结算周期按记录核实。

## 小批读取示例

下面需要 Python 环境已安装 `pyarrow`。根据请求调整平台、标的和日期，选择必要列，逐日、分批处理，避免一次加载数月盘口。

```python
from pathlib import Path
import pyarrow.parquet as pq

root = Path.home() / "data" / "market_dataset"
path = root / "parquet" / "OKX" / "CXMT" / "book_snapshot_5" / "2026-10-28.parquet"
if not path.is_file():
    raise FileNotFoundError(path)
pf = pq.ParquetFile(path)
print(pf.schema_arrow, pf.metadata.num_rows)
columns = ["source_row", "timestamp", "local_timestamp", "asks[0].price", "bids[0].price"]
for batch in pf.iter_batches(batch_size=65536, columns=columns):
    print(batch.slice(0, 1).to_pylist())
    # 在这里消费当前批次；不要把所有批次累积到列表。
```

## 原始归档的特殊格式

- QuantData/Tardis 格式 `.csv.xz` 实际为 **Zstandard**，使用 `zstandard.ZstdDecompressor().stream_reader()` 配合 `csv.DictReader`，不要用 `lzma`。HL 供应商曾标称 25 档，整理后的实际来源只有买卖各 5 档。
- OKX `.tar.gz` 内 `.data` 是 JSON 行 `snapshot` + `update`，不是每行独立完整快照。按原始消息顺序重建：snapshot 重置、update 更新、数量 0 删除；每个成员须从快照开始。不要先按事件时间重排增量。重建原始 400 档需用该归档，五档 Parquet 无法还原更深档位。
- 来源为 OKX 官方归档、QuantData 提供的 HL 盘口及两所 ticker、两所官方公共 API 的结算资金费。原件只读使用，部分历史整理使用过硬链接，要修改时先另行复制。将分析产物放在独立输出目录。
