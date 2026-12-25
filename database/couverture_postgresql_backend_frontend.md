# Couverture PostgreSQL / backend / frontend — MAISON AUREL

## Périmètre et sécurité

Contrôle effectué sur la copie de validation `maison_aurel_merge_stage_20261219_014200`. Le backend empaqueté sert cette copie sur `http://127.0.0.1:8083`. Le processus sur `8080` (base active `maison_aurel`) n'a pas été arrêté ni utilisé pour les tests. Les vérifications SQL de cette reprise étaient en transaction `READ ONLY`; les tests de formulaires n'ont écrit aucune donnée. Aucun schéma, migration ou enregistrement PostgreSQL n'a été modifié.

La fusion et l'inventaire antérieurs rapportaient 29 tables, 7 vues, 22 séquences, 62 index, 29 clés primaires, 43 clés étrangères validées, 18 contraintes uniques, 60 contraintes CHECK, 2 contraintes d'exclusion, 36 triggers, 17 fonctions métier et aucun ENUM. Le contrôle de reprise a relu les 29 tables, leurs colonnes/types et les 43 définitions de clés étrangères.

## Inventaire PostgreSQL

### Tables et colonnes

Les types ci-dessous proviennent de `format_type()` sur la copie de validation.

```text
avis: id_avis integer, num_sejour integer, note smallint, commentaire text, date_avis date
categorie_chambre: id_categorie integer, id_hotel integer, libelle varchar(60), description text, capacite smallint, superficie smallint, type_lit varchar(60), prix_base numeric(8,2), image varchar(200)
chambre: num_chambre integer, id_categorie integer, etage smallint, etat varchar(20)
client: id_client integer, id_compte integer, civilite varchar(5), nom varchar(60), prenom varchar(60), email varchar(120), telephone varchar(20), pays varchar(60), num_piece_identite varchar(30), date_naissance date, adresse varchar(200), statut_compte varchar(12)
client_option: id_client_option bigint, id_client integer, code_option varchar(24), id_categorie integer, valeur_texte varchar(1000), valeur_booleenne boolean, actif boolean, date_modification timestamptz
code_otp: id_code integer, id_compte integer, code_hache varchar(100), usage_code varchar(20), date_expiration timestamp, nb_tentatives smallint, utilise boolean
comprendre: id_forfait integer, id_service integer, quantite_incluse smallint
compte: id_compte integer, email varchar(120), mot_de_passe varchar(100), email_verifie boolean, statut varchar(12), date_creation timestamp
consommer: num_sejour integer, id_service integer, date_heure timestamp, quantite smallint, prix_applique numeric(8,2), statut varchar(10), type_flux varchar(20), id_commande uuid, article varchar(120), express boolean
employe: id_employe integer, id_compte integer, id_role integer, id_hotel integer, nom varchar(60), prenom varchar(60), telephone varchar(20), date_embauche date
employe_compte: id_employe integer, id_compte integer, principal boolean
equipement: id_equipement integer, libelle varchar(60), type_equipement varchar(30)
equiper: id_categorie integer, id_equipement integer, quantite smallint
facture: num_facture integer, num_sejour integer, date_emission timestamp, montant_nuitees numeric(10,2), montant_services numeric(10,2), montant_tva numeric(10,2), montant_taxe_sejour numeric(10,2), total_ttc numeric(10,2)
forfait: id_forfait integer, id_hotel integer, libelle varchar(80), description text, prix numeric(8,2)
fusion_archive_reservation_validation: id_archive bigint, source_database text, source_reservation_id integer, target_reservation_id integer, source_client_email text, reason text, snapshot jsonb, archived_at timestamptz
hotel: id_hotel integer, nom varchar(100), adresse varchar(200), ville varchar(60), telephone varchar(20), email varchar(120), taxe_sejour numeric(6,2), taux_tva numeric(4,2), taux_acompte numeric(4,2), delai_annulation_heures integer, delai_remboursement_hotel_jours integer, points_par_euro numeric(6,2), seuil_fidelite_argent integer, seuil_fidelite_or integer, avantages_fidelite jsonb
journal_audit: id_audit bigint, date_action timestamptz, id_compte integer, utilisateur_base varchar(80), action varchar(80), entite varchar(40), id_entite varchar(120), details jsonb
offre: id_offre integer, id_hotel integer, code_offre varchar(20), titre varchar(100), description text, taux_remise numeric(4,2), date_debut date, date_fin date, image varchar(200), nuits_minimum smallint, points_requis integer
paiement: id_paiement integer, num_reservation integer, id_employe integer, date_paiement timestamp, montant numeric(10,2), type_paiement varchar(16), mode_paiement varchar(10), id_paiement_origine integer, statut_remboursement varchar(16), date_limite_remboursement timestamptz, date_remboursement timestamptz
planning_shift: id_shift bigint, id_employe integer, jour date, heure_debut time, heure_fin time, poste varchar(80), statut varchar(12), absence boolean, motif_absence varchar(300), id_employe_remplacant integer, date_creation timestamptz
reclamation: id_reclamation integer, id_client integer, id_employe integer, type_concerne varchar(20), message varchar(1500), date_reclamation timestamp, statut varchar(10), type_interaction varchar(15), nom_contact varchar(120), email_contact varchar(120)
reservation: num_reservation integer, id_client integer, id_categorie integer, num_chambre integer nullable, id_forfait integer nullable, id_employe integer nullable, date_reservation timestamp, date_arrivee date, date_depart date, nb_adultes smallint, nb_enfants smallint, statut varchar(12), montant_prevu numeric(10,2), remarques text nullable, id_offre integer nullable, montant_remise numeric(10,2), annule_par varchar(12) nullable, motif_annulation text nullable, date_annulation timestamptz nullable
role: id_role integer, code_role varchar(20), libelle varchar(60), departement varchar(40)
role_permission: id_role integer, code_permission varchar(40), actif boolean
saison: id_saison integer, libelle varchar(60), date_debut date, date_fin date
sejour: num_sejour integer, num_reservation integer, id_employe_arrivee integer, id_employe_depart integer, date_checkin timestamp, date_checkout timestamp
service: id_service integer, id_hotel integer, libelle varchar(80), type_service varchar(20), prix_unitaire numeric(8,2), disponible boolean
tarifer: id_categorie integer, id_saison integer, prix_nuit numeric(8,2)
```

