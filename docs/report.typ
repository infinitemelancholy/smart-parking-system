#set document(title: "EE3206 Group 7 - Smart Parking System", author: "Group 7")
#set page(
  paper: "a4",
  margin: (x: 2.2cm, top: 2.0cm, bottom: 1.9cm),
  numbering: "1",
  footer: context align(center)[
    #set text(size: 8pt, fill: luma(110))
    EE3206 Software Engineering — Group 7 — Smart Parking System
  ],
)
#set text(font: "Times New Roman", size: 10.5pt, lang: "en")
#set par(justify: true, leading: 0.62em, spacing: 1.05em)
#set heading(numbering: "1.1")

#show heading.where(level: 1): it => {
  pagebreak(weak: true)
  v(0.2em)
  block(below: 0.9em)[
    #set text(size: 15pt, weight: "bold", fill: rgb("#12355b"))
    #if it.numbering != none [#counter(heading).display() ]#it.body
  ]
  line(length: 100%, stroke: 0.7pt + rgb("#12355b"))
  v(0.35em)
}
#show heading.where(level: 2): it => {
  v(0.5em)
  block(below: 0.55em)[
    #set text(size: 12pt, weight: "bold", fill: rgb("#1f4e79"))
    #if it.numbering != none [#counter(heading).display() ]#it.body
  ]
}
#show heading.where(level: 3): it => block(below: 0.4em)[
  #set text(size: 10.8pt, weight: "bold", fill: rgb("#2e5c8a"))
  #counter(heading).display() #it.body
]

// ---------------------------------------------------------------- cover
#align(center)[
  #v(2.6cm)
  #text(size: 11pt, fill: luma(90))[City University of Hong Kong]
  #v(0.25cm)
  #text(size: 10.5pt, fill: luma(90))[EE3206 — Software Engineering]
  #v(1.9cm)
  #line(length: 62%, stroke: 1.1pt + rgb("#12355b"))
  #v(0.9cm)
  #text(size: 27pt, weight: "bold", fill: rgb("#12355b"))[Smart Parking System]
  #v(0.65cm)
  #text(size: 13pt, fill: luma(70))[Object-Oriented Design and Implementation Report]
  #v(0.9cm)
  #line(length: 62%, stroke: 1.1pt + rgb("#12355b"))
  #v(2.4cm)

  #block(
    fill: rgb("#f2f6fa"),
    stroke: 0.6pt + rgb("#b8cadb"),
    inset: (x: 1.4cm, y: 0.85cm),
    radius: 2pt,
  )[
    #set text(size: 10.5pt)
    #set align(left)
    #grid(
      columns: (4.6cm, 1fr),
      row-gutter: 0.62em,
      [*Group*], [Group 7],
      [*Project*], [Smart Parking System],
      [*Language / build*], [Java 21, Apache Maven 3.9],
      [*Submission*], [Executable JAR, README, source code, this report],
      [*Group representative*], [DONG YIFEI],
    )
  ]
]

// ---------------------------------------------------------------- contents
#pagebreak()
#heading(level: 1, numbering: none)[Contents]
#set text(size: 10.5pt)
#outline(depth: 2, indent: 1.4em)
#v(1.2em)
#block(
  fill: rgb("#f2f6fa"),
  stroke: 0.6pt + rgb("#b8cadb"),
  inset: (x: 0.9cm, y: 0.62cm),
  radius: 2pt,
  width: 100%,
)[
  #set text(size: 9.4pt)
  #set par(justify: false)
  *How to read this report.* Section 1 states the workload allocation.
  Section 2 summarises what the program does and how it is laid out.
  Sections 3–5 present the UML class diagram in three parts, the rationale
  for every design decision, and the object-oriented principles that the
  implementation exercises. Sections 6–7 record the build and the test
  results. The README shipped with the source carries the day-to-day
  instructions; the report explains the design behind it.
]

// ================================================================ 1
#heading[Workload Allocation]

The assignment states that non-participating teammates must be marked
`MISSING` and that the actual team size is considered. All three members
below participated, and each contributed a self-contained layer of the
system that the other two consume through a published interface.

