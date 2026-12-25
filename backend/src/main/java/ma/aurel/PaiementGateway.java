package ma.aurel;

public interface PaiementGateway {
  record Result(boolean approved, String reference, String brand, String lastFour) {}

  Result process(String cardNumber, String expiration, String cvv);
}
