# 对象模型设计说明（A：DONG YIFEI）

> 本文回答任务书要求的三个问题：**继承关系是什么、多态体现在哪里、车位匹配规则是什么**，并附模型层不变式与测试覆盖。

---

## 1. 继承关系

模型层有两棵独立的继承树，都以抽象类为根。

### 1.1 车辆继承树

```text
                Vehicle (abstract)
                ├─ Car          （小汽车）
                ├─ Motorcycle   （摩托车）
                ├─ Truck        （卡车）
                └─ ElectricCar  （电动车）
```

`Vehicle` 持有全部车型共有的状态并强制其不变式：

| 成员 | 修饰 | 说明 |
|---|---|---|
| `plateNumber` | `private final String` | 车牌号，构造时校验非空 |
| `type` | `private final VehicleType` | 车型，由子类在构造时固定 |
| `canParkIn(ParkingSpot)` | `public abstract` | 多态核心，见第 2 节 |
| `getPreferredSpotType()` | `public abstract` | 偏好车位类型 |
| `equals` / `hashCode` | `public` | 按车牌号判定相等 |

四个子类的构造器统一只接收车牌，车型在 `super(...)` 中固定：

```java
public Car(String plateNumber)          { super(plateNumber, VehicleType.CAR); }
public Motorcycle(String plateNumber)   { super(plateNumber, VehicleType.MOTORCYCLE); }
public Truck(String plateNumber)        { super(plateNumber, VehicleType.TRUCK); }
public ElectricCar(String plateNumber)  { super(plateNumber, VehicleType.ELECTRIC_CAR); }
```

### 1.2 车位继承树

```text
                ParkingSpot (abstract)
                ├─ CompactSpot （普通车位）
                ├─ LargeSpot   （大型车位）
                └─ EvSpot      （充电车位）
```

| 成员 | 修饰 | 说明 |
|---|---|---|
| `spotId` | `private final String` | 车位编号 |
| `type` | `private final SpotType` | 车位类型，由子类固定 |
| `currentVehicle` | `private Vehicle` | 当前停放的车辆，唯一可变状态 |
| `isOccupied()` / `isAvailable()` | `public` | 由 `currentVehicle` 是否为空派生 |
| `canPark(Vehicle)` | `public` | 委托给车辆的多态方法 |
| `park(Vehicle)` | `public` | 含两条前置校验，见第 4 节 |
| `release()` | `public` | 清空当前车辆 |

三个子类的构造器统一只接收车位编号：

```java
public CompactSpot(String spotId) { super(spotId, SpotType.COMPACT); }
public LargeSpot(String spotId)   { super(spotId, SpotType.LARGE); }
public EvSpot(String spotId)      { super(spotId, SpotType.EV); }
```

**为什么车位子类里没有匹配逻辑？** 因为"某车能否停某位"这个规则天然属于车辆侧（车辆知道自己多大、要不要充电），所以由 `Vehicle.canParkIn()` 承担。车位只负责"被占用/可用"这一与类型无关的状态管理。这样避免了规则在两处重复，也让新增车型不必改动车位类。

### 1.3 聚合关系

```text
Ticket ──► Vehicle      （一张票据对应一台车）
       └─► ParkingSpot  （一张票据对应一个车位）
ParkingSpot ──► Vehicle  （车位记录当前停的车，可为空）
ParkingRecord            （出场后的历史快照，只含值字段，不引用活对象）
```

`ParkingRecord` 刻意设计成**扁平的值对象**——只保存 `ticketId`、`plateNumber`、`spotId` 等字符串和时间、费用，不持有 `Vehicle` / `ParkingSpot` 引用。原因是它要写入文件并在重启后被还原，引用活对象既无必要也会造成内存泄漏。

---

## 2. 多态体现在哪里

**核心：`ParkingSpot.canPark()` 不判断车型，而是把问题交给车辆自己回答。**

```java
// ParkingSpot —— 车位问车辆："你能停我吗？"
public boolean canPark(Vehicle vehicle) {
    return vehicle != null && vehicle.canParkIn(this);
}
```

```java
// Car —— 小汽车回答
@Override
public boolean canParkIn(ParkingSpot spot) {
    return spot.getType() == SpotType.COMPACT;
}

// Truck —— 卡车回答
@Override
public boolean canParkIn(ParkingSpot spot) {
    return spot.getType() == SpotType.LARGE;
}

// ElectricCar —— 电动车回答（充电位或普通位）
@Override
public boolean canParkIn(ParkingSpot spot) {
    return spot.getType() == SpotType.EV || spot.getType() == SpotType.COMPACT;
}
```

调用 `vehicle.canParkIn(this)` 时，**JVM 在运行时按 `vehicle` 的实际类型分派**到上面对应的实现。`ParkingSpot` 和上层服务完全不知道传入的是哪种车。

**由此带来的效果：**

- 服务层 `FirstFitSpotAllocationPolicy` 只有一行筛选 `spot.canPark(vehicle)`，**没有任何 `instanceof` 或 `switch` 车型判断**；`PreferredSpotAllocationPolicy` 也只多读一次 `getPreferredSpotType()` 这个多态返回值；
- 新增车型（例如 `Bus`）只需新增一个 `Vehicle` 子类实现 `canParkIn()`，模型层、策略层、服务层、界面层**全部无需修改**；
- 匹配规则与类型定义放在一起，读代码时不需要跨文件追踪。

模型层的单元测试也直接验证了多态分派的正确性（见第 5 节）。

---

## 3. 车位匹配规则