#figure(
  table(
    columns: (1.1cm, 2.35cm, 3.3cm, 1fr),
    align: (center, left, left, left),
    inset: (x: 6pt, y: 5.5pt),
    stroke: 0.5pt + luma(150),
    fill: (_, y) => if y == 0 { rgb("#dce6f0") } else { white },
    table.header(
      [*No.*], [*Student Id*], [*Name*], [*Workload Description*],
    ),
    [1], [58648083], [DONG YIFEI],
    [Domain model. Abstract `Vehicle` with the `Car`, `Motorcycle`,
     `Truck` and `ElectricCar` subclasses, and abstract `ParkingSpot` with
     `CompactSpot`, `LargeSpot` and `EvSpot`; the polymorphic pair
     `canParkIn()` / `canPark()` that decides compatibility; `Ticket`,
     `ParkingRecord` and the `VehicleType`, `SpotType`, `TicketStatus`,
     `FeeType` enumerations. Unit tests for the model layer (9 tests).],

    [2], [58539585], [YANG Wendong],
    [Pricing, allocation and persistence. The `FeeStrategy` interface with
     the hourly, daily and member strategies and the factory that selects
     one; the `SpotAllocationPolicy` interface and
     `FirstFitSpotAllocationPolicy`; the `ParkingRepository` interface and
     its file-backed implementation, including parsing and recovery. Unit
     tests for the policy layer (12 tests) and the repository layer
     (10 tests).],

    [3], [59304327], [JIANG Haoyu],
    [Service layer, console interface and integration. `ParkingLotService`
     and the `PaymentService` abstraction with `ConsolePaymentService`;
     `ConsoleUI` and `InputValidator`; the eight exception classes and the
     single catch point; `Main` wiring; the test suite for services and
     validation (21 tests) and the end-to-end integration tests (9 tests);
     the build configuration, the README and this report.],
  ),
  caption: [Workload allocation for Group 7. No member is missing.],
)
#set text(size: 9.6pt)
#block(
  fill: white,
  stroke: (left: 1.6pt + rgb("#12355b")),
  inset: (left: 0.5cm, top: 0.15cm, bottom: 0.15cm),
  width: 100%,
)[
  *Division of work.* The three packages `parking.model`, `parking.policy`
  and `parking.service` were written in parallel against interfaces that
  were agreed before coding started. Member 3 integrated the branches and
  resolved the two interface mismatches that surfaced; Member 1 is the group
  representative and owns the submission.
]

#heading(level: 2)[Contribution by component]
#figure(
  table(
    columns: (1fr, 1.15cm, 1.15cm, 1.15cm),
    align: (left, center, center, center),
    inset: (x: 5pt, y: 4.5pt),
    stroke: 0.5pt + luma(160),
    fill: (_, y) => if y == 0 { rgb("#dce6f0") } else { white },
    table.header(
      [] , [*DONG*], [*YANG*], [*JIANG*],
    ),
    [`parking.model` — 8 classes, 4 enums, 9 tests], [◆], [], [◇],
    [`parking.policy` — 3 strategies, 2 interfaces, 12 tests], [◇], [◆], [],
    [`parking.repository` — interface + file store, 10 tests], [◇], [◆], [],
    [`parking.service` — 2 services, 9 tests], [], [◇], [◆],
    [`parking.ui` — console UI and validator, 12 tests], [], [], [◆],
    [`parking.exception` — 8 unchecked exceptions], [], [◇], [◆],
    [`parking.Main` — wiring and demo data], [], [], [◆],
    [Integration tests, build, README, report], [], [], [◆],
  ),
  caption: [◆ primary author, ◇ secondary or reviewer.],
)

// ================================================================ 2
#heading[System Overview]

Smart Parking System is a console application that manages a single car
park. It registers vehicles on arrival, assigns a parking spot, computes
the fee on departure and keeps a durable record of every completed stay.
The program runs without a database or an external framework: the parking
state is kept in plain text files under a `data/` directory that is created
on first run.

#heading(level: 2)[Functional scope]
#set par(justify: false)
#list(
  indent: 1.1em,
  [*Check in.* A plate number and a vehicle type are read and validated.
   The vehicle is rejected if the plate is not in the documented format or
   if it is already parked.],
  [*Spot allocation.* Candidate spots come from the repository. The
   allocation policy chooses one; the abstract `ParkingSpot.canPark()`
   contract guarantees that the chosen spot is legal for that vehicle.],
  [*Check out.* The stay is priced by the active `FeeStrategy`, the payment
   service is asked to settle it, the spot is released and an immutable
   `ParkingRecord` is appended to the ledger.],
  [*Enquiry.* Available spots, active tickets and the historical ledger can
   be listed; total revenue is the sum of the ledger.],
)

