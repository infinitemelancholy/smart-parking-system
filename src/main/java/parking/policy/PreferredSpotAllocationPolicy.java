package parking.policy;

import parking.exception.NoAvailableSpotException;
import parking.model.ParkingSpot;
import parking.model.SpotType;
import parking.model.Vehicle;

import java.util.List;
import java.util.Optional;

/**
 * Allocates the first available spot that matches the vehicle's preferred spot type,
 * falling back to the first available spot the vehicle can legally use.
 *
 * <p>Two passes:
 * <ol>
 *   <li><b>Preferred pass</b> — first available spot whose type equals
 *       {@link Vehicle#getPreferredSpotType()}. This is what puts an electric car on a
 *       charging spot (E01) instead of an ordinary one while charging spots are free.</li>
 *   <li><b>Fallback pass</b> — first available spot where {@code spot.canPark(vehicle)} holds.
 *       This keeps the lot usable when the preferred type is exhausted: an electric car may
 *       still take a compact spot rather than being turned away, and a car whose preferred
 *       type equals its only legal type simply lands here unchanged.</li>
 * </ol>
 *
 * <p>The preferred pass is guarded by {@code canPark}, so a preference can never override a
 * hard compatibility rule: a truck prefers LARGE and therefore never matches a compact spot.
 */
public class PreferredSpotAllocationPolicy implements SpotAllocationPolicy {

    @Override
    public ParkingSpot allocate(Vehicle vehicle, List<ParkingSpot> spots) {
        SpotType preferred = vehicle.getPreferredSpotType();

        Optional<ParkingSpot> match = spots.stream()
                .filter(ParkingSpot::isAvailable)
                .filter(spot -> spot.getType() == preferred)
                .filter(spot -> spot.canPark(vehicle))
                .findFirst();

        if (match.isPresent()) {
            return match.get();
        }

        return spots.stream()
                .filter(ParkingSpot::isAvailable)
                .filter(spot -> spot.canPark(vehicle))
                .findFirst()
                .orElseThrow(() -> new NoAvailableSpotException(
                        "No available spot for vehicle " + vehicle.getPlateNumber()));
    }
}
