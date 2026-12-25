package ma.aurel;

import jakarta.mail.internet.MimeMessage;
import java.math.BigDecimal;
import java.util.List;
import java.util.Locale;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.mail.MailException;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.mail.javamail.MimeMessageHelper;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

/**
 * Service d'envoi unifie des e-mails MAISON AUREL (HTML + texte brut, en francais).
 * - Les e-mails OTP levent une erreur explicite en cas d'echec SMTP (OTP_MODE=smtp).
 * - Les notifications metier ne bloquent jamais ni n'annulent la transaction en cas d'echec SMTP.
 */
@Service
public class MailService {
  private static final Logger log = LoggerFactory.getLogger(MailService.class);
  private final JavaMailSender mailSender;

  @Value("${spring.mail.host:}") private String smtpHost;
  @Value("${aurel.mail.from:}") private String sender;
  @Value("${aurel.otp.mode:smtp}") private String otpMode;

  public MailService(JavaMailSender mailSender) {
    this.mailSender = mailSender;
  }

  public String configuredOtpMode() {
    String mode = (otpMode == null ? "smtp" : otpMode).trim().toLowerCase(Locale.ROOT);
    if (!List.of("smtp", "log").contains(mode))
      throw new ResponseStatusException(HttpStatus.INTERNAL_SERVER_ERROR,
          "OTP_MODE invalide. Valeurs autorisées : smtp ou log.");
    return mode;
  }

