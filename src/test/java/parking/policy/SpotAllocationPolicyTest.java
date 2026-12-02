package parking.policy;

import org.junit.jupiter.api.Test;
import parking.exception.NoAvailableSpotException;
import parking.model.Car;
import parking.model.CompactSpot;
import parking.model.ElectricCar;
import parking.model.EvSpot;
import parking.model.LargeSpot;
import parking.model.Motorcycle;
import parking.model.ParkingSpot;
import parking.model.Truck;

import java.util.ArrayList;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class SpotAllocationPolicyTest {

    private final SpotAllocationPolicy policy = new FirstFitSpotAllocationPolicy();

    /** Mirrors Main's default layout: compact spots first, charging spots last. */
    private List<ParkingSpot> defaultLayout() {
        List<ParkingSpot> spots = new ArrayList<>();
        spots.add(new CompactSpot("C01"));
        spots.add(new CompactSpot("C02"));
        spots.add(new LargeSpot("L01"));
        spots.add(new EvSpot("E01"));
        return spots;
    }

    @Test
    void electricCarGetsChargingSpotEvenWhenCompactComesFirst() {
        ParkingSpot spot = policy.allocate(new ElectricCar("HK7777"), defaultLayout());
        assertEquals("E01", spot.getSpotId());
        assertEquals(parking.model.SpotType.EV, spot.getType());
    }

    @Test
    void carStillGetsItsOnlyLegalType() {
        ParkingSpot spot = policy.allocate(new Car("HK1234"), defaultLayout());
        assertEquals("C01", spot.getSpotId());
    }

    @Test
    void truckGetsLargeSpotSkippingCompact() {
        ParkingSpot spot = policy.allocate(new Truck("HK8888"), defaultLayout());
        assertEquals("L01", spot.getSpotId());
    }

    @Test
    void motorcycleGetsCompactSpot() {
        ParkingSpot spot = policy.allocate(new Motorcycle("HK5555"), defaultLayout());
        assertEquals("C01", spot.getSpotId());
    }

    @Test
    void electricCarFallsBackToCompactWhenChargingSpotsFull() {
        List<ParkingSpot> spots = defaultLayout();
        ParkingSpot evSpot = spots.stream()
                .filter(s -> s.getSpotId().equals("E01"))
                .findFirst().orElseThrow();
        evSpot.park(new ElectricCar("HK0001"));

        ParkingSpot allocated = policy.allocate(new ElectricCar("HK7777"), spots);
        assertEquals("C01", allocated.getSpotId());
        assertEquals(parking.model.SpotType.COMPACT, allocated.getType());
    }

    @Test
    void preferenceNeverOverridesCompatibility() {
        // Only compact spots remain. A truck prefers LARGE but must not be given COMPACT.
        List<ParkingSpot> spots = List.of(new CompactSpot("C01"));
        assertThrows(NoAvailableSpotException.class, () -> policy.allocate(new Truck("HK8888"), spots));
    }

    @Test
    void skipsOccupiedPreferredSpot() {
        List<ParkingSpot> spots = defaultLayout();
        spots.stream().filter(s -> s.getSpotId().equals("E01")).findFirst()
                .orElseThrow().park(new ElectricCar("HK0001"));

        ParkingSpot allocated = policy.allocate(new Car("HK1234"), spots);
        assertEquals("C01", allocated.getSpotId());
    }

    @Test
    void throwsWhenNoSpotCanTakeTheVehicle() {
        List<ParkingSpot> spots = new ArrayList<>();
        spots.add(new CompactSpot("C01"));
        spots.stream().forEach(s -> s.park(new Car("HK1111")));

        assertThrows(NoAvailableSpotException.class,
                () -> policy.allocate(new Car("HK2222"), spots));
    }

    @Test
    void freesPreferredSpotWhenReleased() {
        List<ParkingSpot> spots = defaultLayout();
        ParkingSpot ev = spots.stream().filter(s -> s.getSpotId().equals("E01"))
                .findFirst().orElseThrow();
        ev.park(new ElectricCar("HK0001"));
        ev.release();

        ParkingSpot allocated = policy.allocate(new ElectricCar("HK7777"), spots);
        assertEquals("E01", allocated.getSpotId());
        assertTrue(allocated.isAvailable());
    }

    /**
     * Regression guard: for a vehicle whose preferred type is also its only legal type,
     * allocation must stay plain first-fit. Contract requirement "第一个可用车位" is met.
     */
    @Test
    void carTakesFirstCompactEvenWhenLaterCompactIsFree() {
        List<ParkingSpot> spots = defaultLayout();
        ParkingSpot allocated = policy.allocate(new Car("HK1234"), spots);
        assertEquals("C01", allocated.getSpotId());
    }

    @Test
    void carTakesSecondCompactOnceFirstIsTaken() {
        List<ParkingSpot> spots = defaultLayout();
        spots.get(0).park(new Car("HK1111"));

        ParkingSpot allocated = policy.allocate(new Car("HK2222"), spots);
        assertEquals("C02", allocated.getSpotId());
    }

    @Test
    void motorcycleAlsoTakesFirstCompact() {
        List<ParkingSpot> spots = defaultLayout();
        ParkingSpot allocated = policy.allocate(new Motorcycle("HK5555"), spots);
        assertEquals("C01", allocated.getSpotId());
    }
}
