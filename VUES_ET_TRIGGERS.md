# Vues et triggers — Maison Aurel

> Document de révision pour la soutenance.  
> Vérification effectuée le 25/12/2026 sur la base PostgreSQL `maison_aurel_propre_20261222_2245` : **11 vues** et **24 triggers non internes**, tous actifs (`tgenabled = O`).  
> Aucun code et aucune donnée n'ont été modifiés pour produire ce document.

## 0. Sources SQL vérifiées

Il n'existe pas de fichiers `views.sql` ou `triggers.sql` dans le dépôt. Les définitions réelles sont réparties dans :

- `db/01_schema.sql` : socle initial (fonctions, triggers, vues).
- `db/04_complements.sql` : remboursements client et vues de compatibilité.
- `db/07_paiement_simule.sql` : validation des paiements.
- `db/14_migration_work_validation.sql` : transitions de réservation.
- `db/15_fix_reservation_nb_chambres_work.sql` et `db/18_fix_work_reservation_availability.sql` : contrôle des réservations multi-chambres et disponibilités.
- `db/19_add_work_complements_views.sql` et `db/20_add_work_compatibility_views.sql` : vues de compatibilité.
- `db/22_add_work_client_refund_trigger.sql` : remboursement après annulation client.
- `db/export_structure.sql` et `db/export_complet.sql` : dumps de référence (structure et données).
- `database/migration_*.sql` : migrations complémentaires.

> Point vérifié : le script `db/30_laundry_catalogue_migration.sql` contient un trigger `t_demande_lavage_reference`, mais celui-ci **n'existe pas dans la base live interrogée**. La liste ci-dessous correspond donc strictement aux 24 triggers réellement présents en base.

---

# 1. Toutes les vues

## 1.1 Tableau récapitulatif

| # | Vue | Rôle | Tables utilisées | Utilisation dans l'application (écran, fichier) |
|---|---|---|---|---|
| 1 | `v_ca_par_service` | Alias de compatibilité de `v_ca_service` : chiffre d'affaires par service. | Via `v_ca_service` : `service`, `consommer`. | Aucun écran actuel. Vue de compatibilité ; le backend utilise directement `v_ca_service`. |
| 2 | `v_ca_service` | Chiffre d'affaires par service : somme de `quantite × prix_applique` pour les consommations facturables. | `service`, `consommer`. | Backend `HotelController.java` : `GET /api/stats/services`. Écran : tableau de bord staff, bloc « Chiffre d'affaires des services » (`staff.js`). |
| 3 | `v_etat_chambres` | État de chaque chambre + catégorie + réservation couvrant la date du jour + séjour actif + client. | `chambre`, `categorie_chambre`, `reservation`, `sejour`, `client`. | Backend `HotelController.java` : `GET /api/stats/chambres` ; `WorkflowController.java` : `GET /api/rooms` et `PUT /api/rooms/{room}/status`. Écrans : tableau de bord staff et onglet « État des chambres » (`staff.js`). |
| 4 | `v_facture_sejour` | Alias de compatibilité de `v_note_sejour` avec un sous-ensemble de colonnes (vue « facture » simplifiée). | Via `v_note_sejour` : `sejour`, `reservation`, `client`, `categorie_chambre`, `hotel`, `consommer`, `paiement`. | Aucun usage direct dans le backend/frontend actuel. Vue de compatibilité (`db/04`, `db/20`). |
| 5 | `v_fidelite_client` | Cumul par client : nombre de séjours facturés, total dépensé net des remboursements, points de fidélité et niveau (`Classique`, `Argent`, `Or`). | `client`, `hotel`, `reservation`, `sejour`, `facture`, `paiement`. | Backend `HotelController.java` : `GET /client/offres-actives`, `GET /client/offres/{key}`, `GET /client/offres-fidelite`, `GET /stats/fidelite`. Écrans : `fidelite.html`, `offre.html`, en-tête client (`clientmenu.js`), tableau de bord staff (`staff.js`). Utilisée aussi par `OfferRules.java` et par le trigger `trg_controle_reservation` (vérification des points). |
| 6 | `v_mouvements_jour` | Arrivées et départs du jour pour les réservations `confirmee` ou `en_cours`. | `reservation`, `client`, `categorie_chambre`. | Backend `HotelController.java` : `GET /api/stats/mouvements`. Écran : tableau de bord staff, blocs « Arrivées du jour » et « Départs du jour » (`staff.js`). |
| 7 | `v_note_sejour` | Note complète d'un séjour : nuits, services, taxe de séjour, déjà payé, total TTC et reste à payer. | `sejour`, `reservation`, `client`, `categorie_chambre`, `hotel`, `consommer`, `paiement`. | Backend `HotelController.java` : `GET /api/sejours` (séjours), `GET /api/factures` (factures), et calcul du solde pour `POST /api/reservations/{id}/paiements`. Écrans : onglet staff « Séjours & consommations », onglet staff « Factures & paiements » (`staff.js`), pages client `reservations.html`, `sejour.html` et `releve.html` via `espace-api.js`. |
| 8 | `v_occupation_mensuelle` | Alias de compatibilité de `v_taux_occupation_mensuel`. | Via `v_taux_occupation_mensuel` : `reservation`, `chambre` et fonction `f_prix_nuitees`. | Aucun écran actuel. Vue de compatibilité ; le backend utilise `v_taux_occupation_mensuel`. |
| 9 | `v_remboursements_en_attente` | Liste des paiements de type `remboursement` encore au statut `a_traiter`, avec indicateur `delai_depasse`. | `paiement`. | Aucune référence directe trouvée dans le backend/frontend actuel. Vue de reporting/contrôle pour les remboursements à traiter. |
| 10 | `v_reste_a_payer` | Alias de compatibilité de `v_note_sejour` centré sur les montants. | Via `v_note_sejour` : mêmes tables que `v_note_sejour`. | Aucun usage direct dans le backend/frontend actuel. Utilisée notamment dans un script de démo (`db/27_demo_loyalty_offers.sql`). |
| 11 | `v_taux_occupation_mensuel` | Indicateurs mensuels d'exploitation : nuitées vendues, nuitées disponibles, taux d'occupation, ADR et RevPAR. | `reservation`, `chambre` (et fonction `f_prix_nuitees`). | Backend `HotelController.java` : `GET /api/stats/occupation`. Écran : tableau de bord staff, cartes et tableau « Taux d'occupation mensuel » (`staff.js`). |

## 1.2 À retenir pour l'oral

