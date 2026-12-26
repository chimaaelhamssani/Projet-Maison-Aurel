# MAISON AUREL — Dictionnaire complet des données et texte oral

Source : base PostgreSQL active `maison_aurel_propre_20261222_2245` (catalogue `information_schema`), lue le 25 décembre 2026.

## 1. Inventaire de la base active

| Objet | Nombre |
|---|---:|
| Tables ordinaires | 44 |
| Vues | 11 |
| Triggers utilisateur | 24 |
| Contraintes cataloguées | 517 |

### Vues (11)

- `v_ca_par_service`
- `v_ca_service`
- `v_etat_chambres`
- `v_facture_sejour`
- `v_fidelite_client`
- `v_mouvements_jour`
- `v_note_sejour`
- `v_occupation_mensuelle`
- `v_remboursements_en_attente`
- `v_reste_a_payer`
- `v_taux_occupation_mensuel`

### Triggers (24)

| Trigger | Table | Événements | Timing |
|---|---|---|---|
| `t_audit_chambre` | `chambre` | `UPDATE` | `AFTER` |
| `t_verifier_etat_chambre` | `chambre` | `UPDATE` | `BEFORE` |
| `t_audit_client_statut` | `client` | `UPDATE` | `AFTER` |
| `t_audit_client_option` | `client_option` | `UPDATE,INSERT` | `AFTER` |
| `t_audit_consommer` | `consommer` | `UPDATE,INSERT` | `AFTER` |
| `t_consommation` | `consommer` | `INSERT` | `BEFORE` |
| `t_verifier_transition_consommation` | `consommer` | `UPDATE` | `BEFORE` |
| `t_audit_paiement` | `paiement` | `UPDATE,INSERT` | `AFTER` |
| `t_confirmer_apres_acompte` | `paiement` | `INSERT` | `AFTER` |
| `t_valider_paiement` | `paiement` | `UPDATE,INSERT` | `BEFORE` |
| `t_audit_planning_shift` | `planning_shift` | `INSERT,UPDATE` | `AFTER` |
| `t_verifier_planning_shift` | `planning_shift` | `UPDATE,INSERT` | `BEFORE` |
| `t_audit_reclamation` | `reclamation` | `INSERT,UPDATE` | `AFTER` |
| `t_audit_reservation` | `reservation` | `UPDATE,INSERT` | `AFTER` |
| `t_remboursement_annulation_client` | `reservation` | `UPDATE` | `AFTER` |
| `t_remboursement_annulation_hotel` | `reservation` | `UPDATE` | `AFTER` |
| `t_reservation` | `reservation` | `UPDATE,INSERT` | `BEFORE` |
| `t_verifier_annulation_reservation` | `reservation` | `UPDATE,INSERT` | `BEFORE` |
| `t_verifier_transition_reservation` | `reservation` | `UPDATE,INSERT` | `BEFORE` |
| `t_audit_role_permission` | `role_permission` | `UPDATE,INSERT` | `AFTER` |
| `t_sejour` | `sejour` | `UPDATE,INSERT` | `AFTER` |
| `t_verifier_solde_checkout` | `sejour` | `UPDATE` | `BEFORE` |
| `t_audit_tarifer` | `tarifer` | `UPDATE,INSERT` | `AFTER` |
| `t_verifier_chevauchement_tarif` | `tarifer` | `INSERT,UPDATE` | `BEFORE` |

## 2. Dictionnaire complet — 44 tables

### Table `article_lavage`

- Clé primaire : `id_article`
- Clés étrangères : —

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_article` | integer | NOT NULL | — |
| `code` | character varying(40) | NOT NULL | — |
| `libelle` | character varying(120) | NOT NULL | — |
| `actif` | boolean | NOT NULL | `true` |

### Table `avis`

- Clé primaire : `id_avis`
- Clés étrangères : `num_sejour → sejour(num_sejour)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_avis` | integer | NOT NULL | `nextval('avis_id_avis_seq'::regclass)` |
| `num_sejour` | integer | NOT NULL | — |
| `note` | smallint | NOT NULL | — |
| `commentaire` | text | NULL | — |
| `date_avis` | date | NOT NULL | `CURRENT_DATE` |

### Table `carte_item`

- Clé primaire : `id_item`
- Clés étrangères : —

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_item` | integer | NOT NULL | — |
| `rubrique` | character varying(20) | NOT NULL | — |
| `libelle` | character varying(120) | NOT NULL | — |
| `description` | character varying(300) | NOT NULL | — |
| `prix` | numeric | NOT NULL | — |
| `ordre` | integer | NOT NULL | — |
| `actif` | boolean | NOT NULL | `true` |

### Table `categorie_chambre`

