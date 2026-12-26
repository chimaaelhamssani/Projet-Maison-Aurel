# Cahier des charges (édition actualisée) — MAISON AUREL

**Projet :** Sujet 3 — Gestion d'un établissement hôtelier  
**Édition :** Décembre 2026 (alignée sur la stack réellement implémentée)  
**Remarque sur le PDF source :** le document historique `docs/Cahier_des_charges_Sujet3_Hotel.pdf` mentionnait Flask + SQLite. La présente édition met à jour la **technologie** et l'**état vérifié** pour refléter fidèlement le dépôt `MAISON_AUREL`.

## 1. Architecture technique réelle

| Couche | Technologie | Emplacement |
|---|---|---|
| Backend / API REST | **Spring Boot 3.4.1** (Java 17/21, Maven, JdbcTemplate, Spring Mail, BCrypt) | `backend/` |
| Base de données | **PostgreSQL 19** (`btree_gist`, `pgcrypto`, **33 tables**, **7 vues**, **38 triggers**) | `db/01_schema.sql` → `db/13_seed_enrich_15.sql` |
| Frontend | **HTML5 / CSS3 / JavaScript ES Modules** (servi par Spring Boot) | `application/public/` |
| Envoi d'e-mails | `MailService` (SMTP STARTTLS/SSL, HTML + texte en français ; `OTP_MODE=smtp` par défaut, `OTP_MODE=log` opt-in local) | `backend/src/main/java/ma/aurel/MailService.java`, `tools/test_mail.py` |
| Paiement | Passerelle simulée interne (`SimulatedPaymentGateway`, aucun encaissement bancaire réel) | `backend/src/main/java/ma/aurel/SimulatedPaymentGateway.java` |

## 2. Périmètre fonctionnel (F01–F15) & Règles métier (RG01–RG34)

- **Chambres & catégories** : séparation `categorie_chambre` / `chambre` physique ; équipements via `equiper` ; saisons non chevauchantes (`saison_daterange_excl`) et tarifs (`tarifer`).
- **Réservation** : sur catégorie, contrôle capacité (`trg_controle_reservation`), disponibilité nuit par nuit, calcul automatique tarif saisonnier / offre / forfait, acompte 30 % (`taux_acompte`) qui confirme automatiquement la réservation.
- **Annulation (RG11/RG12)** : horodatée et auditée ; remboursement (`a_traiter`) si annulation client ≥ `delai_annulation_heures` (48 h), conservé sinon.
- **Séjour & facturation (RG14–RG27)** : check-in affectant une chambre `prete` de la bonne catégorie ; consommations et blanchisserie (`recue → lavage → sechage → repassage → prete → livree`, express +50 %) ; check-out refusé si solde impayé ; facture unique figée (`f_generer_facture`).
- **Comptes, OTP, RBAC & audit (RG28–RG34)** : BCrypt, OTP 6 chiffres (10 min, 5 essais, 3 req/10 min persistantes en base via `otp_request`), `role_permission`, `planning_shift`, suppression logique client (`statut_compte='supprime'`), `journal_audit`.

## 3. Comptes de démonstration (validation locale uniquement)

Chargés par `db/12_demo_accounts.sql` (à supprimer/changer avant toute mise en production) :

- `demo.client@maison-aurel.test` (`Client2026!`)
- `demo.reservation@maison-aurel.test` (`Resa2026!`)
- `demo.reception@maison-aurel.test` (`Reception2026!`)
- `demo.housekeeping@maison-aurel.test` (`Menage2026!`)
- `demo.blanchisserie@maison-aurel.test` (`Linge2026!`)
- `demo.services@maison-aurel.test` (`Service2026!`)
- `demo.finance@maison-aurel.test` (`Finance2026!`)
- `demo.direction@maison-aurel.test` (`Direction2026!`)
- `demo.admin@maison-aurel.test` (`Admin2026!`)

## 4. Résultats vérifiés (21 décembre 2026)

- Base neuve `maison_aurel_v8_validation_20261221` reconstruite de `db/01` → `db/13` avec `ON_ERROR_STOP=1` ; `db/12` et `db/13` rejoués sans doublon.
- **31/33 tables ≥ 15 lignes** (exceptions : `hotel` = 1 établissement ; `fusion_archive_reservation_validation` = 0 archive historique vide).
- **43/43 tests unitaires Maven** (`mvn -o package`) réussis (`BUILD SUCCESS`).
- **77/77 images locales** référencées présentes (0 manquante).
- **Tests HTTP réels** sur `http://127.0.0.1:8083` : 16/16 pages/catalogue `200`, 9/9 connexions démo `200`, 21/21 vérifications RBAC conformes, **T1 à T10 : PASS**, formulaire contact `200`.

## 5. Points restants / limites assumées

- **Livraison SMTP réelle** non testée vers une boîte externe (nécessite les identifiants SMTP du fournisseur dans `application/.env` ; testable via `python tools/test_mail.py <adresse>`).
- **Paiement & remboursement bancaires réels** non intégrés (passerelle simulée uniquement).
- **Base `maison_aurel` (production locale)** non modifiée volontairement ; tout le travail a été validé sur la base isolée `maison_aurel_v8_validation_20261221`.
- **PDF binaire `Cahier_des_charges_Sujet3_Hotel.pdf`** conservé tel quel (non régénéré en binaire) ; la présente édition Markdown fait foi pour la technologie réelle.
- **Tests Playwright navigateur** non rejoués sur cette nouvelle base v8.