- Une **vue** ne stocke pas de données : c'est une requête nommée, recalculée à chaque appel.
- Les vues `v_facture_sejour`, `v_reste_a_payer`, `v_ca_par_service` et `v_occupation_mensuelle` sont des **vues de compatibilité** : elles ne font que reprendre des colonnes d'une autre vue.
- Le backend utilise surtout : `v_note_sejour`, `v_fidelite_client`, `v_etat_chambres`, `v_taux_occupation_mensuel`, `v_mouvements_jour` et `v_ca_service`.

---

# 2. Tous les triggers

## 2.1 Tableau récapitulatif

| # | Trigger | Table | Moment / événement | Fonction appelée | Règle de gestion appliquée |
|---|---|---|---|---|---|
| 1 | `t_audit_chambre` | `chambre` | `AFTER UPDATE OF etat` | `aurel_journaliser_action()` | Trace tout changement d'état d'une chambre dans `journal_audit`. |
| 2 | `t_verifier_etat_chambre` | `chambre` | `BEFORE UPDATE OF etat` | `aurel_verifier_etat_chambre()` | Une chambre ne peut être `occupee` que s'il existe un séjour actif ; une chambre avec séjour actif ne peut pas quitter l'état `occupee` ; l'affectation doit être cohérente avec la catégorie du séjour. |
| 3 | `t_audit_client_statut` | `client` | `AFTER UPDATE OF statut_compte` | `aurel_journaliser_action()` | Trace les changements de statut de compte client. |
| 4 | `t_audit_client_option` | `client_option` | `AFTER INSERT OR UPDATE` | `aurel_journaliser_action()` | Trace la création/modification des options client. |
| 5 | `t_audit_consommer` | `consommer` | `AFTER INSERT OR UPDATE` | `aurel_journaliser_action()` | Trace les consommations et demandes de service. |
| 6 | `t_consommation` | `consommer` | `BEFORE INSERT` | `trg_consommation()` | Refuse une consommation sur un séjour clôturé/inexistant ou un service indisponible ; fixe `prix_applique` ; applique les règles blanchisserie (commande, article, statut `recue`, supplément express +50 %, cohérence d'une commande). |
| 7 | `t_verifier_transition_consommation` | `consommer` | `BEFORE UPDATE` | `aurel_verifier_transition_consommation()` | Interdit de changer `type_flux` ; n'autorise que les transitions de statut prévues selon le flux (`consommation`, `demande_service`, `blanchisserie`). |
| 8 | `t_audit_paiement` | `paiement` | `AFTER INSERT OR UPDATE` | `aurel_journaliser_action()` | Trace les paiements et remboursements. |
| 9 | `t_confirmer_apres_acompte` | `paiement` | `AFTER INSERT` | `aurel_confirmer_apres_acompte()` | Après insertion d'un paiement `acompte`, passe la réservation de `en_attente` à `confirmee`. |
| 10 | `t_valider_paiement` | `paiement` | `BEFORE INSERT OR UPDATE` | `aurel_valider_paiement()` | Contrôle le paiement : paiement interdit sur réservation annulée ; nettoie les champs de remboursement pour acompte/solde ; impose le montant exact de l'acompte ; encadre les remboursements (réservation annulée, délai client, acompte d'origine, plafond, échéance). |
| 11 | `t_audit_planning_shift` | `planning_shift` | `AFTER INSERT OR UPDATE` | `aurel_journaliser_action()` | Trace les créations/modifications de shifts. |
| 12 | `t_verifier_planning_shift` | `planning_shift` | `BEFORE INSERT OR UPDATE` | `aurel_verifier_planning_shift()` | Un remplaçant n'est possible que si le shift est marqué absent et appartient au même département ; interdit les chevauchements horaires pour un même employé (ou remplaçant) ; ignore les shifts annulés. |
| 13 | `t_audit_reclamation` | `reclamation` | `AFTER INSERT OR UPDATE` | `aurel_journaliser_action()` | Trace les réclamations/remarques. |
| 14 | `t_audit_reservation` | `reservation` | `AFTER INSERT OR UPDATE` | `aurel_journaliser_action()` | Trace les créations/modifications de réservations. |
| 15 | `t_remboursement_annulation_client` | `reservation` | `AFTER UPDATE OF statut` | `aurel_creer_remboursement_annulation_client()` | Quand une réservation passe à `annulee` avec `annule_par = 'client'`, crée un remboursement pour chaque acompte non déjà remboursé si l'annulation respecte le délai configuré. |
| 16 | `t_remboursement_annulation_hotel` | `reservation` | `AFTER UPDATE OF statut` | `aurel_creer_remboursement_annulation_hotel()` | Quand une réservation passe à `annulee` avec `annule_par = 'hotel'`, crée un remboursement pour chaque acompte non déjà remboursé. |
| 17 | `t_reservation` | `reservation` | `BEFORE INSERT OR UPDATE` | `trg_controle_reservation()` | Vérifie 1 à 4 chambres, la capacité, la chambre physique, la disponibilité par nuit, les offres et les points ; calcule le prix des nuits, la remise, le forfait et `montant_prevu`. |
| 18 | `t_verifier_annulation_reservation` | `reservation` | `BEFORE INSERT OR UPDATE` | `aurel_verifier_annulation_reservation()` | À l'insertion, impose le statut `en_attente` ; contrôle les transitions autorisées ; refuse une confirmation sans acompte ; exige auteur + motif et fixe `date_annulation` en cas d'annulation. |
| 19 | `t_verifier_transition_reservation` | `reservation` | `BEFORE INSERT OR UPDATE OF statut` | `aurel_verifier_transition_reservation()` | Deuxième garde de contrôle des transitions de statut : `en_attente → confirmee/annulee`, `confirmee → en_cours/annulee`, `en_cours → terminee/annulee`. |
| 20 | `t_audit_role_permission` | `role_permission` | `AFTER INSERT OR UPDATE` | `aurel_journaliser_action()` | Trace les modifications de permissions par rôle. |
| 21 | `t_sejour` | `sejour` | `AFTER INSERT OR UPDATE OF date_checkout` | `trg_sejour()` | Check-in : exige réservation `confirmee` + chambre attribuée, passe la réservation en `en_cours` et la chambre en `occupee`. Check-out : passe la réservation en `terminee` et la chambre en `sale`. |
| 22 | `t_verifier_solde_checkout` | `sejour` | `BEFORE UPDATE OF date_checkout` | `aurel_verifier_solde_checkout()` | Refuse le check-out si le total payé est inférieur au total dû (nuitées + services + taxe de séjour − remboursements) ; affiche le reste à payer dans l'erreur. |
| 23 | `t_audit_tarifer` | `tarifer` | `AFTER INSERT OR UPDATE` | `aurel_journaliser_action()` | Trace les modifications des tarifs saisonniers. |
| 24 | `t_verifier_chevauchement_tarif` | `tarifer` | `BEFORE INSERT OR UPDATE` | `aurel_verifier_chevauchement_tarif()` | Refuse deux tarifs saisonniers dont les périodes se chevauchent pour une même catégorie de chambre. |

