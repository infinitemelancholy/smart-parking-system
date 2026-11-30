/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/Classes/Interface.java to edit this template
 */
package parking.repository;

import parking.model.ParkingRecord;
import parking.model.ParkingSpot;
import parking.model.Ticket;

import java.util.List;
import java.util.Optional;

public interface ParkingRepository {
    void saveActiveTicket(Ticket ticket);
    Optional<Ticket> findActiveTicketByPlate(String plateNumber);
    void removeActiveTicket(String plateNumber);
    void saveRecord(ParkingRecord record);
    List<ParkingRecord> findAllRecords();
    void saveSpots(List<ParkingSpot> spots);
    List<ParkingSpot> loadSpots();
    
    //new added
    List<Ticket> findAllActiveTickets();
}
