/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/Classes/Interface.java to edit this template
 */
package parking.policy;

import parking.model.Ticket;
import java.time.LocalDateTime;

public interface FeeStrategy {
    double calculateFee(Ticket ticket, LocalDateTime exitTime);
}
