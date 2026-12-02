# 演示步骤与演示脚本

本文给出完整的现场演示流程、每一步的预期输出，以及一键自动演示脚本。

---

## 1. 演示前准备

```bash
# 清理旧数据，保证从初始状态开始
rm -rf data

# 编译
mvn clean package
```

Windows PowerShell：

```powershell
Remove-Item -Recurse -Force data -ErrorAction SilentlyContinue
mvn clean package
```

---

## 2. 启动程序

```bash
java -cp target/classes parking.Main
```

首次运行会自动创建 `data/` 目录、三个数据文件，并初始化 14 个车位：

```text
Initialized 14 default spots in /path/to/data
===== Smart Parking System =====

1. Show available spots
2. Park a vehicle
3. Exit a vehicle
4. Show parked vehicles
5. Show parking records
6. Show total revenue
7. Quit
Choose an option:
```

---

## 3. 完整演示流程

### 步骤 1：查询空车位

输入 `1`

**预期输出：**

```text
Available spots: 14
  C01  COMPACT
  C02  COMPACT
  C03  COMPACT
  C04  COMPACT
  C05  COMPACT
  C06  COMPACT
  C07  COMPACT
  C08  COMPACT
  L01  LARGE
  L02  LARGE
  E01  EV
  E02  EV
  E03  EV
  E04  EV
```

> 讲解点：8 个普通位 + 2 个大型位 + 4 个充电位，共 14 个。

---

### 步骤 2：小汽车入场

依次输入 `2` → `1`（Car）→ `HK1234`

**预期输出：**

```text
Vehicle type (1 Car / 2 Motorcycle / 3 Truck / 4 Electric car): 1
Plate number: HK1234
Parked: ticket 66fc86d4, spot C01, entry 2026-12-02 20:13
```

> 讲解点：小汽车被分配到第一个可用的普通车位 C01。分配通过 `spot.canPark(vehicle)` 多态判断完成，服务层没有写任何车型判断。

---

### 步骤 3：卡车入场

依次输入 `2` → `3`（Truck）→ `HK8888`

**预期输出：**

```text
Parked: ticket 25aaa56c, spot L01, entry 2026-12-02 20:13
```

> 讲解点：卡车**跳过**了所有普通车位，直接分到大型车位 L01。这是多态的体现——`Truck.canParkIn()` 只对 `LARGE` 返回 `true`。

---

### 步骤 4：电动车入场

依次输入 `2` → `4`（Electric car）→ `HK7777`

**预期输出：**

```text
Parked: ticket d166c135, spot C02, entry 2026-12-02 20:13
```

> **讲解点（重要，容易被问）**：电动车被分到**普通车位 C02**，而不是充电车位 E01。
>
> 原因是分配策略按任务书要求实现为"**第一个可用且能停该车的车位**"（`FirstFitSpotAllocationPolicy`），不做偏好排序。车位列表顺序是 C01–C08、L01–L02、E01–E04，小汽车占了 C01，所以电动车拿到 C02。
>
> 电动车确实**能**停普通车位（`ElectricCar.canParkIn()` 对 `COMPACT` 和 `EV` 都返回 `true`），所以这是合法结果。A 已在模型中提供 `getPreferredSpotType()`（电动车返回 `EV`）作为**扩展点**，若要把策略升级为"偏好优先"匹配，只需在 `FirstFitSpotAllocationPolicy` 中先筛偏好类型、再回退到普通匹配，模型层与其余各层都不用改。

---

### 步骤 5：查询在场车辆

输入 `4`

**预期输出：**

```text
Parked vehicles: 3
  66fc86d4  HK1234  CAR           spot C01  entry 2026-12-02 20:13
  25aaa56c  HK8888  TRUCK         spot L01  entry 2026-12-02 20:13
  d166c135  HK7777  ELECTRIC_CAR  spot C02  entry 2026-12-02 20:13
```

---

### 步骤 6：重复入场（异常演示）

依次输入 `2` → `1` → `HK1234`

**预期输出：**

```text
[Error] Vehicle HK1234 is already parked
```

> 讲解点：服务层先查在场票据再分配车位，重复车牌抛 `VehicleAlreadyParkedException`。程序**返回菜单，不崩溃**。

---

### 步骤 7：出场并计费

依次输入 `3` → `HK1234` → `1`（Hourly）→ `2026-12-02 23:13`

**预期输出：**

```text
Plate number: HK1234
Fee type (1 Hourly / 2 Daily / 3 Member): 1
Exit time (yyyy-MM-dd HH:mm, press Enter for now): 2026-12-02 23:13
Amount due: 15.00 HKD
Confirm payment? (y/n): y
Exit completed: ticket 66fc86d4, spot C01
Entry: 2026-12-02 20:13   Exit: 2026-12-02 23:13
Fee: 15.00 HKD (HOURLY)
```

> 讲解点：入场 20:13，出场 23:13，正好 3 小时，5.0 × 3 = 15.00。
>
> **不足一小时按一小时**的演示：把出场时间改成 `2026-12-02 21:00`（实际 47 分钟），应付仍然是 `5.00 HKD`。

---

### 步骤 8：支付失败演示

先让另一台车入场（`2` → `1` → `HK0001`），然后出场它并输入 `n` 拒绝支付：