## 2.2 Chaîne logique à retenir

```text
Réservation (t_reservation)
   └─ statut en_attente
        └─ paiement acompte (t_valider_paiement)
             └─ confirmation automatique (t_confirmer_apres_acompte)
                  └─ check-in (t_sejour) : réservation en_cours + chambre occupee
                       ├─ consommations / services (t_consommation)
                       ├─ note calculée par v_note_sejour
                       └─ check-out (t_verifier_solde_checkout puis t_sejour)
                            └─ réservation terminee + chambre sale
```

> Les suppressions (`DELETE`) ne déclenchent aucun trigger dans cette base : les 24 triggers sont des triggers `INSERT`/`UPDATE`.

---

# 3. Les 3 vues les plus importantes à présenter

## 3.1 `v_note_sejour` — la vue financière centrale

### Code SQL réel (base live)

```sql
CREATE OR REPLACE VIEW public.v_note_sejour AS
 SELECT s.num_sejour,
    r.num_reservation,
    cl.nom,
    cl.prenom,
    r.num_chambre,
    r.montant_prevu AS montant_nuitees,
    COALESCE(( SELECT sum(c_1.quantite::numeric * c_1.prix_applique) AS sum
           FROM consommer c_1
          WHERE c_1.num_sejour = s.num_sejour
            AND (c_1.statut::text <> ALL (ARRAY['annulee'::character varying::text, 'refusee'::character varying::text]))
            AND (c_1.type_flux::text = 'consommation'::text
                 OR c_1.type_flux::text = 'demande_service'::text
                    AND (c_1.statut::text = ANY (ARRAY['livree'::character varying::text, 'realisee'::character varying::text]))
                 OR c_1.type_flux::text = 'blanchisserie'::text
                    AND c_1.statut::text = 'livree'::text)), 0::numeric) AS montant_services,
    h.taxe_sejour * (r.nb_adultes + r.nb_enfants)::numeric
      * (r.date_depart - r.date_arrivee)::numeric AS taxe_sejour,
    COALESCE(( SELECT sum(
                CASE
                    WHEN p.type_paiement::text = 'remboursement'::text
                         AND p.statut_remboursement::text = 'effectue'::text THEN - p.montant
                    WHEN p.type_paiement::text = 'remboursement'::text THEN 0::numeric
                    ELSE p.montant
                END) AS sum
           FROM paiement p
          WHERE p.num_reservation = r.num_reservation), 0::numeric) AS deja_paye,
    r.montant_prevu
      + COALESCE(( SELECT sum(c_1.quantite::numeric * c_1.prix_applique) AS sum
           FROM consommer c_1
          WHERE c_1.num_sejour = s.num_sejour
            AND (c_1.statut::text <> ALL (ARRAY['annulee'::character varying::text, 'refusee'::character varying::text]))
            AND (c_1.type_flux::text = 'consommation'::text
                 OR c_1.type_flux::text = 'demande_service'::text
                    AND (c_1.statut::text = ANY (ARRAY['livree'::character varying::text, 'realisee'::character varying::text]))
                 OR c_1.type_flux::text = 'blanchisserie'::text
                    AND c_1.statut::text = 'livree'::text)), 0::numeric)
      + h.taxe_sejour * (r.nb_adultes + r.nb_enfants)::numeric
        * (r.date_depart - r.date_arrivee)::numeric AS total_ttc,
    GREATEST(0::numeric,
      r.montant_prevu
      + COALESCE(( SELECT sum(c_1.quantite::numeric * c_1.prix_applique) AS sum
           FROM consommer c_1
          WHERE c_1.num_sejour = s.num_sejour
            AND (c_1.statut::text <> ALL (ARRAY['annulee'::character varying::text, 'refusee'::character varying::text]))
            AND (c_1.type_flux::text = 'consommation'::text
                 OR c_1.type_flux::text = 'demande_service'::text
                    AND (c_1.statut::text = ANY (ARRAY['livree'::character varying::text, 'realisee'::character varying::text]))
                 OR c_1.type_flux::text = 'blanchisserie'::text
                    AND c_1.statut::text = 'livree'::text)), 0::numeric)
      + h.taxe_sejour * (r.nb_adultes + r.nb_enfants)::numeric
        * (r.date_depart - r.date_arrivee)::numeric
      - COALESCE(( SELECT sum(
                CASE
                    WHEN p.type_paiement::text = 'remboursement'::text
                         AND p.statut_remboursement::text = 'effectue'::text THEN - p.montant
                    WHEN p.type_paiement::text = 'remboursement'::text THEN 0::numeric
                    ELSE p.montant
                END) AS sum
           FROM paiement p
          WHERE p.num_reservation = r.num_reservation), 0::numeric)) AS reste_a_payer
   FROM sejour s
     JOIN reservation r USING (num_reservation)
     JOIN client cl USING (id_client)
     JOIN categorie_chambre c USING (id_categorie)
     JOIN hotel h USING (id_hotel);
```

### Explication simple (français)

Cette vue calcule, pour chaque séjour, la note complète sans stocker de montants :

- `montant_nuitees` reprend `reservation.montant_prevu` (qui inclut déjà le forfait et la remise calculés par `t_reservation`) ;
- `montant_services` additionne les consommations facturables : consommations directes, demandes de service livrées/réalisées, blanchisserie livrée ; les lignes annulées ou refusées sont exclues ;
- `taxe_sejour` = taxe par personne et par nuit × nombre de personnes × nombre de nuits ;
- `deja_paye` additionne les paiements, en déduisant les remboursements effectués (les remboursements en attente ne sont pas déduits) ;
- `total_ttc` = hébergement + services + taxe ;
- `reste_a_payer` = `GREATEST(0, total_ttc - deja_paye)`.

Elle sert au client comme au staff pour connaître la note et le solde avant paiement ou check-out.

### Darija

هاد الـ **view** كتحسب الفاتورة الكاملة ديال كل **séjour** بلا ما تخزّن المبالغ: ثمن الليالي، الخدمات اللي خاصها تتحاسب (consommation، demandes livrées، blanchisserie livrée)، taxe de séjour، شحال خلّص الـ client (مع طرح الـ remboursements اللي تدارو)، المجموع TTC، و شحال باقي (`reste_a_payer`). الخدمات الملغاة أو المرفوضة ما كيتحاسبوش، و الـ remboursement اللي مازال `a_traiter` ما كيتنقصش من `deja_paye`.

