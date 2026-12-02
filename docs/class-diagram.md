# 类图

本文件用 Mermaid 描述系统类结构。GitHub 原生支持渲染 Mermaid，直接在网页上即可看图。

---

## 1. 总览类图

```mermaid
classDiagram
    direction LR

    %% ---------- 领域模型（A） ----------
    class Vehicle {
        <<abstract>>
        -String plateNumber
        -VehicleType type
        #Vehicle(String, VehicleType)
        +getPlateNumber() String
        +getType() VehicleType
        +canParkIn(ParkingSpot) boolean
        +getPreferredSpotType() SpotType
        +equals(Object) boolean
        +hashCode() int
    }

    class Car {
        +Car(String plateNumber)
        +canParkIn(ParkingSpot) boolean
        +getPreferredSpotType() SpotType
    }
    class Motorcycle {
        +Motorcycle(String plateNumber)
        +canParkIn(ParkingSpot) boolean
        +getPreferredSpotType() SpotType
    }
    class Truck {
        +Truck(String plateNumber)
        +canParkIn(ParkingSpot) boolean
        +getPreferredSpotType() SpotType
    }
    class ElectricCar {
        +ElectricCar(String plateNumber)
        +canParkIn(ParkingSpot) boolean
        +getPreferredSpotType() SpotType
    }

    class ParkingSpot {
        <<abstract>>
        -String spotId
        -SpotType type
        -Vehicle currentVehicle
        #ParkingSpot(String, SpotType)
        +getSpotId() String
        +getType() SpotType
        +isOccupied() boolean
        +isAvailable() boolean
        +canPark(Vehicle) boolean
        +park(Vehicle) void
        +release() void
        +getCurrentVehicle() Vehicle
    }

    class CompactSpot {
        +CompactSpot(String spotId)
    }
    class LargeSpot {
        +LargeSpot(String spotId)
    }
    class EvSpot {
        +EvSpot(String spotId)
    }

    class Ticket {
        -String ticketId
        -Vehicle vehicle
        -ParkingSpot spot
        -LocalDateTime entryTime
        -LocalDateTime exitTime
        -TicketStatus status
        +Ticket(String, Vehicle, ParkingSpot, LocalDateTime)
        +getTicketId() String
        +getVehicle() Vehicle
        +getSpot() ParkingSpot
        +getEntryTime() LocalDateTime
        +getExitTime() LocalDateTime
        +getStatus() TicketStatus
        +isActive() boolean
        +close(LocalDateTime) void
    }

    class ParkingRecord {
        -String ticketId
        -String plateNumber
        -String spotId
        -LocalDateTime entryTime
        -LocalDateTime exitTime
        -double fee
        -FeeType feeType
        +ParkingRecord(String, String, String, LocalDateTime, LocalDateTime, double, FeeType)
        +getTicketId() String
        +getPlateNumber() String
        +getSpotId() String
        +getEntryTime() LocalDateTime
        +getExitTime() LocalDateTime
        +getFee() double
        +getFeeType() FeeType
    }

    class VehicleType {
        <<enumeration>>
        CAR
        MOTORCYCLE
        TRUCK
        ELECTRIC_CAR
    }
    class SpotType {
        <<enumeration>>
        COMPACT
        LARGE
        EV
    }
    class TicketStatus {
        <<enumeration>>
        ACTIVE
        CLOSED
    }
    class FeeType {
        <<enumeration>>
        HOURLY
        DAILY
        MEMBER
    }

    Vehicle <|-- Car
    Vehicle <|-- Motorcycle
    Vehicle <|-- Truck
    Vehicle <|-- ElectricCar

    ParkingSpot <|-- CompactSpot
    ParkingSpot <|-- LargeSpot
    ParkingSpot <|-- EvSpot

    Vehicle --> VehicleType : type
    ParkingSpot --> SpotType : type
    ParkingSpot --> Vehicle : currentVehicle
    Ticket --> Vehicle : vehicle
    Ticket --> ParkingSpot : spot
    Ticket --> TicketStatus : status
    ParkingRecord --> FeeType : feeType

    Vehicle ..> ParkingSpot : canParkIn()
    ParkingSpot ..> Vehicle : canPark()
```