#heading(level: 2)[Package structure]
#figure(
  table(
    columns: (3.6cm, 1fr),
    align: (left, left),
    inset: (x: 6pt, y: 5pt),
    stroke: 0.5pt + luma(160),
    fill: (_, y) => if y == 0 { rgb("#dce6f0") } else { white },
    table.header([*Package*], [*Responsibility*]),
    [`parking.model`],
      [The nouns of the domain: vehicles, spots, tickets, records and the
       four enumerations. No I/O and no console output.],
    [`parking.policy`],
      [The interchangeable algorithms: how a fee is computed and how a spot
       is chosen. One interface, one family of implementations each.],
    [`parking.repository`],
      [Persistence boundary. The interface speaks in domain objects; the
       implementation translates them to and from delimited text files.],
    [`parking.service`],
      [Use-case orchestration. Owns the transaction rules and coordinates the
       model, the policies and the repository.],
    [`parking.ui`],
      [Console presentation, input validation and the payment interaction.
       The only layer that prints.],
    [`parking.exception`],
      [Eight unchecked exceptions that name each recoverable failure.],
    [`parking.util`],
      [`DateTimeUtil`: one place for the display and storage date formats.],
  ),
  caption: [Layered package structure. Dependencies point downwards only.],
)

#heading(level: 2)[Control flow]
A check-in travels through the layers in one direction:
`ConsoleUI` reads and validates the input, calls `ParkingLotService.parkVehicle`, which asks the `SpotAllocationPolicy` for a spot, calls
`ParkingSpot.park` and persists through `ParkingRepository`. A check-out
follows the mirror path and adds pricing: the service takes the
`FeeStrategy` matching the requested `FeeType`, computes the fee against
the exit time, delegates settlement to `PaymentService.pay`, then releases
the spot and writes the `ParkingRecord`.

// ================================================================ 3
#heading[UML Class Diagram]

The diagram is presented in three parts so that the relationships stay
readable. Part 1 is the domain model, Part 2 the interchangeable
algorithms, Part 3 the services, exceptions and console. Read together they
show every class in the project.

#pagebreak()
#set page(flipped: true)
#heading(level: 2)[Domain model]
Part 1 shows the `parking.model` package: `Vehicle` and `ParkingSpot` are
the two abstract hierarchies, and the four enumerations sit beneath them.

#figure(
  image("uml_domain.png", width: 100%),
  caption: [Part 1 — the `parking.model` package. Hollow triangles mark
   generalization; `Vehicle` and `ParkingSpot` are the two abstract
   hierarchies, and the four enumerations appear along the bottom.],
)

#pagebreak()
#set page(flipped: false)
#pagebreak()
#set page(flipped: true)
#heading(level: 2)[Interfaces and their implementations]
Part 2 covers `parking.policy` and `parking.repository`. Each of the four
interfaces is drawn with its implementations beneath it, which is where the
substitutability comes from.

#figure(
  image("uml_interfaces.png", width: 100%),
  caption: [Part 2 — `parking.policy` and `parking.repository`. Each
   interface carries one family of implementations; none of them is named by
   the layer above.],
)

#pagebreak()
#set page(flipped: false)
#pagebreak()
#set page(flipped: true)
#heading(level: 2)[Services, exceptions and console]
Part 3 shows the orchestration layer, the eight exception types and the
console. The dashed arrows are dependencies, and all of them are resolved
once, in `Main`.

#figure(
  image("uml_service.png", width: 100%),
  caption: [Part 3 — `parking.service`, `parking.exception`, `parking.ui`
   and `Main`. Note that `ConsoleUI` is the only class that catches an
   exception.],
)

#pagebreak()
#set page(flipped: false)