### Relations étrangères

```text
avis.num_sejour -> sejour.num_sejour
categorie_chambre.id_hotel -> hotel.id_hotel
chambre.id_categorie -> categorie_chambre.id_categorie
client.id_compte -> compte.id_compte
client_option.id_categorie -> categorie_chambre.id_categorie (RESTRICT)
client_option.id_client -> client.id_client (RESTRICT)
code_otp.id_compte -> compte.id_compte (CASCADE)
comprendre.id_forfait -> forfait.id_forfait (CASCADE)
comprendre.id_service -> service.id_service
consommer.id_service -> service.id_service
consommer.num_sejour -> sejour.num_sejour
employe.id_compte -> compte.id_compte
employe.id_hotel -> hotel.id_hotel
employe.id_role -> role.id_role
employe_compte.id_compte -> compte.id_compte (CASCADE)
employe_compte.id_employe -> employe.id_employe (CASCADE)
equiper.id_categorie -> categorie_chambre.id_categorie (CASCADE)
equiper.id_equipement -> equipement.id_equipement
facture.num_sejour -> sejour.num_sejour
forfait.id_hotel -> hotel.id_hotel
fusion_archive_reservation_validation.target_reservation_id -> reservation.num_reservation
journal_audit.id_compte -> compte.id_compte (RESTRICT)
offre.id_hotel -> hotel.id_hotel
paiement.id_paiement_origine -> paiement.id_paiement (RESTRICT)
paiement.id_employe -> employe.id_employe
paiement.num_reservation -> reservation.num_reservation
planning_shift.id_employe -> employe.id_employe (RESTRICT)
planning_shift.id_employe_remplacant -> employe.id_employe (RESTRICT)
reclamation.id_client -> client.id_client
reclamation.id_employe -> employe.id_employe
reservation.id_offre -> offre.id_offre (RESTRICT)
reservation.id_categorie -> categorie_chambre.id_categorie
reservation.id_client -> client.id_client
reservation.id_employe -> employe.id_employe
reservation.id_forfait -> forfait.id_forfait
reservation.num_chambre -> chambre.num_chambre
role_permission.id_role -> role.id_role (RESTRICT)
sejour.id_employe_arrivee -> employe.id_employe
sejour.id_employe_depart -> employe.id_employe
sejour.num_reservation -> reservation.num_reservation
service.id_hotel -> hotel.id_hotel
tarifer.id_categorie -> categorie_chambre.id_categorie
tarifer.id_saison -> saison.id_saison
```