### Où on l'utilise

- `HotelController.java` : `GET /api/sejours`, `GET /api/factures`, et lecture de `reste_a_payer` pour le paiement du solde.
- `staff.js` : onglets « Séjours & consommations » et « Factures & paiements ».
- `espace-api.js` : pages client `reservations.html`, `sejour.html`, `releve.html`.

---

## 3.2 `v_fidelite_client` — la vue du programme de fidélité

### Code SQL réel (base live)

```sql
CREATE OR REPLACE VIEW public.v_fidelite_client AS
 SELECT cl.id_client,
    cl.nom,
    cl.prenom,
    count(f.num_facture) AS sejours_factures,
    COALESCE(sum(f.total_ttc - COALESCE(remb.montant_rembourse, 0::numeric)), 0::numeric) AS total_depense,
    COALESCE(round(sum((f.total_ttc - COALESCE(remb.montant_rembourse, 0::numeric)) * h.points_par_euro)), 0::numeric) AS points,
        CASE
            WHEN COALESCE(sum((f.total_ttc - COALESCE(remb.montant_rembourse, 0::numeric)) * h.points_par_euro), 0::numeric) >= h.seuil_fidelite_or::numeric THEN 'Or'::text
            WHEN COALESCE(sum((f.total_ttc - COALESCE(remb.montant_rembourse, 0::numeric)) * h.points_par_euro), 0::numeric) >= h.seuil_fidelite_argent::numeric THEN 'Argent'::text
            ELSE 'Classique'::text
        END AS niveau
   FROM client cl
     JOIN hotel h ON true
     LEFT JOIN reservation r ON r.id_client = cl.id_client
     LEFT JOIN sejour s ON s.num_reservation = r.num_reservation
     LEFT JOIN facture f ON f.num_sejour = s.num_sejour
     LEFT JOIN LATERAL ( SELECT sum(p.montant) AS montant_rembourse
           FROM paiement p
          WHERE p.num_reservation = r.num_reservation
            AND p.type_paiement::text = 'remboursement'::text
            AND p.statut_remboursement::text = 'effectue'::text) remb ON true
  GROUP BY cl.id_client, h.points_par_euro, h.seuil_fidelite_argent, h.seuil_fidelite_or;
```

### Explication simple (français)

Pour chaque client, la vue part de ses factures de séjour et calcule :

- `sejours_factures` : nombre de factures émises ;
- `total_depense` : somme des `total_ttc` des factures diminuée des remboursements **effectués** pour la réservation ;
- `points` : `arrondi(total_depense × points_par_euro)` ; le taux et les seuils viennent de la table `hotel` ;
- `niveau` : `Or` si les points atteignent `seuil_fidelite_or`, sinon `Argent` si `seuil_fidelite_argent` est atteint, sinon `Classique`.

Un client sans facture apparaît quand même avec `0` point et le niveau `Classique` grâce aux jointures externes (`LEFT JOIN`). Les remboursements en attente ne réduisent pas les points, seuls les remboursements `effectue` sont déduits.

### Darija

هاد الـ **view** كتحسب لكل **client** شحال من **facture** عندو، شحال صرف فالمجموع (بعد ما نحيّدو الـ remboursements اللي تدارو فعلاً)، شحال ديال **points** ربح، و الـ **niveau** ديالو: `Classique` ولا `Argent` ولا `Or` على حساب الـ seuils ديال النزل. الـ client اللي مازال ما عندو حتى facture كيبان بـ 0 points و `Classique`. الـ remboursement اللي مازال ما تدارش ما كينقصش الـ points.

### Où on l'utilise

- `HotelController.java` : offres client (`/client/offres-actives`, `/client/offres/{key}`, `/client/offres-fidelite`) et statistiques de fidélité (`/stats/fidelite`).
- `OfferRules.java` : vérification des points pour les offres de services.
- `trg_controle_reservation()` : vérifie que le client possède assez de points pour une offre.
- Front : page `fidelite.html`, page `offre.html`, en-tête client `clientmenu.js`, tableau de bord staff `staff.js`.

---

## 3.3 `v_etat_chambres` — la vue d'exploitation des chambres

### Code SQL réel (base live)

```sql
CREATE OR REPLACE VIEW public.v_etat_chambres AS
 SELECT ch.num_chambre,
    ch.etage,
    ch.etat,
    c.id_categorie,
    c.libelle AS categorie,
    r.num_reservation,
    r.statut AS statut_reservation,
    s.num_sejour,
    cl.nom,
    cl.prenom
   FROM chambre ch
     JOIN categorie_chambre c USING (id_categorie)
     LEFT JOIN reservation r ON r.num_chambre = ch.num_chambre
       AND (r.statut::text = ANY (ARRAY['confirmee'::character varying::text, 'en_cours'::character varying::text]))
       AND CURRENT_DATE >= r.date_arrivee
       AND CURRENT_DATE < r.date_depart
     LEFT JOIN sejour s ON s.num_reservation = r.num_reservation
       AND s.date_checkout IS NULL
     LEFT JOIN client cl USING (id_client);
```

### Explication simple (français)

La vue affiche chaque chambre avec sa catégorie, puis tente de retrouver :

- la réservation en cours qui couvre **la date du jour** (`CURRENT_DATE`) et dont le statut est `confirmee` ou `en_cours` ;
- le séjour actif associé (`date_checkout IS NULL`) ;
- le client correspondant.

Attention à une nuance utile à l'oral : l'état affiché (`etat`) vient directement de la table `chambre`. Une chambre peut être `occupee` dans `chambre` sans réservation visible dans la vue si la réservation ne couvre pas la date du jour (cas des données de démo). La vue sert surtout au suivi opérationnel quotidien (housekeeping, réception, planning).

### Darija

هاد الـ **view** كتعرض كل **chambre** مع الـ catégorie ديالها، و كتقلب على الـ réservation اللي كتغطي **اليوم** (غير `confirmee` ولا `en_cours`)، و الـ séjour المفتوح، و الـ client. الحالة ديال الـ chambre كتجي من `chambre.etat`. ممكن تلقى chambre `occupee` و ما تبانش معها réservation إلا كانت التواريخ ديال الـ réservation ما كتغطيش التاريخ ديال اليوم.

### Où on l'utilise