- Clé primaire : `id_categorie`
- Clés étrangères : `id_hotel → hotel(id_hotel)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_categorie` | integer | NOT NULL | `nextval('categorie_chambre_id_categorie_seq'::regclass)` |
| `id_hotel` | integer | NOT NULL | — |
| `libelle` | character varying(60) | NOT NULL | — |
| `description` | text | NOT NULL | — |
| `capacite` | smallint | NOT NULL | — |
| `superficie` | smallint | NOT NULL | — |
| `type_lit` | character varying(60) | NOT NULL | — |
| `prix_base` | numeric | NOT NULL | — |
| `image` | character varying(200) | NULL | — |
| `image_url` | character varying(300) | NULL | — |

### Table `chambre`

- Clé primaire : `num_chambre`
- Clés étrangères : `id_categorie → categorie_chambre(id_categorie)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `num_chambre` | integer | NOT NULL | — |
| `id_categorie` | integer | NOT NULL | — |
| `etage` | smallint | NOT NULL | — |
| `etat` | character varying(20) | NOT NULL | `'prete'::character varying` |
| `image_url` | character varying(300) | NULL | — |

### Table `client`

- Clé primaire : `id_client`
- Clés étrangères : `id_compte → compte(id_compte)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_client` | integer | NOT NULL | `nextval('client_id_client_seq'::regclass)` |
| `id_compte` | integer | NULL | — |
| `civilite` | character varying(5) | NULL | — |
| `nom` | character varying(60) | NOT NULL | — |
| `prenom` | character varying(60) | NOT NULL | — |
| `email` | character varying(120) | NOT NULL | — |
| `telephone` | character varying(20) | NOT NULL | — |
| `pays` | character varying(60) | NOT NULL | — |
| `num_piece_identite` | character varying(30) | NULL | — |
| `date_naissance` | date | NULL | — |
| `adresse` | character varying(200) | NULL | — |
| `statut_compte` | character varying(12) | NOT NULL | `'actif'::character varying` |

### Table `client_option`

- Clé primaire : `id_client_option`
- Clés étrangères : `id_categorie → categorie_chambre(id_categorie)`, `id_client → client(id_client)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_client_option` | bigint | NOT NULL | — |
| `id_client` | integer | NOT NULL | — |
| `code_option` | character varying(24) | NOT NULL | — |
| `id_categorie` | integer | NULL | — |
| `valeur_texte` | character varying(1000) | NULL | — |
| `valeur_booleenne` | boolean | NULL | — |
| `actif` | boolean | NOT NULL | `true` |
| `date_modification` | timestamp with time zone | NOT NULL | `now()` |

### Table `code_otp`

- Clé primaire : `id_code`
- Clés étrangères : `id_compte → compte(id_compte)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_code` | integer | NOT NULL | `nextval('code_otp_id_code_seq'::regclass)` |
| `id_compte` | integer | NOT NULL | — |
| `code_hache` | character varying(100) | NOT NULL | — |
| `usage_code` | character varying(20) | NOT NULL | — |
| `date_expiration` | timestamp without time zone | NOT NULL | — |
| `nb_tentatives` | smallint | NOT NULL | `0` |
| `utilise` | boolean | NOT NULL | `false` |

### Table `comprendre`

- Clé primaire : `id_forfait`, `id_service`
- Clés étrangères : `id_forfait → forfait(id_forfait)`, `id_service → service(id_service)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_forfait` | integer | NOT NULL | — |
| `id_service` | integer | NOT NULL | — |
| `quantite_incluse` | smallint | NOT NULL | — |

### Table `compte`

- Clé primaire : `id_compte`
- Clés étrangères : —

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_compte` | integer | NOT NULL | `nextval('compte_id_compte_seq'::regclass)` |
| `email` | character varying(120) | NOT NULL | — |
| `mot_de_passe` | character varying(100) | NOT NULL | — |
| `email_verifie` | boolean | NOT NULL | `false` |
| `statut` | character varying(12) | NOT NULL | `'actif'::character varying` |
| `date_creation` | timestamp without time zone | NOT NULL | `now()` |

### Table `consommer`

