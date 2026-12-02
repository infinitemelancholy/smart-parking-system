# Smart Parking System

EE3206 group project. A layered, console-based parking lot management system written in Java 21.
It supports vehicle check-in and check-out, spot allocation, three fee strategies, file-based
persistence and centralised exception handling.

---

## Table of Contents

- [Quick Start](#quick-start)
- [Project Structure](#project-structure)
- [Class Diagram](#class-diagram)
- [OOD Design](#ood-design)
- [Object Model (Member A)](#object-model-member-a)
- [Business Service and Fee Strategies (Member B)](#business-service-and-fee-strategies-member-b)
- [Persistence and Console UI (Member C)](#persistence-and-console-ui-member-c)
- [Exception Handling](#exception-handling)
- [Team Division](#team-division)
- [Demo Steps](#demo-steps)
- [Test Results](#test-results)

---

## Quick Start

### Requirements

| Item | Version |
|---|---|
| JDK | 21 or above |
| Maven | 3.8 or above |

The design report is committed as [docs/report.pdf](docs/report.pdf). It is
generated from `docs/report.typ` with Typst; run `./build-report.ps1` after
editing the source.

### Build

```bash
mvn clean package
```

### Run

```bash
# Option 1 (recommended): build once, then run the executable jar
mvn clean package
java -jar target/parking-system-1.0-SNAPSHOT.jar

# Option 2: run the compiled classes directly
java -cp target/classes parking.Main
```

By default data is written to `data/` under the working directory. A custom directory can be
passed as the first argument:

```bash
java -cp target/classes parking.Main ./mydata
```

### Run the tests

```bash
mvn test
```

---

## Project Structure

```text
smart-parking-system/
├── pom.xml
├── README.md
├── docs/
│   ├── OOD.md                  OOD design note (inheritance / polymorphism / interfaces / strategy / exceptions)
│   ├── class-diagram.md        full class diagram and sequence diagram (Mermaid)
│   ├── model-design.md         Member A: one-page object model note
│   └── demo-script.md          demo steps with expected output
├── demo.ps1                    one-command demo script (runs the whole flow)
├── data/                       created automatically at runtime
│   ├── spots.txt
│   ├── active_tickets.txt
│   └── records.txt
└── src/
    ├── main/java/parking/
    │   ├── Main.java                    C: entry point and wiring
    │   ├── model/                       A: domain model
    │   │   ├── Vehicle.java             abstract class
    │   │   ├── Car.java  Motorcycle.java  Truck.java  ElectricCar.java
    │   │   ├── ParkingSpot.java         abstract class
    │   │   ├── CompactSpot.java  LargeSpot.java  EvSpot.java
    │   │   ├── Ticket.java  ParkingRecord.java
    │   │   └── VehicleType.java  SpotType.java  TicketStatus.java  FeeType.java
    │   ├── policy/                      B: fee and allocation strategies
    │   │   ├── FeeStrategy.java  HourlyFeeStrategy.java
    │   │   ├── DailyFeeStrategy.java  MemberFeeStrategy.java
    │   │   ├── FeeStrategyFactory.java
    │   │   ├── SpotAllocationPolicy.java  FirstFitSpotAllocationPolicy.java
    │   ├── service/                     B: business service
    │   │   ├── ParkingLotService.java
    │   │   └── PaymentService.java      payment interface
    │   ├── repository/                  C: persistence
    │   │   ├── ParkingRepository.java   repository interface
    │   │   └── FileParkingRepository.java
    │   ├── ui/                          C: console layer
    │   │   ├── ConsoleUI.java
    │   │   ├── InputValidator.java
    │   │   └── ConsolePaymentService.java
    │   ├── util/
    │   │   └── DateTimeUtil.java
    │   └── exception/                   exceptions owned by A / B / C
    │       ├── SpotOccupiedException.java          (A)
    │       ├── SpotTypeMismatchException.java      (A)
    │       ├── NoAvailableSpotException.java       (B)
    │       ├── VehicleAlreadyParkedException.java  (B)
    │       ├── VehicleNotParkedException.java      (B)
    │       ├── PaymentFailedException.java         (B)
    │       ├── RepositoryException.java            (C)
    │       └── InvalidInputException.java          (C)
    └── test/java/parking/
        ├── model/ModelTest.java                         (A)
        ├── policy/SpotAllocationPolicyTest.java         (B)
        ├── service/ParkingLotServiceTest.java           (B)
        ├── repository/FileParkingRepositoryTest.java    (C)
        ├── ui/InputValidatorTest.java                   (C)
        └── integration/ParkingFlowIntegrationTest.java  (C)
```

### Layering and dependency direction

```text
        Main (wiring)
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

Dependencies are strictly one-way: **upper layers depend on lower layers, never the reverse.**
`model` depends on nothing else, `policy` and `service` depend only on `model`, `exception` and
interfaces, and `ui` depends on `service` and `model`.

---

## Class Diagram

The full diagram lives in [docs/class-diagram.md](docs/class-diagram.md). The core structure:

```text
                    ┌──────────────────┐
                    │  Vehicle (abstract) │
                    │ -plateNumber     │
                    │ -type            │
                    │ +canParkIn()     │◄──── polymorphic core
                    └────────┬─────────┘
             ┌───────────┬───┴────┬─────────────┐
             ▼           ▼        ▼             ▼
          Car      Motorcycle   Truck     ElectricCar

                    ┌──────────────────┐
                    │ ParkingSpot(abstract) │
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
              two-way polymorphic collaboration; no vehicle-type checks in the service layer
```

---

## OOD Design

Full write-up in [docs/OOD.md](docs/OOD.md). The key points:

### 1. Inheritance

`Vehicle` and `ParkingSpot` are the two abstract base classes:

- `Vehicle` → `Car`, `Motorcycle`, `Truck`, `ElectricCar`
- `ParkingSpot` → `CompactSpot`, `LargeSpot`, `EvSpot`

Each base class holds the shared fields and invariants; subclasses express only the difference
"which spots can I use".

### 2. Polymorphism

**Spot matching is done entirely through polymorphism. There is no `if (vehicle instanceof Car)`
anywhere in the service layer.**

```java
// ParkingSpot — the spot asks the vehicle: can you park here?
public boolean canPark(Vehicle vehicle) {
    return vehicle != null && vehicle.canParkIn(this);
}

// Car — the vehicle decides for itself
@Override
public boolean canParkIn(ParkingSpot spot) {
    return spot.getType() == SpotType.COMPACT;
}
```

Allocation code only ever writes:

```java
spot.canPark(vehicle)   // does not know, and does not need to know, the concrete vehicle type
```

Adding a new vehicle type (a bus, say) means adding one `Vehicle` subclass and **changing no
existing code** — the open/closed principle in practice.

### 3. Interfaces and dependency inversion (DIP)

| Interface | Defined by | Implemented by | Purpose |
|---|---|---|---|
| `FeeStrategy` | B | `HourlyFeeStrategy` / `DailyFeeStrategy` / `MemberFeeStrategy` | fee calculation is replaceable |
| `SpotAllocationPolicy` | B | `FirstFitSpotAllocationPolicy` | allocation algorithm is replaceable |
| `PaymentService` | B | `ConsolePaymentService` | service layer does not depend on the console |
| `ParkingRepository` | C | `FileParkingRepository` | service layer does not depend on the file system |

The `ParkingLotService` constructor accepts interface types only, never concrete implementations.
As a result:

- B's tests use an in-memory `FakeRepository` and **never touch C's file implementation**;
- `PaymentService` keeps `Scanner` out of the service layer, so tests can just pass `amount -> true`.

### 4. Strategy pattern

Both fee calculation and spot allocation are classic Strategy:

```text
ParkingLotService ──┬──► FeeStrategyFactory ──► FeeStrategy ──┬──► HourlyFeeStrategy
                    │                                        ├──► DailyFeeStrategy
                    │                                        └──► MemberFeeStrategy
                    └──► SpotAllocationPolicy ──────────────► FirstFitSpotAllocationPolicy
```

The context (`ParkingLotService`) selects a concrete strategy at runtime through a factory; the
strategies are unaware of each other.

### 5. Fee rules

| Strategy | Rule | Measured result |
|---|---|---|
| `HourlyFeeStrategy` | 5.0 per hour, **any part hour counts as a full hour** | 61 min → 2 h → 10.00 |
| `DailyFeeStrategy` | 30.0 per day, **any part day counts as a full day** | 25 h → 2 d → 60.00 |
| `MemberFeeStrategy` | monthly member, always 0 on exit | 100 h → 0.00 |

### 6. Single responsibility and information expert

Each class does one job:

- `Vehicle` / `ParkingSpot` own only their own state and matching rules;
- `ParkingLotService` only orchestrates the flow — no fee formula, no file IO;
- `FileParkingRepository` only reads and writes disk;
- `ConsoleUI` only handles input, output and error messages.

Data is owned by the object that knows it best — "can this vehicle use this spot?" is answered by
`Vehicle`, not judged by the service layer.

---

## Object Model (Member A)

Full version in [docs/model-design.md](docs/model-design.md).

### Inheritance

```text
Vehicle (abstract)                ParkingSpot (abstract)
 ├── Car                            ├── CompactSpot
 ├── Motorcycle                     ├── LargeSpot
 ├── Truck                          └── EvSpot
 └── ElectricCar
```

**Where polymorphism shows up:** `Vehicle` declares the abstract method `canParkIn(ParkingSpot)`
and each of the four subclasses implements it; `ParkingSpot.park()` calls that method instead of
inspecting the vehicle type, so the "who can park where" rule lives in the subclasses and adding a
vehicle type never touches the service layer.

### Spot matching rules

| Vehicle type | Allowed spot types | Preferred type |
|---|---|---|
| `Car` | `COMPACT` | `COMPACT` |
| `Motorcycle` | `COMPACT` | `COMPACT` |
| `Truck` | `LARGE` | `LARGE` |
| `ElectricCar` | `EV`, `COMPACT` | `EV` |

### Allocation algorithm (`FirstFitSpotAllocationPolicy`)

Two passes, both honouring the hard compatibility rule `canPark()`:

1. **Preferred pass** — the first available spot whose type equals
   `vehicle.getPreferredSpotType()`.
2. **Fallback pass** — the first available spot the vehicle can legally use.

So an electric car takes charging spot `E01` rather than the earlier, also-legal `C02`; and when
all charging spots are taken it still falls back to a compact spot instead of being turned away.

The preferred pass is itself guarded by `canPark()`, so a preference can never override a
compatibility rule: a truck prefers `LARGE` and therefore never lands on a compact spot. For
`Car`, `Motorcycle` and `Truck` the preferred type is also the only legal type, so both passes pick
the same spot and the behaviour is plain first-fit, as the contract requires.

### Core invariants

| Class | Invariant |
|---|---|
| `Vehicle` | Plate number cannot be `null` or blank; equal plate means equal vehicle (`equals` / `hashCode` by plate) |
| `ParkingSpot` | Parking on an occupied spot throws `SpotOccupiedException`; a type mismatch throws `SpotTypeMismatchException` |
| `Ticket` | Constructed with status `ACTIVE`; `close()` sets `CLOSED` and records the exit time |

---

## Business Service and Fee Strategies (Member B)

### The seven `ParkingLotService` methods

| Method | Description | Throws |
|---|---|---|
| `parkVehicle(Vehicle)` | check-in: duplicate check → allocate spot → create ticket → persist | `VehicleAlreadyParkedException`, `NoAvailableSpotException` |
| `exitVehicle(String, FeeType, LocalDateTime)` | check-out: find ticket → calculate fee → pay → close ticket → release spot → write record | `VehicleNotParkedException`, `PaymentFailedException` |
| `getAvailableSpots()` | list free spots | — |
| `getActiveTickets()` | list currently parked vehicles | — |
| `getRecords()` | list all parking records | — |
| `getTotalRevenue()` | total revenue | — |
| `findActiveTicket(String)` | find an active ticket by plate | — |

### Check-in flow

```text
parkVehicle(vehicle)
  ├─ 1. repository.findActiveTicketByPlate() exists → VehicleAlreadyParkedException
  ├─ 2. allocationPolicy.allocate(vehicle, spots) finds nothing → NoAvailableSpotException
  ├─ 3. spot.park(vehicle)
  ├─ 4. new Ticket(id, vehicle, spot, now)
  ├─ 5. repository.saveActiveTicket(ticket)
  └─ 6. repository.saveSpots(spots)
```

### Check-out flow

```text
exitVehicle(plate, feeType, exitTime)
  ├─ 1. findActiveTicketByPlate() missing → VehicleNotParkedException
  ├─ 2. feeStrategyFactory.getStrategy(feeType).calculateFee(ticket, exitTime)
  ├─ 3. paymentService.pay(fee) returns false → PaymentFailedException (spot stays occupied)
  ├─ 4. ticket.close(exitTime)
  ├─ 5. release the spot (see the note below)
  ├─ 6. new ParkingRecord(...)
  ├─ 7. repository.saveRecord(record)
  ├─ 8. repository.removeActiveTicket(plate)
  └─ 9. repository.saveSpots(spots)
```

> **Note (a defect that was found and fixed):** `repository.findActiveTicketByPlate()` re-parses a
> `Ticket` from disk, so the `ParkingSpot` it carries is a different instance from the one held in
> `ParkingLotService.spots`. Calling `ticket.getSpot().release()` therefore left the managed spot
> still marked as occupied, and `saveSpots()` wrote that back to disk — a permanently leaked spot.
>
> The fix looks the managed instance up by `spotId` before releasing it. The defect was caught by
> C's integration test `ParkingFlowIntegrationTest` and is covered by a regression test.

> **Note (a second defect that was found and fixed):** when standard input reached end of file — for
> example `java -jar ... < /dev/null`, or a closed terminal — `InputValidator.readLine` raised
> `InvalidInputException`, which `ConsoleUI.start` caught and then retried. The menu reprinted
> forever in a tight loop.
>
> The fix checks `scanner.hasNextLine()` before prompting and leaves the loop with
> `End of input, exiting.`, so the process terminates with status 0. Covered by two regression tests
> in `ParkingFlowIntegrationTest`.

### Payment failure

Payment happens **before** the ticket is closed and the spot released, so on failure:

- the ticket stays `ACTIVE`
- the spot stays occupied
- no parking record is produced

The user can simply retry the check-out; nothing is lost.

---

## Persistence and Console UI (Member C)

### Data file format

All three files are UTF-8, comma separated, one record per line. A missing file — or a missing
parent directory — is created automatically.

**`data/spots.txt`** — spot state

```text
spotId,type,occupied(1/0),currentPlate,currentVehicleType
C01,COMPACT,0,,
C01,COMPACT,1,HK1234,CAR
L01,LARGE,0,,
E01,EV,0,,
```

**`data/active_tickets.txt`** — active tickets

```text
ticketId,plate,vehicleType,spotId,spotType,entryTime
66fc86d4,HK1234,CAR,C01,COMPACT,2026-12-02T20:13:11.2229567
```

**`data/records.txt`** — parking records (append only)

```text
ticketId,plate,spotId,entryTime,exitTime,fee,feeType
66fc86d4,HK1234,C01,2026-12-02T20:13:11.2229567,2026-12-02T23:13:00,15.0,HOURLY
```

Times are stored with `ISO_LOCAL_DATE_TIME` (unambiguous and sortable) and converted to
`yyyy-MM-dd HH:mm` only for display.

### Write safety

`writeLines()` uses **temporary file plus atomic replace**:

```java
Files.write(tempFile, lines, ...);
try {
    Files.move(tempFile, file, REPLACE_EXISTING, ATOMIC_MOVE);
} catch (AtomicMoveNotSupportedException e) {
    Files.move(tempFile, file, REPLACE_EXISTING);   // fallback
}
```

so a crash mid-write can never leave the real file truncated.

### Data restore

`loadSpots()` does not merely read fields — it **rebuilds the object graph**: it instantiates the
right subclass (`CompactSpot` / `LargeSpot` / `EvSpot`), and if the row is marked occupied it
reconstructs the vehicle and calls `park()` to restore the occupied state. `parseTicket()` works
the same way. Any format error while reading is wrapped into `RepositoryException`, never leaked to
the UI as a raw exception.

### Console menu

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

### Default spots

On first run `Main` creates 14 spots:

| Type | Count | IDs |
|---|---|---|
| `COMPACT` | 8 | C01–C08 |
| `LARGE` | 2 | L01–L02 |
| `EV` | 4 | E01–E04 |

---

## Exception Handling

All custom exceptions extend `RuntimeException` and live in `parking.exception`.

| Exception | Owner | Thrown when | Caught in |
|---|---|---|---|
| `SpotOccupiedException` | A | parking on an occupied spot | `ConsoleUI` |
| `SpotTypeMismatchException` | A | vehicle type does not match the spot | `ConsoleUI` |
| `NoAvailableSpotException` | B | no spot can take the vehicle | `ConsoleUI` |
| `VehicleAlreadyParkedException` | B | same plate checks in twice | `ConsoleUI` |
| `VehicleNotParkedException` | B | checking out a vehicle that is not parked | `ConsoleUI` |
| `PaymentFailedException` | B | payment declined | `ConsoleUI` |
| `RepositoryException` | C | file IO failure or corrupted data | `ConsoleUI` |
| `InvalidInputException` | C | invalid user input | `ConsoleUI` |

**The single catch point is `ConsoleUI.start()`.** It catches in layers, so the program **never
crashes on an exception**:

```java
try {
    ...
} catch (InvalidInputException e) {
    System.out.println("[Input error] " + e.getMessage());
} catch (RepositoryException e) {
    System.out.println("[Storage error] " + e.getMessage());
} catch (RuntimeException e) {          // covers every business exception
    System.out.println("[Error] " + messageOf(e));
} catch (Exception e) {
    System.out.println("[System error] " + e.getMessage());
}
```

Verified: an invalid menu choice, a blank plate, a duplicate check-in and a check-out of an
unknown plate all print a friendly message and return to the menu — no crash.

---

## Team Division

| Member | GitHub | Responsibility |
|---|---|---|
| **DONG YIFEI** | [@3314621344](https://github.com/3314621344) | **Domain model and spot matching**: `Vehicle` and its 4 subclasses, `ParkingSpot` and its 3 subclasses, `Ticket`, `ParkingRecord`, the 4 enums, the 2 model exceptions, model unit tests |
| **Wendong YANG** | [@PeterYang-hub](https://github.com/PeterYang-hub) | **Business service and fee strategies**: `FeeStrategy` and its 3 implementations, `FeeStrategyFactory`, `SpotAllocationPolicy` and its implementation, `ParkingLotService`, `PaymentService`, the 4 business exceptions, service and policy unit tests |
| **Haoyu JIANG** | [@infinitemelancholy](https://github.com/infinitemelancholy) | **Persistence, console UI and integration**: `ParkingRepository` and its file implementation, `RepositoryException`, `InvalidInputException`, `InputValidator`, `ConsoleUI`, `ConsolePaymentService`, `Main`, integration tests, README and documentation |

### Code ownership by package

| Package | Owner |
|---|---|
| `parking.model` | A |
| `parking.policy`, `parking.service` | B |
| `parking.repository`, `parking.ui`, `parking.util`, `parking.Main` | C |

Exceptions are attributed to whoever throws them: A two, B four, C two.

---

## Demo Steps

The full script is in [docs/demo-script.md](docs/demo-script.md). The one-command version:

```powershell
.\demo.ps1
```

The script runs the whole flow in order — show free spots → park three vehicle types → list parked
vehicles → check each one out with its fee → show records → show total revenue → restart to prove
data recovery — and prints the real output of every step.

### Manual walkthrough

| Step | Action | Expected result |
|---|---|---|
| 1 | choose `1` to list free spots | 14 free spots (C01–C08, L01–L02, E01–E04) |
| 2 | choose `2`, vehicle type `1` (car), plate `HK1234` | `Parked: spot C01` |
| 3 | choose `2`, vehicle type `3` (truck), plate `HK8888` | allocated `L01` (a truck can only use a large spot) |
| 4 | choose `2`, vehicle type `4` (electric car), plate `HK7777` | allocated `E01` (preferred charging spot, ahead of plain first-fit) |
| 5 | choose `4` to list parked vehicles | 3 vehicles listed |
| 6 | choose `3`, plate `HK1234`, fee type `1` (hourly), exit time `2026-12-02 23:13` | amount due 15.00 HKD (3 h × 5.0) |
| 7 | answer `y` to payment | check-out succeeds, ticket, spot and fee printed |
| 8 | choose `5` to list records | 1 record, fee 15.00 HKD |
| 9 | choose `6` to show revenue | `Total revenue: 15.00 HKD` |
| 10 | choose `7` to quit, then **run the program again** | the remaining 2 vehicles are still parked; spot state and records are restored |

### Exception demo

| Input | Expected message |
|---|---|
| menu input `abc` or `9` | `[Input error] Invalid input: please enter a number between 1 and 7.` |
| blank plate | `[Input error] Plate number cannot be empty.` |
| check in the same plate twice | `[Error] Vehicle HK1234 is already parked` |
| check out a plate that is not parked | `[Error] Vehicle XXX is not parked` |

---

## Test Results

```bash
mvn test
```

```text
[INFO] Running parking.integration.ParkingFlowIntegrationTest
[INFO] Tests run: 9, Failures: 0, Errors: 0, Skipped: 0
[INFO] Running parking.model.ModelTest
[INFO] Tests run: 9, Failures: 0, Errors: 0, Skipped: 0
[INFO] Running parking.policy.SpotAllocationPolicyTest
[INFO] Tests run: 12, Failures: 0, Errors: 0, Skipped: 0
[INFO] Running parking.repository.FileParkingRepositoryTest
[INFO] Tests run: 10, Failures: 0, Errors: 0, Skipped: 0
[INFO] Running parking.service.ParkingLotServiceTest
[INFO] Tests run: 9, Failures: 0, Errors: 0, Skipped: 0
[INFO] Running parking.ui.InputValidatorTest
[INFO] Tests run: 12, Failures: 0, Errors: 0, Skipped: 0
[INFO]
[INFO] Tests run: 61, Failures: 0, Errors: 0, Skipped: 0
[INFO] BUILD SUCCESS
```

| Test class | Count | Coverage |
|---|---|---|
| `model.ModelTest` (A) | 9 | car parks in compact, truck fails in compact, electric car in charging spot, car fails in charging spot, occupying an occupied spot throws, releasing restores availability, ticket closes correctly, equal plates are equal, blank plate rejected |
| `policy.SpotAllocationPolicyTest` (B) | 12 | electric car prefers charging spot, car takes compact, truck skips compact for large, motorcycle takes compact, electric car falls back to compact when charging full, preference never overrides compatibility, occupied preferred spot skipped, no spot throws, released preferred spot is reused, first-fit unchanged for car / car takes second compact / motorcycle |
| `service.ParkingLotServiceTest` (B) | 9 | normal check-in allocates a spot, duplicate check-in throws, full lot throws, unknown check-out throws, hourly rounds up, daily across days, member is 0, payment failure throws, state fully updated after check-out |
| `repository.FileParkingRepositoryTest` (C) | 10 | creates file on start, ticket round-trip, same plate overwritten, ticket removed, record round-trip, spot state restored, corrupted file throws, missing file recreated |
| `ui.InputValidatorTest` (C) | 12 | blank/too-long/whitespace plate, menu number range, date format, vehicle type and fee type options |
| `integration.ParkingFlowIntegrationTest` (C) | 9 | check-in → free spots → check-out → record added → revenue added, duplicate plate, full lot, unknown vehicle check-out, payment failure keeps the spot, restart restores spots and records, restart restores active tickets, menu loop exits at end of input |

**All 61 tests pass.**