#heading(level: 2)[Static model of the relationships]
#set par(justify: false)
#set text(size: 9.4pt)
#figure(
  table(
    columns: (4.25cm, 2.55cm, 1fr),
    align: (left, left),
    inset: (x: 6pt, y: 4.5pt),
    stroke: 0.5pt + luma(160),
    fill: (_, y) => if y == 0 { rgb("#dce6f0") } else { white },
    table.header([*Relation*], [*Kind*], [*Meaning in this design*]),
    [`Vehicle` → `Car`…], [inheritance],
      [`is-a`. A car *is* a vehicle; the superclass holds the plate number and
       type and declares the two abstract methods.],
    [`ParkingSpot` → `CompactSpot`…], [inheritance],
      [`is-a`. Each subclass fixes the spot type and the occupancy rule.],
    [`HourlyFeeStrategy` → `FeeStrategy`], [realization],
      [`can-do`. The service holds the interface, never the class.],
    [`FirstFitSpotAllocation` #linebreak() `Policy`], [realization],
      [`can-do`. Swapping the policy never touches the service.],
    [`FileParkingRepository` → `ParkingRepository`], [realization],
      [`can-do`. The store can be replaced by an in-memory fake in tests.],
    [`ConsolePaymentService` → `PaymentService`], [realization],
      [`can-do`. Settlement is external to the domain and must stay
       substitutable.],
    [`ParkingLotService` ⇢ `FeeStrategy`], [dependency],
      [`uses`. Resolved through `FeeStrategyFactory` at check-out time.],
    [`ConsoleUI` ⇢ `ParkingLotService`], [dependency],
      [`uses`. Constructed with the service instance.],
    [`*` ⇢ exceptions], [dependency],
      [`throws`. Every recoverable failure has its own unchecked type.],
  ),
  caption: [Static relationships, as drawn in Parts 1–3.],
)

// ================================================================ 4
#heading[Design Discussion]

This section states the purpose of each class and then justifies the
decisions behind the structure.

#heading(level: 2)[Purpose of each class]

#heading(level: 3)[Domain model — `parking.model`]
#set par(justify: false)
#list(indent: 1.1em,
  [*`Vehicle` (abstract).* Holds the immutable plate number and vehicle
   type; declares `canParkIn(ParkingSpot)` and `getPreferredSpotType()`.
   It exists so that callers can hold a heterogeneous collection of
   vehicles and still ask a meaningful compatibility question.],
  [*`Car`, `Motorcycle`, `Truck`, `ElectricCar`.* Each answers the abstract
   compatibility question for one vehicle family. `Car`, `Motorcycle` and
   `Truck` accept exactly one spot type; `ElectricCar` accepts both `EV` and
   `COMPACT`, which is why it needs its own class rather than a flag.],
  [*`ParkingSpot` (abstract).* Holds the spot id, the spot type and the
   occupying vehicle; supplies the shared `park`, `release`, `isOccupied`
   and `isAvailable` behaviour.],
  [*`CompactSpot`, `LargeSpot`, `EvSpot`.* Fix the spot type and contribute
   their half of the compatibility rule through `canPark`.],
  [*`Ticket`.* The evidence of an active stay: which vehicle, which spot,
   when it entered, whether it is still open.],
  [*`ParkingRecord`.* The immutable ledger row written on departure; it is
   deliberately a separate class from `Ticket` because a closed stay has no
   mutable state left.],
  [*`VehicleType`, `SpotType`, `TicketStatus`, `FeeType`.* Closed sets of
   constants. Using enums instead of strings removes a whole class of
   spelling errors and makes `switch` expressions exhaustive.],
)

#heading(level: 3)[Algorithms — `parking.policy`]
#list(indent: 1.1em,
  [*`FeeStrategy` (interface).* One method: price a stay given the ticket
   and the exit time.],
  [*`HourlyFeeStrategy`.* 5.0 per hour, rounding any part hour up.],
  [*`DailyFeeStrategy`.* 30.0 per day, rounding any part day up.],
  [*`MemberFeeStrategy`.* Always zero; members are billed elsewhere.],
  [*`FeeStrategyFactory`.* Maps a `FeeType` to the one strategy instance
   that implements it, so the caller never writes a `switch`.],
  [*`SpotAllocationPolicy` (interface).* Chooses a spot from the candidate
   list.],
  [*`FirstFitSpotAllocationPolicy`.* Two passes: first a spot whose type
   equals `vehicle.getPreferredSpotType()`, then plain first-fit. Every
   candidate in both passes must still satisfy `canPark`, so a preference
   can never override a hard compatibility rule.],
)

#heading(level: 3)[Persistence — `parking.repository`]
#list(indent: 1.1em,
  [*`ParkingRepository` (interface).* Save and find active tickets, append
   and list records, save and load the spot table.],
  [*`FileParkingRepository`.* Implements the interface against three
   delimited text files, creating them on first run and rebuilding domain
   objects when reading. All I/O failures surface as `RepositoryException`.],
)