- Clé primaire : `num_sejour`, `id_service`, `date_heure`
- Clés étrangères : `id_article_lavage → article_lavage(id_article)`, `id_commande → demande_lavage(id_commande)`, `id_offre → offre(id_offre)`, `id_reservation_restaurant → reservation_restaurant(id_reservation_restaurant)`, `id_reservation_spa → reservation_spa(id_reservation_spa)`, `id_service → service(id_service)`, `num_sejour → sejour(num_sejour)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `num_sejour` | integer | NOT NULL | — |
| `id_service` | integer | NOT NULL | — |
| `date_heure` | timestamp without time zone | NOT NULL | `clock_timestamp()` |
| `quantite` | smallint | NOT NULL | — |
| `prix_applique` | numeric | NOT NULL | — |
| `statut` | character varying(10) | NOT NULL | `'demandee'::character varying` |
| `type_flux` | character varying(20) | NOT NULL | `'consommation'::character varying` |
| `id_commande` | uuid | NULL | — |
| `article` | character varying(120) | NULL | — |
| `express` | boolean | NOT NULL | `false` |
| `id_article_lavage` | integer | NULL | — |
| `id_offre` | integer | NULL | — |
| `id_reservation_spa` | integer | NULL | — |
| `id_reservation_restaurant` | integer | NULL | — |

### Table `demande_lavage`

- Clé primaire : `id_commande`
- Clés étrangères : `id_client → client(id_client)`, `id_offre → offre(id_offre)`, `num_sejour → sejour(num_sejour)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_commande` | uuid | NOT NULL | — |
| `num_sejour` | integer | NOT NULL | — |
| `id_client` | integer | NOT NULL | — |
| `date_collecte` | timestamp without time zone | NULL | — |
| `date_retour` | timestamp without time zone | NULL | — |
| `num_chambre` | integer | NULL | — |
| `instructions` | character varying(1500) | NULL | — |
| `express` | boolean | NOT NULL | `false` |
| `statut` | character varying(15) | NOT NULL | `'demandee'::character varying` |
| `total_pieces` | integer | NOT NULL | `0` |
| `total_prix` | numeric | NOT NULL | `0` |
| `date_demande` | timestamp without time zone | NOT NULL | `now()` |
| `date_modification` | timestamp without time zone | NOT NULL | `now()` |
| `id_offre` | integer | NULL | — |
| `montant_remise` | numeric | NOT NULL | `0` |

### Table `employe`

- Clé primaire : `id_employe`
- Clés étrangères : `id_compte → compte(id_compte)`, `id_hotel → hotel(id_hotel)`, `id_role → role(id_role)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_employe` | integer | NOT NULL | `nextval('employe_id_employe_seq'::regclass)` |
| `id_compte` | integer | NOT NULL | — |
| `id_role` | integer | NOT NULL | — |
| `id_hotel` | integer | NOT NULL | — |
| `nom` | character varying(60) | NOT NULL | — |
| `prenom` | character varying(60) | NOT NULL | — |
| `telephone` | character varying(20) | NULL | — |
| `date_embauche` | date | NOT NULL | — |

### Table `employe_compte`

- Clé primaire : `id_employe`, `id_compte`
- Clés étrangères : `id_compte → compte(id_compte)`, `id_employe → employe(id_employe)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_employe` | integer | NOT NULL | — |
| `id_compte` | integer | NOT NULL | — |
| `principal` | boolean | NOT NULL | `false` |

### Table `equipement`

- Clé primaire : `id_equipement`
- Clés étrangères : —

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_equipement` | integer | NOT NULL | `nextval('equipement_id_equipement_seq'::regclass)` |
| `libelle` | character varying(60) | NOT NULL | — |
| `type_equipement` | character varying(30) | NOT NULL | — |

### Table `equiper`

- Clé primaire : `id_categorie`, `id_equipement`
- Clés étrangères : `id_categorie → categorie_chambre(id_categorie)`, `id_equipement → equipement(id_equipement)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_categorie` | integer | NOT NULL | — |
| `id_equipement` | integer | NOT NULL | — |
| `quantite` | smallint | NOT NULL | `1` |

### Table `evenement`

- Clé primaire : `id_evenement`
- Clés étrangères : `id_hotel → hotel(id_hotel)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_evenement` | integer | NOT NULL | — |
| `titre` | character varying(120) | NOT NULL | — |
| `date_evenement` | date | NOT NULL | — |
| `description` | text | NOT NULL | — |
| `image_url` | character varying(500) | NOT NULL | — |
| `image_alt` | character varying(200) | NOT NULL | — |
| `publie` | boolean | NOT NULL | `false` |
| `id_hotel` | integer | NOT NULL | — |
| `date_debut` | date | NOT NULL | — |
| `date_fin` | date | NULL | — |
| `capacite` | integer | NULL | — |
| `actif` | boolean | NOT NULL | `true` |

### Table `facture`

- Clé primaire : `num_facture`
- Clés étrangères : `num_sejour → sejour(num_sejour)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `num_facture` | integer | NOT NULL | `nextval('facture_num_facture_seq'::regclass)` |
| `num_sejour` | integer | NOT NULL | — |
| `date_emission` | timestamp without time zone | NOT NULL | `now()` |
| `montant_nuitees` | numeric | NOT NULL | — |
| `montant_services` | numeric | NOT NULL | — |
| `montant_tva` | numeric | NOT NULL | — |
| `montant_taxe_sejour` | numeric | NOT NULL | — |
| `total_ttc` | numeric | NOT NULL | — |

### Table `faq`

- Clé primaire : `id_faq`
- Clés étrangères : —

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_faq` | integer | NOT NULL | — |
| `question` | character varying(300) | NOT NULL | — |
| `reponse` | text | NOT NULL | — |
| `ordre` | smallint | NOT NULL | `0` |
| `actif` | boolean | NOT NULL | `true` |
| `categorie` | character varying(60) | NULL | `'general'::character varying` |
| `ordre_affichage` | integer | NOT NULL | `0` |

