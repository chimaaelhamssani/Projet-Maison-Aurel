package ma.aurel;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.contains;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.argThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.time.LocalDate;
import java.math.BigDecimal;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.server.ResponseStatusException;

class HotelControllerTest {
  private JdbcTemplate db;
  private Sessions sessions;
  private PaiementGateway paiementGateway;
  private HotelController controller;

  @BeforeEach
  void setUp() {
    db = mock(JdbcTemplate.class);
    sessions = new Sessions(db);
    paiementGateway = mock(PaiementGateway.class);
    controller = new HotelController(db, sessions, paiementGateway);
  }

  @Test
  void departmentStayListContainsOnlyOperationalFields() {
    String token = authenticate("laundry");
    List<Map<String, Object>> stays = List.of(Map.of(
        "num_sejour", 7, "num_reservation", 12, "num_chambre", 204, "date_checkin", "2026-12-01"));
    when(db.queryForList(argThat(sql -> sql.contains("where s.date_checkout is null")))).thenReturn(stays);

    assertEquals(stays, controller.stays(token));
    verify(db).queryForList(argThat(sql ->
        sql.contains("s.num_sejour,s.num_reservation,r.num_chambre,s.date_checkin")
            && sql.contains("where s.date_checkout is null")
            && !sql.contains("v_note_sejour")));
  }

  @Test
  void clientStayQueryQualifiesReservationJoinAgainstTheStayNoteView() {
    String token = authenticateClient(21);
    when(db.queryForList(argThat(sql -> sql.contains("select v.*, s.date_checkout")
        && sql.contains("join reservation r on r.num_reservation=s.num_reservation")), eq(21)))
        .thenReturn(List.of());

    assertEquals(List.of(), controller.stays(token));

    verify(db).queryForList(argThat(sql -> sql.contains("join reservation r on r.num_reservation=s.num_reservation")
        && !sql.contains("join reservation r using(num_reservation)")), eq(21));
  }

  @Test
  void publicEventsOnlyExposePublishedUpcomingRowsWithAlternativeText() {
    List<Map<String, Object>> events = List.of(Map.of(
        "id_evenement", 1, "titre", "Dîner de démonstration",
        "date_evenement", "2027-02-14", "image_alt", "Table dressée"));
    when(db.queryForList(contains("from evenement"))).thenReturn(events);

    assertEquals(events, controller.events());

    verify(db).queryForList(argThat(sql -> sql.contains("where actif")
        && sql.contains("date_debut >= current_date")
        && sql.contains("titre as image_alt")));
  }

  @Test
  void faqAnswersAreLoadedFromDatabaseAndUseCurrentHotelSettings() {
    Map<String, Object> settings = Map.of(
        "heure_arrivee", "15:00:00", "heure_depart", "12:00:00",
        "taux_acompte", new BigDecimal("30.00"), "delai_annulation_heures", 48);
    Map<String, Object> answer = new HashMap<>(Map.of(
        "id_faq", 1, "question", "À quelle heure ?",
        "reponse", "Arrivée {{heure_arrivee}}, départ {{heure_depart}}; acompte {{taux_acompte}} %; délai {{delai_annulation_heures}} h.",
        "categorie", "general"));
    when(db.queryForMap(contains("heure_arrivee::text"))).thenReturn(settings);
    when(db.queryForList(contains("from faq where actif"))).thenReturn(List.of(answer));

    List<Map<String, Object>> result = controller.faq();

    assertEquals("Arrivée 15:00, départ 12:00; acompte 30 %; délai 48 h.",
        result.get(0).get("reponse"));
  }

  @Test
  void foodAndBeverageRoleCannotListAllReservations() {
    String token = authenticate("fnb");

    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> controller.reservations(token));