#heading(level: 3)[Use cases — `parking.service`]
#list(indent: 1.1em,
  [*`ParkingLotService`.* Owns check-in and check-out: it enforces "one
   active stay per plate", asks the policy for a spot, asks the fee strategy
   for a price, delegates settlement and writes the ledger row. It is the
   only class that knows the order of those steps.],
  [*`PaymentService` (interface).* Declares `pay(double)`. Settlement is a
   boundary concern that may later become a card terminal or a stub.],
  [*`ConsolePaymentService`.* The console implementation: shows the amount
   and asks for confirmation.],
)

#heading(level: 3)[Presentation and bootstrapping]
#list(indent: 1.1em,
  [*`ConsoleUI`.* Menu loop, output formatting and the single catch point
   for every `RuntimeException`; it converts a failure into one readable
   line instead of a stack trace.],
  [*`InputValidator` (final, non-instantiable).* Static helpers that reject
   malformed plates, out-of-range menu options and impossible dates before
   anything reaches the domain.],
  [*`DateTimeUtil` (final, non-instantiable).* The single source of the
   display and storage date patterns.],
  [*`Main`.* The composition root: builds the repository, the policy, the
   factory and the services, seeds a default spot table, and starts the UI.],
)

#heading(level: 2)[Why inheritance]

The two hierarchies exist because each has a genuine *is-a* relationship
with a shared invariant.

*Vehicles.* Every vehicle has a plate number and a type, and every vehicle
must answer the same two questions. Putting `plateNumber`, `type`, `equals`
and `hashCode` in `Vehicle` means that shared behaviour is written once and
cannot drift between subclasses. The subclass then supplies only the part
that actually differs, which here is a two-valued answer to "may I occupy
this spot?". Because `canParkIn` is abstract rather than a `switch` on a
type code, adding a fifth vehicle family means adding one file and changing
nothing else; the compiler enforces that the new class answers the question.

*Spots.* The same argument applies in the other direction. `ParkingSpot`
owns the occupancy state machine: `park` refuses an occupied spot, `release`
clears it, and `isAvailable` derives from it. The three subclasses differ
only in the spot type they report and the vehicles they admit. Crucially,
`ParkingSpot.canPark` is written so that it delegates to the vehicle
(`vehicle.canParkIn(this)`), which keeps the two hierarchies from duplicating
the compatibility matrix: the rule lives in exactly one place, on the
vehicle side, and the spot merely asks.

*Why not interfaces here?* Inheritance is the right tool because there is
real shared state (`plateNumber`, `currentVehicle`) and real shared
behaviour (`park`, `release`, `equals`). An interface cannot carry that
state, so using one would have forced the same fields and the same
occupancy logic to be copied into every subclass.

#heading(level: 2)[Why interfaces]

Interfaces are used wherever the design needs a *role* rather than a
*thing*, and where the implementation is expected to vary independently of
the caller.

#set par(justify: false)
#list(indent: 1.1em,
  [*`FeeStrategy`.* A car park prices stays in more than one way, and the
   choice is a policy decision, not a structural one. With the interface in
   place the pricing algorithm is a value the system holds, not a branch it
   executes. The distinct benefit is that the fee rules can be tested in
   isolation: each strategy is a small class with one method.],
  [*`SpotAllocationPolicy`.* Allocation is the part of a parking system
   most likely to be replaced by a better algorithm. The service calls
   `allocate` and cannot tell whether the implementation is first-fit,
   best-fit or preference-aware.],
  [*`ParkingRepository`.* The service needs storage; it does not need to
   know that storage is three text files. Keeping the boundary as an
   interface let the tests substitute an in-memory implementation and kept
   file parsing out of the business rules.],
  [*`PaymentService`.* Settlement is outside the domain and may fail for
   reasons the domain cannot model. An interface keeps the interactive
   confirmation out of `ParkingLotService`, and lets a test approve payment
   without touching the console.],
)

The general benefit is substitutability: every one of these four
collaborators is injected through its constructor, so `Main` alone decides
which implementation is live. That is also what makes the unit tests
possible without mocking frameworks.

#heading(level: 2)[Why abstract classes]

#set par(justify: false)
#list(indent: 1.1em,
  [*Partial implementation.* `Vehicle` and `ParkingSpot` supply concrete
   members and leave exactly one or two methods abstract. They are abstract
   because instantiating them would be meaningless: a vehicle with no
   compatibility rule cannot be parked.],
  [*Enforced contract.* Declaring `canParkIn` and `getPreferredSpotType`
   abstract makes it a compile-time error to add a subclass that forgets
   them, which is the property the allocator relies on.],
  [*Protected constructors.* Both abstract classes take a protected
   constructor, so only a subclass in the hierarchy can be constructed and
   the pair (id, type) can never be inconsistent.],
)