### Table `forfait`

- Clé primaire : `id_forfait`
- Clés étrangères : `id_hotel → hotel(id_hotel)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_forfait` | integer | NOT NULL | `nextval('forfait_id_forfait_seq'::regclass)` |
| `id_hotel` | integer | NOT NULL | — |
| `libelle` | character varying(80) | NOT NULL | — |
| `description` | text | NOT NULL | — |
| `prix` | numeric | NOT NULL | — |
| `image_url` | character varying(300) | NULL | — |

### Table `fusion_archive_reservation_validation`

- Clé primaire : `id_archive`
- Clés étrangères : `target_reservation_id → reservation(num_reservation)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_archive` | bigint | NOT NULL | — |
| `source_database` | text | NOT NULL | — |
| `source_reservation_id` | integer | NOT NULL | — |
| `target_reservation_id` | integer | NOT NULL | — |
| `source_client_email` | text | NOT NULL | — |
| `reason` | text | NOT NULL | — |
| `snapshot` | jsonb | NOT NULL | — |
| `archived_at` | timestamp with time zone | NOT NULL | `now()` |

### Table `hero_clip`

- Clé primaire : `id_hero_clip`
- Clés étrangères : —

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_hero_clip` | integer | NOT NULL | — |
| `ordre` | integer | NOT NULL | — |
| `titre` | character varying(80) | NOT NULL | — |
| `video_url` | character varying(300) | NOT NULL | — |
| `poster_url` | character varying(300) | NULL | — |
| `lien` | character varying(200) | NULL | — |
| `duree_s` | integer | NOT NULL | `0` |
| `actif` | boolean | NOT NULL | `true` |
| `created_at` | timestamp with time zone | NOT NULL | `now()` |

### Table `hotel`

- Clé primaire : `id_hotel`
- Clés étrangères : —

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_hotel` | integer | NOT NULL | `nextval('hotel_id_hotel_seq'::regclass)` |
| `nom` | character varying(100) | NOT NULL | — |
| `adresse` | character varying(200) | NOT NULL | — |
| `ville` | character varying(60) | NOT NULL | — |
| `telephone` | character varying(20) | NOT NULL | — |
| `email` | character varying(120) | NOT NULL | — |
| `taxe_sejour` | numeric | NOT NULL | — |
| `taux_tva` | numeric | NOT NULL | — |
| `taux_acompte` | numeric | NOT NULL | `30` |
| `delai_annulation_heures` | integer | NOT NULL | `48` |
| `delai_remboursement_hotel_jours` | integer | NOT NULL | `4` |
| `points_par_euro` | numeric | NOT NULL | `2` |
| `seuil_fidelite_argent` | integer | NOT NULL | `1000` |
| `seuil_fidelite_or` | integer | NOT NULL | `3000` |
| `avantages_fidelite` | jsonb | NOT NULL | `'{}'::jsonb` |
| `adresse_source` | character varying(300) | NULL | — |
| `telephone_source` | character varying(50) | NULL | — |
| `email_source` | character varying(120) | NULL | — |
| `horaires` | text | NULL | — |
| `devise` | character varying(10) | NOT NULL | `'EUR'::character varying` |
| `heure_arrivee` | time without time zone | NOT NULL | `'15:00:00'::time without time zone` |
| `heure_depart` | time without time zone | NOT NULL | `'12:00:00'::time without time zone` |
| `instagram_url` | character varying(300) | NULL | — |
| `facebook_url` | character varying(300) | NULL | — |
| `linkedin_url` | character varying(300) | NULL | — |
| `hero_video_url` | character varying(300) | NULL | — |
| `hero_poster_url` | character varying(300) | NULL | — |
| `hero_audio_url` | character varying(300) | NULL | — |

### Table `images_used`

