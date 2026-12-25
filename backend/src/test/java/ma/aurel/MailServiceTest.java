package ma.aurel;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import jakarta.mail.Session;
import jakarta.mail.internet.MimeMessage;
import java.math.BigDecimal;
import java.util.Properties;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.mail.MailSendException;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;

class MailServiceTest {
  @Test
  void otpThrowsClearErrorWhenSmtpHostIsMissing() {
    JavaMailSender sender = mock(JavaMailSender.class);
    MailService service = new MailService(sender);
    ReflectionTestUtils.setField(service, "smtpHost", "");
    ReflectionTestUtils.setField(service, "sender", "noreply@maison-aurel.test");

    ResponseStatusException ex = assertThrows(ResponseStatusException.class,
        () -> service.sendOtp("client@example.test", "123456", "inscription"));
    assertEquals(HttpStatus.SERVICE_UNAVAILABLE, ex.getStatusCode());
  }

  @Test
  void otpSendsMimeMessageToConfiguredRecipient() throws Exception {
    JavaMailSender sender = mock(JavaMailSender.class);
    MimeMessage mime = new MimeMessage(Session.getInstance(new Properties()));
    when(sender.createMimeMessage()).thenReturn(mime);
    MailService service = new MailService(sender);
    ReflectionTestUtils.setField(service, "smtpHost", "smtp.example.test");
    ReflectionTestUtils.setField(service, "sender", "noreply@maison-aurel.test");

    String mode = service.sendOtp("client@example.test", "654321", "mot_de_passe");
    assertEquals("smtp", mode);
    verify(sender).send(mime);
    assertEquals("client@example.test", mime.getAllRecipients()[0].toString());
  }

  @Test
  void notificationFailureNeverThrows() {
    JavaMailSender sender = mock(JavaMailSender.class);
    MimeMessage mime = new MimeMessage(Session.getInstance(new Properties()));
    when(sender.createMimeMessage()).thenReturn(mime);
    doThrow(new MailSendException("SMTP down")).when(sender).send(mime);
    MailService service = new MailService(sender);
    ReflectionTestUtils.setField(service, "smtpHost", "smtp.example.test");
    ReflectionTestUtils.setField(service, "sender", "noreply@maison-aurel.test");

    service.sendReservationConfirmed("client@example.test", 12, new BigDecimal("108.00"));
    service.sendInvoice("client@example.test", 5, new BigDecimal("360.00"),
        new BigDecimal("40.00"), new BigDecimal("20.00"), new BigDecimal("420.00"));
  }
}
