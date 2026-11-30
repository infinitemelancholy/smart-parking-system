/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/Classes/Interface.java to edit this template
 */
package parking.policy;

import parking.model.ParkingSpot;
import parking.model.Vehicle;
import java.util.List;

public interface SpotAllocationPolicy {
    ParkingSpot allocate(Vehicle vehicle, List<ParkingSpot> spots);
}
