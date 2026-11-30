/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/Classes/Class.java to edit this template
 */
package parking.policy;

import parking.exception.NoAvailableSpotException;
import parking.model.ParkingSpot;
import parking.model.Vehicle;
import java.util.List;

public class FirstFitSpotAllocationPolicy implements SpotAllocationPolicy {
    @Override
    public ParkingSpot allocate(Vehicle vehicle, List<ParkingSpot> spots) {
        return spots.stream()
                .filter(ParkingSpot::isAvailable)
                .filter(spot -> spot.canPark(vehicle))
                .findFirst()
                .orElseThrow(() -> new NoAvailableSpotException("No available spot for vehicle " + vehicle.getPlateNumber()));
    }
}