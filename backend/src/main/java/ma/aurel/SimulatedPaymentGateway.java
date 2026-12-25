package ma.aurel;

import java.time.YearMonth;
import java.time.format.DateTimeParseException;
import java.util.Locale;
import java.util.UUID;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.server.ResponseStatusException;

@Component
@ConditionalOnProperty(prefix = "aurel.payment", name = "gateway", havingValue = "simulated", matchIfMissing = true)
public class SimulatedPaymentGateway implements PaiementGateway {
  private static final String ACCEPTED_TEST_CARD = "4242424242424242";
  private static final String DECLINED_TEST_CARD = "4000000000000002";

  @Override
  public Result process(String cardNumber, String expiration, String cvv) {
    String number = normalizeCardNumber(cardNumber);
    if (number.length() < 12 || number.length() > 19 || !passesLuhn(number))
      throw bad("Numéro de carte invalide.");

    if (expiration == null || !expiration.matches("\\d{4}-\\d{2}"))
      throw bad("Date d'expiration invalide.");
    try {
      if (YearMonth.parse(expiration).isBefore(YearMonth.now()))
        throw bad("La carte de test est expirée.");
    } catch (DateTimeParseException e) {
      throw bad("Date d'expiration invalide.");
    }

    if (cvv == null || !cvv.matches("\\d{3,4}"))
      throw bad("Cryptogramme invalide.");

    String brand = brandOf(number);
    String lastFour = number.substring(number.length() - 4);
    if (DECLINED_TEST_CARD.equals(number))
      return new Result(false, null, brand, lastFour);
    if (!ACCEPTED_TEST_CARD.equals(number))
      throw bad("Utilisez uniquement les numéros de carte de test affichés.");

    String reference = "SIM-" + UUID.randomUUID().toString().replace("-", "").toUpperCase(Locale.ROOT);
    return new Result(true, reference, brand, lastFour);
  }

  static boolean passesLuhn(String number) {
    int sum = 0;
    boolean doubleDigit = false;
    for (int i = number.length() - 1; i >= 0; i--) {
      int digit = number.charAt(i) - '0';
      if (doubleDigit) {
        digit *= 2;
        if (digit > 9) digit -= 9;
      }
      sum += digit;
      doubleDigit = !doubleDigit;
    }
    return sum % 10 == 0;
  }

  private static String normalizeCardNumber(String cardNumber) {
    if (cardNumber == null || !cardNumber.matches("[0-9 -]+"))
      throw bad("Numéro de carte invalide.");
    return cardNumber.replace(" ", "").replace("-", "");
  }

  private static String brandOf(String number) {
    if (number.startsWith("4")) return "Visa";
    if (number.startsWith("34") || number.startsWith("37")) return "American Express";
    if (number.length() >= 2) {
      int prefix = Integer.parseInt(number.substring(0, 2));
      if ((prefix >= 51 && prefix <= 55)
          || (number.length() >= 4 && Integer.parseInt(number.substring(0, 4)) >= 2221
              && Integer.parseInt(number.substring(0, 4)) <= 2720))
        return "Mastercard";
    }
    return "Autre";
  }

  private static ResponseStatusException bad(String message) {
    return new ResponseStatusException(HttpStatus.BAD_REQUEST, message);
  }
}
