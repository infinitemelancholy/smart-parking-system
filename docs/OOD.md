# OOD 设计说明

本项目是 EE3206 小组作业：一个控制台停车场管理系统。本文说明设计中的**继承、多态、接口、策略模式、异常处理**五个面向对象要点。

---

## 1. 分层架构

系统分为五层，依赖严格单向向下，**没有反向或跨层依赖**：

| 层 | 包 | 职责 | 负责人 |
|---|---|---|---|
| 领域模型 | `parking.model` | 车辆、车位、票据、记录的状态与规则 | A |
| 策略 | `parking.policy` | 计费策略、车位分配策略 | B |
| 业务服务 | `parking.service` | 编排入场/出场流程 | B |
| 持久化 | `parking.repository` | 数据落盘与恢复 | C |
| 表现 | `parking.ui`、`parking.Main` | 输入输出、依赖组装 | C |

```text
Main ──► ConsoleUI ──► ParkingLotService ──┬──► FeeStrategyFactory / SpotAllocationPolicy
                                            ├──► ParkingRepository（接口）
                                            └──► PaymentService（接口）
                                                     ▲
                          FileParkingRepository ─────┘
                          ConsolePaymentService ─────┘
```

关键点：**`ParkingLotService` 只认识接口，不认识实现**。它不知道数据存在文件里还是内存里，也不知道支付是控制台问 y/n 还是别的渠道。这让 B 可以在完全不碰 C 的代码的前提下写测试。

---

## 2. 继承

### 车辆继承体系

```java
public abstract class Vehicle {
    private final String plateNumber;
    private final VehicleType type;

    protected Vehicle(String plateNumber, VehicleType type) {
        if (plateNumber == null || plateNumber.isBlank()) {
            throw new IllegalArgumentException("车牌号不能为空");
        }
        this.plateNumber = plateNumber;
        this.type = type;
    }

    public String getPlateNumber() { return plateNumber; }
    public VehicleType getType()  { return type; }

    public abstract boolean canParkIn(ParkingSpot spot);   // 多态核心
    public abstract SpotType getPreferredSpotType();

    @Override public boolean equals(Object o) {            // 按车牌判等
        if (this == o) return true;
        if (!(o instanceof Vehicle other)) return false;
        return plateNumber.equals(other.plateNumber);
    }
    @Override public int hashCode() { return plateNumber.hashCode(); }
}
```

四个子类各自只声明自己的匹配规则，构造器统一只接收车牌：

```java
public class Truck extends Vehicle {
    public Truck(String plateNumber) { super(plateNumber, VehicleType.TRUCK); }

    @Override
    public boolean canParkIn(ParkingSpot spot) {
        return spot.getType() == SpotType.LARGE;
    }
    @Override
    public SpotType getPreferredSpotType() { return SpotType.LARGE; }
}
```

这样做的收益：

- **字段私有**：车牌和车型是 `private final`，外部只能通过 getter 访问，无法绕过构造器的不变式。
- **规则内聚**：新增车型只需要新增一个子类，规则写在它自己身上，不散落在服务层。
- **判等语义**：`equals`/`hashCode` 按车牌实现，使"同一车牌即同一车辆"这一领域语义在类型层面成立，也为服务层的重复入场检查提供了基础。

### 车位继承体系

```java
public abstract class ParkingSpot {
    private final String spotId;
    private final SpotType type;
    private Vehicle currentVehicle;                         // 唯一可变状态

    public boolean isOccupied()  { return currentVehicle != null; }
    public boolean isAvailable() { return !isOccupied(); }
    public Vehicle getCurrentVehicle() { return currentVehicle; }

    public boolean canPark(Vehicle vehicle) {
        return vehicle != null && vehicle.canParkIn(this);  // 委托给车辆
    }

    public void park(Vehicle vehicle) {
        if (isOccupied()) {
            throw new SpotOccupiedException("车位 " + spotId + " 已被占用");
        }
        if (!canPark(vehicle)) {
            throw new SpotTypeMismatchException(
                "车辆 " + vehicle.getPlateNumber() + " 不能停 " + type + " 车位 " + spotId);
        }
        this.currentVehicle = vehicle;
    }

    public void release() { this.currentVehicle = null; }
}
```