Clés primaires observées: `avis(id_avis)`, `categorie_chambre(id_categorie)`, `chambre(num_chambre)`, `client(id_client)`, `client_option(id_client_option)`, `code_otp(id_code)`, `comprendre(id_forfait,id_service)`, `compte(id_compte)`, `consommer(num_sejour,id_service,date_heure)`, `employe(id_employe)`, `employe_compte(id_employe,id_compte)`, `equipement(id_equipement)`, `equiper(id_categorie,id_equipement)`, `facture(num_facture)`, `forfait(id_forfait)`, `fusion_archive_reservation_validation(id_archive)`, `hotel(id_hotel)`, `journal_audit(id_audit)`, `offre(id_offre)`, `paiement(id_paiement)`, `planning_shift(id_shift)`, `reclamation(id_reclamation)`, `reservation(num_reservation)`, `role(id_role)`, `role_permission(id_role,code_permission)`, `saison(id_saison)`, `sejour(num_sejour)`, `service(id_service)`, `tarifer(id_categorie,id_saison)`.

Les autres contraintes observées: 18 uniques, 60 CHECK, 2 d'exclusion et 178 NOT NULL; le schéma comporte 62 index, 36 triggers et 17 fonctions métier, sans ENUM. La table `fusion_archive_reservation_validation` est un registre d'archives de fusion, pas un écran métier; elle n'est pas exposée par le frontend.

### Vues et consommateurs

| Vue | Consommateur observé |
|---|---|
| `v_note_sejour` | `GET /api/sejours` et calculs de séjour/facture |
| `v_taux_occupation_mensuel` | Pas de référence directe dans les contrôleurs; l'API de statistiques calcule ses agrégats séparément |
| `v_fidelite_client` | `GET /api/stats/fidelite` |
| `v_mouvements_jour` | `GET /api/stats/mouvements` |
| `v_etat_chambres` | `GET /api/rooms`, changement d'état et statistiques chambres |
| `v_ca_service` | Pas de référence directe; `GET /api/stats/services` agrège les consommations |
| `v_remboursements_en_attente` | Pas de référence directe; l'espace finance lit `paiement` et son statut de remboursement |

## Matrice de couverture métier

« Présent » signifie que le trajet API/frontend est identifié dans le code; cela ne signifie pas que chaque workflow a été testé en navigateur ou qu'une écriture réelle a été effectuée pendant cette reprise.

