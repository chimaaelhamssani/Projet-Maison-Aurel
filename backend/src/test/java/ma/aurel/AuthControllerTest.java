package ma.aurel;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.argThat;
import static org.mockito.ArgumentMatchers.contains;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.transaction.TransactionStatus;
import org.springframework.transaction.support.TransactionCallback;
import org.springframework.transaction.support.TransactionTemplate;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.web.server.ResponseStatusException;

class AuthControllerTest {
  private JdbcTemplate controllerDb;
  private ch.qos.logback.classic.Logger authLogger;
  private ch.qos.logback.classic.Level previousLogLevel;

  @BeforeEach
  void suppressOtpCodesInTestOutput() {
    if (LoggerFactory.getLogger(AuthController.class) instanceof ch.qos.logback.classic.Logger logger) {
      authLogger = logger;
      previousLogLevel = logger.getLevel();
      logger.setLevel(ch.qos.logback.classic.Level.OFF);
    }
  }

  @AfterEach
  void restoreAuthLogLevel() {
    if (authLogger != null) authLogger.setLevel(previousLogLevel);
  }

  @Test
  void registrationSendsCodeToTheAddressProvidedWithoutReturningTheCode() {
    JavaMailSender mailSender = mock(JavaMailSender.class);
    AuthController controller = controller(mailSender);

    Map<String, Object> response = controller.register(Map.of(
        "email", "client@validation.invalid",
        "mot_de_passe", "TestPassword123",
        "nom", "Validation",
        "prenom", "Client",
        "telephone", "+33000000000",
        "pays", "France"));

    assertEquals("smtp", response.get("mode_otp"));
    assertTrue(((String) response.get("message")).contains("envoyé par e-mail"));
    assertFalse(response.containsKey("code"));
    verify(mailSender).send(argThat((SimpleMailMessage message) ->
        message.getTo() != null && message.getTo().length == 1
            && "client@validation.invalid".equals(message.getTo()[0])));
  }

  @Test
  void registrationCodeCanBeRequestedAgainImmediately() {
    JavaMailSender mailSender = mock(JavaMailSender.class);
    AuthController controller = controller(mailSender);
    controller.register(Map.of(
        "email", "client@validation.invalid",
        "mot_de_passe", "TestPassword123",
        "nom", "Validation",
        "prenom", "Client",
        "telephone", "+33000000000",
        "pays", "France"));

    when(controllerDb.queryForList(
        "select id_compte from compte where lower(email)=?", Integer.class,
        "client@validation.invalid")).thenReturn(List.of(41));
    Map<String, Object> response = controller.resend(Map.of("email", "client@validation.invalid"));

    assertTrue(((String) response.get("message")).contains("envoyé par e-mail"));
    verify(mailSender, org.mockito.Mockito.times(2)).send(any(SimpleMailMessage.class));
  }

  @Test
  void resendCodeRefreshesCodeWithoutReturningIt() {
    JavaMailSender mailSender = mock(JavaMailSender.class);
    AuthController controller = controller(mailSender);
    when(controllerDb.queryForList(
        "select c.id_compte, c.email_verifie, exists(select 1 from employe e where e.id_compte=c.id_compte) " +
            "or exists(select 1 from employe_compte ec where ec.id_compte=c.id_compte) as employee " +
            "from compte c where lower(c.email)=?", "email", "client@validation.invalid"))
        .thenReturn(List.of(Map.of("id_compte", 41, "email_verifie", false, "employee", false)));

    Map<String, Object> response = controller.resend(Map.of("email", "client@validation.invalid"));

    assertEquals("smtp", response.get("mode_otp"));
    assertFalse(response.containsKey("code"));
    verify(mailSender, times(1)).send(any(SimpleMailMessage.class));
  }

  @Test
  void resendCodeIsRefusedForAVerifiedAddress() {
    JavaMailSender mailSender = mock(JavaMailSender.class);
    AuthController controller = controller(mailSender);
    when(controllerDb.queryForList(
        "select c.id_compte, c.email_verifie, exists(select 1 from employe e where e.id_compte=c.id_compte) " +
            "or exists(select 1 from employe_compte ec where ec.id_compte=c.id_compte) as employee " +
            "from compte c where lower(c.email)=?", "email", "known@validation.invalid"))
        .thenReturn(List.of(Map.of("id_compte", 42, "email_verifie", true, "employee", false)));

    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> controller.resend(Map.of("email", "known@validation.invalid")));