---

## 2. 服务与策略层（B）

```mermaid
classDiagram
    direction TB

    class ParkingLotService {
        -ParkingRepository repository
        -SpotAllocationPolicy allocationPolicy
        -FeeStrategyFactory feeStrategyFactory
        -List~ParkingSpot~ spots
        -PaymentService paymentService
        +ParkingLotService(ParkingRepository, SpotAllocationPolicy, FeeStrategyFactory, List~ParkingSpot~, PaymentService)
        +parkVehicle(Vehicle) Ticket
        +exitVehicle(String, FeeType, LocalDateTime) ParkingRecord
        +getAvailableSpots() List~ParkingSpot~
        +getActiveTickets() List~Ticket~
        +getRecords() List~ParkingRecord~
        +getTotalRevenue() double
        +findActiveTicket(String) Optional~Ticket~
    }

    class FeeStrategy {
        <<interface>>
        +calculateFee(Ticket, LocalDateTime) double
    }
    class HourlyFeeStrategy {
        -HOURLY_RATE double = 5.0
        +calculateFee(Ticket, LocalDateTime) double
    }
    class DailyFeeStrategy {
        -DAILY_RATE double = 30.0
        +calculateFee(Ticket, LocalDateTime) double
    }
    class MemberFeeStrategy {
        +calculateFee(Ticket, LocalDateTime) double
    }
    class FeeStrategyFactory {
        +getStrategy(FeeType) FeeStrategy
    }

    class SpotAllocationPolicy {
        <<interface>>
        +allocate(Vehicle, List~ParkingSpot~) ParkingSpot
    }
    class FirstFitSpotAllocationPolicy {
        +allocate(Vehicle, List~ParkingSpot~) ParkingSpot
    }
    class PreferredSpotAllocationPolicy {
        +allocate(Vehicle, List~ParkingSpot~) ParkingSpot
    }

    class PaymentService {
        <<interface>>
        +pay(double) boolean
    }

    FeeStrategy <|.. HourlyFeeStrategy
    FeeStrategy <|.. DailyFeeStrategy
    FeeStrategy <|.. MemberFeeStrategy
    FeeStrategyFactory ..> FeeStrategy : creates
    SpotAllocationPolicy <|.. FirstFitSpotAllocationPolicy
    SpotAllocationPolicy <|.. PreferredSpotAllocationPolicy

    ParkingLotService --> SpotAllocationPolicy
    ParkingLotService --> FeeStrategyFactory
    ParkingLotService --> PaymentService
    ParkingLotService ..> FeeStrategy : uses
```

---

## 3. 持久化与界面层（C）

```mermaid
classDiagram
    direction TB

    class ParkingRepository {
        <<interface>>
        +saveActiveTicket(Ticket) void
        +findActiveTicketByPlate(String) Optional~Ticket~
        +removeActiveTicket(String) void
        +saveRecord(ParkingRecord) void
        +findAllRecords() List~ParkingRecord~
        +saveSpots(List~ParkingSpot~) void
        +loadSpots() List~ParkingSpot~
        +findAllActiveTickets() List~Ticket~
    }

    class FileParkingRepository {
        -Path dataDirectory
        -Path activeTicketFile
        -Path recordFile
        -Path spotFile
        +FileParkingRepository(Path)
        -initStorage() void
        -parseSpot(String) ParkingSpot
        -parseTicket(String) Ticket
        -parseRecord(String) ParkingRecord
        -writeLines(Path, List~String~) void
        -readLines(Path) List~String~
    }

    class ConsoleUI {
        -ParkingLotService service
        -Scanner scanner
        +ConsoleUI(ParkingLotService)
        +ConsoleUI(ParkingLotService, Scanner)
        +start() void
        -parkVehicle() void
        -exitVehicle() void
        -showAvailableSpots() void
        -showActiveTickets() void
        -showRecords() void
        -showTotalRevenue() void
    }

    class InputValidator {
        <<utility>>
        +readPlate(Scanner) String$
        +readMenuOption(Scanner, int, int) int$
        +readDateTime(Scanner) LocalDateTime$
        +readVehicleType(Scanner) VehicleType$
        +readFeeType(Scanner) FeeType$
        +readYesNo(Scanner) boolean$
    }

    class ConsolePaymentService {
        -Scanner scanner
        +ConsolePaymentService(Scanner)
        +pay(double) boolean
    }

    class DateTimeUtil {
        <<utility>>
        +DISPLAY_FORMAT DateTimeFormatter$
        +format(LocalDateTime) String$
        +toStorage(LocalDateTime) String$
        +fromStorage(String) LocalDateTime$
    }

    class Main {
        +main(String[]) void$
        -createDefaultSpots() List~ParkingSpot~$
    }

    ParkingRepository <|.. FileParkingRepository
    ConsoleUI --> ParkingLotService
    ConsoleUI ..> InputValidator
    ConsoleUI ..> DateTimeUtil
    ConsolePaymentService ..|> PaymentService
    Main ..> FileParkingRepository : creates
    Main ..> ConsoleUI : creates
```