| Domaine / tables | Backend et opérations | Frontend / rôles | État observé et lacunes |
|---|---|---|---|
| Comptes, profils et OTP: `compte`, `client`, `employe`, `employe_compte`, `role`, `code_otp` | `/api/auth/{inscription,verifier,renvoyer-code,mot-de-passe-oublie,verifier-reset,reinitialiser,connexion}`, `/api/moi` | Inscription, connexion, vérification, reset; profil client et espaces des 9 rôles employés | Contrat présent. La suite actuelle ne fait aucun login valide; OTP/e-mail non vérifiés faute de compte et de configuration SMTP de test. |
| Permissions et audit: `role_permission`, `journal_audit` | `/api/admin/role-permissions`, `/api/admin/audit`, mise à jour des permissions | Administration (admin) | Présent; données DEMO filtrées dans la liste d'audit. Aucun changement de permission exécuté. |
| Hôtel et catégories: `hotel`, `categorie_chambre`, `chambre`, `saison`, `tarifer` | `/api/configuration`, `/api/categories`, `/api/disponibilites`, `/api/rooms`, `/api/stats/chambres`, `/api/admin/tarifs` et CRUD de références | Accueil, contact, chambres, réservation; réception, housekeeping, opérations, administration | Chambres/tarifs sont API. Les valeurs de contact clairement identifiées comme placeholders sont masquées de `/api/configuration` et de l'interface; les coordonnées officielles restent à fournir. |
| Équipements: `equipement`, `equiper` | Lecture liée aux catégories; CRUD de `equipement` via `/api/admin/equipement` | Fiches chambres; administration | Les équipements liés sont affichés, mais l'interface d'administration ne gère pas l'association `equiper` ni ses quantités. |
| Services et consommation: `service`, `consommer` | `/api/services`, `/api/consommations`, `/api/service-requests`, `/api/laundry/orders` et statuts | Restaurant/spa publics; espace client, réception, F&B, blanchisserie, opérations | Flux connectés et statuts UI restreints aux transitions métier. Persistance par parcours réel non retestée. |
| Forfaits: `forfait`, `comprendre` | Nouveau `GET /api/forfaits`; relation et services inclus renvoyés depuis PostgreSQL; réservation accepte `id_forfait` | Formulaire de réservation avec prix, description et composition; espaces client/staff | Corrigé et testé en navigateur. L'administration ne peut pas modifier la composition `comprendre`. |
| Offres: `offre` | `/api/offres`, `/api/offres-eligibles`; validation serveur lors d'une réservation | Accueil/guest offers, espace client, réservation | Chargement public corrigé; disponibilité/éligibilité gérée par backend. |
| Réservations et séjours: `reservation`, `sejour`, `avis` | CRUD métier `/api/reservations`, annulations, confirmation, check-in/out, prolongation, séjours, avis | Booking, « Mes réservations », séjour, réception, direction/opérations | Les réservations DEMO sont filtrées par remarque, catégorie et compte client associé; les actions d'édition, annulation, check-in/out et prolongation vérifient aussi ce filtre. Le test client refresh/re-login est sauté faute de credentials. Aucun enregistrement n'a été créé pendant cette reprise. La fonction SQL de disponibilité et son trigger comptent encore la réservation DEMO active décrite ci-dessous. |
| Factures et paiements: `facture`, `paiement` | `/api/factures`, `/api/paiements`, traitement/fin de remboursement | Finance, réception, direction | Écrans API présents; ni paiement réel ni workflow complet de remboursement vérifié. Aucun prestataire de paiement n'est établi par les contrôles réalisés. |
| Réclamations/contact/newsletter: `reclamation` | `/api/contact`, `/api/reclamations` et statuts | Contact public, espace client, employés responsables | La demande newsletter est clairement présentée comme une demande à traiter, pas comme un abonnement. Test contact vérifie le payload frontend avec API simulée; aucune écriture DB n'a été faite. |
| Planning: `planning_shift` | `/api/shifts`, création/annulation | Planning pour employés; planification pour admin, DG, opérations | Intégration présente, pas de workflow écrit/rechargé testé. |
| Archive: `fusion_archive_reservation_validation` | Réservée à la traçabilité de fusion | Aucun écran utilisateur | Non exposée intentionnellement; conserver ses lignes et relations. |

Les rôles staff visibles dans le code sont `admin`, `dg`, `operations`, `reception`, `reservation`, `housekeeping`, `laundry`, `fnb` et `finance`. Les pages légales, guides, expériences, événements et détails marketing ne disposent pas de tables PostgreSQL correspondantes dans ce schéma. Les pages légales affichent maintenant les champs officiels manquants au lieu des anciens textes fictifs; guides et affirmations marketing restent à confirmer par l'établissement.

## Corrections réalisées dans cette reprise

- Ajout de `GET /api/forfaits`, qui expose les forfaits non DEMO et les services reliés par `comprendre`.
- Ajout du forfait optionnel au formulaire de réservation; son prix est inclus dans l'estimation et `id_forfait` est envoyé à l'API.
- Ajout d'un test backend de la composition publiée et d'un test navigateur du prix/composition à partir des données réelles de la copie de validation.
- Correction d'un appel cassé du formulaire de contact lors du renommage du helper; un test navigateur vérifie la forme du payload avec une route interceptée, sans écrire en base.
- Réservation : saisie distincte adultes/enfants, validation serveur de la capacité totale et listes de catégories/forfaits/services/chambres/employés/tarifs recherchables et triées.
- Durcissement des filtres DEMO : les réservations liées à un compte client de démonstration sont maintenant exclues même si leur champ `remarques` ne le signale pas. Les parcours sensibles (modification/annulation, check-in/out, prolongation, consommations, paiements/remboursements, réclamations et blanchisserie) refusent aussi les enregistrements filtrés.
- Les valeurs de contact connues comme placeholders ont été masquées de l'API publique et des pages. Les événements datés non persistés ont été remplacés par un état vide explicite; les pages légales ne présentent plus l'identité, les conditions ou la politique fictives et signalent les informations officielles manquantes.
- Aucun enregistrement PostgreSQL, schéma, fonction ou migration n'a été modifié.