- Clé primaire : `id`
- Clés étrangères : —

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id` | bigint | NOT NULL | — |
| `image_id` | character varying(100) | NOT NULL | — |
| `source_url` | character varying(500) | NOT NULL | — |
| `section` | character varying(100) | NOT NULL | — |
| `used_at` | timestamp without time zone | NOT NULL | `now()` |

### Table `journal_audit`

- Clé primaire : `id_audit`
- Clés étrangères : `id_compte → compte(id_compte)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_audit` | bigint | NOT NULL | — |
| `date_action` | timestamp with time zone | NOT NULL | `clock_timestamp()` |
| `id_compte` | integer | NULL | — |
| `utilisateur_base` | character varying(80) | NOT NULL | `CURRENT_USER` |
| `action` | character varying(80) | NOT NULL | — |
| `entite` | character varying(40) | NOT NULL | — |
| `id_entite` | character varying(120) | NOT NULL | — |
| `details` | jsonb | NOT NULL | `'{}'::jsonb` |

### Table `notification_client`

- Clé primaire : `id_notification`
- Clés étrangères : `id_client → client(id_client)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_notification` | bigint | NOT NULL | — |
| `id_client` | integer | NOT NULL | — |
| `type_notification` | character varying(32) | NOT NULL | — |
| `titre` | character varying(160) | NOT NULL | — |
| `message` | character varying(1500) | NOT NULL | — |
| `lien` | character varying(255) | NULL | — |
| `source_type` | character varying(32) | NULL | — |
| `source_id` | character varying(64) | NULL | — |
| `date_creation` | timestamp without time zone | NOT NULL | `now()` |
| `date_lecture` | timestamp without time zone | NULL | — |

### Table `offre`

- Clé primaire : `id_offre`
- Clés étrangères : `id_hotel → hotel(id_hotel)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_offre` | integer | NOT NULL | `nextval('offre_id_offre_seq'::regclass)` |
| `id_hotel` | integer | NOT NULL | — |
| `code_offre` | character varying(20) | NOT NULL | — |
| `titre` | character varying(100) | NOT NULL | — |
| `description` | text | NOT NULL | — |
| `taux_remise` | numeric | NOT NULL | `0` |
| `date_debut` | date | NOT NULL | — |
| `date_fin` | date | NOT NULL | — |
| `image` | character varying(200) | NULL | — |
| `nuits_minimum` | smallint | NOT NULL | `1` |
| `points_requis` | integer | NOT NULL | `0` |
| `image_url` | character varying(300) | NULL | — |
| `type_offre` | character varying(20) | NOT NULL | `'chambre'::character varying` |

### Table `otp_request`

- Clé primaire : `id_otp_request`
- Clés étrangères : —

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_otp_request` | bigint | NOT NULL | `nextval('otp_request_id_otp_request_seq'::regclass)` |
| `email` | character varying(120) | NOT NULL | — |
| `usage_code` | character varying(20) | NOT NULL | — |
| `requested_at` | timestamp with time zone | NOT NULL | `now()` |

### Table `paiement`

- Clé primaire : `id_paiement`
- Clés étrangères : `id_employe → employe(id_employe)`, `id_paiement_origine → paiement(id_paiement)`, `num_reservation → reservation(num_reservation)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_paiement` | integer | NOT NULL | `nextval('paiement_id_paiement_seq'::regclass)` |
| `num_reservation` | integer | NOT NULL | — |
| `id_employe` | integer | NULL | — |
| `date_paiement` | timestamp without time zone | NOT NULL | `now()` |
| `montant` | numeric | NOT NULL | — |
| `type_paiement` | character varying(16) | NOT NULL | — |
| `mode_paiement` | character varying(20) | NOT NULL | — |
| `id_paiement_origine` | integer | NULL | — |
| `statut_remboursement` | character varying(16) | NOT NULL | `'non_applicable'::character varying` |
| `date_limite_remboursement` | timestamp with time zone | NULL | — |
| `date_remboursement` | timestamp with time zone | NULL | — |
| `statut_transaction` | character varying(24) | NULL | — |
| `reference_transaction` | character varying(64) | NULL | — |
| `marque_carte` | character varying(24) | NULL | — |
| `quatre_derniers` | character varying(4) | NULL | — |

### Table `planning_shift`

- Clé primaire : `id_shift`
- Clés étrangères : `id_employe → employe(id_employe)`, `id_employe_remplacant → employe(id_employe)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_shift` | bigint | NOT NULL | — |
| `id_employe` | integer | NOT NULL | — |
| `jour` | date | NOT NULL | — |
| `heure_debut` | time without time zone | NOT NULL | — |
| `heure_fin` | time without time zone | NOT NULL | — |
| `poste` | character varying(80) | NOT NULL | — |
| `statut` | character varying(12) | NOT NULL | `'planifie'::character varying` |
| `absence` | boolean | NOT NULL | `false` |
| `motif_absence` | character varying(300) | NULL | — |
| `id_employe_remplacant` | integer | NULL | — |
| `date_creation` | timestamp with time zone | NOT NULL | `now()` |

### Table `reclamation`

