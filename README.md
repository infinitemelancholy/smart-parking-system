# 智能停车场管理系统 (Smart Parking System)

EE3206 小组作业。一个基于 Java 21 的控制台停车场管理系统，采用分层架构，实现了车辆入场/出场、车位分配、多种计费策略、数据持久化与异常处理。

---

## 目录

- [快速开始](#快速开始)
- [项目结构](#项目结构)
- [类图](#类图)
- [OOD 设计说明](#ood-设计说明)
- [对象模型详解（A 部分）](#对象模型详解a-部分)
- [业务服务与计费策略（B 部分）](#业务服务与计费策略b-部分)
- [持久化与控制台界面（C 部分）](#持久化与控制台界面c-部分)
- [异常处理](#异常处理)
- [三人分工](#三人分工)
- [演示步骤](#演示步骤)
- [测试结果](#测试结果)

---

## 快速开始

### 环境要求

| 项目 | 版本 |
|---|---|
| JDK | 21 或以上 |
| Maven | 3.8 或以上 |

### 编译

```bash
mvn clean package
```

### 运行

```bash
# 方式一（推荐）：Maven exec
mvn exec:java -Dexec.mainClass=parking.Main

# 方式二：java -cp
mvn clean package
java -cp target/classes parking.Main

# 方式三：java -jar
mvn clean package
java -jar target/parking-system-1.0-SNAPSHOT.jar
```

程序默认把数据写入工作目录下的 `data/`。也可以传入自定义目录：

```bash
java -cp target/classes parking.Main ./mydata
```

### 运行测试

```bash
mvn test
```

---

## 项目结构

```text
smart-parking-system/
├── pom.xml
├── README.md
├── docs/
│   ├── OOD.md                  ← OOD 设计说明（继承/多态/接口/策略/异常）
│   ├── class-diagram.md        ← 类图（Mermaid）
│   ├── model-design.md         ← A：对象模型一页说明
│   └── demo-script.md          ← 演示步骤与预期输出
├── demo.ps1                    ← 一键演示脚本（自动跑完整流程）
├── data/                       ← 运行时自动生成
│   ├── spots.txt
│   ├── active_tickets.txt
│   └── records.txt
└── src/
    ├── main/java/parking/
    │   ├── Main.java                    ← C：程序入口与依赖组装
    │   ├── model/                       ← A：领域模型
    │   │   ├── Vehicle.java             抽象类
    │   │   ├── Car.java  Motorcycle.java  Truck.java  ElectricCar.java
    │   │   ├── ParkingSpot.java         抽象类
    │   │   ├── CompactSpot.java  LargeSpot.java  EvSpot.java
    │   │   ├── Ticket.java  ParkingRecord.java
    │   │   └── VehicleType.java  SpotType.java  TicketStatus.java  FeeType.java
    │   ├── policy/                      ← B：计费与分配策略
    │   │   ├── FeeStrategy.java  HourlyFeeStrategy.java
    │   │   ├── DailyFeeStrategy.java  MemberFeeStrategy.java
    │   │   ├── FeeStrategyFactory.java
    │   │   ├── SpotAllocationPolicy.java  FirstFit / PreferredSpotAllocationPolicy.java
    │   ├── service/                     ← B：业务服务
    │   │   ├── ParkingLotService.java
    │   │   └── PaymentService.java      支付接口
    │   ├── repository/                  ← C：持久化
    │   │   ├── ParkingRepository.java   仓库接口
    │   │   └── FileParkingRepository.java
    │   ├── ui/                          ← C：控制台界面
    │   │   ├── ConsoleUI.java
    │   │   ├── InputValidator.java
    │   │   └── ConsolePaymentService.java
    │   ├── util/
    │   │   └── DateTimeUtil.java
    │   └── exception/                   ← A/B/C 各自的异常
    │       ├── SpotOccupiedException.java        (A)
    │       ├── SpotTypeMismatchException.java    (A)
    │       ├── NoAvailableSpotException.java     (B)
    │       ├── VehicleAlreadyParkedException.java (B)
    │       ├── VehicleNotParkedException.java    (B)
    │       ├── PaymentFailedException.java       (B)
    │       ├── RepositoryException.java          (C)
    │       └── InvalidInputException.java        (C)
    └── test/java/parking/
        ├── model/ModelTest.java                         (A)
        ├── service/ParkingLotServiceTest.java           (B)
        ├── repository/FileParkingRepositoryTest.java    (C)
        ├── ui/InputValidatorTest.java                   (C)
        └── integration/ParkingFlowIntegrationTest.java  (C)
```

### 分层依赖方向

```text
        Main (组装)
           │
      ┌────┴─────┐
      ▼          ▼
   ui/ConsoleUI  service/ParkingLotService
      │          │        │
      │          ▼        ▼
      │      policy/   repository/
      │          │        │
      └──────────┴────────┴──► model/ + exception/
```

依赖严格单向：**上层依赖下层，下层不依赖上层**。`model` 不依赖任何其他包，`policy`/`service` 只依赖 `model`、`exception` 和接口，`ui` 依赖 `service` 与 `model`。

---

## 类图

完整类图见 [docs/class-diagram.md](docs/class-diagram.md)。下面是核心结构：

```text
                    ┌──────────────────┐
                    │  Vehicle (抽象)   │
                    │ -plateNumber     │
                    │ -type            │
                    │ +canParkIn()     │◄──── 多态核心
                    └────────┬─────────┘
             ┌───────────┬───┴────┬─────────────┐
             ▼           ▼        ▼             ▼
          Car      Motorcycle   Truck     ElectricCar

                    ┌──────────────────┐
                    │ ParkingSpot(抽象) │
                    │ -spotId          │
                    │ -type            │
                    │ -currentVehicle  │
                    │ +canPark()       │
                    │ +park()  +release│
                    └────────┬─────────┘
             ┌───────────┬───┴──────┐
             ▼           ▼          ▼
        CompactSpot  LargeSpot    EvSpot

   Vehicle.canParkIn(spot)  ◄──►  ParkingSpot.canPark(vehicle)
              双向多态协作，服务层不写任何车型判断
```

---

## OOD 设计说明

详见 [docs/OOD.md](docs/OOD.md)。要点如下。

### 1. 继承（Inheritance）

`Vehicle` 和 `ParkingSpot` 是两个抽象基类，各自派生出具体子类：

- `Vehicle` → `Car`、`Motorcycle`、`Truck`、`ElectricCar`
- `ParkingSpot` → `CompactSpot`、`LargeSpot`、`EvSpot`

基类封装了所有共同字段与不变式，子类只负责表达"自己能停哪类车位"这一差异。

### 2. 多态（Polymorphism）

**车位匹配完全通过多态完成，服务层没有任何 `if (vehicle instanceof Car)` 这类判断。**

```java
// ParkingSpot —— 车位问车辆：你能停我吗？
public boolean canPark(Vehicle vehicle) {
    return vehicle != null && vehicle.canParkIn(this);
}

// Car —— 车辆自己决定
@Override
public boolean canParkIn(ParkingSpot spot) {
    return spot.getType() == SpotType.COMPACT;
}
```

分配车位时代码只写：

```java
spot.canPark(vehicle)   // 不知道、也不需要知道具体是什么车型
```

`PreferredSpotAllocationPolicy` 额外读一次 `vehicle.getPreferredSpotType()`（同样是多态调用），两层都**没有任何 `instanceof` 或 `switch` 车型判断**。

新增一个车型（例如公交车）只需新增一个 `Vehicle` 子类，**不需要修改任何已有代码**——这正是开闭原则（OCP）的体现。

### 3. 接口与依赖倒置（DIP）

| 接口 | 定义者 | 实现者 | 作用 |
|---|---|---|---|
| `FeeStrategy` | B | `HourlyFeeStrategy` / `DailyFeeStrategy` / `MemberFeeStrategy` | 计费可替换 |
| `SpotAllocationPolicy` | B | `FirstFitSpotAllocationPolicy`、`PreferredSpotAllocationPolicy` | 分配算法可替换 |
| `PaymentService` | B | `ConsolePaymentService` | 服务层不依赖控制台 |
| `ParkingRepository` | C | `FileParkingRepository` | 服务层不依赖文件系统 |

`ParkingLotService` 的构造器只接收接口类型，不接收任何具体实现。所以：

- B 写测试时用内存假仓库 `FakeRepository`，**完全不依赖 C 的文件实现**；
- `PaymentService` 让服务层不碰 `Scanner`，测试时传入 lambda `amount -> true` 即可。

### 4. 策略模式（Strategy）

计费与车位分配都是典型的策略模式：

```text
ParkingLotService ──┬──► FeeStrategyFactory ──► FeeStrategy ──┬──► HourlyFeeStrategy
                    │                                        ├──► DailyFeeStrategy
                    │                                        └──► MemberFeeStrategy
                    └──► SpotAllocationPolicy ──────────────► PreferredSpotAllocationPolicy
```

上下文（`ParkingLotService`）在运行时通过工厂选择具体策略，策略之间互不感知。

### 5. 计费规则

| 策略 | 规则 | 实测 |
|---|---|---|
| `HourlyFeeStrategy` | 5.0 / 小时，**不足一小时按一小时** | 61 分钟 → 2 小时 → 10.00 |
| `DailyFeeStrategy` | 30.0 / 天，**不足一天按一天** | 25 小时 → 2 天 → 60.00 |
| `MemberFeeStrategy` | 月卡会员，出场费用恒为 0 | 100 小时 → 0.00 |

### 6. 单一职责与信息专家

每个类只做一件事：

- `Vehicle` / `ParkingSpot` 只管自身状态与匹配规则；
- `ParkingLotService` 只管编排业务流程，不写计费公式、不写文件 IO；
- `FileParkingRepository` 只管读写磁盘；
- `ConsoleUI` 只管输入输出与异常提示。

数据由最了解它的对象负责 —— 例如"车辆能否停某车位"由 `Vehicle` 回答，而不是由服务层判断。

---

## 对象模型详解（A 部分）

完整版见 [docs/model-design.md](docs/model-design.md)。

### 继承关系

```text
Vehicle (abstract)                ParkingSpot (abstract)
 ├── Car                            ├── CompactSpot
 ├── Motorcycle                     ├── LargeSpot
 ├── Truck                          └── EvSpot
 └── ElectricCar
```

**多态体现在哪里：** `Vehicle` 声明抽象方法 `canParkIn(ParkingSpot)`，四个子类各自实现；`ParkingSpot.park()` 调用该方法而不是判断车型，因此"谁能停哪里"的规则分散在各自的子类中，新增车型无需改动服务层。

### 车位匹配规则

| 车辆类型 | 可停车位类型 | 偏好类型 |
|---|---|---|
| `Car`（小汽车） | `COMPACT` | `COMPACT` |
| `Motorcycle`（摩托车） | `COMPACT` | `COMPACT` |
| `Truck`（卡车） | `LARGE` | `LARGE` |
| `ElectricCar`（电动车） | `EV`、`COMPACT` | `EV` |

**选位算法（`PreferredSpotAllocationPolicy`，`Main` 默认装配）：**

1. **偏好趟**：第一个"可用、类型 = 偏好类型、且 `canPark()` 为真"的车位；
2. **回退趟**：偏好趟找不到时，退回第一个"可用且 `canPark()` 为真"的车位。

因此电动车会拿到充电车位 E01，而不是排在前面、同样可停的 C02；充电位满时它仍能停普通位，不会被拒之门外。偏好趟同样经过 `canPark()` 校验，所以**偏好不会突破兼容规则**——卡车偏好 `LARGE`，但绝不会因此进入普通位。

`FirstFitSpotAllocationPolicy` 保留了"只取第一个可用车位"的纯贪心行为（电动车在这种情况下会拿到 C02），`Main` 里换一行即可切回。两者都满足任务书"第一个可用车位"的硬性要求。

### 核心不变式

| 类 | 不变式 |
|---|---|
| `Vehicle` | 车牌号不能为 `null` 或全空白；同车牌即视为相等（`equals` / `hashCode` 按车牌实现） |
| `ParkingSpot` | 已占用时再 `park()` 抛 `SpotOccupiedException`；类型不匹配抛 `SpotTypeMismatchException` |
| `Ticket` | 构造时状态为 `ACTIVE`；`close()` 后状态变为 `CLOSED` 并记录出场时间 |

---

## 业务服务与计费策略（B 部分）

### `ParkingLotService` 的七个方法

| 方法 | 说明 | 抛出异常 |
|---|---|---|
| `parkVehicle(Vehicle)` | 入场：查重 → 分配车位 → 建票 → 落库 | `VehicleAlreadyParkedException`、`NoAvailableSpotException` |
| `exitVehicle(String, FeeType, LocalDateTime)` | 出场：查票 → 计费 → 支付 → 关票 → 释放车位 → 生成记录 | `VehicleNotParkedException`、`PaymentFailedException` |
| `getAvailableSpots()` | 查询空车位 | — |
| `getActiveTickets()` | 查询当前在场车辆 | — |
| `getRecords()` | 查询全部停车记录 | — |
| `getTotalRevenue()` | 统计总收入 | — |
| `findActiveTicket(String)` | 按车牌查在场票据 | — |

### 入场流程

```text
parkVehicle(vehicle)
  ├─ 1. repository.findActiveTicketByPlate() 已存在 → VehicleAlreadyParkedException
  ├─ 2. allocationPolicy.allocate(vehicle, spots) 找不到 → NoAvailableSpotException
  ├─ 3. spot.park(vehicle)
  ├─ 4. new Ticket(id, vehicle, spot, now)
  ├─ 5. repository.saveActiveTicket(ticket)
  └─ 6. repository.saveSpots(spots)
```

### 出场流程

```text
exitVehicle(plate, feeType, exitTime)
  ├─ 1. findActiveTicketByPlate() 不存在 → VehicleNotParkedException
  ├─ 2. feeStrategyFactory.getStrategy(feeType).calculateFee(ticket, exitTime)
  ├─ 3. paymentService.pay(fee) 返回 false → PaymentFailedException（车位保留）
  ├─ 4. ticket.close(exitTime)
  ├─ 5. 释放车位（见下方说明）
  ├─ 6. new ParkingRecord(...)
  ├─ 7. repository.saveRecord(record)
  ├─ 8. repository.removeActiveTicket(plate)
  └─ 9. repository.saveSpots(spots)
```

> **注意（已修复的缺陷）**：`repository.findActiveTicketByPlate()` 会从磁盘**重新解析**出一个 `Ticket`，它携带的 `ParkingSpot` 是新对象，与 `ParkingLotService.spots` 里的不是同一个实例。若直接 `ticket.getSpot().release()`，内存中真正被管理的车位仍标记为占用，并会被 `saveSpots()` 写回磁盘，造成车位永久泄漏。
>
> 修复方式是：按 `spotId` 从 `spots` 列表中取出被管理的那一个实例再释放。这个缺陷由 C 的集成测试捕获（`ParkingFlowIntegrationTest`），已修复并回归通过。

### 支付失败的处理

支付发生在关票和释放车位**之前**，因此支付失败时：

- 票据仍为 `ACTIVE`
- 车位仍被占用
- 不产生停车记录

用户可以直接重试出场，不会丢数据。

---

## 持久化与控制台界面（C 部分）

### 数据文件格式

三个文件都是 UTF-8、英文逗号分隔、一行一条记录。文件不存在时自动创建，父目录不存在时自动创建。

**`data/spots.txt`** — 车位状态

```text
车位编号,车位类型,是否占用(1/0),当前车牌,当前车型
C01,COMPACT,0,,
C01,COMPACT,1,HK1234,CAR
L01,LARGE,0,,
E01,EV,0,,
```

**`data/active_tickets.txt`** — 在场票据

```text
票据编号,车牌,车型,车位编号,车位类型,入场时间
66fc86d4,HK1234,CAR,C01,COMPACT,2026-12-02T20:13:11.2229567
```

**`data/records.txt`** — 停车记录（只追加）

```text
票据编号,车牌,车位编号,入场时间,出场时间,费用,计费类型
66fc86d4,HK1234,C01,2026-12-02T20:13:11.2229567,2026-12-02T23:13:00,15.0,HOURLY
```

时间使用 `ISO_LOCAL_DATE_TIME` 存储（无歧义、可排序），界面展示时再转成 `yyyy-MM-dd HH:mm`。

### 写入安全性

`writeLines()` 采用**临时文件 + 原子替换**：

```java
Files.write(tempFile, lines, ...);
try {
    Files.move(tempFile, file, REPLACE_EXISTING, ATOMIC_MOVE);
} catch (AtomicMoveNotSupportedException e) {
    Files.move(tempFile, file, REPLACE_EXISTING);   // 降级
}
```

这样即使写入过程中程序崩溃，原文件也不会被截断成半截内容。

### 数据恢复

`loadSpots()` 不只是读字段，而是**重建对象图**：根据类型创建对应子类（`CompactSpot` / `LargeSpot` / `EvSpot`），若标记为占用则重建车辆对象并调用 `park()` 还原占用状态。`parseTicket()` 同理。读取过程中任何格式错误都会被包装成 `RepositoryException`，不会把原始异常泄漏给界面。

### 控制台菜单

```text
===== Smart Parking System =====
1. Show available spots
2. Park a vehicle
3. Exit a vehicle
4. Show parked vehicles
5. Show parking records
6. Show total revenue
7. Quit
```

### 默认车位

首次运行时 `Main` 自动创建 14 个车位：

| 类型 | 数量 | 编号 |
|---|---|---|
| `COMPACT` | 8 | C01–C08 |
| `LARGE` | 2 | L01–L02 |
| `EV` | 4 | E01–E04 |

---

## 异常处理

全部自定义异常继承 `RuntimeException`，统一放在 `parking.exception` 包。

| 异常 | 负责 | 何时抛出 | 捕获位置 |
|---|---|---|---|
| `SpotOccupiedException` | A | 车位已占用还停车 | `ConsoleUI` |
| `SpotTypeMismatchException` | A | 车型与车位类型不匹配 | `ConsoleUI` |
| `NoAvailableSpotException` | B | 没有可用车位 | `ConsoleUI` |
| `VehicleAlreadyParkedException` | B | 同一车牌重复入场 | `ConsoleUI` |
| `VehicleNotParkedException` | B | 未入场车辆出场 | `ConsoleUI` |
| `PaymentFailedException` | B | 支付失败 | `ConsoleUI` |
| `RepositoryException` | C | 文件读写失败或格式损坏 | `ConsoleUI` |
| `InvalidInputException` | C | 用户输入非法 | `ConsoleUI` |

**唯一捕获点**是 `ConsoleUI.start()`。它按层次捕获，保证程序**永远不会因异常崩溃**：

```java
try {
    ...
} catch (InvalidInputException e) {
    System.out.println("[Input error] " + e.getMessage());
} catch (RepositoryException e) {
    System.out.println("[Storage error] " + e.getMessage());
} catch (RuntimeException e) {          // 覆盖全部业务异常
    System.out.println("[Error] " + messageOf(e));
} catch (Exception e) {
    System.out.println("[System error] " + e.getMessage());
}
```

实测：输入非法菜单、空车牌、重复入场、未入场出场，程序均打印友好提示并返回菜单，不崩溃。

---

## 三人分工

| 成员 | GitHub | 负责内容 |
|---|---|---|
| **DONG YIFEI** | [@3314621344](https://github.com/3314621344) | **领域模型与车位匹配**：`Vehicle` 及 4 个子类、`ParkingSpot` 及 3 个子类、`Ticket`、`ParkingRecord`、4 个枚举、2 个模型异常、模型层单元测试 |
| **Wendong YANG** | [@PeterYang-hub](https://github.com/PeterYang-hub) | **业务服务与计费策略**：`FeeStrategy` 及 3 个实现、`FeeStrategyFactory`、`SpotAllocationPolicy` 及两个实现、`ParkingLotService`、`PaymentService`、4 个业务异常、服务层与策略层单元测试 |
| **Haoyu JIANG** | [@infinitemelancholy](https://github.com/infinitemelancholy) | **持久化、控制台界面与集成**：`ParkingRepository` 及文件实现、`RepositoryException`、`InvalidInputException`、`InputValidator`、`ConsoleUI`、`ConsolePaymentService`、`Main`、集成测试、README 与文档 |

### 代码归属

| 包 | 负责人 |
|---|---|
| `parking.model` | A |
| `parking.policy`、`parking.service` | B |
| `parking.repository`、`parking.ui`、`parking.util`、`parking.Main` | C |

异常按抛出者归属：A 两个、B 四个、C 两个。

### 集成过程

三人各自在 `A` / `B` / `C` 分支上开发，契约（枚举值、方法名、参数、返回值、异常名）第一天冻结。集成时合并到 `main`：

- 模型包在三条分支上**逐字节相同**，说明契约执行到位；
- 唯一冲突是 `ParkingRepository` 的 add/add（B 需要 `findAllActiveTickets()`，C 写成 `default` 方法返回空列表），已统一为抽象方法并由 `FileParkingRepository` 实现；
- 集成后跑出 2 个失败测试，定位为服务层车位释放的对象身份缺陷，已修复；
- 集成后又补了 `PreferredSpotAllocationPolicy`，让模型层早已提供的 `getPreferredSpotType()` 真正参与选位（见 [docs/OOD.md](docs/OOD.md) 5.3）。

---

## 演示步骤

完整演示脚本见 [docs/demo-script.md](docs/demo-script.md)，也可以直接运行：

```powershell
.\demo.ps1
```

该脚本会自动依次完成：查询空位 → 三种车型入场 → 查询在场 → 逐台出场（含计费）→ 查询记录 → 查询总收入 → 重启验证数据恢复，并把每一步的真实输出打印出来。

### 手工演示流程

| 步骤 | 操作 | 预期结果 |
|---|---|---|
| 1 | 选 `1` 查空车位 | 显示 14 个空车位（C01–C08、L01–L02、E01–E04） |
| 2 | 选 `2`，车型 `1`（小汽车），车牌 `HK1234` | `Parked: spot C01` |
| 3 | 选 `2`，车型 `3`（卡车），车牌 `HK8888` | 分到 `L01`（卡车只能停大型车位） |
| 4 | 选 `2`，车型 `4`（电动车），车牌 `HK7777` | 分到 `E01`（偏好充电车位，优先级高于"第一个可用"） |
| 5 | 选 `4` 查在场车辆 | 列出 3 台车 |
| 6 | 选 `3`，车牌 `HK1234`，计费 `1`（小时），出场时间填 `2026-12-02 23:13` | 应付 15.00 HKD（3 小时 × 5.0） |
| 7 | 支付输入 `y` | 出场成功，显示票据、车位、费用 |
| 8 | 选 `5` 查停车记录 | 记录数 1，费用 15.00 HKD |
| 9 | 选 `6` 查总收入 | `Total revenue: 15.00 HKD` |
| 10 | 选 `7` 退出，然后**重新运行程序** | 剩余 2 台车仍在场，车位状态与记录均恢复 |

### 异常演示

| 输入 | 预期提示 |
|---|---|
| 菜单输入 `abc` 或 `9` | `[Input error] Invalid input: please enter a number between 1 and 7.` |
| 车牌输入空 | `[Input error] Plate number cannot be empty.` |
| 重复入同一车牌 | `[Error] Vehicle HK1234 is already parked` |
| 出场一个没入场的车牌 | `[Error] Vehicle XXX is not parked` |

---

## 测试结果

```bash
mvn test
```

```text
[INFO] Running parking.integration.ParkingFlowIntegrationTest
[INFO] Tests run: 7, Failures: 0, Errors: 0, Skipped: 0
[INFO] Running parking.model.ModelTest
[INFO] Tests run: 9, Failures: 0, Errors: 0, Skipped: 0
[INFO] Running parking.policy.PreferredSpotAllocationPolicyTest
[INFO] Tests run: 9, Failures: 0, Errors: 0, Skipped: 0
[INFO] Running parking.repository.FileParkingRepositoryTest
[INFO] Tests run: 10, Failures: 0, Errors: 0, Skipped: 0
[INFO] Running parking.service.ParkingLotServiceTest
[INFO] Tests run: 9, Failures: 0, Errors: 0, Skipped: 0
[INFO] Running parking.ui.InputValidatorTest
[INFO] Tests run: 12, Failures: 0, Errors: 0, Skipped: 0
[INFO]
[INFO] Tests run: 56, Failures: 0, Errors: 0, Skipped: 0
[INFO] BUILD SUCCESS
```

| 测试类 | 数量 | 覆盖内容 |
|---|---|---|
| `model.ModelTest` (A) | 9 | 小汽车停普通位、卡车停普通位失败、电动车停充电位、小汽车停充电位失败、已占用再停车抛异常、释放后恢复可用、票据关闭状态、重复车牌相等、空车牌拒绝 |
| `policy.PreferredSpotAllocationPolicyTest` (B) | 9 | 电动车优先充电位、小汽车取普通位、卡车跳普通位取大型位、摩托车取普通位、充电位满时回退普通位、偏好不越过兼容规则、跳过已占用的偏好位、无位可停抛异常、释放后偏好位可再次命中 |
| `service.ParkingLotServiceTest` (B) | 9 | 正常入场分配、重复入场抛异常、车位满抛异常、未入场出场抛异常、小时计费进位、日租跨天、会员为 0、支付失败抛异常、出场后状态全量更新 |
| `repository.FileParkingRepositoryTest` (C) | 10 | 启动建文件、票据存取、同车牌覆盖、删除票据、记录存取、车位状态还原、损坏文件抛异常、缺失文件重建 |
| `ui.InputValidatorTest` (C) | 12 | 车牌非空/长度/空格、菜单数字范围、日期格式、车型与计费类型选项 |
| `integration.ParkingFlowIntegrationTest` (C) | 7 | 入场→查空位→出场→记录增加→收入增加、重复车牌、车位满、未知车辆出场、支付失败保留车位、重启恢复车位与记录、重启恢复在场票据 |

**56 个测试全部通过。**
