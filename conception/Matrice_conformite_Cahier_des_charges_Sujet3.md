# Matrice de conformité — MAISON AUREL (actualisée au 22 décembre 2026)

**Technologie réellement utilisée :** **Spring Boot 3.4.1 (Java 17/21) + PostgreSQL 19 + HTML/CSS/JS (`application/public/`)**.  
**Base de validation fraîche testée :** `maison_aurel_v8_validation_20261221` (reconstruite de `db/01_schema.sql` → `db/13_seed_enrich_15.sql`).  
**Base active `maison_aurel` :** non modifiée.  
**Référence métier :** `Cahier_des_charges_Sujet3_Hotel.pdf` (14 pages) + `docs/Cahier_des_charges_MAISON_AUREL_SpringBoot_PostgreSQL.md`.

## 1. Synthèse globale

| Indicateur | Valeur vérifiée |
|---|---|
| Stack backend / BDD | Spring Boot 3.4.1 + PostgreSQL 19 (le PDF initial mentionnait Flask + SQLite) |
| Tables PostgreSQL | **33** sur la copie complète (32 tables du cahier + `hero_clip`; `images_used` peut être présent en archive) |
| Vues métier SQL | **11** (7 vues métier historiques + 4 vues de compatibilité) |
| Triggers SQL | **23** |
| Tests unitaires Maven (`mvn -o package`) | **58 / 58 réussis** (0 échec, 0 erreur) |
| Pages statiques & catalogue HTTP | **16 / 16 en HTTP 200** (dont `403.html` et `404.html`) |
| Connexions comptes de démo (§3 bis) | **9 / 9 en HTTP 200** |
| Vérifications RBAC HTTP multi-rôles | **21 / 21 conformes** (`403` / `200`) |
| Scénarios obligatoires T1–T10 (HTTP réel) | **10 / 10 PASS** |
| Images locales référencées | **77 / 77 présentes** (0 manquante) |

## 2. Résultats détaillés T1–T10 (HTTP réel sur `127.0.0.1:8083`)

| Test | Scénario | Résultat observé | Statut |
|---|---|---|---|
| T1 | Recherche 3 nuits / 2 personnes | `GET /api/disponibilites` → 15/16 chambres dispo | **PASS** |
| T2 | Surréservation sur catégorie complète (`Chambre Confort Jardin`, 1 chambre) | 1re création `200`, 2e création `400` (« Aucune chambre de cette catégorie disponible sur la période ») | **PASS** |
| T3 | 5 personnes dans catégorie capacité 2 | `400` (« Cette catégorie accueille 2 personnes au maximum. ») | **PASS** |
| T4 | Acompte 30 % puis 2e acompte | 1er acompte `200` + statut `confirmee`, 2e acompte `400` | **PASS** |
| T5 | Check-in chambre sale / mauvaise catégorie puis chambre prête | Chambre `101` refusée `409`, chambre `702` acceptée `200` (séjour `298`) | **PASS** |
| T6 | Dîner + massage + blanchisserie express (5 étapes → `livree`) | Tous `200`, tarif unitaire blanchisserie `18.0` = `12.0 × 1.5`, total services `324.0` | **PASS** |
| T7 | Consommation sur séjour terminé | `400` (« Séjour clôturé ou inexistant : consommation refusée ») | **PASS** |
| T8 | Check-out impayé puis après règlement du solde | Impayé refusé `400` ; solde `652.00` payé `200` ; check-out `200`, facture `297`, chambre `702` → `sale` | **PASS** |
| T9 | Annulation ≥ 48 h puis < 48 h | ≥ 48 h : `remboursements_crees=1` ; < 48 h : `remboursements_crees=0` | **PASS** |
| T10 | Tableau de bord occupation, ADR, RevPAR, CA services | `GET /api/stats/occupation` (4 mois) et `/api/stats/services` (15 services) en `200` | **PASS** |

## 3. Conformité par domaine (RG01–RG34 / F01–F15)

| Domaine | État | Preuve / Fichier |
|---|---|---|
| Architecture Flask/SQLite annoncée | **Adaptée → Spring Boot 3.4.1 + PostgreSQL 19** | `backend/pom.xml`, `db/01..13`, `docs/Cahier_des_charges_MAISON_AUREL_SpringBoot_PostgreSQL.md` |
| Hébergement & tarifs (RG01–RG05) | **Réalisée** | `categorie_chambre`, `chambre`, `saison` (`EXCLUDE gist`), `tarifer`, `f_prix_nuitees` |
| Réservations & annulation (RG06–RG13) | **Réalisée** | `HotelController`, `trg_controle_reservation`, `aurel_verifier_transition_reservation`, T1–T4 & T9 PASS |
| Séjours, services & blanchisserie (RG14–RG22) | **Réalisée** | `WorkflowController`, `consommer`, T5–T7 PASS |
| Paiement & facturation (RG23–RG27) | **Réalisée (paiement simulé)** | `aurel_valider_paiement`, `aurel_verifier_solde_checkout`, `f_generer_facture`, `SimulatedPaymentGateway`, T8 PASS |
| Fidélité, comptes, OTP, RBAC, audit (RG28–RG34) | **Réalisée** | `AuthController`, `Sessions`, `role_permission`, `otp_request`, `journal_audit`, `planning_shift` |
| E-mails HTML+texte SMTP (§3 sexies) | **Implémentée (SMTP réel non testé)** | `MailService.java`, `MailServiceTest.java` (3/3), `tools/test_mail.py` |
| Pages HTML publiques / client / staff + 403/404 | **Réalisée** | `application/public/` (`403.html` ajoutée, `404.html` habillée) |
| Documentation Merise (dictionnaire, MCD/MLD/MPD) | **Actualisée (32 tables cibles + extension hero_clip)** | `docs/merise/Dictionnaire_donnees_merise.md`, `docs/merise/Dictionnaire_donnees_complet.md`, `docs/merise/MLD_complet.md`, `docs/merise/MCD_MLD_MPD_MAISON_AUREL.md` |

## 4. Points non terminés / limites explicites

1. **Test SMTP vers un fournisseur réel** non effectué (dépend des identifiants réels dans `application/.env` ; script prêt : `python tools/test_mail.py <email>`).
2. **Paiement / remboursement bancaire réel (PSP)** non intégré (simulation interne uniquement).
3. **Migration vers `maison_aurel` (base active)** volontairement non exécutée sans autorisation explicite.
4. **PDF binaire historique** `docs/Cahier_des_charges_Sujet3_Hotel.pdf` conservé intact (non régénéré en binaire) ; la version Markdown actualisée précise la stack réelle.
5. **Rejeu complet Playwright E2E** non effectué après l'enrichissement `db/12` + `db/13` (les tests HTTP réels T1–T10 et RBAC ont été rejoués).
6. **Table `fusion_archive_reservation_validation`** conservée vide (archive historique).
7. **Table `hotel`** contient 1 seule ligne (1 établissement unique par conception).
8. **Matrice HTTP réelle des rôles** automatisée sur les endpoints sensibles et 10 rôles (incluant `operations`).