三个子类（`CompactSpot`、`LargeSpot`、`EvSpot`）只通过构造器固定自己的 `SpotType`，因为**匹配规则由车辆侧的多态提供**，车位无需重复实现。

---

## 3. 多态

多态在系统里有两条协作链。

### 3.1 车位匹配：双向委托

```text
ParkingSpot.canPark(vehicle)
        └──► vehicle.canParkIn(spot)      // 动态分派到具体子类
                └──► 返回该车型自己的判断
```

`ParkingSpot.canPark()` 不知道也不关心传入的是什么车型。调用 `vehicle.canParkIn(this)` 时，JVM 在运行时根据 `vehicle` 的实际类型分派到 `Car`、`Truck`、`ElectricCar` 或 `Motorcycle` 的实现。

**服务层因此没有任何车型判断。** 最简策略 `FirstFitSpotAllocationPolicy` 的全部逻辑是：

```java
return spots.stream()
        .filter(ParkingSpot::isAvailable)
        .filter(spot -> spot.canPark(vehicle))     // ← 多态发生在这里
        .findFirst()
        .orElseThrow(() -> new NoAvailableSpotException(...));
```

实际装配的 `PreferredSpotAllocationPolicy` 在此之上多了一趟偏好筛选（见 5.3），但**同样没有任何车型判断**——它只读 `vehicle.getPreferredSpotType()` 这个多态返回值。

新增车型只需新增一个 `Vehicle` 子类，本方法与整个服务层**一行都不用改**。这是开闭原则的体现。

### 3.2 计费：运行时分派

`ParkingLotService.exitVehicle()` 拿到的是 `FeeStrategy` 接口引用：

```java
FeeStrategy strategy = feeStrategyFactory.getStrategy(feeType);   // 运行时选实现
double fee = strategy.calculateFee(ticket, exitTime);             // 运行时决定算法
```

同一个 `calculateFee` 调用，根据 `feeType` 分派到三种完全不同的算法。

### 3.3 持久化恢复也依赖多态

`FileParkingRepository.loadSpots()` 根据文件里的类型名创建不同子类：

```java
private ParkingSpot createSpot(String spotId, SpotType type) {
    switch (type) {
        case COMPACT: return new CompactSpot(spotId);
        case LARGE:   return new LargeSpot(spotId);
        case EV:      return new EvSpot(spotId);
    }
}
```

之后代码一律以 `ParkingSpot` 抽象类型操作它们，无需再关心具体是哪个子类。

---

## 4. 接口与依赖倒置

系统定义了四个接口，四个都是"调用方定义、实现方提供"的倒置结构：

| 接口 | 定义者 | 实现类 | 解耦了什么 |
|---|---|---|---|
| `FeeStrategy` | B | `HourlyFeeStrategy`、`DailyFeeStrategy`、`MemberFeeStrategy` | 计费算法 |
| `SpotAllocationPolicy` | B | `PreferredSpotAllocationPolicy`、`FirstFitSpotAllocationPolicy` | 车位分配算法 |
| `PaymentService` | B | `ConsolePaymentService` | 支付渠道（服务层不碰 `Scanner`） |
| `ParkingRepository` | C | `FileParkingRepository` | 存储介质（服务层不碰 `java.nio.file`） |

依赖倒置的实际效果：

- **并行开发**：B 用内存假仓库 `FakeRepository` 写服务层测试，C 的文件实现没写也照样能跑。
- **测试友好**：`PaymentService` 只声明 `boolean pay(double)`，测试里传 `amount -> true` 或 `amount -> false` 就能覆盖支付成功和失败两条分支。
- **可扩展**：把文件仓库换成数据库实现，`ParkingLotService` 与 `ConsoleUI` 无需修改。

`ParkingLotService` 的构造器签名直接体现了这一点 —— 五个参数里三个是接口：

