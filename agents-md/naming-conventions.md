# 命名规范

## 核心原则

- **一个概念，一个名称。** 命名前先查现有业务模型、接口和状态定义。同一实体、动作或状态在代码、测试和文档中使用同一术语。例如，普通订单统一用 `Order`，`PurchaseOrder` 用于确实存在的采购订单实体。等待处理的状态若已定义为 `pending`，所有引用都沿用 `pending`。
- **名称要体现对象、动作或条件。** 类名用名词说明实体或职责，方法名用「动词 + 宾语」说明动作，布尔名读起来应是一个能回答「是」或「否」的问题。
- **使用完整词。** 缩写限于通用技术术语、标准单位或已明确定义的领域术语，例如 `ID`、`URL`、`ms`。其余使用完整词，例如 `customer`、`quantity`、`address`。

## 常见元素

| 元素 | 约定 | 正例 | 反例 |
|---|---|---|---|
| 变量、参数、字段 | 用名词或名词短语写明存的是什么。集合用复数。存在单位歧义时，在名称中标明单位。大小写遵循语言约定。 | `customerId`、`pendingOrders`、`timeoutMs` | `data`、`list`、`timeout`（单位不明时） |
| 函数、方法 | 用「动词 + 宾语」表达动作和对象，遵循语言约定。 | `calculateOrderTotal`、`cancelOrder` | `calc`、`doWork` |
| 布尔值、判断函数 | 用 `is`、`has`、`can`、`should` 等前缀表达状态、存在性、能力或执行条件。按语言约定写作 `camelCase` 或 `snake_case`。 | `isActive`、`hasPendingOrders`、`canCancelOrder` | `flag`、`status`、`check` |
| 常量、配置项 | 使用 `UPPER_SNAKE_CASE`。写明配置约束的对象、含义及必要的单位。 | `MAX_RETRY_COUNT`、`REQUEST_TIMEOUT_MS` | `MAX`、`TIMEOUT`（对象和单位不明时） |
| 类、接口、组件 | 遵循语言或框架的大小写约定，例如 `PascalCase`。类名体现实体或职责，接口名体现提供的能力，组件名体现界面用途。同类元素采用统一的前缀或后缀。 | `Order`、`OrderRepository`、`OrderSummaryPanel` | `OrderHelper`（职责不明时）、`Component2` |

提交前检查新增或改名的标识符。读到名称时，应能判断它代表什么数据、执行什么动作，或表达什么条件。
