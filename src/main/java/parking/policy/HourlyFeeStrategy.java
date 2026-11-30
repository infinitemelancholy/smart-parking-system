/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/Classes/Class.java to edit this template
 */
package parking.policy;

import parking.model.Ticket;
import java.time.Duration;
import java.time.LocalDateTime;

public class HourlyFeeStrategy implements FeeStrategy {
    private static final double HOURLY_RATE = 5.0; // Assuming 5.0 per hour

    @Override
    public double calculateFee(Ticket ticket, LocalDateTime exitTime) {
        long minutes = Duration.between(ticket.getEntryTime(), exitTime).toMinutes();
        if (minutes <= 0) return 0;
        long hours = (minutes + 59) / 60; // Round up to the next hour if less than an hour
        return hours * HOURLY_RATE;
    }
}