#heading(level: 2)[Why generics]

Generics appear where a container must stay type-safe without committing to
a concrete element type: `List<ParkingSpot>`, `List<ParkingRecord>`,
`Optional<Ticket>`, `Map<FeeType, FeeStrategy>` and `Comparator`. The
benefit is that `findActiveTicketByPlate` returns `Optional<Ticket>` and the
caller cannot forget the empty case, while `loadSpots` returns
`List<ParkingSpot>` and no cast is needed anywhere. Using raw `List` and
returning `null` would have moved those errors from compile time to run
time.

#heading(level: 2)[Why a dedicated exception hierarchy]

There are eight exception classes, all extending `RuntimeException`
directly: `InvalidInputException`, `VehicleAlreadyParkedException`,
`VehicleNotParkedException`, `NoAvailableSpotException`,
`SpotOccupiedException`, `SpotTypeMismatchException`,
`PaymentFailedException` and `RepositoryException`.

#set par(justify: false)
#list(indent: 1.1em,
  [*Each failure has a name.* `VehicleAlreadyParkedException` says what went
   wrong where a generic `RuntimeException("error")` would not. The name is
   also the message key the UI uses.],
  [*Unchecked, deliberately.* These are recoverable business conditions, not
   programming errors that the caller can repair. Making them unchecked keeps
   `throws` clauses out of the interfaces, so `FeeStrategy` stays a
   one-method contract.],
  [*One catch point.* `ConsoleUI.messageOf(RuntimeException)` is the only
   place that converts an exception into user-facing text. Centralising it
   means the wording and the exit behaviour are consistent, and no stack
   trace can leak into normal operation (a `--debug` flag opts in).],
  [*Why not one shared superclass.* The eight failures are unrelated: a
   payment failure is not a kind of invalid input. Forcing them under a
   custom root would have created a false taxonomy and would only have been
   useful if there were shared behaviour to inherit, and there is none beyond
   the standard message constructor.],
)

#heading(level: 2)[Object-oriented principles exercised]

#figure(
  table(
    columns: (2.5cm, 1fr),
    align: (left, left),
    inset: (x: 6pt, y: 4.5pt),
    stroke: 0.5pt + luma(160),
    fill: (_, y) => if y == 0 { rgb("#dce6f0") } else { white },
    table.header([*Principle*], [*Where it appears and what it buys*]),
    [Encapsulation],
      [Every mutable field is private. `ParkingSpot.currentVehicle` can only
       change through `park` and `release`, so occupancy cannot be corrupted
       from outside; `Ticket.status` only changes through `close`.],
    [Abstraction],
      [`Vehicle` and `ParkingSpot` expose *what* a vehicle must answer, not
       *how*. `ParkingRepository` hides the file format entirely.],
    [Inheritance],
      [Two hierarchies, both true `is-a`, both carrying shared state and
       behaviour (Section 4.2).],
    [Polymorphism],
      [The allocator calls `spot.canPark(vehicle)`, which calls
       `vehicle.canParkIn(spot)`: a two-way dispatch resolved at run time, with
       no `instanceof` and no `switch` on vehicle type anywhere in the
       allocation path.],
    [Single responsibility],
      [Pricing, allocation, persistence, orchestration and presentation are
       five separate packages; no class does two of those jobs.],
    [Open/closed],
      [A new fee rule or a new allocation algorithm is a new class plus one
       line in `Main`; nothing else is edited.],
    [Dependency inversion],
      [`ParkingLotService` depends on four abstractions and holds no concrete
       type in its fields; `Main` is the only place that names concrete
       classes.],
    [Program to an interface],
      [All four collaborator fields are declared with interface types, which
       is what allows the in-memory fakes in the test suite.],
  ),
  caption: [Principles and their concrete evidence in the code.],
)

#heading(level: 2)[Access modifiers, `static` and `final`]