- Clé primaire : `id_reclamation`
- Clés étrangères : `id_client → client(id_client)`, `id_employe → employe(id_employe)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_reclamation` | integer | NOT NULL | `nextval('reclamation_id_reclamation_seq'::regclass)` |
| `id_client` | integer | NULL | — |
| `id_employe` | integer | NULL | — |
| `type_concerne` | character varying(20) | NOT NULL | — |
| `message` | character varying(1500) | NOT NULL | — |
| `date_reclamation` | timestamp without time zone | NOT NULL | `now()` |
| `statut` | character varying(10) | NOT NULL | `'ouverte'::character varying` |
| `type_interaction` | character varying(15) | NOT NULL | `'reclamation'::character varying` |
| `nom_contact` | character varying(120) | NULL | — |
| `email_contact` | character varying(120) | NULL | — |
| `consentement` | boolean | NULL | — |

### Table `reservation`

- Clé primaire : `num_reservation`
- Clés étrangères : `id_categorie → categorie_chambre(id_categorie)`, `id_client → client(id_client)`, `id_employe → employe(id_employe)`, `id_forfait → forfait(id_forfait)`, `id_offre → offre(id_offre)`, `num_chambre → chambre(num_chambre)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `num_reservation` | integer | NOT NULL | `nextval('reservation_num_reservation_seq'::regclass)` |
| `id_client` | integer | NOT NULL | — |
| `id_categorie` | integer | NOT NULL | — |
| `num_chambre` | integer | NULL | — |
| `id_forfait` | integer | NULL | — |
| `id_employe` | integer | NULL | — |
| `date_reservation` | timestamp without time zone | NOT NULL | `now()` |
| `date_arrivee` | date | NOT NULL | — |
| `date_depart` | date | NOT NULL | — |
| `nb_adultes` | smallint | NOT NULL | — |
| `nb_enfants` | smallint | NOT NULL | `0` |
| `statut` | character varying(12) | NOT NULL | `'en_attente'::character varying` |
| `montant_prevu` | numeric | NOT NULL | `0` |
| `remarques` | text | NULL | — |
| `id_offre` | integer | NULL | — |
| `montant_remise` | numeric | NOT NULL | `0` |
| `annule_par` | character varying(12) | NULL | — |
| `motif_annulation` | text | NULL | — |
| `date_annulation` | timestamp with time zone | NULL | — |
| `nb_chambres` | smallint | NOT NULL | `1` |

### Table `reservation_restaurant`

- Clé primaire : `id_reservation_restaurant`
- Clés étrangères : `id_client → client(id_client)`, `id_offre → offre(id_offre)`, `id_service_precommande → service(id_service)`, `num_sejour → sejour(num_sejour)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_reservation_restaurant` | integer | NOT NULL | — |
| `id_client` | integer | NOT NULL | — |
| `num_sejour` | integer | NULL | — |
| `lieu` | character varying(20) | NOT NULL | — |
| `date_reservation` | date | NOT NULL | — |
| `heure_reservation` | time without time zone | NOT NULL | — |
| `nb_personnes` | smallint | NOT NULL | — |
| `allergies` | character varying(600) | NULL | — |
| `remarques` | character varying(1500) | NULL | — |
| `statut` | character varying(15) | NOT NULL | `'demandee'::character varying` |
| `total_precommande` | numeric | NOT NULL | `0` |
| `date_creation` | timestamp without time zone | NOT NULL | `now()` |
| `date_modification` | timestamp without time zone | NOT NULL | `now()` |
| `id_offre` | integer | NULL | — |
| `id_service_precommande` | integer | NULL | — |
| `quantite_precommande` | smallint | NOT NULL | `0` |
| `montant_brut` | numeric | NOT NULL | `0` |
| `montant_remise` | numeric | NOT NULL | `0` |

### Table `reservation_restaurant_article`

- Clé primaire : `id_reservation_restaurant_article`
- Clés étrangères : `id_carte_item → carte_item(id_item)`, `id_reservation_restaurant → reservation_restaurant(id_reservation_restaurant)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_reservation_restaurant_article` | integer | NOT NULL | — |
| `id_reservation_restaurant` | integer | NOT NULL | — |
| `id_carte_item` | integer | NOT NULL | — |
| `quantite` | smallint | NOT NULL | — |
| `prix_applique` | numeric | NOT NULL | — |
| `total` | numeric | NOT NULL | — |
| `actif` | boolean | NOT NULL | `true` |

### Table `reservation_spa`

- Clé primaire : `id_reservation_spa`
- Clés étrangères : `id_client → client(id_client)`, `id_offre → offre(id_offre)`, `id_service → service(id_service)`, `num_sejour → sejour(num_sejour)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_reservation_spa` | integer | NOT NULL | — |
| `id_client` | integer | NOT NULL | — |
| `num_sejour` | integer | NULL | — |
| `id_service` | integer | NOT NULL | — |
| `date_heure` | timestamp without time zone | NOT NULL | — |
| `nb_personnes` | smallint | NOT NULL | — |
| `statut` | character varying(15) | NOT NULL | `'demandee'::character varying` |
| `date_creation` | timestamp without time zone | NOT NULL | `now()` |
| `date_modification` | timestamp without time zone | NOT NULL | `now()` |
| `id_offre` | integer | NULL | — |
| `montant_brut` | numeric | NOT NULL | `0` |
| `montant_remise` | numeric | NOT NULL | `0` |

### Table `restaurant_parametre`

- Clé primaire : `lieu`
- Clés étrangères : —

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `lieu` | character varying(20) | NOT NULL | — |
| `heure_ouverture` | time without time zone | NOT NULL | — |
| `heure_fermeture` | time without time zone | NOT NULL | — |
| `capacite` | integer | NOT NULL | — |
| `duree_minutes` | integer | NOT NULL | — |
| `actif` | boolean | NOT NULL | `true` |

### Table `role`

- Clé primaire : `id_role`
- Clés étrangères : —

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_role` | integer | NOT NULL | `nextval('role_id_role_seq'::regclass)` |
| `code_role` | character varying(20) | NOT NULL | — |
| `libelle` | character varying(60) | NOT NULL | — |
| `departement` | character varying(40) | NOT NULL | — |

