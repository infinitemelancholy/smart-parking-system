/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/Classes/Class.java to edit this template
 */
package parking.policy;

import parking.model.FeeType;

public class FeeStrategyFactory {
    public FeeStrategy getStrategy(FeeType feeType) {
        if (feeType == null) throw new IllegalArgumentException("Fee type cannot be null");
        return switch (feeType) {
            case HOURLY -> new HourlyFeeStrategy();
            case DAILY -> new DailyFeeStrategy();
            case MEMBER -> new MemberFeeStrategy();
        };
    }
}