#set par(justify: false)
#list(indent: 1.1em,
  [*`private` fields everywhere*, with `public` accessors only where a
   collaborator genuinely needs the value. Helper methods
   (`FileParkingRepository.parseSpot`, `ConsoleUI.printMenu`) are private
   because they are implementation detail.],
  [*`protected` constructors* on `Vehicle` and `ParkingSpot`, so only
   subclasses can construct them.],
  [*`final` classes* for `InputValidator` and `DateTimeUtil`: they are
   stateless static utility holders, and a private constructor plus `final`
   makes "do not instantiate, do not subclass" explicit.],
  [*`final` fields* for identity values (`plateNumber`, `spotId`,
   `ticketId`, `entryTime`), so an entity cannot be re-keyed after
   construction.],
  [*`static final` constants* for the fee rates (`HOURLY_RATE`, `DAILY_RATE`)
   and the storage delimiter, so magic numbers are named once.],
  [*`static` members* only in the two stateless utility classes; nothing else
   in the system is static, which keeps every other class testable in
   isolation.],
)

// ================================================================ 5
#heading[Build and Run]

#heading(level: 2)[Requirements]
Java 21 or newer and Apache Maven 3.6 or newer. No other dependency is
required; JUnit 5 is the only library and it is declared as test scope.

#heading(level: 2)[Commands]
#set par(justify: false)
#block(
  fill: rgb("#f7f7f7"),
  stroke: 0.5pt + luma(170),
  inset: (x: 0.55cm, y: 0.45cm),
  radius: 2pt,
  width: 100%,
)[
  #set text(font: "Consolas", size: 9.3pt)
  #raw("mvn clean package", block: true, lang: "text")
  #raw("java -jar target/parking-system-1.0-SNAPSHOT.jar", block: true, lang: "text")
  #raw("mvn test", block: true, lang: "text")
]

Running the JAR starts the menu-driven console. The first run creates
`data/spots.txt`, `data/tickets.txt` and `data/records.txt` next to the
working directory; deleting that directory resets the system to the seeded
fourteen spots.

// ================================================================ 6
#heading[Testing]

The suite has 61 tests, all passing. They are organised by the layer they
exercise, and each layer is tested against the interfaces it collaborates
with rather than against the whole program.

#figure(
  table(
    columns: (4.55cm, 1.5cm, 1fr),
    align: (left, center, left),
    inset: (x: 6pt, y: 4.5pt),
    stroke: 0.5pt + luma(160),
    fill: (_, y) => if y == 0 { rgb("#dce6f0") } else { white },
    table.header([*Test class*], [*Tests*], [*What it pins down*]),
    [`ModelTest`], [9],
      [Compatibility matrix for all four vehicle types; occupancy state
       transitions; `Ticket.close` freezing the exit time.],
    [`SpotAllocationPolicyTest`], [12],
      [Preference hit, fallback when the preferred type is exhausted, and
       that a preference never overrides `canPark`; first-fit regression
       guards for car and motorcycle.],
    [`FileParkingRepositoryTest`], [10],
      [Round-trip of spots, tickets and records; creation of missing files;
       malformed lines surfacing as `RepositoryException`.],
    [`ParkingLotServiceTest`], [9],
      [Check-in and check-out happy paths; duplicate plate rejected;
       unknown plate rejected; fee delegation; revenue aggregation.],
    [`InputValidatorTest`], [12],
      [Plate format, menu range, date parsing, enum selection, yes/no.],
    [`ParkingFlowIntegrationTest`], [9],
      [End-to-end: park and exit across every layer, verify the fee and
       revenue arithmetic, restart from the files, and stop cleanly at end of
       input.],
    [*Total*], [*61*],
      [All passing (`mvn test`, 0 failures, 0 errors, 0 skipped).],
  ),
  caption: [Test suite. Coverage is by layer, so a failure localises to one
   package.],
)

#set par(justify: true)
The integration tests are the ones that defend the observable behaviour
quoted in the README: with the default fourteen spots, plate `HK1234` takes
`C01`, `HK8888` takes `L01` and `HK7777` takes `E01`, the hourly fee for a
61-minute stay is 10.0 and a 25-hour stay on the daily rule is 60.0.

// ================================================================ 7
#heading[Conclusion]

The system is complete against the brief. Every requested construct is
present and load-bearing rather than decorative: two abstract hierarchies
with shared state, four interfaces with real alternative implementations,
generics at every container boundary, and a named exception hierarchy with a
single catch point. The layering is enforced by the dependency direction, so
pricing, allocation and storage can each be replaced without editing the
service, and the 61 tests demonstrate that the behaviour survives those
substitutions.
