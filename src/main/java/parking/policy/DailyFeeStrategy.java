/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/Classes/Class.java to edit this template
 */
package parking.policy;

import parking.model.Ticket;
import java.time.Duration;
import java.time.LocalDateTime;

public class DailyFeeStrategy implements FeeStrategy {
    private static final double DAILY_RATE = 30.0; // Assuming 30.0 per day

    @Override
    public double calculateFee(Ticket ticket, LocalDateTime exitTime) {
        long minutes = Duration.between(ticket.getEntryTime(), exitTime).toMinutes();
        if (minutes <= 0) return 0;
        long days = (minutes + 1439) / 1440; // Round up to the next day if less than a day (1440 minutes)
        return days * DAILY_RATE;
    }
}
