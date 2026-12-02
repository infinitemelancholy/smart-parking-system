/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/Classes/Class.java to edit this template
 */
package parking.service;

import parking.exception.*;
import parking.model.*;
import parking.policy.*;
import parking.repository.ParkingRepository;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.Collectors;

public class ParkingLotService {
    private final ParkingRepository repository;
    private final SpotAllocationPolicy allocationPolicy;
    private final FeeStrategyFactory feeStrategyFactory;
    private final List<ParkingSpot> spots;
    private final PaymentService paymentService;

    public ParkingLotService(ParkingRepository repository, SpotAllocationPolicy allocationPolicy,
                             FeeStrategyFactory feeStrategyFactory, List<ParkingSpot> spots,
                             PaymentService paymentService) {
        this.repository = repository;
        this.allocationPolicy = allocationPolicy;
        this.feeStrategyFactory = feeStrategyFactory;
        this.spots = spots;
        this.paymentService = paymentService;
    }

    public Ticket parkVehicle(Vehicle vehicle) {
        // 1. Check if the vehicle is already parked
        if (repository.findActiveTicketByPlate(vehicle.getPlateNumber()).isPresent()) {
            throw new VehicleAlreadyParkedException("Vehicle " + vehicle.getPlateNumber() + " is already parked");
        }
        
        // 2. Allocate a parking spot
        ParkingSpot spot = allocationPolicy.allocate(vehicle, spots);
        
        // 3. Park the vehicle and create a ticket
        spot.park(vehicle);
        String ticketId = UUID.randomUUID().toString().substring(0, 8); 
        Ticket ticket = new Ticket(ticketId, vehicle, spot, LocalDateTime.now());
        
        // 4. Save the state
        repository.saveActiveTicket(ticket);
        repository.saveSpots(spots);
        return ticket;
    }

    public ParkingRecord exitVehicle(String plateNumber, FeeType feeType, LocalDateTime exitTime) {
        // 1. Find the active ticket
        Ticket ticket = repository.findActiveTicketByPlate(plateNumber)
                .orElseThrow(() -> new VehicleNotParkedException("Vehicle " + plateNumber + " is not parked"));

        // 2. Calculate the fee
        FeeStrategy strategy = feeStrategyFactory.getStrategy(feeType);
        double fee = strategy.calculateFee(ticket, exitTime);

        // 3. Process payment
        if (!paymentService.pay(fee)) {
            throw new PaymentFailedException("Payment failed for vehicle " + plateNumber + ", exit denied");
        }

        // 4. Close the ticket and release the spot.
        // The ticket came back from the repository, so its spot is a *different* object than
        // the one held in this.spots. Releasing that copy would leave the managed instance
        // occupied: getAvailableSpots() would under-report and saveSpots() would persist the
        // spot as occupied, leaking it across restarts. Release the managed instance instead.
        ParkingSpot spot = ticket.getSpot();
        ParkingSpot managedSpot = spots.stream()
                .filter(candidate -> candidate.getSpotId().equals(spot.getSpotId()))
                .findFirst()
                .orElse(spot);
        ticket.close(exitTime);
        managedSpot.release();

        // 5. Generate record and save to repository
        ParkingRecord record = new ParkingRecord(ticket.getTicketId(), plateNumber, spot.getSpotId(),
                ticket.getEntryTime(), exitTime, fee, feeType);
        
        repository.saveRecord(record);
        repository.removeActiveTicket(plateNumber);
        repository.saveSpots(spots);

        return record;
    }

    public List<ParkingSpot> getAvailableSpots() {
        return spots.stream().filter(ParkingSpot::isAvailable).collect(Collectors.toList());
    }

    public List<ParkingRecord> getRecords() {
        return repository.findAllRecords();
    }

    public double getTotalRevenue() {
        return repository.findAllRecords().stream().mapToDouble(ParkingRecord::getFee).sum();
    }

    public Optional<Ticket> findActiveTicket(String plateNumber) {
        return repository.findActiveTicketByPlate(plateNumber);
    }
    public List<Ticket> getActiveTickets() {
        return repository.findAllActiveTickets();
    }
}