### Table `role_permission`

- Clé primaire : `id_role`, `code_permission`
- Clés étrangères : `id_role → role(id_role)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_role` | integer | NOT NULL | — |
| `code_permission` | character varying(40) | NOT NULL | — |
| `actif` | boolean | NOT NULL | `true` |

### Table `saison`

- Clé primaire : `id_saison`
- Clés étrangères : —

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_saison` | integer | NOT NULL | `nextval('saison_id_saison_seq'::regclass)` |
| `libelle` | character varying(60) | NOT NULL | — |
| `date_debut` | date | NOT NULL | — |
| `date_fin` | date | NOT NULL | — |

### Table `sejour`

- Clé primaire : `num_sejour`
- Clés étrangères : `id_employe_arrivee → employe(id_employe)`, `id_employe_depart → employe(id_employe)`, `num_reservation → reservation(num_reservation)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `num_sejour` | integer | NOT NULL | `nextval('sejour_num_sejour_seq'::regclass)` |
| `num_reservation` | integer | NOT NULL | — |
| `id_employe_arrivee` | integer | NOT NULL | — |
| `id_employe_depart` | integer | NULL | — |
| `date_checkin` | timestamp without time zone | NOT NULL | `now()` |
| `date_checkout` | timestamp without time zone | NULL | — |

### Table `service`

- Clé primaire : `id_service`
- Clés étrangères : `id_hotel → hotel(id_hotel)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_service` | integer | NOT NULL | `nextval('service_id_service_seq'::regclass)` |
| `id_hotel` | integer | NOT NULL | — |
| `libelle` | character varying(80) | NOT NULL | — |
| `type_service` | character varying(20) | NOT NULL | — |
| `prix_unitaire` | numeric | NOT NULL | — |
| `disponible` | boolean | NOT NULL | `true` |
| `image_url` | character varying(300) | NULL | — |
| `description` | text | NULL | — |

### Table `spa_parametre`

- Clé primaire : `id_service`
- Clés étrangères : `id_service → service(id_service)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_service` | integer | NOT NULL | — |
| `duree_minutes` | smallint | NOT NULL | — |
| `heure_ouverture` | time without time zone | NOT NULL | — |
| `heure_fermeture` | time without time zone | NOT NULL | — |
| `capacite` | smallint | NOT NULL | — |
| `est_exemple` | boolean | NOT NULL | `true` |
| `conditions` | character varying(600) | NULL | — |
| `description` | text | NULL | — |
| `categorie` | character varying(60) | NULL | — |

### Table `tarif_lavage`

- Clé primaire : `id_article`, `id_service`
- Clés étrangères : `id_article → article_lavage(id_article)`, `id_service → service(id_service)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_article` | integer | NOT NULL | — |
| `id_service` | integer | NOT NULL | — |
| `prix` | numeric | NOT NULL | — |
| `express_supplement` | numeric | NOT NULL | `0` |

### Table `tarifer`

- Clé primaire : `id_categorie`, `id_saison`
- Clés étrangères : `id_categorie → categorie_chambre(id_categorie)`, `id_saison → saison(id_saison)`

| Colonne | Type PostgreSQL | Null | Défaut |
|---|---|---|---|
| `id_categorie` | integer | NOT NULL | — |
| `id_saison` | integer | NOT NULL | — |
| `prix_nuit` | numeric | NOT NULL | — |

## 3. Texte oral court pour chaque diapositive

### Diapositive 1 — Titre

Bonjour, nous présentons MAISON AUREL, une application de gestion hôtelière réalisée dans le cadre du Sujet 3, module Merise et Bases de Données.

### Diapositive 2 — Introduction : contexte

