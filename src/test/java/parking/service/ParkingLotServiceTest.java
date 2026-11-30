/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/Classes/Class.java to edit this template
 */
package parking.service;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import parking.exception.*;
import parking.model.*;
import parking.policy.*;
import parking.repository.ParkingRepository;

import java.time.LocalDateTime;
import java.util.*;

import static org.junit.jupiter.api.Assertions.*; 

class ParkingLotServiceTest {

    // --- Fake in-memory repository for testing without C's file implementation ---
    static class FakeRepository implements ParkingRepository {
        Map<String, Ticket> activeTickets = new HashMap<>();
        List<ParkingRecord> records = new ArrayList<>();
        List<ParkingSpot> spots = new ArrayList<>();

        @Override public void saveActiveTicket(Ticket ticket) { activeTickets.put(ticket.getVehicle().getPlateNumber(), ticket); }
        @Override public Optional<Ticket> findActiveTicketByPlate(String plateNumber) { return Optional.ofNullable(activeTickets.get(plateNumber)); }
        @Override public void removeActiveTicket(String plateNumber) { activeTickets.remove(plateNumber); }
        @Override public void saveRecord(ParkingRecord record) { records.add(record); }
        @Override public List<ParkingRecord> findAllRecords() { return records; }
        @Override public void saveSpots(List<ParkingSpot> spots) { this.spots = spots; }
        @Override public List<ParkingSpot> loadSpots() { return spots; }
        @Override public List<Ticket> findAllActiveTickets() { return new ArrayList<>(activeTickets.values()); }
    }

    // --- Fake Payment Service ---
    static class FakePaymentService implements PaymentService {
        boolean shouldSucceed = true;
        @Override public boolean pay(double amount) { return shouldSucceed; }
    }

    private ParkingLotService service;
    private FakeRepository repository;
    private FakePaymentService paymentService;
    private List<ParkingSpot> spots;

    @BeforeEach
    void setUp() {
        repository = new FakeRepository();
        paymentService = new FakePaymentService();
        
        // Prepare spots: 2 Compact, 1 Large, 1 EV
        spots = new ArrayList<>(Arrays.asList(
                new CompactSpot("C1"), new CompactSpot("C2"),
                new LargeSpot("L1"), new EvSpot("E1")
        ));
        repository.saveSpots(spots);

        service = new ParkingLotService(repository, new FirstFitSpotAllocationPolicy(),
                new FeeStrategyFactory(), spots, paymentService);
    }

    @Test
    void normalEntryShouldAssignSpot() {
        Car car = new Car("B11111");
        Ticket ticket = service.parkVehicle(car);
        assertNotNull(ticket);
        assertEquals("C1", ticket.getSpot().getSpotId());
        assertTrue(repository.findActiveTicketByPlate("B11111").isPresent());
    }

    @Test
    void duplicateEntryShouldThrow() {
        Car car = new Car("B11111");
        service.parkVehicle(car);
        assertThrows(VehicleAlreadyParkedException.class, () -> service.parkVehicle(car));
    }

    @Test
    void fullLotShouldThrowNoAvailableSpotException() {
        // Fill all compact spots
        service.parkVehicle(new Car("B1"));
        service.parkVehicle(new Car("B2"));
        // Third car should fail
        assertThrows(NoAvailableSpotException.class, () -> service.parkVehicle(new Car("B3")));
    }

    @Test
    void exitWithoutEntryShouldThrow() {
        assertThrows(VehicleNotParkedException.class, 
                () -> service.exitVehicle("B99999", FeeType.HOURLY, LocalDateTime.now()));
    }

    @Test
    void hourlyFeeShouldRoundUp() {
        Car car = new Car("B11111");
        LocalDateTime entryTime = LocalDateTime.of(2026, 1, 1, 10, 0);
        Ticket ticket = new Ticket("T1", car, new CompactSpot("C1"), entryTime);
        
        HourlyFeeStrategy strategy = new HourlyFeeStrategy();
        // 61 minutes -> 2 hours -> 5 * 2 = 10.0
        assertEquals(10.0, strategy.calculateFee(ticket, entryTime.plusMinutes(61)));
    }

    @Test
    void dailyFeeShouldRoundUp() {
        Car car = new Car("B11111");
        LocalDateTime entryTime = LocalDateTime.of(2026, 1, 1, 10, 0);
        Ticket ticket = new Ticket("T1", car, new CompactSpot("C1"), entryTime);
        
        DailyFeeStrategy strategy = new DailyFeeStrategy();
        // 25 hours -> 2 days -> 30 * 2 = 60.0
        assertEquals(60.0, strategy.calculateFee(ticket, entryTime.plusHours(25)));
    }

    @Test
    void memberFeeShouldBeZero() {
        Car car = new Car("B11111");
        LocalDateTime entryTime = LocalDateTime.of(2026, 1, 1, 10, 0);
        Ticket ticket = new Ticket("T1", car, new CompactSpot("C1"), entryTime);
        
        MemberFeeStrategy strategy = new MemberFeeStrategy();
        assertEquals(0.0, strategy.calculateFee(ticket, entryTime.plusHours(100)));
    }

    @Test
    void paymentFailedShouldThrow() {
        Car car = new Car("B11111");
        service.parkVehicle(car);
        paymentService.shouldSucceed = false;
        
        assertThrows(PaymentFailedException.class, 
                () -> service.exitVehicle("B11111", FeeType.HOURLY, LocalDateTime.now()));
    }

    @Test
    void successfulExitShouldUpdateEverything() {
        Car car = new Car("B11111");
        Ticket ticket = service.parkVehicle(car);
        String spotId = ticket.getSpot().getSpotId();

        service.exitVehicle("B11111", FeeType.HOURLY, LocalDateTime.now().plusHours(2));

        // 1. Spot released
        assertTrue(spots.stream().filter(s -> s.getSpotId().equals(spotId)).findFirst().get().isAvailable());
        // 2. Active ticket removed
        assertTrue(repository.findActiveTicketByPlate("B11111").isEmpty());
        // 3. Record added
        assertEquals(1, repository.findAllRecords().size());
        // 4. Revenue increased
        assertTrue(service.getTotalRevenue() > 0);
    }
}