```java
public ParkingLotService(ParkingRepository repository,        // 接口
                         SpotAllocationPolicy allocationPolicy, // 接口
                         FeeStrategyFactory feeStrategyFactory,
                         List<ParkingSpot> spots,
                         PaymentService paymentService) {      // 接口
```

---

## 5. 策略模式

### 5.1 计费策略

```text
        «interface»
        FeeStrategy
        +calculateFee(Ticket, LocalDateTime): double
             ▲                    ▲                    ▲
             │                    │                    │
   HourlyFeeStrategy      DailyFeeStrategy      MemberFeeStrategy
```

| 实现 | 规则 | 代码要点 |
|---|---|---|
| `HourlyFeeStrategy` | 5.0 / 小时，不足一小时按一小时 | `long hours = (minutes + 59) / 60;` |
| `DailyFeeStrategy` | 30.0 / 天，不足一天按一天 | `long days = (minutes + 1439) / 1440;` |
| `MemberFeeStrategy` | 月卡会员费用恒为 0 | `return 0.0;` |

向上取整用整数运算 `(n + unit - 1) / unit` 实现，避免浮点误差和 `Math.ceil` 的额外转换。

### 5.2 工厂

```java
public class FeeStrategyFactory {
    public FeeStrategy getStrategy(FeeType feeType) {
        if (feeType == null) throw new IllegalArgumentException("Fee type cannot be null");
        return switch (feeType) {
            case HOURLY -> new HourlyFeeStrategy();
            case DAILY  -> new DailyFeeStrategy();
            case MEMBER -> new MemberFeeStrategy();
        };
    }
}
```

工厂把"选择策略"这件事从服务层挪走。`switch` 覆盖了枚举全部取值，后续新增计费类型时编译器会强制要求补全分支。

### 5.3 车位分配策略

```text
                        «interface»
                        SpotAllocationPolicy
                        +allocate(Vehicle, List<ParkingSpot>): ParkingSpot
                             ▲                    ▲
                             │                    │
   PreferredSpotAllocationPolicy          FirstFitSpotAllocationPolicy
   首选偏好车位，回退到可停车位                只取第一个可停车位
   （Main 默认装配）                          （最简实现，保留作对比）
```

两个实现共用同一个接口，`Main` 里换一行就能切换，`ParkingLotService` 完全不必知晓。

**`PreferredSpotAllocationPolicy` 的两趟匹配：**

1. **偏好趟** —— 找第一个"可用、类型等于 `vehicle.getPreferredSpotType()`、且 `canPark()` 为真"的车位。这是电动车能拿到充电位的原因。
2. **回退趟** —— 偏好车位用尽时，退回"第一个可用且能停"的车位。**电动车在充电位满时仍可停普通位**，不会被拒之门外；卡车则因为 `canParkIn()` 只认 `LARGE`，回退趟也拿不到普通位，规则不会被偏好破坏。

关键点是：**偏好趟同样受 `canPark()` 约束**。偏好只是排序提示，永远不能覆盖硬性兼容规则，因此卡车"偏好 `LARGE`"绝不会让它停进普通位。

实测效果（默认车位表，C01 已被小汽车占用）：

```text
小汽车 HK1234 → C01   （偏好 COMPACT）
卡车   HK8888 → L01   （偏好 LARGE，跳过全部普通位）
电动车 HK7777 → E01   （偏好 EV，跳过 C02）
```

> 若把 `Main` 中的策略换回 `FirstFitSpotAllocationPolicy`，电动车会拿到 C02（第一个可停的普通位）——这仍然合法，只是没有利用充电位。任务书只要求"第一个可用车位"，偏好匹配是在其之上的增强。

分配策略被抽象成接口，意味着将来还可以加入"分区优先""就近分配"等算法，而 `ParkingLotService` 完全不必知晓。

---

## 6. 异常处理

### 6.1 设计原则

1. **全部继承 `RuntimeException`** —— 业务异常不属于调用方必须处理的受检异常，避免每层方法都写 `throws`。统一放在 `parking.exception` 包。
2. **按责任方归属** —— 谁抛出谁定义，谁消费谁捕获。A 两个、B 四个、C 两个。
3. **异常携带可读信息** —— 每条消息都包含具体对象和原因，例如 `"车辆 HK8888 不能停 LARGE 车位 L01"`，便于直接展示给用户。
4. **只在表现层统一捕获** —— 服务层、仓库层、模型层一律往外抛，不做静默吞掉。

