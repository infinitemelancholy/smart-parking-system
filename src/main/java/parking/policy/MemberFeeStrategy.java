/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/Classes/Class.java to edit this template
 */
package parking.policy;

import parking.model.Ticket;
import java.time.LocalDateTime;

public class MemberFeeStrategy implements FeeStrategy {
    @Override
    public double calculateFee(Ticket ticket, LocalDateTime exitTime) {
        return 0.0;
    }
}