---

## 4. 异常层次

```mermaid
classDiagram
    direction TB

    class RuntimeException {
        <<java.lang>>
    }

    class SpotOccupiedException {
        <<A>>
    }
    class SpotTypeMismatchException {
        <<A>>
    }
    class NoAvailableSpotException {
        <<B>>
    }
    class VehicleAlreadyParkedException {
        <<B>>
    }
    class VehicleNotParkedException {
        <<B>>
    }
    class PaymentFailedException {
        <<B>>
    }
    class RepositoryException {
        <<C>>
        +RepositoryException(String)
        +RepositoryException(String, Throwable)
    }
    class InvalidInputException {
        <<C>>
    }

    RuntimeException <|-- SpotOccupiedException
    RuntimeException <|-- SpotTypeMismatchException
    RuntimeException <|-- NoAvailableSpotException
    RuntimeException <|-- VehicleAlreadyParkedException
    RuntimeException <|-- VehicleNotParkedException
    RuntimeException <|-- PaymentFailedException
    RuntimeException <|-- RepositoryException
    RuntimeException <|-- InvalidInputException
```

---

## 5. 核心交互：入场与出场时序

```mermaid
sequenceDiagram
    actor U as 用户
    participant UI as ConsoleUI
    participant S as ParkingLotService
    participant P as PreferredSpotAllocationPolicy
    participant R as FileParkingRepository
    participant Pay as ConsolePaymentService

    Note over U,Pay: 入场
    U->>UI: 选择车型 + 输入车牌
    UI->>S: parkVehicle(vehicle)
    S->>R: findActiveTicketByPlate(plate)
    R-->>S: Optional.empty
    S->>P: allocate(vehicle, spots)
    P-->>S: EvSpot / CompactSpot
    S->>S: spot.park(vehicle)
    S->>R: saveActiveTicket(ticket)
    S->>R: saveSpots(spots)
    S-->>UI: Ticket
    UI-->>U: Parked: spot C01

    Note over U,Pay: 出场
    U->>UI: 车牌 + 计费类型 + 出场时间
    UI->>S: exitVehicle(plate, feeType, time)
    S->>R: findActiveTicketByPlate(plate)
    R-->>S: Ticket
    S->>S: strategy.calculateFee(ticket, time)
    S->>Pay: pay(fee)
    Pay->>U: 应付金额，是否支付?
    U-->>Pay: y
    Pay-->>S: true
    S->>S: ticket.close(time) + 释放车位
    S->>R: saveRecord(record)
    S->>R: removeActiveTicket(plate)
    S->>R: saveSpots(spots)
    S-->>UI: ParkingRecord
    UI-->>U: 出场完成 + 费用
```

---

## 6. 车位匹配规则表

| 车辆 \ 车位 | `COMPACT` | `LARGE` | `EV` |
|---|:---:|:---:|:---:|
| `Car` | ✅ | ❌ | ❌ |
| `Motorcycle` | ✅ | ❌ | ❌ |
| `Truck` | ❌ | ✅ | ❌ |
| `ElectricCar` | ✅ | ❌ | ✅ |

规则由各 `Vehicle` 子类的 `canParkIn()` 提供，`ParkingSpot.canPark()` 委托调用，服务层不参与判断。