  /** Envoi strict pour OTP (erreur explicite si SMTP indisponible). */
  public String sendOtp(String to, String code, String usage) {
    String mode = configuredOtpMode();
    if ("log".equals(mode)) {
      log.warn("OTP_MODE=log; aucun e-mail envoye; destinataire={} usage={} code={}", to, usage, code);
      return mode;
    }
    if (smtpHost == null || smtpHost.isBlank())
      throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE,
          "SMTP_HOST manquant. Configurez SMTP dans application/.env ou activez OTP_MODE=log.");
    if (sender == null || sender.isBlank())
      throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE,
          "SMTP configure sans adresse expediteur (SMTP_SENDER).");

    boolean reset = "mot_de_passe".equals(usage);
    String subject = reset
        ? "Réinitialisation de votre mot de passe — MAISON AUREL"
        : "Votre code de vérification — MAISON AUREL";
    String intro = reset
        ? "Vous avez demandé la réinitialisation de votre mot de passe."
        : "Bienvenue chez MAISON AUREL. Voici votre code de vérification d'adresse e-mail.";
    String htmlBody = "<p>" + esc(intro) + "</p>"
        + "<p style='font-size:28px;letter-spacing:8px;font-weight:bold;color:#1e293b;margin:20px 0'>" + esc(code) + "</p>"
        + "<p>Ce code est valable <strong>10 minutes</strong>. Ne le partagez avec personne.</p>"
        + "<p style='color:#64748b;font-size:13px'>Si vous n'êtes pas à l'origine de cette demande, ignorez ce message.</p>";
    String textBody = intro + "\n\nVotre code : " + code + "\nValable 10 minutes.\n"
        + "Si vous n'êtes pas à l'origine de cette demande, ignorez ce message.";
    try {
      sendMime(to, subject, wrapHtml(subject, htmlBody), wrapText(textBody));
      log.info("E-mail OTP envoye a {} (usage: {})", to, usage);
      return mode;
    } catch (Exception e) {
      log.error("Echec envoi SMTP OTP vers {} : {}", to, e.getMessage());
      throw new ResponseStatusException(HttpStatus.BAD_GATEWAY,
          "E-mail non envoyé : vérifiez la configuration SMTP dans application/.env.", e);
    }
  }

  /** Notifications non bloquantes : une panne SMTP ne doit jamais annuler l'operation metier. */
  public void sendPasswordChanged(String to) {
    String subject = "Mot de passe modifié — MAISON AUREL";
    String body = "Votre mot de passe MAISON AUREL vient d'être modifié. Si vous n'êtes pas à l'origine de ce changement, contactez immédiatement la réception.";
    sendNotification(to, subject, "<p>" + esc(body) + "</p>", body);
  }

  public void sendReservationCreated(String to, int numResa, String categorie, String arrivee, String depart,
      BigDecimal montantPrevu, BigDecimal acompteAttendu) {
    String subject = "Réservation enregistrée n° " + numResa + " — MAISON AUREL";
    String html = "<p>Votre demande de réservation est bien enregistrée (statut : <strong>en attente</strong>).</p>"
        + "<ul><li>Référence : <strong>#" + numResa + "</strong></li>"
        + "<li>Catégorie : " + esc(categorie) + "</li>"
        + "<li>Dates : du " + esc(arrivee) + " au " + esc(depart) + "</li>"
        + "<li>Montant prévu des nuitées : " + esc(String.valueOf(montantPrevu)) + "</li>"
        + "<li>Acompte requis pour confirmer : " + esc(String.valueOf(acompteAttendu)) + "</li></ul>";
    String text = "Réservation #" + numResa + " enregistrée (" + categorie + "), du " + arrivee + " au " + depart
        + ". Montant prévu : " + montantPrevu + ". Acompte requis : " + acompteAttendu + ".";
    sendNotification(to, subject, html, text);
  }

  public void sendSpaReservation(String to, String service, String date, String heure, int personnes) {
    String subject = "Demande spa enregistrée — MAISON AUREL";
    String html = "<p>Votre demande pour « " + esc(service) + " » est enregistrée.</p>"
        + "<ul><li>Date : " + esc(date) + "</li><li>Heure : " + esc(heure)
        + "</li><li>Personnes : " + personnes + "</li></ul>"
        + "<p>Le service spa confirmera le créneau dans votre espace client.</p>";
    String text = "Demande spa enregistrée : " + service + ", " + date + " à " + heure
        + ", " + personnes + " personne(s).";
    sendNotification(to, subject, html, text);
  }

  public void sendRestaurantReservation(String to, String lieu, String date, String heure, int personnes) {
    String subject = "Réservation enregistrée — MAISON AUREL";
    String label = switch (lieu) {
      case "restaurant" -> "Restaurant";
      case "bar" -> "Bar";
      default -> "Pâtisserie / chambre";
    };
    String html = "<p>Votre demande pour « " + esc(label) + " » est enregistrée.</p>"
        + "<ul><li>Date : " + esc(date) + "</li><li>Heure : " + esc(heure)
        + "</li><li>Personnes : " + personnes + "</li></ul>"
        + "<p>La confirmation finale est communiquée par l'équipe de la maison.</p>";
    String text = "Votre demande pour " + label + " est enregistrée. Date : " + date
        + ", heure : " + heure + ", personnes : " + personnes + ".";
    sendNotification(to, subject, html, text);
  }

  public void sendReservationConfirmed(String to, int numResa, BigDecimal acompte) {
    String subject = "Réservation confirmée n° " + numResa + " — MAISON AUREL";
    String body = "Votre acompte de " + acompte + " a bien été enregistré. Votre réservation n° " + numResa
        + " est désormais confirmée. La chambre sera attribuée lors de votre check-in.";
    sendNotification(to, subject, "<p>" + esc(body) + "</p>", body);
  }

  public void sendReservationModified(String to, int numResa, String arrivee, String depart, int personnes) {
    String subject = "Réservation modifiée n° " + numResa + " — MAISON AUREL";
    String body = "Votre réservation n° " + numResa + " a été mise à jour : du " + arrivee + " au " + depart
        + ", " + personnes + " personne(s).";
    sendNotification(to, subject, "<p>" + esc(body) + "</p>", body);
  }

  public void sendReservationCancelled(String to, int numResa, boolean refunded) {
    String subject = "Réservation annulée n° " + numResa + " — MAISON AUREL";
    String detail = refunded
        ? "Conformément au délai d'annulation, le remboursement de votre acompte est en cours de traitement."
        : "Aucun remboursement n'est prévu pour cette annulation (délai dépassé ou aucun acompte versé).";
    sendNotification(to, subject, "<p>Votre réservation n° " + numResa + " est annulée.</p><p>" + esc(detail) + "</p>",
        "Votre réservation n° " + numResa + " est annulée. " + detail);
  }

  public void sendInvoice(String to, int numFacture, BigDecimal nuitees, BigDecimal services,
      BigDecimal taxe, BigDecimal totalTtc) {
    String subject = "Votre facture n° " + numFacture + " — MAISON AUREL";
    String html = "<p>Merci pour votre séjour à MAISON AUREL. Voici le récapitulatif de votre facture n° " + numFacture + " :</p>"
        + "<ul><li>Nuitées : " + esc(String.valueOf(nuitees)) + "</li>"
        + "<li>Services : " + esc(String.valueOf(services)) + "</li>"
        + "<li>Taxe de séjour : " + esc(String.valueOf(taxe)) + "</li>"
        + "<li><strong>Total TTC : " + esc(String.valueOf(totalTtc)) + "</strong></li></ul>";
    String text = "Facture n° " + numFacture + " — Nuitées: " + nuitees + ", Services: " + services
        + ", Taxe: " + taxe + ", Total TTC: " + totalTtc + ".";
    sendNotification(to, subject, html, text);
  }

  public void sendServiceRequestStatus(String to, String serviceLabel, String statut) {
    String subject = "Mise à jour de votre demande de service — MAISON AUREL";
    String body = "Votre demande pour « " + serviceLabel + " » est désormais au statut : " + statut + ".";
    sendNotification(to, subject, "<p>" + esc(body) + "</p>", body);
  }

  public void sendContactMessage(String hotelEmail, String senderEmail, String senderName, String messageText) {
    if (hotelEmail != null && !hotelEmail.isBlank()) {
      String subjHotel = "Nouveau message de contact — " + senderName;
      sendNotification(hotelEmail, subjHotel,
          "<p><strong>De :</strong> " + esc(senderName) + " (" + esc(senderEmail) + ")</p><p>" + esc(messageText) + "</p>",
          "De : " + senderName + " (" + senderEmail + ")\n\n" + messageText);
    }
    String subjClient = "Votre message a bien été reçu — MAISON AUREL";
    String reply = "Bonjour " + senderName + ", notre équipe a bien reçu votre message et vous répondra rapidement.";
    sendNotification(senderEmail, subjClient, "<p>" + esc(reply) + "</p>", reply);
  }

  public void sendAccountStatusChanged(String to, String statut) {
    String label = switch (statut) {
      case "bloque" -> "bloqué";
      case "desactive" -> "désactivé";
      default -> "réactivé";
    };
    String subject = "Statut de votre compte employé — MAISON AUREL";
    String body = "Votre compte employé MAISON AUREL a été " + label + ".";
    sendNotification(to, subject, "<p>" + esc(body) + "</p>", body);
  }

  private void sendNotification(String to, String subject, String htmlBody, String textBody) {
    if (to == null || to.isBlank()) return;
    if ("log".equals(configuredOtpMode()) || smtpHost == null || smtpHost.isBlank() || sender == null || sender.isBlank()) {
      log.info("Notification non envoyee (SMTP absent ou mode log) : to={} subject={}", to, subject);
      return;
    }
    try {
      sendMime(to, subject, wrapHtml(subject, htmlBody), wrapText(textBody));
      log.info("Notification envoyee a {} : {}", to, subject);
    } catch (MailException | jakarta.mail.MessagingException e) {
      log.warn("Echec notification e-mail vers {} ({}) : {}", to, subject, e.getMessage());
    } catch (RuntimeException e) {
      log.warn("Erreur inattendue lors de l'envoi vers {} : {}", to, e.getMessage());
    }
  }

  private void sendMime(String to, String subject, String html, String text) throws jakarta.mail.MessagingException {
    MimeMessage msg = mailSender.createMimeMessage();
    MimeMessageHelper helper = new MimeMessageHelper(msg, true, "UTF-8");
    helper.setFrom(sender);
    helper.setTo(to);
    helper.setSubject(subject);
    helper.setText(text, html);
    mailSender.send(msg);
  }

  private static String wrapHtml(String title, String body) {
    return "<!doctype html><html lang='fr'><body style='font-family:Georgia,serif;background:#f8f6f2;padding:24px;color:#1e293b'>"
        + "<div style='max-width:560px;margin:auto;background:#ffffff;border:1px solid #e5dfd3;padding:28px'>"
        + "<h1 style='margin:0 0 12px;font-size:20px;letter-spacing:2px;color:#1e293b'>MAISON AUREL</h1>"
        + "<h2 style='margin:0 0 16px;font-size:17px;color:#7c5e3c'>" + esc(title) + "</h2>"
        + body
        + "<hr style='border:none;border-top:1px solid #e5dfd3;margin:24px 0'>"
        + "<p style='font-size:12px;color:#64748b'>L'équipe MAISON AUREL — L'art de recevoir, avec élégance et simplicité.</p>"
        + "</div></body></html>";
  }

  private static String wrapText(String body) {
    return "MAISON AUREL\n\n" + body + "\n\nL'équipe MAISON AUREL";
  }

  private static String esc(String s) {
    if (s == null) return "";
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
  }
}