- `HotelController.java` : `GET /api/stats/chambres` (tableau de bord staff).
- `WorkflowController.java` : `GET /api/rooms` et `PUT /api/rooms/{room}/status`.
- Front : `staff.js`, onglet « État des chambres » et cartes du tableau de bord.

---

# 4. Les 3 triggers les plus importants à présenter

> Choix retenu : `t_reservation`, `t_valider_paiement` et `t_sejour`. Ils couvrent le cycle central : **réserver → payer → check-in/check-out**.  
> `t_consommation` est également très important : il fixe les prix des services et gère le flux blanchisserie.

## 4.1 `t_reservation` → fonction `trg_controle_reservation()`

- **Table** : `reservation`
- **Moment** : `BEFORE INSERT OR UPDATE`
- **Trigger** :

```sql
CREATE TRIGGER t_reservation
BEFORE INSERT OR UPDATE ON public.reservation
FOR EACH ROW EXECUTE FUNCTION public.trg_controle_reservation();
```

### Code SQL réel de la fonction (base live)

```sql
CREATE OR REPLACE FUNCTION public.trg_controle_reservation()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
DECLARE
  v_capacite INTEGER;
  v_hotel INTEGER;
  v_chambres INTEGER;
  v_occupees INTEGER;
  v_nuitees NUMERIC(10,2);
  v_forfait NUMERIC(10,2);
  v_remise NUMERIC(10,2) := 0;
  v_points INTEGER := 0;
  v_recalculer BOOLEAN;
  v_verifier_chambre BOOLEAN;
  v_offre offre%ROWTYPE;
  v_nb_chambres INTEGER := 1;
BEGIN
  IF NEW.statut = 'annulee' THEN
    RETURN NEW;
  END IF;

  v_nb_chambres := COALESCE(NEW.nb_chambres, 1);
  IF v_nb_chambres < 1 OR v_nb_chambres > 4 THEN
    RAISE EXCEPTION 'Une reservation peut concerner entre 1 et 4 chambres maximum';
  END IF;

  SELECT c.capacite, c.id_hotel INTO v_capacite, v_hotel
  FROM categorie_chambre c
  WHERE c.id_categorie = NEW.id_categorie
  FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Categorie de chambre introuvable';
  END IF;
  IF (NEW.nb_adultes + NEW.nb_enfants) > (v_capacite * v_nb_chambres) THEN
    RAISE EXCEPTION 'Capacite depassee : % personnes maximum', (v_capacite * v_nb_chambres);
  END IF;
  IF v_nb_chambres > 1 AND NEW.num_chambre IS NOT NULL THEN
    RAISE EXCEPTION 'Une reservation multi-chambres ne peut pas etre affectee a une seule chambre physique avant le check-in';
  END IF;

  IF TG_OP = 'INSERT' THEN
    v_recalculer := TRUE;
    v_verifier_chambre := TRUE;
  ELSE
    v_recalculer :=
      (NEW.date_arrivee, NEW.date_depart, NEW.id_categorie, NEW.id_client,
       NEW.id_forfait, NEW.id_offre, COALESCE(NEW.nb_chambres,1))
      IS DISTINCT FROM
      (OLD.date_arrivee, OLD.date_depart, OLD.id_categorie, OLD.id_client,
       OLD.id_forfait, OLD.id_offre, COALESCE(OLD.nb_chambres,1));
    v_verifier_chambre :=
      (NEW.num_chambre, NEW.id_categorie)
      IS DISTINCT FROM
      (OLD.num_chambre, OLD.id_categorie);
  END IF;

  IF v_verifier_chambre AND NEW.num_chambre IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM chambre
    WHERE num_chambre = NEW.num_chambre
      AND id_categorie = NEW.id_categorie
      AND etat = 'prete'
  ) THEN
    RAISE EXCEPTION 'La chambre n''est pas prete ou appartient a une autre categorie';
  END IF;

  IF v_recalculer THEN
    SELECT COUNT(*) INTO v_chambres
    FROM chambre
    WHERE id_categorie = NEW.id_categorie AND etat IN ('prete', 'sale', 'occupee');

    SELECT COALESCE(MAX(occupees), 0) INTO v_occupees
    FROM (
      SELECT SUM(COALESCE(r.nb_chambres,0)) AS occupees
      FROM generate_series(
        NEW.date_arrivee::timestamp,
        NEW.date_depart::timestamp - interval '1 day',
        interval '1 day'
      ) n(nuit)
      LEFT JOIN reservation r
        ON r.id_categorie = NEW.id_categorie
       AND r.statut IN ('en_attente','confirmee','en_cours')
       AND r.num_reservation <> NEW.num_reservation
       AND n.nuit::date >= r.date_arrivee
       AND n.nuit::date < r.date_depart
      GROUP BY n.nuit
    ) q;
    IF (v_occupees + v_nb_chambres) > v_chambres THEN
      RAISE EXCEPTION 'Pas assez de chambres disponibles pour cette categorie sur la periode';
    END IF;

    v_nuitees := f_prix_nuitees(NEW.id_categorie, NEW.date_arrivee, NEW.date_depart) * v_nb_chambres;
    IF NEW.id_offre IS NOT NULL THEN
      SELECT o.* INTO v_offre
      FROM offre o
      WHERE o.id_offre = NEW.id_offre
        AND o.id_hotel = v_hotel
        AND current_date BETWEEN o.date_debut AND o.date_fin
        AND NEW.date_arrivee >= o.date_debut
        AND NEW.date_depart - 1 <= o.date_fin
        AND NEW.date_depart - NEW.date_arrivee >= o.nuits_minimum;
      IF NOT FOUND THEN
        RAISE EXCEPTION 'Offre non valide pour cet hotel, cette periode ou cette duree';
      END IF;
      SELECT COALESCE(points, 0)::INTEGER INTO v_points
      FROM v_fidelite_client WHERE id_client = NEW.id_client;
      IF v_points < v_offre.points_requis THEN
        RAISE EXCEPTION 'Le client ne possede pas les points requis pour cette offre';
      END IF;
      v_remise := ROUND(v_nuitees * v_offre.taux_remise / 100, 2);
    END IF;

    SELECT COALESCE(prix, 0) INTO v_forfait
    FROM forfait WHERE id_forfait = NEW.id_forfait;
    v_forfait := COALESCE(v_forfait, 0) * v_nb_chambres;
    NEW.montant_remise := v_remise;
    NEW.montant_prevu := v_nuitees - v_remise + v_forfait;
  END IF;
  RETURN NEW;
END;
$function$;
```

### Explication simple (français)

C'est le gardien de la réservation. Avant d'enregistrer une ligne dans `reservation`, il :

