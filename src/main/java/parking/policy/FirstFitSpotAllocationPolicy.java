package parking.policy;

import parking.exception.NoAvailableSpotException;
import parking.model.ParkingSpot;
import parking.model.SpotType;
import parking.model.Vehicle;

import java.util.List;
import java.util.Optional;

/**
 * Allocates a spot to an incoming vehicle.
 *
 * <p>Two passes, both honouring the hard compatibility rule {@link ParkingSpot#canPark(Vehicle)}:
 * <ol>
 *   <li><b>Preferred pass</b> — the first available spot whose type equals
 *       {@link Vehicle#getPreferredSpotType()}. This is what puts an electric car on a charging
 *       spot instead of an ordinary one while charging spots are still free.</li>
 *   <li><b>Fallback pass</b> — the first available spot the vehicle can legally use. This keeps
 *       the lot usable when the preferred type is exhausted: an electric car may still take a
 *       compact spot rather than being turned away.</li>
 * </ol>
 *
 * <p>The preferred pass is guarded by {@code canPark}, so a preference can never override a
 * compatibility rule: a truck prefers {@code LARGE} and therefore never lands on a compact spot.
 * For vehicles whose preferred type is also their only legal type ({@code Car}, {@code Motorcycle},
 * {@code Truck}) both passes select the same spot, i.e. first-fit behaviour is unchanged.
 */
public class FirstFitSpotAllocationPolicy implements SpotAllocationPolicy {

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