### 6.2 异常清单

| 异常 | 归属 | 触发条件 | 捕获者 |
|---|---|---|---|
| `SpotOccupiedException` | A | 已占用车位再 `park()` | `ConsoleUI` |
| `SpotTypeMismatchException` | A | 车型与车位类型不匹配 | `ConsoleUI` |
| `NoAvailableSpotException` | B | 无可用车位 | `ConsoleUI` |
| `VehicleAlreadyParkedException` | B | 同车牌重复入场 | `ConsoleUI` |
| `VehicleNotParkedException` | B | 未入场车辆出场 | `ConsoleUI` |
| `PaymentFailedException` | B | 支付被拒 | `ConsoleUI` |
| `RepositoryException` | C | 文件读写失败 / 格式损坏 | `ConsoleUI` |
| `InvalidInputException` | C | 用户输入非法 | `ConsoleUI` |

### 6.3 唯一捕获点

```java
try {
    int choice = InputValidator.readMenuOption(scanner, 1, 7);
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

分层捕获的顺序是从具体到通用。`RuntimeException` 一层兜住所有业务异常，保证**任何输入都不会让程序崩溃退出**——这是任务书 C 部分的硬性验收标准。

### 6.4 异常转换（包装）

底层异常不会直接泄漏给界面。仓库层把 `IOException` 包装成语义明确的 `RepositoryException`：

```java
} catch (IOException e) {
    throw new RepositoryException("Cannot read data file: " + file.getFileName(), e);
}
```

解析时遇到格式错误同样包装，并把原始异常作为 `cause` 保留，方便排查：

```java
} catch (RuntimeException e) {
    throw new RepositoryException("Invalid spot record: " + line, e);
}
```

### 6.5 状态一致性

异常的抛出时机直接决定了数据是否安全：

- **`parkVehicle()`**：先查重、再分配、再 `park()`，全部成功后才落库。任一环节抛异常，磁盘状态不变。
- **`exitVehicle()`**：支付发生在关票和释放车位**之前**。支付失败抛 `PaymentFailedException` 时，票据仍为 `ACTIVE`、车位仍占用、无记录产生，用户可重试，不会出现"钱没付但车位没了"。
- **仓库写入**：采用临时文件 + 原子替换，写入中断不会把原文件截断。

---

## 7. 设计权衡与已知限制

| 项 | 现状 | 说明 |
|---|---|---|
| 费率硬编码 | `HOURLY_RATE = 5.0`、`DAILY_RATE = 30.0` 写在策略类常量里 | 若要可配置，应移入配置对象或构造器参数 |
| 车位偏好 | `PreferredSpotAllocationPolicy` 按 `getPreferredSpotType()` 优先匹配，用尽后回退 | 若要关闭，把 `Main` 换回 `FirstFitSpotAllocationPolicy` |
| 租约/并发 | 无并发控制 | 单用户控制台程序，不需要 |
| 停车场容量 | 固定 14 个默认车位 | `Main` 中的常量可调 |
| 数据文件并发 | 无文件锁 | 单进程场景足够 |

---

## 8. 总结

| OOD 要点 | 具体体现 |
|---|---|
| **继承** | `Vehicle` → 4 车型；`ParkingSpot` → 3 车位类型；共同状态进基类，差异进子类 |
| **多态** | `canParkIn()` 双向委托，服务层零车型判断；`FeeStrategy` 运行时分派 |
| **封装** | 全部字段 `private`，只能通过构造器与公开方法访问；不变式在构造器与 `park()` 中强制 |
| **接口与 DIP** | 4 个接口，服务层只依赖抽象；B 用假仓库独立测试，C 实现可替换 |
| **策略模式** | 计费 3 实现 + 工厂；车位分配可替换 |
| **异常处理** | 8 个自定义运行时异常按责任归属；唯一捕获点；分层包装；状态一致 |