1. ignore le contrôle si la réservation est annulée ;
2. vérifie le nombre de chambres (1 à 4) et la capacité de la catégorie (`capacite × nb_chambres`) ;
3. interdit d'affecter une chambre physique à une réservation multi-chambres avant le check-in ;
4. si une chambre est affectée (ou change), vérifie qu'elle est `prete` et de la bonne catégorie ;
5. pour chaque nuit de la période, additionne les chambres déjà occupées par les réservations actives (`en_attente`, `confirmee`, `en_cours`) et compare au nombre de chambres exploitables (`prete`, `sale`, `occupee`) ; le `FOR UPDATE` sur la catégorie sérialise les accès concurrents ;
6. calcule le prix des nuits avec `f_prix_nuitees`, vérifie l'offre (hôtel, dates, durée minimale, période) et les points du client, calcule la remise et ajoute le forfait ;
7. écrit `montant_remise` et `montant_prevu` dans la ligne avant insertion/mise à jour.

Si une règle n'est pas respectée, `RAISE EXCEPTION` annule l'opération.

### Darija

هاد الـ **trigger** كيخدم **قبل** ما تتسجل الـ réservation. كيتحقق من عدد الـ chambres (من 1 حتى 4)، من الـ capacité، من الـ chambre إلا كانت معيّنة، و من الـ disponibilité كل ليلة (كيحسب شحال من chambre محجوزة و شحال من chambre خدامة: `prete`، `sale`، `occupee`). من بعد كيحسب الثمن ديال الليالي، كيتحقق من الـ offre و الـ points، كيحسب الـ remise و الـ forfait، و كيكتب `montant_prevu` و `montant_remise`. إلا كان شي حاجة ما مزياناش، كيوقف العملية بـ exception و الـ réservation ما كتتسجلش.

### Démonstration — cas accepté

```sql
BEGIN;

INSERT INTO reservation
  (id_client, id_categorie, date_arrivee, date_depart, nb_adultes, nb_enfants)
VALUES
  (2, 2, DATE '2027-06-02', DATE '2027-06-04', 2, 0)
RETURNING num_reservation, montant_prevu, montant_remise, statut;

ROLLBACK;
```

Résultat attendu (avec les données au 25/12/2026) :

- une nouvelle réservation est retournée ;
- `montant_prevu = 480.00` (2 nuits en catégorie 2, selon `f_prix_nuitees`) ;
- `montant_remise = 0.00` (aucune offre passée) ;
- `statut = en_attente`.

### Démonstration — cas refusé (capacité dépassée)

```sql
BEGIN;

INSERT INTO reservation
  (id_client, id_categorie, date_arrivee, date_depart, nb_adultes, nb_enfants)
VALUES
  (2, 2, DATE '2027-06-02', DATE '2027-06-04', 3, 0);

ROLLBACK;
```

Résultat attendu :

```text
ERROR:  Capacite depassee : 2 personnes maximum
```

> La transaction est annulée par l'erreur, puis `ROLLBACK` ne laisse aucune donnée de test.

---

## 4.2 `t_valider_paiement` → fonction `aurel_valider_paiement()`

- **Table** : `paiement`
- **Moment** : `BEFORE INSERT OR UPDATE`
- **Trigger** :

```sql
CREATE TRIGGER t_valider_paiement
BEFORE INSERT OR UPDATE ON public.paiement
FOR EACH ROW EXECUTE FUNCTION public.aurel_valider_paiement();
```

### Code SQL réel de la fonction (base live)

```sql
CREATE OR REPLACE FUNCTION public.aurel_valider_paiement()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
DECLARE
  v_statut_reservation VARCHAR(12);
  v_annule_par VARCHAR(12);
  v_date_annulation TIMESTAMPTZ;
  v_taux_acompte NUMERIC(4,2);
  v_delai_annulation INTEGER;
  v_delai_remboursement INTEGER;
  v_arrivee DATE;
  v_montant_prevu NUMERIC(10,2);
  v_acompte_attendu NUMERIC(10,2);
  v_date_limite_max TIMESTAMPTZ;
  v_source paiement%ROWTYPE;
  v_rembourse_deja NUMERIC(10,2);
BEGIN
  SELECT r.statut, r.annule_par, r.date_annulation, r.date_arrivee, r.montant_prevu,
         h.taux_acompte, h.delai_annulation_heures,
         h.delai_remboursement_hotel_jours
    INTO v_statut_reservation, v_annule_par, v_date_annulation, v_arrivee, v_montant_prevu,
         v_taux_acompte, v_delai_annulation, v_delai_remboursement
  FROM reservation r
  JOIN categorie_chambre c USING (id_categorie)
  JOIN hotel h USING (id_hotel)
  WHERE r.num_reservation = NEW.num_reservation
  FOR UPDATE OF r;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Réservation introuvable pour ce paiement';
  END IF;

  IF NEW.type_paiement <> 'remboursement' THEN
    IF v_statut_reservation = 'annulee' THEN
      RAISE EXCEPTION 'Aucun acompte ni solde ne peut être enregistré sur une réservation annulée';
    END IF;
    NEW.id_paiement_origine := NULL;
    NEW.statut_remboursement := 'non_applicable';
    NEW.date_limite_remboursement := NULL;
    NEW.date_remboursement := NULL;
    IF NEW.type_paiement = 'acompte' THEN
      v_acompte_attendu := ROUND(v_montant_prevu * v_taux_acompte / 100, 2);
      IF NEW.montant <> v_acompte_attendu OR NEW.montant > v_montant_prevu THEN
        RAISE EXCEPTION 'Acompte invalide; montant attendu : %', v_acompte_attendu;
      END IF;
    END IF;
    RETURN NEW;
  END IF;

  IF v_statut_reservation <> 'annulee' THEN
    RAISE EXCEPTION 'Un remboursement exige une réservation annulée';
  END IF;
  IF v_annule_par = 'client'
     AND v_date_annulation > v_arrivee::TIMESTAMP - make_interval(hours => v_delai_annulation) THEN
    RAISE EXCEPTION 'Le délai de remboursement client est dépassé';
  END IF;
  IF NEW.id_paiement_origine IS NULL THEN
    RAISE EXCEPTION 'Le paiement d''origine du remboursement est obligatoire';
  END IF;
  SELECT * INTO v_source
  FROM paiement p
  WHERE p.id_paiement = NEW.id_paiement_origine
    AND p.num_reservation = NEW.num_reservation
    AND p.type_paiement = 'acompte'
  FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Le paiement d''origine doit être un acompte de la même réservation';
  END IF;
  SELECT COALESCE(SUM(p.montant), 0) INTO v_rembourse_deja
  FROM paiement p
  WHERE p.type_paiement = 'remboursement'
    AND p.id_paiement_origine = NEW.id_paiement_origine
    AND p.id_paiement IS DISTINCT FROM NEW.id_paiement;
  IF NEW.montant + v_rembourse_deja > v_source.montant THEN
    RAISE EXCEPTION 'Le total remboursé dépasse le montant de l''acompte';
  END IF;
  NEW.statut_remboursement := COALESCE(NULLIF(NEW.statut_remboursement, 'non_applicable'), 'a_traiter');
  v_date_limite_max := COALESCE(v_date_annulation, clock_timestamp())
    + make_interval(days => v_delai_remboursement);
  NEW.date_limite_remboursement := COALESCE(NEW.date_limite_remboursement, v_date_limite_max);
  IF NEW.date_limite_remboursement > v_date_limite_max THEN
    RAISE EXCEPTION 'L''échéance de remboursement dépasse le délai autorisé';
  END IF;
  IF NEW.statut_remboursement = 'effectue' THEN
    NEW.date_remboursement := COALESCE(NEW.date_remboursement, clock_timestamp());
  ELSE
    NEW.date_remboursement := NULL;
  END IF;
  RETURN NEW;
END $function$;
```