| 车辆类型 | 可停 `COMPACT` | 可停 `LARGE` | 可停 `EV` | 偏好类型 |
|---|:---:|:---:|:---:|---|
| `Car`（小汽车） | ✅ | ❌ | ❌ | `COMPACT` |
| `Motorcycle`（摩托车） | ✅ | ❌ | ❌ | `COMPACT` |
| `Truck`（卡车） | ❌ | ✅ | ❌ | `LARGE` |
| `ElectricCar`（电动车） | ✅ | ❌ | ✅ | `EV` |

### 规则说明

1. **小汽车**只能停普通车位。
2. **摩托车**按当前规则与普通小汽车一致，只能停普通车位。
3. **卡车**车体大，只能停大型车位；停普通车位会失败并抛 `SpotTypeMismatchException`。
4. **电动车**可以停充电车位，也可以停普通车位（充电位不够时不至于无法入场），但**不能**停大型车位。
5. **大型车位与充电车位不通用**：卡车不能占充电位，电动车也不能占大型位。

### 一个值得注意的点

`getPreferredSpotType()` **确实被消费了**。`Main` 默认装配的 `PreferredSpotAllocationPolicy` 分两趟选位：先找类型等于偏好类型的可用车位，找不到再回退到"第一个可用且能停"的车位。

因此电动车会被分到充电车位（E01）而不是普通车位，卡车会跳过大片普通车位直接进大型位。偏好趟同样经过 `canPark()` 校验，所以偏好不会破坏兼容规则——卡车绝不会因"偏好 LARGE"而进入普通位。

`FirstFitSpotAllocationPolicy` 保留了纯"第一个可用"的旧行为，`Main` 换一行即可切回，两者都满足任务的硬性要求。策略层单测 `PreferredSpotAllocationPolicyTest`（9 个用例）覆盖了偏好命中、回退、以及"偏好不得越权"三种情况。

---

## 4. 模型层不变式

模型对象一旦构造完成就保持合法状态，非法操作**立即抛异常**而不是留下坏数据。

| 类 | 不变式 | 违反时 |
|---|---|---|
| `Vehicle` | 车牌号不能为 `null` 或全空白 | 构造器抛 `IllegalArgumentException("车牌号不能为空")` |
| `Vehicle` | 同车牌即同一车辆 | `equals` 按 `plateNumber` 实现 |
| `ParkingSpot` | 已占用时不能再 `park()` | 抛 `SpotOccupiedException` |
| `ParkingSpot` | 车型必须与车位类型匹配 | 抛 `SpotTypeMismatchException` |
| `ParkingSpot` | `release()` 后恢复可用 | `currentVehicle = null` |
| `Ticket` | 构造后状态为 `ACTIVE` | — |
| `Ticket` | `close()` 后状态为 `CLOSED` 且记录出场时间 | — |

### `park()` 的校验顺序

```java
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
```

**先查占用，再查类型匹配。** 顺序不能颠倒：一个空车位被不匹配的车尝试停放时，报"类型不匹配"比报"已占用"更准确；而车位已被占用时，无论来的是什么车，占用问题优先。

两条校验都在**赋值之前**完成，因此抛异常时车位状态不变，不会出现"校验失败但已被标记占用"的情况。

### 封装

所有字段均为 `private`（车牌、类型、编号、时间、费用、计费类型为 `private final`），外部只能通过公开方法访问，无法绕过校验直接改状态。唯一可变字段是 `ParkingSpot.currentVehicle`，且只能经 `park()` / `release()` 修改。

---

## 5. 模型层测试覆盖

`src/test/java/parking/model/ModelTest.java` 共 **9 个测试，全部通过**。

| # | 测试方法 | 验证内容 | 对应任务书要求 |
|---|---|---|---|
| 1 | `carCanParkInCompactSpot` | 小汽车能停普通车位，停入后 `isOccupied()` 为真 | ✅ 要求 1 |
| 2 | `truckCannotParkInCompactSpot` | 卡车停普通车位抛 `SpotTypeMismatchException`，且车位仍为空 | ✅ 要求 2 |
| 3 | `electricCarCanParkInEvSpot` | 电动车能停充电车位 | ✅ 要求 3 |
| 4 | `carCannotParkInEvSpot` | 小汽车停充电车位抛 `SpotTypeMismatchException` | ✅ 要求 4 |
| 5 | `parkingOccupiedSpotThrows` | 已占用车位再停车抛 `SpotOccupiedException` | ✅ 要求 5 |
| 6 | `releaseMakesSpotAvailableAgain` | 释放后车位恢复可用，当前车辆为 `null` | ✅ 要求 6 |
| 7 | `ticketCloseUpdatesStatus` | 票据关闭后状态为 `CLOSED` 且记录出场时间 | ✅ 要求 7 |
| 8 | `duplicatePlateVehiclesAreEqual` | 相同车牌视为相等，不同车牌不相等 | 附加：判等语义 |
| 9 | `blankPlateRejected` | 空车牌被拒绝 | 附加：车牌非空 |

运行：

```bash
mvn test -Dtest=ModelTest
```

---

## 6. 枚举

| 枚举 | 取值 |
|---|---|
| `VehicleType` | `CAR`、`MOTORCYCLE`、`TRUCK`、`ELECTRIC_CAR` |
| `SpotType` | `COMPACT`、`LARGE`、`EV` |
| `TicketStatus` | `ACTIVE`、`CLOSED` |
| `FeeType` | `HOURLY`、`DAILY`、`MEMBER` |

四个枚举由 A 定义，B 的计费工厂、C 的文件仓库与界面都直接使用，取值与对接契约完全一致。