```text
Amount due: 5.00 HKD
Confirm payment? (y/n): n
[Error] Payment failed for vehicle HK0001, exit denied
```

再输入 `4` 查在场车辆，`HK0001` **仍在列表中**。

> 讲解点：支付发生在关票和释放车位**之前**。支付失败时票据仍为 `ACTIVE`、车位仍被占用、不产生停车记录，也不会扣钱——可以重试，数据不会处于中间状态。

---

### 步骤 9：查询停车记录

输入 `5`

**预期输出：**

```text
Parking records: 1
  66fc86d4  HK1234  spot C01  2026-12-02 20:13 -> 2026-12-02 23:13  15.00 HKD  HOURLY
```

---

### 步骤 10：查询总收入

输入 `6`

**预期输出：**

```text
Total revenue: 15.00 HKD
```

> 讲解点：收入不是单独存的变量，而是由 `findAllRecords()` 求和得出（`mapToDouble(ParkingRecord::getFee).sum()`），所以永远和记录一致，不会出现对账不平。

---

### 步骤 11：查询空位（确认车位已释放）

输入 `1`

**预期输出：** `Available spots: 12`，且 C01 重新出现在列表中。

> 讲解点：出场后车位确实被释放。这一步曾经有一个缺陷（释放的是从文件重建的副本对象，导致车位永久占用），现已在 `ParkingLotService.exitVehicle()` 中修复。

---

### 步骤 12：退出并验证持久化

输入 `7` 退出，然后**重新启动程序**（再次运行 `java -cp target/classes parking.Main`）。

输入 `4` 查在场车辆：

**预期输出：**

```text
Parked vehicles: 2
  25aaa56c  HK8888  TRUCK         spot L01  entry 2026-12-02 20:13
  d166c135  HK7777  ELECTRIC_CAR  spot C02  entry 2026-12-02 20:13
```

输入 `1` 查空位：

```text
Available spots: 12
```

输入 `6` 查总收入：

```text
Total revenue: 15.00 HKD
```

> 讲解点：重启后**票据、车位占用状态、停车记录、总收入全部恢复**。数据来自 `data/` 下三个 UTF-8 CSV 文件，`Main` 启动时调用 `repository.loadSpots()` 重建对象图。

---

## 4. 输入校验演示

| 输入 | 预期提示 | 说明 |
|---|---|---|
| 菜单输入 `abc` | `[Input error] Invalid input: please enter a number between 1 and 7.` | 非数字 |
| 菜单输入 `9` | `[Input error] Invalid input: please enter a number between 1 and 7.` | 越界 |
| 车牌输入空 | `[Input error] Plate number cannot be empty.` | 空车牌 |
| 车牌输入 `AB CD` | `[Input error] Plate number cannot contain spaces.` | 含空格 |
| 出场时间输入 `2026/12/02` | `[Input date time] Invalid date time: expected yyyy-MM-dd HH:mm...` | 格式错误 |
| 出场一个未入场的车牌 | `[Error] Vehicle XXX is not parked` | 业务异常 |

所有情况程序都会**打印提示并返回菜单**，不会崩溃退出。

---

## 5. 数据文件演示

演示过程中可以随时打开 `data/` 下的文件展示持久化：

```text
data/spots.txt           车位状态：编号,类型,是否占用,当前车牌,当前车型
data/active_tickets.txt  在场票据：票据号,车牌,车型,车位号,车位类型,入场时间
data/records.txt         停车记录：票据号,车牌,车位号,入场时间,出场时间,费用,计费类型
```

示例内容：

```text
# data/spots.txt
C01,COMPACT,0,,
C02,COMPACT,0,,
...
L01,LARGE,1,HK8888,TRUCK
...
C02,COMPACT,1,HK7777,ELECTRIC_CAR

# data/records.txt
66fc86d4,HK1234,C01,2026-12-02T20:13:11.2229567,2026-12-02T23:13:00,15.0,HOURLY
```

> 讲解点：数据文件不存在时自动创建，父目录不存在时也自动创建。写入采用**临时文件 + 原子替换**，中途崩溃不会把文件截断成半截。

---

## 6. 损坏数据演示

把 `data/spots.txt` 改成非法内容（例如 `GARBAGE`），然后重启程序：

```text
[Storage error] Invalid spot record: GARBAGE
```

或者启动即失败——`FileParkingRepository` 的构造与 `loadSpots()` 会把格式错误包装成 `RepositoryException`。

> 讲解点：底层 `IOException` 和解析异常都被包装成 `RepositoryException`，界面层用 `[Storage error]` 前缀友好提示，不会把 Java 堆栈直接吐给用户。

---

## 7. 一键自动演示

仓库根目录的 `demo.ps1` 会自动跑完整个流程并把每一步真实输出打印出来：

```powershell
.\demo.ps1
```

它会：

1. 清理并编译项目
2. 跑一遍 `mvn test` 并显示测试结果
3. 用独立数据目录依次执行：查空位 → 三种车型入场 → 查在场 → 重复入场（异常）→ 出场计费 → 查记录 → 查收入 → 查空位
4. 重启程序验证数据恢复
5. 输出 `data/` 下三个文件的内容

完整预期输出见脚本运行结果，或在 `docs/` 同目录下的截图。