### Explication simple (français)

Ce trigger valide tout paiement avant de l'enregistrer :

- pour un **acompte** ou un **solde** : la réservation ne doit pas être annulée ; les champs de remboursement sont remis à zéro ; pour un acompte, le montant doit être exactement `montant_prevu × taux_acompte / 100` ;
- pour un **remboursement** : la réservation doit être annulée ; si l'annulation vient du client, le délai d'annulation doit être respecté ; il faut un acompte d'origine de la même réservation ; le cumul remboursé ne peut pas dépasser le montant de l'acompte ; le statut passe à `a_traiter` par défaut et la date limite est contrôlée.

À distinguer : `t_valider_paiement` **contrôle** le paiement, mais c'est le trigger AFTER `t_confirmer_apres_acompte` qui passe la réservation de `en_attente` à `confirmee` après insertion d'un acompte.

### Darija

قبل ما يتسجل أي **paiement**، هاد الـ trigger كيتحقق من الـ réservation و من المبلغ. الـ **acompte** خاصو يكون بالضبط بالنسبة المئوية ديال `taux_acompte`. الـ **remboursement** ما يمكنش إلا إلا كانت الـ réservation `annulee`، و خاصو يكون مربوط بـ acompte أصلي، و المجموع ديال الـ remboursements ما كيتعداش الـ acompte، و التاريخ limite كيتحقق منو. بالنسبة للـ acompte، الـ trigger الثاني `t_confirmer_apres_acompte` هو اللي كيحوّل الـ réservation من `en_attente` لـ `confirmee`.

### Démonstration — cas accepté

La réservation n° 1 est `en_attente`, `montant_prevu = 460.00`, taux d'acompte = 30 %, donc acompte attendu = `138.00`.

```sql
BEGIN;

INSERT INTO paiement (num_reservation, montant, type_paiement, mode_paiement)
VALUES (1, 138.00, 'acompte', 'especes');

SELECT num_reservation, statut
FROM reservation
WHERE num_reservation = 1;

SELECT num_reservation, montant, type_paiement, statut_remboursement
FROM paiement
WHERE num_reservation = 1;

ROLLBACK;
```

Résultat attendu :

- le paiement est inséré avec `montant = 138.00`, `type_paiement = acompte`, `statut_remboursement = non_applicable` ;
- la réservation n° 1 passe à `statut = confirmee` (effet de `t_confirmer_apres_acompte`).

### Démonstration — cas refusé (mauvais montant)

```sql
BEGIN;

INSERT INTO paiement (num_reservation, montant, type_paiement, mode_paiement)
VALUES (1, 100.00, 'acompte', 'especes');

ROLLBACK;
```

Résultat attendu :

```text
ERROR:  Acompte invalide; montant attendu : 138.00
```

---

## 4.3 `t_sejour` → fonction `trg_sejour()`

- **Table** : `sejour`
- **Moment** : `AFTER INSERT OR UPDATE OF date_checkout`
- **Trigger** :

```sql
CREATE TRIGGER t_sejour
AFTER INSERT OR UPDATE OF date_checkout ON public.sejour
FOR EACH ROW EXECUTE FUNCTION public.trg_sejour();
```

### Code SQL réel de la fonction (base live)

```sql
CREATE OR REPLACE FUNCTION public.trg_sejour()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
DECLARE r reservation%ROWTYPE;
BEGIN
  SELECT * INTO r FROM reservation WHERE num_reservation = NEW.num_reservation;
  IF TG_OP = 'INSERT' THEN
    IF r.statut <> 'confirmee' OR r.num_chambre IS NULL THEN
      RAISE EXCEPTION 'Check-in : reservation confirmee et chambre attribuee obligatoires';
    END IF;
    UPDATE reservation SET statut = 'en_cours' WHERE num_reservation = r.num_reservation;
    UPDATE chambre SET etat = 'occupee' WHERE num_chambre = r.num_chambre;
  END IF;
  IF NEW.date_checkout IS NOT NULL THEN
    UPDATE reservation SET statut = 'terminee' WHERE num_reservation = r.num_reservation;
    UPDATE chambre SET etat = 'sale' WHERE num_chambre = r.num_chambre;
  END IF;
  RETURN NEW;
END $function$;
```

### Explication simple (français)

Ce trigger automatise le cycle de vie du séjour :

- **À l'insertion dans `sejour` (check-in)** : la réservation doit être `confirmee` et avoir une chambre (`num_chambre` non nul). Il passe alors la réservation en `en_cours` et la chambre en `occupee`.
- **Au renseignement de `date_checkout` (check-out)** : il passe la réservation en `terminee` et la chambre en `sale`.
- Le contrôle financier du check-out est fait **avant**, par `t_verifier_solde_checkout`, qui refuse le départ s'il reste un solde à payer.

### Darija

فاش كيتسجل **check-in**، هاد الـ trigger كيتأكد بلي الـ réservation `confirmee` و عندها chambre، و من بعد كيديرها `en_cours` و كيبدل حالة الـ chambre لـ `occupee`. فاش كيتسجل **check-out** (كيتم تعمير `date_checkout`)، كيدير الـ réservation `terminee` و الـ chambre `sale`. قبل منو، `t_verifier_solde_checkout` كيشوف واش الـ client خلّص كولشي، إلا بقا شي حاجة كيرفض الـ check-out.