## Vérifications réellement exécutées

- `mvn test`: **15 tests, 0 échec, 0 erreur, 0 ignoré**.
- `npm run test:e2e` contre `8083`: **8 réussis, 0 échec, 1 ignoré**. Couverture: placeholders contact supprimés, payload contact (route interceptée), offres publiques, disponibilité/prix forfait, validation de formulaire de login invalide, erreur API employé, absence d'événements inventés et pages légales sans identité fictive.
- Le scénario « réservations client après actualisation et reconnexion » est ignoré car `E2E_CLIENT_EMAIL` / `E2E_CLIENT_PASSWORD` ne sont pas fournis.
- Analyse syntaxique Node: **9 modules JavaScript et le scénario E2E** analysés sans erreur.
- PostgreSQL: inventaire et contrôles en lecture seule; 2 forfaits visibles, 4 associations forfait-service visibles, 4 services associés disponibles.
- `/api/forfaits` sur `8083`: **HTTP 200**, 2 forfaits et leur composition retournés. Les valeurs/l'encodage UTF-8 ont été comparés à la copie PostgreSQL.
- Après redémarrage du backend de validation mis à jour, `/api/categories` et `/api/forfaits` répondent tous deux **HTTP 200**; `/api/configuration` répond **HTTP 200** et renvoie les quatre champs de contact connus comme placeholders à `null`. Le listener `8080` (base active) est resté en place et n'a pas été utilisé.
- Le code généré Playwright a été nettoyé après les tests.

## Éléments bloqués / non prouvés

1. La vérification complète des 39 comptes (27 employés et 12 clients) n'est pas terminée. Cette reprise n'a effectué aucun login valide; les credentials ne sont pas disponibles. Le scénario de persistance client reste donc ignoré.
2. Aucun test de réservation n'a fait d'écriture dans la copie. La persistance après actualisation/reconnexion et l'isolation entre deux vrais comptes ne sont pas prouvées par cette suite.
3. La table `reservation` ne comporte pas de quantité de chambres. La règle confirmée est **une chambre par réservation**; aucune migration de quantité n'est nécessaire.
4. Les services e-mail/OTP n'ont pas été exercés. Une configuration SMTP et un compte de test de validation sont nécessaires.
5. Les workflows de facturation, paiement, remboursement, blanchisserie, shifts et réclamation n'ont pas été exécutés de bout en bout avec des écritures.
6. La gestion admin des liens `equiper` et `comprendre` est absente; aucun schéma n'a été modifié.
7. Les événements fictifs et textes légaux fictifs ne sont plus affichés. Les pages d'expériences, guides et marketing contiennent encore des affirmations statiques non confirmées; le schéma ne contient pas de tables événements/guides/expériences. Les coordonnées, informations légales, règles contractuelles et contenus éditoriaux officiels manquent toujours.
8. Swagger/OpenAPI n'est pas configuré; les routes observées sont consignées dans cette matrice. Une documentation OpenAPI générée reste à décider/implémenter.
9. `proposition_migration_23_vers_27.sql` n'a pas été exécuté ni modifié dans cette reprise. Aucune migration n'a été lancée.
10. La copie de validation contient une réservation DEMO encore `confirmee` (id 23, client 21, catégorie 1, arrivée 2027-01-15, départ 2027-01-17, sans chambre affectée). Les contrôles en lecture seule confirment que le compte client lié est un compte de démonstration. La fonction SQL `f_chambres_disponibles` et le trigger `trg_controle_reservation` ne filtrent pas ces comptes : cette ligne peut donc réduire la disponibilité et faire refuser une vraie réservation sur ces dates. Elle n'a pas été supprimée ni modifiée. Corriger le calcul nécessite une modification contrôlée des fonctions SQL; cela reste bloqué par l'exigence d'autorisation et de sauvegarde vérifiée.
