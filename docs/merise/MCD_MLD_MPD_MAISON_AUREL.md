# MCD, MLD et MPD — MAISON AUREL (PostgreSQL 19)

**Architecture effective :** Spring Boot 3.4.1 (Java 17/21) + **PostgreSQL 19** + HTML/CSS/JS (`application/public/`).

> Ce document aligne la modélisation Merise sur le schéma PostgreSQL réellement déployé,
> comprenant **32 tables du schéma cible**, **34 tables dans la copie de travail**,
> **11 vues métier** et **23 triggers**. Les tables `hero_clip` et `images_used`
> sont des extensions de la copie de travail.

## 1. Entités principales et cardinalités (MCD)

```mermaid
erDiagram
  HOTEL ||--o{ CATEGORIE_CHAMBRE : propose
  HOTEL ||--o{ SERVICE : offre
  HOTEL ||--o{ OFFRE : publie
  HOTEL ||--o{ FORFAIT : propose
  HOTEL ||--o{ EMPLOYE : emploie

  CATEGORIE_CHAMBRE ||--o{ CHAMBRE : contient
  CATEGORIE_CHAMBRE }o--o{ EQUIPEMENT : "equiper (quantite)"
  CATEGORIE_CHAMBRE }o--o{ SAISON : "tarifer (prix_nuit)"

  COMPTE ||--o| CLIENT : authentifie
  COMPTE }o--o{ EMPLOYE : employe_compte
  ROLE ||--o{ EMPLOYE : attribue
  ROLE ||--o{ ROLE_PERMISSION : autorise
  EMPLOYE ||--o{ PLANNING_SHIFT : planifie

  CLIENT ||--o{ CLIENT_OPTION : configure
  CLIENT ||--o{ RESERVATION : effectue
  CLIENT ||--o{ RECLAMATION : soumet

  CATEGORIE_CHAMBRE ||--o{ RESERVATION : concerne
  CHAMBRE ||--o{ RESERVATION : affecte
  OFFRE ||--o{ RESERVATION : applique
  FORFAIT ||--o{ RESERVATION : inclut
  FORFAIT }o--o{ SERVICE : comprendre

  RESERVATION ||--o| SEJOUR : genere
  RESERVATION ||--o{ PAIEMENT : regle
  SEJOUR ||--o| FACTURE : produit
  SEJOUR ||--o| AVIS : evalue
  SEJOUR ||--o{ CONSOMMER : consomme
  SERVICE ||--o{ CONSOMMER : facture

  COMPTE ||--o{ CODE_OTP : verifie
  COMPTE ||--o{ JOURNAL_AUDIT : trace

  HOTEL ||--o{ EVENEMENT : organise
  EMPLOYE ||--o{ RECLAMATION : traite
  EMPLOYE ||--o{ PAIEMENT : enregistre
  EMPLOYE ||--o{ RESERVATION : gere

  FAQ { integer id_faq }
  OTP_REQUEST { bigint id_otp_request }
  FUSION_ARCHIVE_RESERVATION_VALIDATION { bigint id_archive }
  HERO_CLIP { integer id_hero_clip }
```

## 2. Correspondance avec le MLD de référence (PDF Sujet 3)

| Entité du cahier initial | Table PostgreSQL réelle | Observation |
|---|---|---|
| `parametre` | Colonnes de `hotel` | Table orpheline `parametre` supprimée par `db/08_remove_orphan_parametre.sql` |
| `departement` | `role.departement` | Attribut texte sur `role` |
| `permission` | `role_permission.code_permission` | Contrainte CHECK sur les 13 permissions RBAC |
| `client_preference`, `favori`, `type_preference` | `client_option` | Table unifiée avec CHECK strict par `code_option` |
| `categorie_equipement` | `equiper` | Association porteuse (`quantite`) |
| `tarif_saisonnier` | `saison` + `tarifer` | Périodes exclues par contrainte GiST `saison_daterange_excl` |
| `consommation`, `commande_blanchisserie`, `ligne_blanchisserie`, `demande_service` | `consommer` | Association porteuse `sejour × service` unifiée par `type_flux` et `id_commande` UUID |
| `remarque`, `message_contact` | `reclamation` | Unifiée par `type_interaction` (`reclamation`, `remarque`, `contact`, `newsletter`) |
| `otp_code` | `code_otp` + `otp_request` | Quota 3 demandes / 10 min persistant en base |

Le MLD relationnel complet est dans
[`MLD_complet.md`](./MLD_complet.md).

## 3. MPD et règles SGBD (PostgreSQL 19)

- **Extensions :** `btree_gist` (exclusions de plages de dates), `pgcrypto` (hachage BCrypt / SHA-256).
- **Contraintes d'exclusion :**
  - `saison_daterange_excl` : aucune saison ne peut se chevaucher.
  - `reservation_num_chambre_active_daterange_excl` : une même chambre physique ne peut jamais accueillir deux réservations actives sur des dates qui se chevauchent.
- **Triggers métier clés (extraits des 23 triggers actifs) :**
  - `trg_controle_reservation` : capacité, disponibilité nuit par nuit, tarif saisonnier, remise offre, forfait.
  - `aurel_verifier_transition_reservation` : machine à états stricte (`en_attente` → `confirmee`/`annulee`, etc.).
  - `aurel_valider_paiement` : refuse tout paiement hors remboursement sur réservation annulée, vérifie l'acompte exact (`taux_acompte`) et le délai de remboursement (`delai_annulation_heures`).
  - `aurel_confirmer_apres_acompte` : confirme automatiquement la réservation après encaissement de l'acompte.
  - `trg_sejour` & `aurel_verifier_solde_checkout` : check-in réservé aux réservations confirmées, check-out refusé si solde > 0.
  - `trg_consommation` & `aurel_verifier_transition_consommation` : prix figé à l'achat, séjour actif requis, blanchisserie express ×1,5.
  - `t_audit_*` : journalisation automatique dans `journal_audit`.