    assertEquals(HttpStatus.CONFLICT, error.getStatusCode());
    verify(mailSender, never()).send(any(SimpleMailMessage.class));
  }

  @Test
  void wrongCodeLocksOutAfterFiveAttempts() {
    JavaMailSender mailSender = mock(JavaMailSender.class);
    AuthController controller = controller(mailSender);
    String hach = new BCryptPasswordEncoder().encode("000000");
    when(controllerDb.queryForList(
        "select o.id_code, o.id_compte, o.code_hache, o.nb_tentatives from code_otp o join compte c using(id_compte) " +
            "where lower(c.email)=? and o.usage_code=? and not o.utilise and o.date_expiration > now() and o.nb_tentatives < 5",
        "client@validation.invalid", "inscription"))
        .thenReturn(List.of(Map.of("id_code", 7, "id_compte", 41, "code_hache", hach, "nb_tentatives", 0)));

    ResponseStatusException wrong = assertThrows(ResponseStatusException.class,
        () -> controller.verify(Map.of("email", "client@validation.invalid", "code", "111111")));
    assertEquals(HttpStatus.BAD_REQUEST, wrong.getStatusCode());
    verify(controllerDb).update("update code_otp set nb_tentatives=nb_tentatives+1 where id_code=?", 7);
    verify(controllerDb, never()).update("update code_otp set utilise=true where id_code=?", 7);
  }

  @Test
  void wrongCodeDoesNotConsumeItAndLockedOutCodeIsReported() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    String password = "BlockedTest123";
    when(db.queryForList("select * from compte where lower(email)=?", "blocked@validation.invalid"))
        .thenReturn(List.of(Map.of(
            "mot_de_passe", new BCryptPasswordEncoder().encode(password),
            "email_verifie", true,
            "statut", "bloque",
            "id_compte", 42)));
    AuthController controller = new AuthController(
        db, new Sessions(db), mock(TransactionTemplate.class), mock(JavaMailSender.class), mock(ResetTokens.class));

    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> controller.login(Map.of(
            "email", "blocked@validation.invalid",
            "mot_de_passe", password)));

    assertEquals(HttpStatus.FORBIDDEN, error.getStatusCode());
    verify(db, never()).update(anyString(), any(Object[].class));
  }

  @Test
  void blockedAccountCannotCreateALoginSession() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    String password = "BlockedTest123";
    when(db.queryForList("select * from compte where lower(email)=?", "blocked@validation.invalid"))
        .thenReturn(List.of(Map.of(
            "mot_de_passe", new BCryptPasswordEncoder().encode(password),
            "email_verifie", true,
            "statut", "bloque",
            "id_compte", 42)));
    AuthController controller = new AuthController(
        db, new Sessions(db), mock(TransactionTemplate.class), mock(JavaMailSender.class), mock(ResetTokens.class));

    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> controller.login(Map.of(
            "email", "blocked@validation.invalid",
            "mot_de_passe", password)));

    assertEquals(HttpStatus.FORBIDDEN, error.getStatusCode());
    verify(db, never()).update(anyString(), any(Object[].class));
  }

  @Test
  void unverifiedAccountGetsTheSpecificLoginMessage() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    String password = "NewUser123";
    when(db.queryForList("select * from compte where lower(email)=?", "new@validation.invalid"))
        .thenReturn(List.of(Map.of(
            "mot_de_passe", new BCryptPasswordEncoder().encode(password),
            "email_verifie", false,
            "statut", "desactive",
            "id_compte", 43)));
    AuthController controller = new AuthController(
        db, new Sessions(db), mock(TransactionTemplate.class), mock(JavaMailSender.class), mock(ResetTokens.class));

    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> controller.login(Map.of(
            "email", "new@validation.invalid",
            "mot_de_passe", password)));

    assertEquals(HttpStatus.FORBIDDEN, error.getStatusCode());
    assertEquals("E-mail non vérifié.", error.getReason());
  }

  @Test
  void unverifiedAccountCannotLoginBeforeEmailVerification() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    String password = "PendingTest123";
    when(db.queryForList("select * from compte where lower(email)=?", "pending@validation.invalid"))
        .thenReturn(List.of(Map.of(
            "mot_de_passe", new BCryptPasswordEncoder().encode(password),
            "email_verifie", false,
            "statut", "desactive",
            "id_compte", 44)));
    AuthController controller = new AuthController(
        db, new Sessions(db), mock(TransactionTemplate.class), mock(JavaMailSender.class), mock(ResetTokens.class));

    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> controller.login(Map.of(
            "email", "pending@validation.invalid",
            "mot_de_passe", password)));

    assertEquals(HttpStatus.FORBIDDEN, error.getStatusCode());
    assertEquals("E-mail non vérifié.", error.getReason());
  }

  @Test
  void deletedEmployeeCannotCreateALoginSession() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    String password = "DeletedEmployee123";
    when(db.queryForList("select * from compte where lower(email)=?", "former@validation.invalid"))
        .thenReturn(List.of(Map.of(
            "mot_de_passe", new BCryptPasswordEncoder().encode(password),
            "email_verifie", true,
            "statut", "desactive",
            "id_compte", 44)));
    when(db.queryForObject(contains("journal_audit"), eq(Boolean.class), any(Object[].class)))
        .thenReturn(true);
    AuthController controller = new AuthController(
        db, new Sessions(db), mock(TransactionTemplate.class), mock(JavaMailSender.class), mock(ResetTokens.class));

    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> controller.login(Map.of(
            "email", "former@validation.invalid",
            "mot_de_passe", password)));

    assertEquals(HttpStatus.FORBIDDEN, error.getStatusCode());
    assertEquals("Compte employé supprimé.", error.getReason());
  }

  @Test
  void passwordResetStoresOtpUsingExistingCodeOtpColumns() {
    JavaMailSender mailSender = mock(JavaMailSender.class);
    AuthController controller = controller(mailSender);
    when(controllerDb.queryForList(
        "select id_compte from compte where lower(email)=?", Integer.class,
        "client@validation.invalid")).thenReturn(List.of(41));
    when(controllerDb.queryForObject(contains("select exists"), eq(Boolean.class), any(Object[].class)))
        .thenReturn(false);

    Map<String, Object> response = controller.forgot(Map.of("email", "client@validation.invalid"));

    assertEquals("smtp", response.get("mode_otp"));
    verify(controllerDb).queryForObject(contains("select count(*) from code_otp"),
        eq(Integer.class), eq(41), eq("mot_de_passe"));
    verify(controllerDb).update(argThat(sql -> sql.contains("insert into code_otp")
        && !sql.contains("email") && !sql.contains("requested_at")), any(Object[].class));
    verify(mailSender).send(argThat((SimpleMailMessage message) ->
        message.getTo() != null && "client@validation.invalid".equals(message.getTo()[0])));
  }

  private AuthController controller(JavaMailSender mailSender) {
    JdbcTemplate db = mock(JdbcTemplate.class);
    controllerDb = db;
    Sessions sessions = new Sessions(db);
    TransactionTemplate tx = mock(TransactionTemplate.class);
    when(tx.execute(any())).thenAnswer(invocation -> {
      TransactionCallback<?> callback = invocation.getArgument(0);
      return callback.doInTransaction(mock(TransactionStatus.class));
    });
    when(db.queryForObject(contains("insert into compte"), eq(Integer.class), any(Object[].class)))
        .thenReturn(41);
    when(db.queryForObject(contains("select count(*) from code_otp"), eq(Integer.class), any(Object[].class)))
        .thenReturn(0);
    when(db.update(anyString(), any(Object[].class))).thenReturn(1);

    AuthController controller = new AuthController(db, sessions, tx, mailSender, mock(ResetTokens.class));
    ReflectionTestUtils.setField(controller, "smtpHost", "smtp.validation.invalid");
    ReflectionTestUtils.setField(controller, "sender", "noreply@validation.invalid");
    return controller;
  }
}