Le projet suit une maison parisienne de bout en bout : catalogue des chambres, réservation, arrivée, prestations, départ et facture. L'interface est en HTML, CSS et JavaScript, l'API en Java 21 Spring Boot, et les données sont dans PostgreSQL.

### Diapositive 3 — Problématique

Les difficultés métier sont les doubles réservations, le suivi des séjours et des services, la facturation et les paiements. Le paiement carte est simulé, il n'y a pas de banque réelle connectée.

### Diapositive 4 — Objectifs et technologies

Les objectifs sont des disponibilités fiables, un séjour cohérent, une facturation traçable et deux interfaces : client et employé. Nous utilisons Java 21, Spring Boot 3.4.1, PostgreSQL 19 avec btree_gist et pgcrypto.

### Diapositive 5 — Règles de gestion

Les six règles imposent une chambre rattachée à une catégorie, des dates et une capacité valides, l'interdiction de chevauchement sur une même chambre, un séjour unique par réservation, des consommations positives à prix figé et un solde réglé avant le check-out.

### Diapositive 6 — Dictionnaire des données

Cette diapositive résume les huit tables principales : client, catégorie, chambre, réservation, séjour, consommation, paiement et facture. Le dictionnaire complet des 44 tables est fourni dans le document séparé.

### Diapositive 7 — MCD

Le MCD distingue la catégorie commerciale de la chambre physique. Une réservation concerne une catégorie et peut recevoir une chambre au check-in ; elle devient un séjour, qui porte les consommations, les paiements et la facture.

### Diapositive 8 — MLD

Le MLD transforme les entités en relations avec clés primaires et étrangères. On voit la chaîne réservation vers séjour, puis consommer et facture, ainsi que les tables de tarification et de paiement.

### Diapositive 9 — MPD

Le MPD reprend les tables PostgreSQL réelles avec leurs types, clés, contraintes CHECK, UNIQUE et les deux contraintes d'exclusion GiST.

### Diapositive 10 — Bilan des contraintes

La base active contient 44 tables, 11 vues, 24 triggers et 517 contraintes : 44 clés primaires, 66 clés étrangères, 92 CHECK, 288 NOT NULL, 25 UNIQUE et 2 exclusions.

### Diapositive 11 — MCT

Le MCT simplifié présente six traitements : recherche de disponibilité, réservation, check-in, prestations, paiement et check-out avec génération de la facture.

### Diapositive 12 — Cycle de vie d'une réservation

Une réservation passe par en_attente, confirmee, en_cours puis terminee, ou bien annulee. La base active contient 44 réservations en attente, 5 confirmées, 1 en cours, 10 terminées et 6 annulées.

### Diapositive 13 — Vues SQL

Onze vues fournissent les calculs utiles : reste à payer, facture par séjour, état des chambres, occupation mensuelle, chiffre d'affaires par service et fidélité client. Par exemple, v_occupation_mensuelle donne 8 nuitées vendues sur 899 en juillet 2026.

### Diapositive 14 — Triggers

Les triggers appliquent les règles dans PostgreSQL, même en écriture directe. Exemple réel de refus : une insertion sur la chambre 303 aux dates déjà occupées est rejetée par trg_controle_reservation avec le message indiquant que la chambre n'est pas prête ou appartient à une autre catégorie.

### Diapositive 15 — Client : accueil et chambres

Voici l'accueil avec le moteur de recherche, puis le catalogue des chambres alimenté par l'API et la base.

### Diapositive 16 — Client : réservation et offres

La réservation affiche les chambres disponibles pour les dates choisies, ici du 10 au 12 avril 2028. La page offres présente les offres publiées par l'hôtel.

### Diapositive 17 — Client : restaurant et spa

Les pages restaurant et spa présentent les prestations et cartes issues de la base.

### Diapositive 18 — Client : blanchisserie et espace

La blanchisserie permet de demander un service lié au séjour. L'espace client affiche les points de fidélité et la prochaine réservation.

### Diapositive 19 — Employé : réception et check-in

Côté réception, l'employé voit les réservations et peut annuler, faire le check-in ou le check-out. Le check-in attribue une chambre de la catégorie réservée.

### Diapositive 20 — Employé : séjours et services

L'écran séjours suit les nuitées, les services, la taxe et le déjà-payé. L'écran demandes de service centralise les prestations, le spa et le restaurant.

### Diapositive 21 — Employé : factures et tableau de bord

La facturation affiche les factures TTC et les paiements. Le tableau de bord présente l'occupation, l'ADR, le RevPAR et le chiffre d'affaires par service.

### Diapositive 22 — Conclusion

La chaîne réservation, séjour, services, paiement et facture est modélisée et implémentée. Les limites sont l'accès protégé selon les rôles et la simulation des paiements. Notre démonstration suit recherche, réservation, check-in, prestation, check-out puis facture.

### Diapositive 23 — Merci

Merci de votre attention. Nous sommes prêts pour les questions.