    assertEquals(HttpStatus.FORBIDDEN, error.getStatusCode());
    verify(db, never()).queryForList(argThat(sql -> sql.contains("from reservation r")), any(Object[].class));
  }

  @Test
  void departmentConsumptionQueryIsScopedToItsServiceTypes() {
    String token = authenticate("fnb");
    when(db.queryForObject(contains("from sejour s join reservation"), eq(Boolean.class),
        any(Object[].class))).thenReturn(true);
    when(db.queryForList(argThat(sql -> sql.contains("s.type_service in")), any(Object[].class))).thenReturn(List.of());

    assertEquals(List.of(), controller.charges(token, 7));

    var parameters = org.mockito.ArgumentCaptor.forClass(Object[].class);
    verify(db).queryForList(argThat(sql ->
        sql.contains("sj.date_checkout is null") && sql.contains("s.type_service in (?,?)")),
        parameters.capture());
    assertArrayEquals(new Object[] {7, "restaurant", "spa"}, parameters.getValue());
  }

  @Test
  void departmentCannotAddConsumptionForAnotherDepartment() {
    String token = authenticate("fnb");
    when(db.queryForObject(contains("select exists"), eq(Boolean.class), any(Object[].class)))
        .thenReturn(true);
    when(db.queryForObject(anyString(), eq(Integer.class), any(Object[].class))).thenReturn(0);

    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> controller.addCharge(token, Map.of("num_sejour", 7, "id_service", 2, "quantite", 1)));

    assertEquals(HttpStatus.FORBIDDEN, error.getStatusCode());
    verify(db, never()).queryForMap(contains("insert into consommer"), any(Object[].class));
  }

  @Test
  void clientReservationListExcludesDemoRowsAndRemainsScopedToThatClient() {
    String token = authenticateClient(21);
    when(db.queryForList(argThat(sql -> sql.contains("coalesce(r.remarques")
        && sql.contains("not ilike '%demo%'")
        && sql.contains("demo.client%@maison-aurel.test")), eq(21))).thenReturn(List.of());

    assertEquals(List.of(), controller.reservations(token));

    verify(db).queryForList(argThat(sql -> sql.contains("r.id_client=?")
        && sql.contains("not ilike '%demo%'")
        && sql.contains("chr(201)")
        && sql.contains("demo.client%@maison-aurel.test")), eq(21));
  }

  @Test
  void bookingRejectsCategoriesHiddenFromTheRealCatalog() {
    String token = authenticateClient(21);
    when(db.queryForObject(contains("select exists"), eq(Boolean.class), eq(6))).thenReturn(false);

    ResponseStatusException error = assertThrows(ResponseStatusException.class, () ->
        controller.book(token, Map.of(
            "id_categorie", 6,
            "date_arrivee", "2030-01-10",
            "date_depart", "2030-01-12",
            "nb_adultes", 2,
            "nb_enfants", 0)));

    assertEquals(HttpStatus.NOT_FOUND, error.getStatusCode());
    verify(db, never()).queryForMap(contains("insert into reservation"), any(Object[].class));
  }

  @Test
  void bookingRejectsOffersThatAreNotEligibleForTheClientAndDates() {
    String token = authenticateClient(21);
    LocalDate arrival = LocalDate.of(2030, 1, 10);
    LocalDate departure = LocalDate.of(2030, 1, 12);
    when(db.queryForObject(contains("from categorie_chambre c"), eq(Boolean.class), eq(1)))
        .thenReturn(true);
    when(db.queryForObject(contains("select c.capacite"), eq(Integer.class), eq(1))).thenReturn(2);
    when(db.queryForObject(contains("from client cl"), eq(Boolean.class), eq(21)))
        .thenReturn(true);
    when(db.queryForObject(contains("from f_offres_eligibles"), eq(Boolean.class),
        eq(21), eq(1), eq(arrival), eq(departure), eq(99), eq(1))).thenReturn(false);

    ResponseStatusException error = assertThrows(ResponseStatusException.class, () ->
        controller.book(token, Map.of(
            "id_categorie", 1,
            "id_offre", 99,
            "date_arrivee", arrival.toString(),
            "date_depart", departure.toString(),
            "nb_adultes", 2,
            "nb_enfants", 0)));

    assertEquals(HttpStatus.BAD_REQUEST, error.getStatusCode());
    verify(db, never()).queryForMap(contains("insert into reservation"), any(Object[].class));
  }

  @Test
  void suiteOffersAreOnlyEligibleForSuiteCategoriesOnTheServer() {
    String token = authenticateClient(21);
    LocalDate arrival = LocalDate.of(2030, 1, 10);
    LocalDate departure = LocalDate.of(2030, 1, 12);
    when(db.queryForList(argThat(sql -> sql.contains("from f_offres_eligibles")
        && sql.contains("join offre o using(id_offre)")
        && sql.contains("upper(eligible.code_offre) not in ('FIDELITE_4000','SUITE27')")
        && sql.contains("c.libelle ilike '%suite%'")),
        eq(21), eq(1), eq(arrival), eq(departure), eq(1))).thenReturn(List.of());

    assertEquals(List.of(), controller.eligibleOffers(
        token, 1, arrival.toString(), departure.toString()));

    verify(db).queryForList(argThat(sql -> sql.contains("upper(eligible.code_offre) not in")
        && sql.contains("join offre o using(id_offre)")
        && sql.contains("c.libelle ilike '%suite%'")),
        eq(21), eq(1), eq(arrival), eq(departure), eq(1));
  }

  @Test
  void bookingRejectsAdultsAndChildrenOverCategoryCapacityBeforeInsert() {
    String token = authenticateClient(21);
    when(db.queryForObject(contains("select exists"), eq(Boolean.class), eq(1))).thenReturn(true);
    when(db.queryForObject(contains("select c.capacite"), eq(Integer.class), eq(1))).thenReturn(2);

    ResponseStatusException error = assertThrows(ResponseStatusException.class, () ->
        controller.book(token, Map.of(
            "id_categorie", 1,
            "date_arrivee", "2030-01-10",
            "date_depart", "2030-01-12",
            "nb_adultes", 2,
            "nb_enfants", 1)));

    assertEquals(HttpStatus.BAD_REQUEST, error.getStatusCode());
    verify(db, never()).queryForMap(contains("insert into reservation"), any(Object[].class));
  }

  @Test
  void bookingRejectsStaysLongerThanThirtyNightsBeforeInsert() {
    String token = authenticateClient(21);
    LocalDate arrival = LocalDate.now().plusDays(40);
    when(db.queryForObject(contains("select exists"), eq(Boolean.class), eq(1))).thenReturn(true);
    when(db.queryForObject(contains("select c.capacite"), eq(Integer.class), eq(1))).thenReturn(2);
    when(db.queryForObject(contains("from client cl"), eq(Boolean.class), eq(21))).thenReturn(true);

    ResponseStatusException error = assertThrows(ResponseStatusException.class, () ->
        controller.book(token, Map.of(
            "id_categorie", 1,
            "date_arrivee", arrival.toString(),
            "date_depart", arrival.plusDays(31).toString(),
            "nb_adultes", 2,
            "nb_enfants", 0)));

    assertEquals(HttpStatus.BAD_REQUEST, error.getStatusCode());
    assertEquals("Un séjour ne peut pas dépasser 30 nuits.", error.getReason());
    verify(db, never()).queryForMap(contains("insert into reservation"), any(Object[].class));
  }

  @Test
  void bookingCreatesOneReservationPerRequestedRoom() {
    String token = authenticateClient(21);
    LocalDate arrival = LocalDate.of(2030, 1, 10);
    LocalDate departure = LocalDate.of(2030, 1, 12);
    when(db.queryForObject(contains("select exists"), eq(Boolean.class), eq(1))).thenReturn(true);
    when(db.queryForObject(contains("select c.capacite"), eq(Integer.class), eq(1))).thenReturn(2);
    when(db.queryForObject(contains("from client cl"), eq(Boolean.class), eq(21))).thenReturn(true);
    when(db.queryForObject(contains("set_config"), eq(String.class), eq("10"))).thenReturn("10");
    when(db.queryForObject(contains("with usable"), eq(Integer.class),
        eq(1), eq(arrival), eq(departure), eq(1))).thenReturn(3);
    when(db.queryForMap(contains("insert into reservation"), any(Object[].class)))
        .thenReturn(Map.of("num_reservation", 77, "montant_prevu", BigDecimal.valueOf(300)),
            Map.of("num_reservation", 78, "montant_prevu", BigDecimal.valueOf(300)),
            Map.of("num_reservation", 79, "montant_prevu", BigDecimal.valueOf(300)));

    Map<String, Object> result = controller.book(token, Map.of(
        "id_categorie", 1,
        "date_arrivee", arrival.toString(),
        "date_depart", departure.toString(),
        "nb_adultes", 3,
        "nb_enfants", 0,
        "nb_chambres", 3));

    assertEquals(List.of(77, 78, 79), result.get("reservations_creees"));
    assertEquals(3, result.get("nb_chambres_demandees"));
    var parameters = ArgumentCaptor.forClass(Object[].class);
    verify(db, times(3)).queryForMap(contains("insert into reservation"), parameters.capture());
    assertEquals(1, parameters.getAllValues().get(0)[9]);
  }

  @Test
  void bookingCountsRoomsInSaleStateAsAvailableInventory() {
    String token = authenticateClient(21);
    LocalDate arrival = LocalDate.of(2030, 1, 10);
    LocalDate departure = LocalDate.of(2030, 1, 12);
    when(db.queryForObject(contains("select exists"), eq(Boolean.class), eq(13))).thenReturn(true);
    when(db.queryForObject(contains("select c.capacite"), eq(Integer.class), eq(13))).thenReturn(4);
    when(db.queryForObject(contains("from client cl"), eq(Boolean.class), eq(21))).thenReturn(true);
    when(db.queryForObject(contains("set_config"), eq(String.class), eq("10"))).thenReturn("10");
    when(db.queryForObject(contains("ch.etat in ('prete','sale','occupee')"), eq(Integer.class),
        eq(13), eq(arrival), eq(departure), eq(13))).thenReturn(1);
    when(db.queryForMap(contains("insert into reservation"), any(Object[].class)))
        .thenReturn(Map.of("num_reservation", 88, "montant_prevu", BigDecimal.valueOf(300)));

    Map<String, Object> result = controller.book(token, Map.of(
        "id_categorie", 13,
        "date_arrivee", arrival.toString(),
        "date_depart", departure.toString(),
        "nb_adultes", 2,
        "nb_enfants", 1,
        "nb_chambres", 1));

    assertEquals(88, result.get("num_reservation"));
    verify(db).queryForObject(contains("ch.etat in ('prete','sale','occupee')"), eq(Integer.class),
        eq(13), eq(arrival), eq(departure), eq(13));
  }

  @Test
  void receptionCanCheckInAConfirmedReservation() {
    String token = authenticate("reception");
    when(db.queryForObject(contains("select exists"), eq(Boolean.class),
        eq(42), eq("frontdesk.manage"))).thenReturn(true);
    when(db.queryForObject(contains("set_config"), eq(String.class), eq("10"))).thenReturn("10");
    when(db.queryForList(contains("select r.* from reservation r"), eq(12)))
        .thenReturn(List.of(Map.of("num_reservation", 12, "statut", "confirmee")));
    when(db.queryForMap(contains("update reservation r set num_chambre"), any(Object[].class)))
        .thenReturn(Map.of("num_reservation", 12, "num_chambre", 204));
    when(db.queryForMap(contains("insert into sejour"), any(Object[].class)))
        .thenReturn(Map.of("num_sejour", 7, "num_reservation", 12));

    Map<String, Object> result = controller.checkin(token, 12, Map.of("num_chambre", 204));

    assertEquals(7, result.get("num_sejour"));
    verify(db).queryForMap(contains("insert into sejour"), any(Object[].class));
  }

  @Test
  void receptionCanCheckOutAndGenerateInvoice() {
    String token = authenticate("reception");
    when(db.queryForObject(contains("select exists"), eq(Boolean.class),
        eq(42), eq("frontdesk.manage"))).thenReturn(true);
    when(db.queryForObject(contains("set_config"), eq(String.class), eq("10"))).thenReturn("10");
    when(db.queryForList(contains("select s.* from sejour"), eq(7)))
        .thenReturn(List.of(Map.of("num_sejour", 7)));
    when(db.queryForMap(contains("update sejour set date_checkout"), any(Object[].class)))
        .thenReturn(Map.of("num_sejour", 7));
    when(db.queryForMap(contains("select * from f_generer_facture"), eq(7)))
        .thenReturn(Map.of("num_facture", 19, "total_ttc", BigDecimal.valueOf(450)));

    Map<String, Object> result = controller.checkout(token, 7);

    assertEquals(19, result.get("num_facture"));
    verify(db).queryForMap(contains("select * from f_generer_facture"), eq(7));
  }

  @Test
  void receptionCanCancelAReservationForTheHotel() {
    String token = authenticate("reception");
    when(db.queryForObject(contains("select exists"), eq(Boolean.class),
        eq(42), eq("bookings.manage"))).thenReturn(true);
    when(db.queryForObject(contains("set_config"), eq(String.class), eq("10"))).thenReturn("10");
    when(db.queryForList(contains("select r.* from reservation r"), eq(12)))
        .thenReturn(List.of(Map.of("num_reservation", 12, "statut", "confirmee")));
    when(db.update(contains("update reservation r set statut='annulee'"), any(Object[].class)))
        .thenReturn(1);

    Map<String, Object> result = controller.cancelHotel(token, 12,
        Map.of("motif", "Vol annulé par l'hôtel"));

    assertEquals("annulee", result.get("statut"));
    verify(db).update(contains("update reservation r set statut='annulee'"), any(Object[].class));
  }

  @Test
  void clientCanExtendAnActiveStay() {
    String token = authenticateClient(21);
    when(db.queryForList(contains("from sejour s join reservation r"), eq(7), eq(21)))
        .thenReturn(List.of(Map.of(
            "num_sejour", 7,
            "num_reservation", 12,
            "date_arrivee", "2029-12-20",
            "date_depart", "2030-01-10")));
    when(db.queryForObject(contains("set_config"), eq(String.class), eq("10"))).thenReturn("10");
    when(db.queryForMap(contains("update reservation r set date_depart"), any(Object[].class)))
        .thenReturn(Map.of("num_reservation", 12, "date_depart", "2030-01-12"));

    Map<String, Object> result = controller.extendStay(token, 7,
        Map.of("date_depart", "2030-01-12"));

    assertEquals("2030-01-12", result.get("date_depart"));
    verify(db).queryForMap(contains("update reservation r set date_depart"), any(Object[].class));
  }

  @Test
  void clientCanChangeCategoryAndRoomCountOnEditableReservation() {
    String token = authenticateClient(21);
    when(db.queryForList(contains("select r.* from reservation r"), eq(12)))
        .thenReturn(List.of(Map.of(
            "num_reservation", 12, "id_categorie", 1, "nb_enfants", 0,
            "nb_chambres", 1, "id_client", 21)));
    when(db.queryForObject(contains("select exists"), eq(Boolean.class), eq(2)))
        .thenReturn(true);
    when(db.queryForObject(contains("select c.capacite"), eq(Integer.class), eq(2)))
        .thenReturn(3);
    when(db.queryForObject(contains("set_config"), eq(String.class), eq("10"))).thenReturn("10");
    when(db.queryForMap(contains("update reservation r set date_arrivee"), any(Object[].class)))
        .thenReturn(Map.of("num_reservation", 12, "id_categorie", 2, "nb_chambres", 2));

    Map<String, Object> result = controller.modify(token, 12, Map.of(
        "id_categorie", 2,
        "date_arrivee", "2030-01-10",
        "date_depart", "2030-01-12",
        "nb_adultes", 4,
        "nb_enfants", 0,
        "nb_chambres", 2));

    assertEquals(2, result.get("id_categorie"));
    assertEquals(2, result.get("nb_chambres"));
    verify(db).queryForMap(contains("id_categorie=?"), any(Object[].class));
  }

  @Test
  void fnbCannotReadInvoicesOrPayments() {
    String token = authenticate("fnb");
    when(db.queryForObject(contains("select exists"), eq(Boolean.class),
        eq(42), eq("finance.view"))).thenReturn(false);

    ResponseStatusException invoiceError = assertThrows(ResponseStatusException.class,
        () -> controller.invoices(token));
    ResponseStatusException paymentError = assertThrows(ResponseStatusException.class,
        () -> controller.payments(token));

    assertEquals(HttpStatus.FORBIDDEN, invoiceError.getStatusCode());
    assertEquals(HttpStatus.FORBIDDEN, paymentError.getStatusCode());
  }

  @Test
  void clientInvoiceAndPaymentQueriesRemainScopedToThatClient() {
    String token = authenticateClient(21);
    when(db.queryForList(contains("from facture f"), eq(21))).thenReturn(List.of());
    when(db.queryForList(contains("from paiement p"), eq(21))).thenReturn(List.of());

    assertEquals(List.of(), controller.invoices(token));
    assertEquals(List.of(), controller.payments(token));

    verify(db).queryForList(argThat(sql -> sql != null
        && sql.contains("v_note_sejour") && sql.contains("r.id_client=?")), eq(21));
  }

  @Test
  void clientComplaintIsAssignedToTheMatchingDepartment() {
    String token = authenticateClient(21);
    when(db.queryForList(contains("select e.id_employe"), eq(Integer.class), eq("fnb")))
        .thenReturn(List.of(42));
    when(db.queryForObject(contains("set_config"), eq(String.class), eq("10"))).thenReturn("10");
    when(db.queryForMap(contains("insert into reclamation"), any(Object[].class)))
        .thenReturn(Map.of("id_reclamation", 9, "type_concerne", "restaurant"));

    Map<String, Object> result = controller.addComplaint(token,
        Map.of("type_interaction", "reclamation", "type_concerne", "restaurant",
            "objet", "Service lent", "message", "Service trop lent"));

    assertEquals(9, result.get("id_reclamation"));
    verify(db).queryForMap(contains("insert into reclamation"), any(Object[].class));
  }

  @Test
  void clientComplaintCanReferenceOnlyItsOwnReservationWithoutChangingTheSchema() {
    String token = authenticateClient(21);
    when(db.queryForList(contains("select e.id_employe"), eq(Integer.class), eq("reception")))
        .thenReturn(List.of(42));
    when(db.queryForObject(contains("select exists(select 1 from reservation r"),
        eq(Boolean.class), eq(65), eq(21))).thenReturn(true);
    when(db.queryForObject(contains("set_config"), eq(String.class), eq("10"))).thenReturn("10");
    when(db.queryForMap(contains("insert into reclamation"), any(Object[].class)))
        .thenReturn(Map.of("id_reclamation", 13, "type_concerne", "reservation"));

    Map<String, Object> result = controller.addComplaint(token, Map.of(
        "type_concerne", "reservation", "num_reservation", 65,
        "objet", "Question sur mon séjour", "message", "Pouvez-vous me renseigner ?"));

    assertEquals(13, result.get("id_reclamation"));
    verify(db).queryForMap(contains("insert into reclamation"), eq(21), eq(42),
        eq("reservation"),
        eq("Réservation concernée : n° 65\n\nObjet : Question sur mon séjour\n\nPouvez-vous me renseigner ?"),
        eq("reclamation"));
  }

  @Test
  void clientCanSubmitARemarkUsingTheExistingInteractionType() {
    String token = authenticateClient(21);
    when(db.queryForList(contains("select e.id_employe"), eq(Integer.class), eq("operations")))
        .thenReturn(List.of());
    when(db.queryForObject(contains("set_config"), eq(String.class), eq("10"))).thenReturn("10");
    when(db.queryForMap(contains("insert into reclamation"), any(Object[].class)))
        .thenReturn(Map.of("id_reclamation", 10, "type_interaction", "remarque"));

    Map<String, Object> result = controller.addComplaint(token, Map.of(
        "type_interaction", "remarque",
        "type_concerne", "autre",
        "objet", "Petit-déjeuner",
        "message", "Une suggestion pour le petit-déjeuner."));

    assertEquals("remarque", result.get("type_interaction"));
    verify(db).queryForMap(contains("insert into reclamation"), eq(21), eq((Object) null),
        eq("autre"), eq("Objet : Petit-déjeuner\n\nUne suggestion pour le petit-déjeuner."),
        eq("remarque"));
  }

  @Test
  void clientHistoryCannotReturnPrivateStaffNotes() {
    String token = authenticateClient(21);
    when(db.queryForObject(contains("select exists"), eq(Boolean.class), eq(12), eq(21)))
        .thenReturn(true);
    List<Map<String, Object>> history = List.of(Map.of(
        "libelle", "Réponse de l’équipe", "message", "Nous avons bien reçu votre demande."));
    when(db.queryForList(contains("from journal_audit"), eq("12"))).thenReturn(history);

    assertEquals(history, controller.complaintHistory(token, 12));
    verify(db).queryForList(argThat(sql ->
        sql.contains("action <> 'reclamation.note_interne'")), eq("12"));
  }

  @Test
  void clientCanSendAComplementWhileARequestIsBeingProcessed() {
    String token = authenticateClient(21);
    when(db.queryForObject(contains("select exists"), eq(Boolean.class), eq(12), eq(21)))
        .thenReturn(true);
    when(db.queryForObject(contains("select statut from reclamation"), eq(String.class), eq(12)))
        .thenReturn("en_cours");
    Map<String, Object> result = controller.addComplaintMessage(token, 12,
        Map.of("message", "Voici un complément d'information."));

    assertEquals("client", result.get("visibilite"));
    verify(db).update(contains("insert into journal_audit"), eq(10),
        eq("reclamation.complement"), eq("12"),
        eq("Voici un complément d'information."), eq("client"));
  }

  @Test
  void clientReviewRequiresACompletedOwnedStay() {
    String token = authenticateClient(21);
    when(db.queryForObject(contains("select exists"), eq(Boolean.class),
        eq(7), eq(21))).thenReturn(true);
    when(db.queryForObject(contains("set_config"), eq(String.class), eq("10"))).thenReturn("10");
    when(db.queryForMap(contains("insert into avis"), any(Object[].class)))
        .thenReturn(Map.of("id_avis", 3, "num_sejour", 7, "note", 5));

    Map<String, Object> result = controller.addReview(token,
        Map.of("num_sejour", 7, "note", 5, "commentaire", "Excellent"));

    assertEquals(3, result.get("id_avis"));
    verify(db).queryForMap(contains("insert into avis"), any(Object[].class));
  }

  @Test
  void receptionCanUpdateAConsumptionStatus() {
    String token = authenticate("reception");
    when(db.queryForObject(contains("select exists"), eq(Boolean.class),
        eq(42), eq("charges.add"))).thenReturn(true);
    when(db.queryForObject(contains("select exists(select 1 from sejour"),
        eq(Boolean.class), eq(7))).thenReturn(true);
    when(db.queryForObject(contains("set_config"), eq(String.class), eq("10"))).thenReturn("10");
    when(db.update(contains("update consommer set statut"), any(Object[].class))).thenReturn(1);
    when(db.queryForMap(contains("select c.*,c.date_heure"), any(Object[].class)))
        .thenReturn(Map.of("num_sejour", 7, "statut", "en_cours"));

    Map<String, Object> result = controller.updateChargeStatus(token, 7,
        Map.of("statut", "en_cours", "id_service", 2,
            "reference", "2030-01-10 12:30:00"));

    assertEquals("en_cours", result.get("statut"));
    verify(db).update(contains("update consommer set statut"), any(Object[].class));
  }

  @Test
  void receptionCanRegisterAnManualPayment() {
    String token = authenticate("reception");
    when(db.queryForObject(contains("select exists"), eq(Boolean.class),
        eq(42), eq("bookings.manage"))).thenReturn(true);
    when(db.queryForObject(contains("set_config"), eq(String.class), eq("10"))).thenReturn("10");
    when(db.queryForMap(contains("insert into paiement"), any(Object[].class)))
        .thenReturn(Map.of("id_paiement", 5, "type_paiement", "solde"));

    Map<String, Object> result = controller.addPayment(token, Map.of(
        "num_reservation", 12, "montant", "120.50",
        "type_paiement", "solde", "mode_paiement", "especes"));

    assertEquals(5, result.get("id_paiement"));
    verify(db).queryForMap(contains("insert into paiement"), any(Object[].class));
  }

  @Test
  void financeCanReadGlobalStatistics() {
    String token = authenticate("finance");
    when(db.queryForObject(contains("select exists"), eq(Boolean.class),
        eq(42), eq("stats.global"))).thenReturn(true);
    when(db.queryForList(contains("from v_taux_occupation_mensuel")))
        .thenReturn(List.of(Map.of("mois", "2026-12", "taux_occupation", 75)));

    List<Map<String, Object>> result = controller.statsOccupation(token);

    assertEquals(75, result.get(0).get("taux_occupation"));
    verify(db).queryForList(contains("from v_taux_occupation_mensuel"));
  }

  @Test
  void publicConfigurationComesFromTheHotelTable() {
    Map<String, Object> config = Map.of("taux_acompte", 30.0, "points_par_euro", 2.0);
    when(db.queryForMap(contains("from hotel order by id_hotel limit 1"))).thenReturn(config);

    assertEquals(config, controller.configuration());

    verify(db).queryForMap(contains("taux_acompte"));
  }

  @Test
  void activeLoyaltyOffersAreScopedToTheAuthenticatedClient() {
    String token = authenticateClient(21);
    List<Map<String, Object>> offers = List.of(Map.of(
        "code_offre", "FIDELITE_500", "points_requis", 500, "points_client", 0));
    when(db.queryForList(contains("from offre o"), eq(21))).thenReturn(offers);

    assertEquals(offers, controller.clientLoyaltyOffers(token));

    verify(db).queryForList(argThat(sql -> sql.contains("f.id_client=?")
        && sql.contains("o.points_requis>0")
        && !sql.contains("f.points>=o.points_requis")), eq(21));
  }

  @Test
  void staffCannotReadClientSpecificLoyaltyOffers() {
    String token = authenticate("reception");

    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> controller.clientLoyaltyOffers(token));

    assertEquals(HttpStatus.FORBIDDEN, error.getStatusCode());
    verify(db, never()).queryForList(contains("from offre o"), any(Object[].class));
  }

  @Test
  void publicConfigurationReturnsDemonstrationContactDetailsFromTheHotelTable() {
    Map<String, Object> config = new HashMap<>(Map.of(
        "nom", "MAISON AUREL",
        "adresse", "12 rue des Lumières",
        "ville", "75004 Paris",
        "telephone", "+33 1 99 00 00 00",
        "email", "contact@maison-aurel.example"));
    when(db.queryForMap(contains("from hotel order by id_hotel limit 1"))).thenReturn(config);

    Map<String, Object> result = controller.configuration();

    assertEquals("12 rue des Lumières", result.get("adresse"));
    assertEquals("75004 Paris", result.get("ville"));
    assertEquals("+33 1 99 00 00 00", result.get("telephone"));
    assertEquals("contact@maison-aurel.example", result.get("email"));
    assertEquals("MAISON AUREL", result.get("nom"));
  }

  @Test
  void publicPackagesIncludeTheirPersistedNonDemoServices() {
    Map<String, Object> packageRow = new HashMap<>(Map.of(
        "id_forfait", 2, "libelle", "Séjour bien-être", "description", "Deux prestations", "prix", 180.0));
    Map<String, Object> serviceRow = Map.of(
        "id_forfait", 2, "id_service", 4, "libelle", "Soin", "type_service", "spa",
        "prix_unitaire", 90.0, "disponible", true, "quantite_incluse", 2);
    when(db.queryForList(contains("from forfait f"))).thenReturn(List.of(packageRow));
    when(db.queryForList(contains("from comprendre cp"))).thenReturn(List.of(serviceRow));

    List<Map<String, Object>> result = controller.packages();

    assertEquals(1, result.size());
    assertEquals(List.of(Map.of(
        "id_service", 4, "libelle", "Soin", "type_service", "spa",
        "prix_unitaire", 90.0, "disponible", true, "quantite_incluse", 2)),
        result.get(0).get("services"));
    verify(db).queryForList(argThat(sql -> sql.contains(DemoFilters.packageName("f"))
        && sql.contains(DemoFilters.service("s"))));
  }

  @Test
  void checkinRoomSearchDoesNotCountItsOwnReservationAgainstCategoryCapacity() {
    String token = authenticate("reception");
    when(db.queryForObject(contains("select exists"), eq(Boolean.class),
        eq(42), eq("frontdesk.manage"))).thenReturn(true);
    Map<String, Object> reservation = Map.of(
        "num_reservation", 58,
        "id_categorie", 3,
        "date_arrivee", LocalDate.of(2030, 1, 10),
        "date_depart", LocalDate.of(2030, 1, 12),
        "nb_adultes", 2,
        "nb_enfants", 0);
    when(db.queryForList(contains("where r.num_reservation=? and r.statut='confirmee'"),
        eq(58))).thenReturn(List.of(reservation));
    List<Map<String, Object>> rooms = List.of(Map.of(
        "num_chambre", 302, "etage", 3, "categorie", "Chambre Deluxe", "capacite", 2));
    when(db.queryForList(contains("active.num_reservation<>?"), any(Object[].class)))
        .thenReturn(rooms);

    List<Map<String, Object>> result = controller.free(
        "2030-01-10", "2030-01-12", 2, 58, token);

    assertEquals(rooms, result);
    var arguments = org.mockito.ArgumentCaptor.forClass(Object[].class);
    verify(db).queryForList(contains("active.num_reservation<>?"), arguments.capture());
    assertArrayEquals(new Object[] {
        3, 2, 58, LocalDate.of(2030, 1, 12), LocalDate.of(2030, 1, 10),
        58, LocalDate.of(2030, 1, 12), LocalDate.of(2030, 1, 10)
    }, arguments.getValue());
  }

  @Test
  void clientCancellationCreatesAPendingRefundForAnEligibleDeposit() {
    String token = authenticateClient(21);
    when(db.queryForList(contains("select r.* from reservation r"), eq(12)))
        .thenReturn(List.of(Map.of("id_client", 21)));
    when(db.update(contains("update reservation r"), any(Object[].class))).thenReturn(1);
    when(db.queryForObject(contains("select count(*)::int"), eq(Integer.class), eq(12))).thenReturn(1);

    Map<String, Object> result = controller.cancel(token, 12, null);

    assertEquals(1, result.get("remboursements_crees"));
    assertEquals("a_traiter", result.get("remboursement_statut"));
    verify(db).queryForObject(argThat(sql ->
        sql.contains("p.type_paiement='remboursement'")
            && sql.contains("p.statut_remboursement='a_traiter'")
            && sql.contains("r.num_reservation=?")), eq(Integer.class), eq(12));
  }

  @Test
  void clientCancellationDoesNotCreateARefundAfterTheConfiguredDeadline() {
    String token = authenticateClient(21);
    when(db.queryForList(contains("select r.* from reservation r"), eq(12)))
        .thenReturn(List.of(Map.of("id_client", 21)));
    when(db.update(contains("update reservation r"), any(Object[].class))).thenReturn(1);
    when(db.queryForObject(contains("select count(*)::int"), eq(Integer.class), eq(12))).thenReturn(0);

    Map<String, Object> result = controller.cancel(token, 12, null);

    assertEquals(0, result.get("remboursements_crees"));
    assertEquals("aucun", result.get("remboursement_statut"));
    verify(db).queryForObject(argThat(sql ->
        sql.contains("p.type_paiement='remboursement'")
            && sql.contains("p.statut_remboursement='a_traiter'")
            && sql.contains("r.num_reservation=?")), eq(Integer.class), eq(12));
  }

  @Test
  void clientPaymentCalculatesDepositOnTheServerAndWritesSafeMetadata() {
    String token = authenticateClient(21);
    when(db.queryForList(contains("where r.num_reservation=? and r.id_client=?"),
        eq(12), eq(21))).thenReturn(List.of(Map.of(
            "montant_prevu", new BigDecimal("100.00"),
            "statut", "en_attente",
            "taux_acompte", new BigDecimal("30.00"))));
    when(paiementGateway.process("4242424242424242", "2099-12", "123"))
        .thenReturn(new PaiementGateway.Result(true, "SIM-123", "Visa", "4242"));
    Map<String, Object> payment = Map.of(
        "id_paiement", 9, "num_reservation", 12, "montant", new BigDecimal("30.00"),
        "type_paiement", "acompte", "mode_paiement", "carte_simulee",
        "reference_transaction", "SIM-123", "marque_carte", "Visa", "quatre_derniers", "4242");
    when(db.queryForMap(contains("insert into paiement"), any(Object[].class))).thenReturn(payment);

    Map<String, Object> result = controller.simulateClientPayment(token, Map.of(
        "num_reservation", 12, "type_paiement", "acompte",
        "numero_carte", "4242424242424242", "expiration", "2099-12", "cvv", "123"));

    assertEquals(payment, result);
    var insertArguments = org.mockito.ArgumentCaptor.forClass(Object[].class);
    verify(db).queryForMap(contains("insert into paiement"), insertArguments.capture());
    assertArrayEquals(new Object[] {
        12, new BigDecimal("30.00"), "acompte", "SIM-123", "Visa", "4242"
    }, insertArguments.getValue());
    verify(db).update(contains("paiement.simulation"), any(Object[].class));
  }

  @Test
  void clientPaymentRejectsClientSuppliedAmountBeforeCallingGateway() {
    String token = authenticateClient(21);

    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> controller.simulateClientPayment(token, Map.of(
            "num_reservation", 12, "type_paiement", "acompte", "montant", "0.01")));

    assertEquals(HttpStatus.BAD_REQUEST, error.getStatusCode());
    verify(paiementGateway, never()).process(anyString(), anyString(), anyString());
    verify(db, never()).queryForList(contains("from reservation r"), any(Object[].class));
  }

  @Test
  void clientCannotPayAnotherClientsReservation() {
    String token = authenticateClient(21);
    when(db.queryForList(contains("where r.num_reservation=? and r.id_client=?"),
        eq(12), eq(21))).thenReturn(List.of());
    when(db.queryForObject(contains("select exists"), eq(Boolean.class), eq(12))).thenReturn(true);

    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> controller.simulateClientPayment(token, Map.of(
            "num_reservation", 12, "type_paiement", "acompte",
            "numero_carte", "4242424242424242", "expiration", "2099-12", "cvv", "123")));

    assertEquals(HttpStatus.FORBIDDEN, error.getStatusCode());
    verify(paiementGateway, never()).process(anyString(), anyString(), anyString());
    verify(db, never()).queryForMap(contains("insert into paiement"), any(Object[].class));
  }

  @Test
  void staffWithoutBookingViewPermissionCannotReadReservations() {
    String token = authenticate("reception");
    when(db.queryForObject(contains("select exists"), eq(Boolean.class), any(Object[].class)))
        .thenReturn(false);

    ResponseStatusException error = assertThrows(ResponseStatusException.class,
        () -> controller.reservations(token));

    assertEquals(HttpStatus.FORBIDDEN, error.getStatusCode());
    verify(db, never()).queryForList(contains("from reservation r"), any(Object[].class));
  }

  private String authenticate(String role) {
    String token = "Bearer " + sessions.open(10);
    Map<String, Object> user = new HashMap<>();
    user.put("id_client", null);
    user.put("id_employe", 42);
    user.put("role", role);
    when(db.queryForList(contains("where c.id_compte=?"), eq(10))).thenReturn(List.of(user));
    return token;
  }

  private String authenticateClient(int client) {
    String token = "Bearer " + sessions.open(10);
    Map<String, Object> user = new HashMap<>();
    user.put("id_client", client);
    user.put("id_employe", null);
    user.put("role", "client");
    when(db.queryForList(contains("where c.id_compte=?"), eq(10))).thenReturn(List.of(user));
    return token;
  }
}