### Démonstration — cas accepté

La réservation n° 63 est `en_attente` (catégorie 2, `montant_prevu = 480.00`), donc acompte = `144.00`. La chambre 203 est `prete` en catégorie 2.

```sql
BEGIN;

-- 1. Acompte : t_valider_paiement valide, puis t_confirmer_apres_acompte confirme la réservation
INSERT INTO paiement (num_reservation, montant, type_paiement, mode_paiement)
VALUES (63, 144.00, 'acompte', 'especes');

-- 2. Attribution d'une chambre prête de la même catégorie
UPDATE reservation
SET num_chambre = 203
WHERE num_reservation = 63;

-- 3. Check-in : déclenche t_sejour
INSERT INTO sejour (num_reservation, id_employe_arrivee)
VALUES (63, 2);

SELECT r.num_reservation, r.statut, r.num_chambre, ch.etat
FROM reservation r
JOIN chambre ch ON ch.num_chambre = r.num_chambre
WHERE r.num_reservation = 63;

ROLLBACK;
```

Résultat attendu :

```text
 num_reservation |  statut  | num_chambre |  etat
-----------------+----------+-------------+---------
              63 | en_cours |         203 | occupee
```

### Démonstration — cas refusé

```sql
BEGIN;

INSERT INTO sejour (num_reservation, id_employe_arrivee)
VALUES (1, 2);

ROLLBACK;
```

Résultat attendu (la réservation n° 1 est encore `en_attente` et sans chambre) :

```text
ERROR:  Check-in : reservation confirmee et chambre attribuee obligatoires
```

---

# 5. 10 questions probables du professeur (et réponses courtes)

| # | Question | Réponse courte |
|---|---|---|
| 1 | **Qu'est-ce qu'une vue ?** | C'est une requête SQL nommée, sans stockage propre : les données sont recalculées à chaque interrogation. Elle simplifie les requêtes complexes et centralise la logique de lecture. |
| 2 | **Pourquoi `v_note_sejour` utilise-t-elle des sous-requêtes plutôt que des jointures simples ?** | Pour agréger séparément les services et les paiements sans multiplier les lignes par produit cartésien. Chaque sous-requête calcule un total indépendant pour le séjour ou la réservation. |
| 3 | **Sur quoi repose le calcul des points dans `v_fidelite_client` ?** | Sur les factures : `total_ttc - remboursements effectués`, multiplié par `hotel.points_par_euro`, arrondi. Les seuils `seuil_fidelite_argent` et `seuil_fidelite_or` déterminent le niveau. |
| 4 | **Pourquoi la vue `v_etat_chambres` peut-elle montrer une chambre `occupee` sans réservation ?** | Parce que l'état vient de `chambre.etat`, tandis que la réservation n'est jointe que si elle couvre `CURRENT_DATE` avec statut `confirmee` ou `en_cours`. C'est un instantané opérationnel du jour. |
| 5 | **Quelle est la différence entre un trigger `BEFORE` et un trigger `AFTER` ?** | `BEFORE` s'exécute avant l'écriture : il peut valider et modifier `NEW`, ou annuler l'opération par exception. `AFTER` s'exécute après l'écriture : il sert surtout aux effets de bord (journal d'audit, changement de statut, remboursement). |
| 6 | **Pourquoi `t_reservation` est-il en `BEFORE INSERT OR UPDATE` ?** | Parce qu'il doit contrôler et calculer les montants/remises avant l'enregistrement. Une exception dans ce trigger empêche l'insertion ou la mise à jour. |
| 7 | **Comment le trigger évite-t-il la double réservation d'une chambre ?** | Il verrouille la ligne de la catégorie (`FOR UPDATE`), additionne pour chaque nuit les `nb_chambres` des réservations actives (`en_attente`, `confirmee`, `en_cours`) et vérifie que le total avec la nouvelle demande ne dépasse pas le nombre de chambres exploitables (`prete`, `sale`, `occupee`). |
| 8 | **Pourquoi séparer `t_valider_paiement` et `t_confirmer_apres_acompte` ?** | Le premier valide les règles financières avant insertion ; le second applique la conséquence métier après insertion (confirmer la réservation en attente). La séparation rend les règles plus lisibles et maintient la confirmation dans un trigger AFTER. |
| 9 | **Comment les actions sensibles sont-elles tracées ?** | Par les triggers d'audit `t_audit_*` qui appellent `aurel_journaliser_action()` et insèrent une ligne dans `journal_audit` avec l'opération, l'entité, l'identifiant, l'acteur (`current_setting('aurel.id_compte')`) et les champs importants. |
| 10 | **Que se passe-t-il lors de l'annulation d'une réservation et du remboursement ?** | `t_verifier_annulation_reservation` contrôle la transition, l'auteur et le motif ; `t_remboursement_annulation_client` ou `_hotel` crée un paiement `remboursement` pour les acomptes non remboursés ; `t_valider_paiement` vérifie les règles de remboursement ; le tout est tracé par l'audit. |

## Questions bonus possibles

- **Peut-on insérer directement dans une vue ?** Pas ici : les vues sont en lecture seule (jointures/agrégats), et l'application ne les utilise que pour `SELECT`. Les écritures passent par les tables et les triggers.
- **Pourquoi les vues de compatibilité existent-elles ?** Pour garder d'anciens noms/colonnes utilisés par des scripts ou des versions antérieures sans dupliquer la logique métier.
- **Quel est le lien entre `t_sejour` et le solde ?** `t_verifier_solde_checkout` bloque le check-out si le solde n'est pas payé ; `t_sejour` ne fait que changer les statuts une fois le contrôle passé.

---

# 6. Fiche mémo ultra-courte

- **Vues principales** : `v_note_sejour` (argent), `v_fidelite_client` (points/niveau), `v_etat_chambres` (opérations), `v_taux_occupation_mensuel` (KPI), `v_mouvements_jour` (arrivées/départs), `v_ca_service` (CA services).
- **Triggers principaux** : `t_reservation` (disponibilité + prix), `t_valider_paiement` (règles financières), `t_sejour` (check-in/check-out), `t_consommation` (prix services), `t_verifier_solde_checkout` (blocage check-out).
- **Réflexe à garder** : `BEFORE` = valider/calculer ; `AFTER` = conséquence/audit.  
- **Réflexe audit** : toute action sensible passe par `journal_audit` via `aurel_journaliser_action()`.  
- **Réflexe finance** : `v_note_sejour` est la source de vérité pour le solde ; les remboursements `effectue` réduisent `deja_paye`, ceux `a_traiter` non.
