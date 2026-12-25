package ma.aurel;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

class SimulatedPaymentGatewayTest {
  private final SimulatedPaymentGateway gateway = new SimulatedPaymentGateway();

  @Test
  void validTestCardReturnsOnlySafeCardMetadata() {
    PaiementGateway.Result result = gateway.process("4242 4242 4242 4242", "2099-12", "123");

    assertTrue(result.approved());
    assertTrue(result.reference().startsWith("SIM-"));
    assertEquals("Visa", result.brand());
    assertEquals("4242", result.lastFour());
  }

  @Test
  void designatedTestCardIsDeclined() {
    PaiementGateway.Result result = gateway.process("4000 0000 0000 0002", "2099-12", "123");

    assertFalse(result.approved());
    assertEquals("Visa", result.brand());
    assertEquals("0002", result.lastFour());
  }

  @Test
  void invalidLuhnNumberIsRejected() {
    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> gateway.process("4242424242424243", "2099-12", "123"));

    assertEquals(HttpStatus.BAD_REQUEST, error.getStatusCode());
  }

  @Test
  void otherLuhnValidNumbersAreNotAcceptedAsTestCards() {
    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> gateway.process("4111111111111111", "2099-12", "123"));

    assertEquals(HttpStatus.BAD_REQUEST, error.getStatusCode());
  }

  @Test
  void invalidExpiryAndCvvAreRejected() {
    ResponseStatusException expiry = assertThrows(ResponseStatusException.class,
        () -> gateway.process("4242424242424242", "2099-13", "123"));
    ResponseStatusException cvv = assertThrows(ResponseStatusException.class,
        () -> gateway.process("4242424242424242", "2099-12", "12"));

    assertEquals(HttpStatus.BAD_REQUEST, expiry.getStatusCode());
    assertEquals(HttpStatus.BAD_REQUEST, cvv.getStatusCode());
  }
}
