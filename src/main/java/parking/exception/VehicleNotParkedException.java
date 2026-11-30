/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/Classes/Class.java to edit this template
 */
package parking.exception;

public class VehicleNotParkedException extends RuntimeException {
    public VehicleNotParkedException(String message) {
        super(message);
    }
}