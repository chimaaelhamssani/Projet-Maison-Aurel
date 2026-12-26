# Rapport de structure et d’intégrité PostgreSQL

Rapport généré le **2026-12-25** depuis la base interrogée en lecture seule. Schéma applicatif inspecté : `public`. Les exports SQL sont séparés de ce rapport et peuvent contenir des données sensibles; ne pas les publier.

## 1. Base et inventaire

- Base : `maison_aurel_propre_20261222_2245`
- PostgreSQL : **19.0** (PostgreSQL 19.0 on x86_64-windows, compiled by msvc-19.44.35230, 64-bit)
- Tables : **44**
- Vues : **11**
- Vues matérialisées : **0**
- Séquences : **33**
- Index : **97**
- Fonctions : **268**
- Procédures : **0**
- Agrégats : **0**
- Fonctions fenêtre : **0**
- Triggers utilisateur : **24**

Les compteurs portent sur les objets du schéma `public`; les tables système PostgreSQL sont exclues. Les nombres de lignes sont exacts au moment des requêtes de génération.

### Séquences

| Séquence | Type | Départ | Pas | Min | Max | Cycle |
|---|---|---:|---:|---:|---:|:---:|
| `article_lavage_id_article_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `avis_id_avis_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `carte_item_id_item_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `categorie_chambre_id_categorie_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `client_id_client_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `client_option_id_client_option_seq` | bigint | 1 | 1 | 1 | 9223372036854775807 | non |
| `code_otp_id_code_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `compte_id_compte_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `employe_id_employe_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `equipement_id_equipement_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `evenement_id_evenement_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `facture_num_facture_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `faq_id_faq_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `forfait_id_forfait_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `fusion_archive_reservation_validation_id_archive_seq` | bigint | 1 | 1 | 1 | 9223372036854775807 | non |
| `hero_clip_id_hero_clip_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `hotel_id_hotel_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `images_used_id_seq` | bigint | 1 | 1 | 1 | 9223372036854775807 | non |
| `journal_audit_id_audit_seq` | bigint | 1 | 1 | 1 | 9223372036854775807 | non |
| `notification_client_id_notification_seq` | bigint | 1 | 1 | 1 | 9223372036854775807 | non |
| `offre_id_offre_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `otp_request_id_otp_request_seq` | bigint | 1 | 1 | 1 | 9223372036854775807 | non |
| `paiement_id_paiement_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `planning_shift_id_shift_seq` | bigint | 1 | 1 | 1 | 9223372036854775807 | non |
| `reclamation_id_reclamation_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `reservation_num_reservation_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `reservation_restaurant_articl_id_reservation_restaurant_art_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `reservation_restaurant_id_reservation_restaurant_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `reservation_spa_id_reservation_spa_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `role_id_role_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `saison_id_saison_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `sejour_num_sejour_seq` | integer | 1 | 1 | 1 | 2147483647 | non |
| `service_id_service_seq` | integer | 1 | 1 | 1 | 2147483647 | non |

## 2. Tables : rôle, lignes, colonnes, contraintes et index

Le rôle vient du commentaire PostgreSQL s’il existe; sinon il est décrit à partir du nom et du modèle connu. Les valeurs de données ne sont pas reportées.
### `article_lavage` — 6 lignes
**Rôle :** Articles de linge pris en charge.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_article` | `integer` | non | `IDENTITY always` |
| `code` | `character varying(40)` | non | — |
| `libelle` | `character varying(120)` | non | — |
| `actif` | `boolean` | non | `true` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `article_lavage_actif_not_null` | n | `actif` | `NOT NULL actif` | oui |
| `article_lavage_code_not_null` | n | `code` | `NOT NULL code` | oui |
| `article_lavage_id_article_not_null` | n | `id_article` | `NOT NULL id_article` | oui |
| `article_lavage_libelle_not_null` | n | `libelle` | `NOT NULL libelle` | oui |
| `article_lavage_pkey` | PK | `id_article` | `PRIMARY KEY (id_article)` | oui |
| `article_lavage_code_key` | UNIQUE | `code` | `UNIQUE (code)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `article_lavage_code_key` | oui | oui | `CREATE UNIQUE INDEX article_lavage_code_key ON public.article_lavage USING btree (code)` |
| `article_lavage_pkey` | oui | oui | `CREATE UNIQUE INDEX article_lavage_pkey ON public.article_lavage USING btree (id_article)` |

### `avis` — 3 lignes
**Rôle :** Évaluations et commentaires après séjour.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_avis` | `integer` | non | `nextval('avis_id_avis_seq'::regclass)` |
| `num_sejour` | `integer` | non | — |
| `note` | `smallint` | non | — |
| `commentaire` | `text` | oui | — |
| `date_avis` | `date` | non | `CURRENT_DATE` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `avis_note_check` | CHECK | `note` | `CHECK (note >= 1 AND note <= 5)` | oui |
| `avis_num_sejour_fkey` | FK | `num_sejour` | `FOREIGN KEY (num_sejour) REFERENCES sejour(num_sejour) → sejour(num_sejour) ; DELETE NO ACTION` | oui |
| `avis_date_avis_not_null` | n | `date_avis` | `NOT NULL date_avis` | oui |
| `avis_id_avis_not_null` | n | `id_avis` | `NOT NULL id_avis` | oui |
| `avis_note_not_null` | n | `note` | `NOT NULL note` | oui |
| `avis_num_sejour_not_null` | n | `num_sejour` | `NOT NULL num_sejour` | oui |
| `avis_pkey` | PK | `id_avis` | `PRIMARY KEY (id_avis)` | oui |
| `avis_num_sejour_key` | UNIQUE | `num_sejour` | `UNIQUE (num_sejour)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `avis_num_sejour_key` | oui | oui | `CREATE UNIQUE INDEX avis_num_sejour_key ON public.avis USING btree (num_sejour)` |
| `avis_pkey` | oui | oui | `CREATE UNIQUE INDEX avis_pkey ON public.avis USING btree (id_avis)` |

### `carte_item` — 20 lignes
**Rôle :** Articles et plats de la carte.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_item` | `integer` | non | `IDENTITY by default` |
| `rubrique` | `character varying(20)` | non | — |
| `libelle` | `character varying(120)` | non | — |
| `description` | `character varying(300)` | non | — |
| `prix` | `numeric(8,2)` | non | — |
| `ordre` | `integer` | non | — |
| `actif` | `boolean` | non | `true` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `carte_item_prix_check` | CHECK | `prix` | `CHECK (prix >= 0::numeric)` | oui |
| `carte_item_rubrique_check` | CHECK | `rubrique` | `CHECK (rubrique::text = ANY (ARRAY['restaurant'::character varying, 'bar'::character varying, 'patisserie'::character varying, 'spa'::character varying]::text[]))` | oui |
| `carte_item_actif_not_null` | n | `actif` | `NOT NULL actif` | oui |
| `carte_item_description_not_null` | n | `description` | `NOT NULL description` | oui |
| `carte_item_id_item_not_null` | n | `id_item` | `NOT NULL id_item` | oui |
| `carte_item_libelle_not_null` | n | `libelle` | `NOT NULL libelle` | oui |
| `carte_item_ordre_not_null` | n | `ordre` | `NOT NULL ordre` | oui |
| `carte_item_prix_not_null` | n | `prix` | `NOT NULL prix` | oui |
| `carte_item_rubrique_not_null` | n | `rubrique` | `NOT NULL rubrique` | oui |
| `carte_item_pkey` | PK | `id_item` | `PRIMARY KEY (id_item)` | oui |
| `carte_item_rubrique_libelle_key` | UNIQUE | `rubrique`, `libelle` | `UNIQUE (rubrique, libelle)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `carte_item_pkey` | oui | oui | `CREATE UNIQUE INDEX carte_item_pkey ON public.carte_item USING btree (id_item)` |
| `carte_item_rubrique_libelle_key` | oui | oui | `CREATE UNIQUE INDEX carte_item_rubrique_libelle_key ON public.carte_item USING btree (rubrique, libelle)` |

### `categorie_chambre` — 15 lignes
**Rôle :** Catégories et caractéristiques des chambres.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_categorie` | `integer` | non | `nextval('categorie_chambre_id_categorie_seq'::regclass)` |
| `id_hotel` | `integer` | non | — |
| `libelle` | `character varying(60)` | non | — |
| `description` | `text` | non | — |
| `capacite` | `smallint` | non | — |
| `superficie` | `smallint` | non | — |
| `type_lit` | `character varying(60)` | non | — |
| `prix_base` | `numeric(8,2)` | non | — |
| `image` | `character varying(200)` | oui | — |
| `image_url` | `character varying(300)` | oui | — |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `categorie_chambre_capacite_check` | CHECK | `capacite` | `CHECK (capacite >= 1 AND capacite <= 8)` | oui |
| `categorie_chambre_prix_base_check` | CHECK | `prix_base` | `CHECK (prix_base > 0::numeric)` | oui |
| `categorie_chambre_superficie_check` | CHECK | `superficie` | `CHECK (superficie > 0)` | oui |
| `categorie_chambre_id_hotel_fkey` | FK | `id_hotel` | `FOREIGN KEY (id_hotel) REFERENCES hotel(id_hotel) → hotel(id_hotel) ; DELETE NO ACTION` | oui |
| `categorie_chambre_capacite_not_null` | n | `capacite` | `NOT NULL capacite` | oui |
| `categorie_chambre_description_not_null` | n | `description` | `NOT NULL description` | oui |
| `categorie_chambre_id_categorie_not_null` | n | `id_categorie` | `NOT NULL id_categorie` | oui |
| `categorie_chambre_id_hotel_not_null` | n | `id_hotel` | `NOT NULL id_hotel` | oui |
| `categorie_chambre_libelle_not_null` | n | `libelle` | `NOT NULL libelle` | oui |
| `categorie_chambre_prix_base_not_null` | n | `prix_base` | `NOT NULL prix_base` | oui |
| `categorie_chambre_superficie_not_null` | n | `superficie` | `NOT NULL superficie` | oui |
| `categorie_chambre_type_lit_not_null` | n | `type_lit` | `NOT NULL type_lit` | oui |
| `categorie_chambre_pkey` | PK | `id_categorie` | `PRIMARY KEY (id_categorie)` | oui |
| `categorie_chambre_id_hotel_libelle_key` | UNIQUE | `id_hotel`, `libelle` | `UNIQUE (id_hotel, libelle)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `categorie_chambre_id_hotel_libelle_key` | oui | oui | `CREATE UNIQUE INDEX categorie_chambre_id_hotel_libelle_key ON public.categorie_chambre USING btree (id_hotel, libelle)` |
| `categorie_chambre_pkey` | oui | oui | `CREATE UNIQUE INDEX categorie_chambre_pkey ON public.categorie_chambre USING btree (id_categorie)` |

### `chambre` — 29 lignes
**Rôle :** Chambres physiques.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `num_chambre` | `integer` | non | — |
| `id_categorie` | `integer` | non | — |
| `etage` | `smallint` | non | — |
| `etat` | `character varying(20)` | non | `'prete'::character varying` |
| `image_url` | `character varying(300)` | oui | — |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `chambre_etage_check` | CHECK | `etage` | `CHECK (etage >= 0)` | oui |
| `chambre_etat_check` | CHECK | `etat` | `CHECK (etat::text = ANY (ARRAY['prete'::character varying::text, 'occupee'::character varying::text, 'sale'::character varying::text, 'propre'::character varying::text, 'inspectee'::character varying::text, 'hors_service'::character varying::text]))` | oui |
| `chambre_id_categorie_fkey` | FK | `id_categorie` | `FOREIGN KEY (id_categorie) REFERENCES categorie_chambre(id_categorie) → categorie_chambre(id_categorie) ; DELETE NO ACTION` | oui |
| `chambre_etage_not_null` | n | `etage` | `NOT NULL etage` | oui |
| `chambre_etat_not_null` | n | `etat` | `NOT NULL etat` | oui |
| `chambre_id_categorie_not_null` | n | `id_categorie` | `NOT NULL id_categorie` | oui |
| `chambre_num_chambre_not_null` | n | `num_chambre` | `NOT NULL num_chambre` | oui |
| `chambre_pkey` | PK | `num_chambre` | `PRIMARY KEY (num_chambre)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `chambre_pkey` | oui | oui | `CREATE UNIQUE INDEX chambre_pkey ON public.chambre USING btree (num_chambre)` |

### `client` — 52 lignes
**Rôle :** Identité et coordonnées des clients.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_client` | `integer` | non | `nextval('client_id_client_seq'::regclass)` |
| `id_compte` | `integer` | oui | — |
| `civilite` | `character varying(5)` | oui | — |
| `nom` | `character varying(60)` | non | — |
| `prenom` | `character varying(60)` | non | — |
| `email` | `character varying(120)` | non | — |
| `telephone` | `character varying(20)` | non | — |
| `pays` | `character varying(60)` | non | — |
| `num_piece_identite` | `character varying(30)` | oui | — |
| `date_naissance` | `date` | oui | — |
| `adresse` | `character varying(200)` | oui | — |
| `statut_compte` | `character varying(12)` | non | `'actif'::character varying` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `ck_client_statut_compte` | CHECK | `statut_compte` | `CHECK (statut_compte::text = ANY (ARRAY['actif'::character varying::text, 'supprime'::character varying::text]))` | oui |
| `client_civilite_check` | CHECK | `civilite` | `CHECK (civilite::text = ANY (ARRAY['M.'::character varying::text, 'Mme'::character varying::text]))` | oui |
| `client_id_compte_fkey` | FK | `id_compte` | `FOREIGN KEY (id_compte) REFERENCES compte(id_compte) → compte(id_compte) ; DELETE NO ACTION` | oui |
| `client_email_not_null` | n | `email` | `NOT NULL email` | oui |
| `client_id_client_not_null` | n | `id_client` | `NOT NULL id_client` | oui |
| `client_nom_not_null` | n | `nom` | `NOT NULL nom` | oui |
| `client_pays_not_null` | n | `pays` | `NOT NULL pays` | oui |
| `client_prenom_not_null` | n | `prenom` | `NOT NULL prenom` | oui |
| `client_statut_compte_not_null` | n | `statut_compte` | `NOT NULL statut_compte` | oui |
| `client_telephone_not_null` | n | `telephone` | `NOT NULL telephone` | oui |
| `client_pkey` | PK | `id_client` | `PRIMARY KEY (id_client)` | oui |
| `client_email_key` | UNIQUE | `email` | `UNIQUE (email)` | oui |
| `client_id_compte_key` | UNIQUE | `id_compte` | `UNIQUE (id_compte)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `client_email_key` | oui | oui | `CREATE UNIQUE INDEX client_email_key ON public.client USING btree (email)` |
| `client_id_compte_key` | oui | oui | `CREATE UNIQUE INDEX client_id_compte_key ON public.client USING btree (id_compte)` |
| `client_pkey` | oui | oui | `CREATE UNIQUE INDEX client_pkey ON public.client USING btree (id_client)` |

### `client_option` — 47 lignes
**Rôle :** Préférences et favoris des clients.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_client_option` | `bigint` | non | `IDENTITY by default` |
| `id_client` | `integer` | non | — |
| `code_option` | `character varying(24)` | non | — |
| `id_categorie` | `integer` | oui | — |
| `valeur_texte` | `character varying(1000)` | oui | — |
| `valeur_booleenne` | `boolean` | oui | — |
| `actif` | `boolean` | non | `true` |
| `date_modification` | `timestamp with time zone` | non | `now()` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `client_option_check` | CHECK | `code_option`, `id_categorie`, `valeur_texte`, `valeur_booleenne` | `CHECK (code_option::text = 'favori'::text AND id_categorie IS NOT NULL AND valeur_texte IS NULL AND valeur_booleenne IS NULL OR code_option::text = 'type_oreiller'::text AND id_categorie IS NULL AND valeur_texte IS NOT NULL AND (valeur_texte::text = ANY (ARRAY['Standard'::character varying::text, 'Ferme'::character varying::text, 'Mœlleux'::character varying::text])) AND valeur_booleenne IS NULL OR code_option::text = 'depart_tardif'::text AND id_categorie IS NULL AND valeur_texte IS NULL AND valeur_booleenne IS NOT NULL OR code_option::text = 'autre'::text AND id_categorie IS NULL AND valeur_texte IS NOT NULL AND valeur_booleenne IS NULL)` | oui |
| `client_option_id_categorie_fkey` | FK | `id_categorie` | `FOREIGN KEY (id_categorie) REFERENCES categorie_chambre(id_categorie) ON DELETE RESTRICT → categorie_chambre(id_categorie) ; DELETE RESTRICT` | oui |
| `client_option_id_client_fkey` | FK | `id_client` | `FOREIGN KEY (id_client) REFERENCES client(id_client) ON DELETE RESTRICT → client(id_client) ; DELETE RESTRICT` | oui |
| `client_option_actif_not_null` | n | `actif` | `NOT NULL actif` | oui |
| `client_option_code_option_not_null` | n | `code_option` | `NOT NULL code_option` | oui |
| `client_option_date_modification_not_null` | n | `date_modification` | `NOT NULL date_modification` | oui |
| `client_option_id_client_not_null` | n | `id_client` | `NOT NULL id_client` | oui |
| `client_option_id_client_option_not_null` | n | `id_client_option` | `NOT NULL id_client_option` | oui |
| `client_option_pkey` | PK | `id_client_option` | `PRIMARY KEY (id_client_option)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `client_option_pkey` | oui | oui | `CREATE UNIQUE INDEX client_option_pkey ON public.client_option USING btree (id_client_option)` |
| `idx_client_option_client` | non | oui | `CREATE INDEX idx_client_option_client ON public.client_option USING btree (id_client, code_option)` |
| `uq_client_option_favori` | oui | oui | `CREATE UNIQUE INDEX uq_client_option_favori ON public.client_option USING btree (id_client, id_categorie) WHERE (((code_option)::text = 'favori'::text) AND actif)` |
| `uq_client_option_preference` | oui | oui | `CREATE UNIQUE INDEX uq_client_option_preference ON public.client_option USING btree (id_client, code_option) WHERE (((code_option)::text <> 'favori'::text) AND actif)` |

### `code_otp` — 32 lignes
**Rôle :** Codes de vérification temporaires.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_code` | `integer` | non | `nextval('code_otp_id_code_seq'::regclass)` |
| `id_compte` | `integer` | non | — |
| `code_hache` | `character varying(100)` | non | — |
| `usage_code` | `character varying(20)` | non | — |
| `date_expiration` | `timestamp without time zone` | non | — |
| `nb_tentatives` | `smallint` | non | `0` |
| `utilise` | `boolean` | non | `false` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `code_otp_nb_tentatives_check` | CHECK | `nb_tentatives` | `CHECK (nb_tentatives >= 0 AND nb_tentatives <= 5)` | oui |
| `code_otp_usage_code_check` | CHECK | `usage_code` | `CHECK (usage_code::text = ANY (ARRAY['inscription'::character varying::text, 'mot_de_passe'::character varying::text]))` | oui |
| `code_otp_id_compte_fkey` | FK | `id_compte` | `FOREIGN KEY (id_compte) REFERENCES compte(id_compte) ON DELETE CASCADE → compte(id_compte) ; DELETE CASCADE` | oui |
| `code_otp_code_hache_not_null` | n | `code_hache` | `NOT NULL code_hache` | oui |
| `code_otp_date_expiration_not_null` | n | `date_expiration` | `NOT NULL date_expiration` | oui |
| `code_otp_id_code_not_null` | n | `id_code` | `NOT NULL id_code` | oui |
| `code_otp_id_compte_not_null` | n | `id_compte` | `NOT NULL id_compte` | oui |
| `code_otp_nb_tentatives_not_null` | n | `nb_tentatives` | `NOT NULL nb_tentatives` | oui |
| `code_otp_usage_code_not_null` | n | `usage_code` | `NOT NULL usage_code` | oui |
| `code_otp_utilise_not_null` | n | `utilise` | `NOT NULL utilise` | oui |
| `code_otp_pkey` | PK | `id_code` | `PRIMARY KEY (id_code)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `code_otp_pkey` | oui | oui | `CREATE UNIQUE INDEX code_otp_pkey ON public.code_otp USING btree (id_code)` |

### `comprendre` — 29 lignes
**Rôle :** Association de compréhension/liaison du modèle métier.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_forfait` | `integer` | non | — |
| `id_service` | `integer` | non | — |
| `quantite_incluse` | `smallint` | non | — |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `comprendre_quantite_incluse_check` | CHECK | `quantite_incluse` | `CHECK (quantite_incluse > 0)` | oui |
| `comprendre_id_forfait_fkey` | FK | `id_forfait` | `FOREIGN KEY (id_forfait) REFERENCES forfait(id_forfait) ON DELETE CASCADE → forfait(id_forfait) ; DELETE CASCADE` | oui |
| `comprendre_id_service_fkey` | FK | `id_service` | `FOREIGN KEY (id_service) REFERENCES service(id_service) → service(id_service) ; DELETE NO ACTION` | oui |
| `comprendre_id_forfait_not_null` | n | `id_forfait` | `NOT NULL id_forfait` | oui |
| `comprendre_id_service_not_null` | n | `id_service` | `NOT NULL id_service` | oui |
| `comprendre_quantite_incluse_not_null` | n | `quantite_incluse` | `NOT NULL quantite_incluse` | oui |
| `comprendre_pkey` | PK | `id_forfait`, `id_service` | `PRIMARY KEY (id_forfait, id_service)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `comprendre_pkey` | oui | oui | `CREATE UNIQUE INDEX comprendre_pkey ON public.comprendre USING btree (id_forfait, id_service)` |

### `compte` — 70 lignes
**Rôle :** Comptes de connexion et états de vérification (aucune valeur de mot de passe n’est affichée).

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_compte` | `integer` | non | `nextval('compte_id_compte_seq'::regclass)` |
| `email` | `character varying(120)` | non | — |
| `mot_de_passe` | `character varying(100)` | non | — |
| `email_verifie` | `boolean` | non | `false` |
| `statut` | `character varying(12)` | non | `'actif'::character varying` |
| `date_creation` | `timestamp without time zone` | non | `now()` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `compte_statut_check` | CHECK | `statut` | `CHECK (statut::text = ANY (ARRAY['actif'::character varying::text, 'bloque'::character varying::text, 'desactive'::character varying::text]))` | oui |
| `compte_date_creation_not_null` | n | `date_creation` | `NOT NULL date_creation` | oui |
| `compte_email_not_null` | n | `email` | `NOT NULL email` | oui |
| `compte_email_verifie_not_null` | n | `email_verifie` | `NOT NULL email_verifie` | oui |
| `compte_id_compte_not_null` | n | `id_compte` | `NOT NULL id_compte` | oui |
| `compte_mot_de_passe_not_null` | n | `mot_de_passe` | `NOT NULL mot_de_passe` | oui |
| `compte_statut_not_null` | n | `statut` | `NOT NULL statut` | oui |
| `compte_pkey` | PK | `id_compte` | `PRIMARY KEY (id_compte)` | oui |
| `compte_email_key` | UNIQUE | `email` | `UNIQUE (email)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `compte_email_key` | oui | oui | `CREATE UNIQUE INDEX compte_email_key ON public.compte USING btree (email)` |
| `compte_pkey` | oui | oui | `CREATE UNIQUE INDEX compte_pkey ON public.compte USING btree (id_compte)` |

### `consommer` — 7 lignes
**Rôle :** Consommations rattachées aux séjours et prestations.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `num_sejour` | `integer` | non | — |
| `id_service` | `integer` | non | — |
| `date_heure` | `timestamp without time zone` | non | `clock_timestamp()` |
| `quantite` | `smallint` | non | — |
| `prix_applique` | `numeric(8,2)` | non | — |
| `statut` | `character varying(10)` | non | `'demandee'::character varying` |
| `type_flux` | `character varying(20)` | non | `'consommation'::character varying` |
| `id_commande` | `uuid` | oui | — |
| `article` | `character varying(120)` | oui | — |
| `express` | `boolean` | non | `false` |
| `id_article_lavage` | `integer` | oui | — |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `ck_consommer_commande` | CHECK | `type_flux`, `id_commande` | `CHECK ((type_flux::text = 'blanchisserie'::text) = (id_commande IS NOT NULL))` | oui |
| `ck_consommer_flux` | CHECK | `type_flux` | `CHECK (type_flux::text = ANY (ARRAY['consommation'::character varying::text, 'demande_service'::character varying::text, 'blanchisserie'::character varying::text]))` | oui |
| `ck_consommer_statut_flux` | CHECK | `type_flux`, `statut` | `CHECK (type_flux::text = 'consommation'::text AND (statut::text = ANY (ARRAY['demandee'::character varying, 'en_cours'::character varying, 'livree'::character varying, 'annulee'::character varying]::text[])) OR type_flux::text = 'demande_service'::text AND (statut::text = ANY (ARRAY['demandee'::character varying, 'confirmee'::character varying, 'refusee'::character varying, 'en_cours'::character varying, 'realisee'::character varying, 'annulee'::character varying]::text[])) OR type_flux::text = 'blanchisserie'::text AND (statut::text = ANY (ARRAY['demandee'::character varying, 'recue'::character varying, 'collectee'::character varying, 'lavage'::character varying, 'sechage'::character varying, 'repassage'::character varying, 'en_cours'::character varying, 'prete'::character varying, 'livree'::character varying, 'annulee'::character varying]::text[])))` | oui |
| `consommer_prix_applique_check` | CHECK | `prix_applique` | `CHECK (prix_applique >= 0::numeric)` | oui |
| `consommer_quantite_check` | CHECK | `quantite` | `CHECK (quantite > 0)` | oui |
| `consommer_statut_check` | CHECK | `statut` | `CHECK (statut::text = ANY (ARRAY['demandee'::character varying::text, 'confirmee'::character varying::text, 'refusee'::character varying::text, 'en_cours'::character varying::text, 'recue'::character varying::text, 'lavage'::character varying::text, 'sechage'::character varying::text, 'repassage'::character varying::text, 'prete'::character varying::text, 'livree'::character varying::text, 'realisee'::character varying::text, 'annulee'::character varying::text]))` | oui |
| `consommer_id_article_lavage_fkey` | FK | `id_article_lavage` | `FOREIGN KEY (id_article_lavage) REFERENCES article_lavage(id_article) → article_lavage(id_article) ; DELETE NO ACTION` | oui |
| `consommer_id_commande_fkey` | FK | `id_commande` | `FOREIGN KEY (id_commande) REFERENCES demande_lavage(id_commande) → demande_lavage(id_commande) ; DELETE NO ACTION` | oui |
| `consommer_id_service_fkey` | FK | `id_service` | `FOREIGN KEY (id_service) REFERENCES service(id_service) → service(id_service) ; DELETE NO ACTION` | oui |
| `consommer_num_sejour_fkey` | FK | `num_sejour` | `FOREIGN KEY (num_sejour) REFERENCES sejour(num_sejour) → sejour(num_sejour) ; DELETE NO ACTION` | oui |
| `consommer_date_heure_not_null` | n | `date_heure` | `NOT NULL date_heure` | oui |
| `consommer_express_not_null` | n | `express` | `NOT NULL express` | oui |
| `consommer_id_service_not_null` | n | `id_service` | `NOT NULL id_service` | oui |
| `consommer_num_sejour_not_null` | n | `num_sejour` | `NOT NULL num_sejour` | oui |
| `consommer_prix_applique_not_null` | n | `prix_applique` | `NOT NULL prix_applique` | oui |
| `consommer_quantite_not_null` | n | `quantite` | `NOT NULL quantite` | oui |
| `consommer_statut_not_null` | n | `statut` | `NOT NULL statut` | oui |
| `consommer_type_flux_not_null` | n | `type_flux` | `NOT NULL type_flux` | oui |
| `consommer_pkey` | PK | `num_sejour`, `id_service`, `date_heure` | `PRIMARY KEY (num_sejour, id_service, date_heure)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `consommer_pkey` | oui | oui | `CREATE UNIQUE INDEX consommer_pkey ON public.consommer USING btree (num_sejour, id_service, date_heure)` |

### `demande_lavage` — 4 lignes
**Rôle :** Commandes client de blanchisserie.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_commande` | `uuid` | non | — |
| `num_sejour` | `integer` | non | — |
| `id_client` | `integer` | non | — |
| `date_collecte` | `timestamp without time zone` | oui | — |
| `date_retour` | `timestamp without time zone` | oui | — |
| `num_chambre` | `integer` | oui | — |
| `instructions` | `character varying(1500)` | oui | — |
| `express` | `boolean` | non | `false` |
| `statut` | `character varying(15)` | non | `'demandee'::character varying` |
| `total_pieces` | `integer` | non | `0` |
| `total_prix` | `numeric(10,2)` | non | `0` |
| `date_demande` | `timestamp without time zone` | non | `now()` |
| `date_modification` | `timestamp without time zone` | non | `now()` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `demande_lavage_dates_check` | CHECK | `date_collecte`, `date_retour` | `CHECK (date_collecte IS NULL OR date_retour IS NULL OR date_retour > date_collecte)` | oui |
| `demande_lavage_statut_check` | CHECK | `statut` | `CHECK (statut::text = ANY (ARRAY['demandee'::character varying, 'collectee'::character varying, 'en_cours'::character varying, 'prete'::character varying, 'livree'::character varying, 'annulee'::character varying]::text[]))` | oui |
| `demande_lavage_total_pieces_check` | CHECK | `total_pieces` | `CHECK (total_pieces >= 0)` | oui |
| `demande_lavage_total_prix_check` | CHECK | `total_prix` | `CHECK (total_prix >= 0::numeric)` | oui |
| `demande_lavage_id_client_fkey` | FK | `id_client` | `FOREIGN KEY (id_client) REFERENCES client(id_client) → client(id_client) ; DELETE NO ACTION` | oui |
| `demande_lavage_num_sejour_fkey` | FK | `num_sejour` | `FOREIGN KEY (num_sejour) REFERENCES sejour(num_sejour) → sejour(num_sejour) ; DELETE NO ACTION` | oui |
| `demande_lavage_date_demande_not_null` | n | `date_demande` | `NOT NULL date_demande` | oui |
| `demande_lavage_date_modification_not_null` | n | `date_modification` | `NOT NULL date_modification` | oui |
| `demande_lavage_express_not_null` | n | `express` | `NOT NULL express` | oui |
| `demande_lavage_id_client_not_null` | n | `id_client` | `NOT NULL id_client` | oui |
| `demande_lavage_id_commande_not_null` | n | `id_commande` | `NOT NULL id_commande` | oui |
| `demande_lavage_num_sejour_not_null` | n | `num_sejour` | `NOT NULL num_sejour` | oui |
| `demande_lavage_statut_not_null` | n | `statut` | `NOT NULL statut` | oui |
| `demande_lavage_total_pieces_not_null` | n | `total_pieces` | `NOT NULL total_pieces` | oui |
| `demande_lavage_total_prix_not_null` | n | `total_prix` | `NOT NULL total_prix` | oui |
| `demande_lavage_pkey` | PK | `id_commande` | `PRIMARY KEY (id_commande)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `demande_lavage_pkey` | oui | oui | `CREATE UNIQUE INDEX demande_lavage_pkey ON public.demande_lavage USING btree (id_commande)` |
| `idx_demande_lavage_client` | non | oui | `CREATE INDEX idx_demande_lavage_client ON public.demande_lavage USING btree (id_client)` |
| `idx_demande_lavage_sejour` | non | oui | `CREATE INDEX idx_demande_lavage_sejour ON public.demande_lavage USING btree (num_sejour)` |

### `employe` — 18 lignes
**Rôle :** Données des membres du personnel.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_employe` | `integer` | non | `nextval('employe_id_employe_seq'::regclass)` |
| `id_compte` | `integer` | non | — |
| `id_role` | `integer` | non | — |
| `id_hotel` | `integer` | non | — |
| `nom` | `character varying(60)` | non | — |
| `prenom` | `character varying(60)` | non | — |
| `telephone` | `character varying(20)` | oui | — |
| `date_embauche` | `date` | non | — |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `employe_id_compte_fkey` | FK | `id_compte` | `FOREIGN KEY (id_compte) REFERENCES compte(id_compte) → compte(id_compte) ; DELETE NO ACTION` | oui |
| `employe_id_hotel_fkey` | FK | `id_hotel` | `FOREIGN KEY (id_hotel) REFERENCES hotel(id_hotel) → hotel(id_hotel) ; DELETE NO ACTION` | oui |
| `employe_id_role_fkey` | FK | `id_role` | `FOREIGN KEY (id_role) REFERENCES role(id_role) → role(id_role) ; DELETE NO ACTION` | oui |
| `employe_date_embauche_not_null` | n | `date_embauche` | `NOT NULL date_embauche` | oui |
| `employe_id_compte_not_null` | n | `id_compte` | `NOT NULL id_compte` | oui |
| `employe_id_employe_not_null` | n | `id_employe` | `NOT NULL id_employe` | oui |
| `employe_id_hotel_not_null` | n | `id_hotel` | `NOT NULL id_hotel` | oui |
| `employe_id_role_not_null` | n | `id_role` | `NOT NULL id_role` | oui |
| `employe_nom_not_null` | n | `nom` | `NOT NULL nom` | oui |
| `employe_prenom_not_null` | n | `prenom` | `NOT NULL prenom` | oui |
| `employe_pkey` | PK | `id_employe` | `PRIMARY KEY (id_employe)` | oui |
| `employe_id_compte_key` | UNIQUE | `id_compte` | `UNIQUE (id_compte)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `employe_id_compte_key` | oui | oui | `CREATE UNIQUE INDEX employe_id_compte_key ON public.employe USING btree (id_compte)` |
| `employe_pkey` | oui | oui | `CREATE UNIQUE INDEX employe_pkey ON public.employe USING btree (id_employe)` |

### `employe_compte` — 18 lignes
**Rôle :** Association entre comptes et employés.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_employe` | `integer` | non | — |
| `id_compte` | `integer` | non | — |
| `principal` | `boolean` | non | `false` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `employe_compte_id_compte_fkey` | FK | `id_compte` | `FOREIGN KEY (id_compte) REFERENCES compte(id_compte) ON DELETE CASCADE → compte(id_compte) ; DELETE CASCADE` | oui |
| `employe_compte_id_employe_fkey` | FK | `id_employe` | `FOREIGN KEY (id_employe) REFERENCES employe(id_employe) ON DELETE CASCADE → employe(id_employe) ; DELETE CASCADE` | oui |
| `employe_compte_id_compte_not_null` | n | `id_compte` | `NOT NULL id_compte` | oui |
| `employe_compte_id_employe_not_null` | n | `id_employe` | `NOT NULL id_employe` | oui |
| `employe_compte_principal_not_null` | n | `principal` | `NOT NULL principal` | oui |
| `employe_compte_pkey` | PK | `id_employe`, `id_compte` | `PRIMARY KEY (id_employe, id_compte)` | oui |
| `employe_compte_id_compte_key` | UNIQUE | `id_compte` | `UNIQUE (id_compte)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `employe_compte_id_compte_key` | oui | oui | `CREATE UNIQUE INDEX employe_compte_id_compte_key ON public.employe_compte USING btree (id_compte)` |
| `employe_compte_pkey` | oui | oui | `CREATE UNIQUE INDEX employe_compte_pkey ON public.employe_compte USING btree (id_employe, id_compte)` |
| `employe_compte_un_compte_principal` | oui | oui | `CREATE UNIQUE INDEX employe_compte_un_compte_principal ON public.employe_compte USING btree (id_employe) WHERE principal` |

### `equipement` — 15 lignes
**Rôle :** Équipements référencés.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_equipement` | `integer` | non | `nextval('equipement_id_equipement_seq'::regclass)` |
| `libelle` | `character varying(60)` | non | — |
| `type_equipement` | `character varying(30)` | non | — |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `equipement_id_equipement_not_null` | n | `id_equipement` | `NOT NULL id_equipement` | oui |
| `equipement_libelle_not_null` | n | `libelle` | `NOT NULL libelle` | oui |
| `equipement_type_equipement_not_null` | n | `type_equipement` | `NOT NULL type_equipement` | oui |
| `equipement_pkey` | PK | `id_equipement` | `PRIMARY KEY (id_equipement)` | oui |
| `equipement_libelle_key` | UNIQUE | `libelle` | `UNIQUE (libelle)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `equipement_libelle_key` | oui | oui | `CREATE UNIQUE INDEX equipement_libelle_key ON public.equipement USING btree (libelle)` |
| `equipement_pkey` | oui | oui | `CREATE UNIQUE INDEX equipement_pkey ON public.equipement USING btree (id_equipement)` |

### `equiper` — 63 lignes
**Rôle :** Association des Équipements aux catégories/chambres.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_categorie` | `integer` | non | — |
| `id_equipement` | `integer` | non | — |
| `quantite` | `smallint` | non | `1` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `equiper_quantite_check` | CHECK | `quantite` | `CHECK (quantite > 0)` | oui |
| `equiper_id_categorie_fkey` | FK | `id_categorie` | `FOREIGN KEY (id_categorie) REFERENCES categorie_chambre(id_categorie) ON DELETE CASCADE → categorie_chambre(id_categorie) ; DELETE CASCADE` | oui |
| `equiper_id_equipement_fkey` | FK | `id_equipement` | `FOREIGN KEY (id_equipement) REFERENCES equipement(id_equipement) → equipement(id_equipement) ; DELETE NO ACTION` | oui |
| `equiper_id_categorie_not_null` | n | `id_categorie` | `NOT NULL id_categorie` | oui |
| `equiper_id_equipement_not_null` | n | `id_equipement` | `NOT NULL id_equipement` | oui |
| `equiper_quantite_not_null` | n | `quantite` | `NOT NULL quantite` | oui |
| `equiper_pkey` | PK | `id_categorie`, `id_equipement` | `PRIMARY KEY (id_categorie, id_equipement)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `equiper_pkey` | oui | oui | `CREATE UNIQUE INDEX equiper_pkey ON public.equiper USING btree (id_categorie, id_equipement)` |

### `evenement` — 15 lignes
**Rôle :** Événements de l’hôtel.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_evenement` | `integer` | non | `IDENTITY by default` |
| `titre` | `character varying(120)` | non | — |
| `date_evenement` | `date` | non | — |
| `description` | `text` | non | — |
| `image_url` | `character varying(500)` | non | — |
| `image_alt` | `character varying(200)` | non | — |
| `publie` | `boolean` | non | `false` |
| `id_hotel` | `integer` | non | — |
| `date_debut` | `date` | non | — |
| `date_fin` | `date` | oui | — |
| `capacite` | `integer` | oui | — |
| `actif` | `boolean` | non | `true` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `evenement_id_hotel_fkey` | FK | `id_hotel` | `FOREIGN KEY (id_hotel) REFERENCES hotel(id_hotel) → hotel(id_hotel) ; DELETE NO ACTION` | oui |
| `evenement_actif_not_null` | n | `actif` | `NOT NULL actif` | oui |
| `evenement_date_debut_not_null` | n | `date_debut` | `NOT NULL date_debut` | oui |
| `evenement_date_evenement_not_null` | n | `date_evenement` | `NOT NULL date_evenement` | oui |
| `evenement_description_not_null` | n | `description` | `NOT NULL description` | oui |
| `evenement_id_evenement_not_null` | n | `id_evenement` | `NOT NULL id_evenement` | oui |
| `evenement_id_hotel_not_null` | n | `id_hotel` | `NOT NULL id_hotel` | oui |
| `evenement_image_alt_not_null` | n | `image_alt` | `NOT NULL image_alt` | oui |
| `evenement_image_url_not_null` | n | `image_url` | `NOT NULL image_url` | oui |
| `evenement_publie_not_null` | n | `publie` | `NOT NULL publie` | oui |
| `evenement_titre_not_null` | n | `titre` | `NOT NULL titre` | oui |
| `evenement_pkey` | PK | `id_evenement` | `PRIMARY KEY (id_evenement)` | oui |
| `evenement_titre_date_key` | UNIQUE | `titre`, `date_evenement` | `UNIQUE (titre, date_evenement)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `evenement_pkey` | oui | oui | `CREATE UNIQUE INDEX evenement_pkey ON public.evenement USING btree (id_evenement)` |
| `evenement_publie_date_idx` | non | oui | `CREATE INDEX evenement_publie_date_idx ON public.evenement USING btree (date_evenement) WHERE publie` |
| `evenement_titre_date_key` | oui | oui | `CREATE UNIQUE INDEX evenement_titre_date_key ON public.evenement USING btree (titre, date_evenement)` |

### `facture` — 10 lignes
**Rôle :** Factures de séjour.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `num_facture` | `integer` | non | `nextval('facture_num_facture_seq'::regclass)` |
| `num_sejour` | `integer` | non | — |
| `date_emission` | `timestamp without time zone` | non | `now()` |
| `montant_nuitees` | `numeric(10,2)` | non | — |
| `montant_services` | `numeric(10,2)` | non | — |
| `montant_tva` | `numeric(10,2)` | non | — |
| `montant_taxe_sejour` | `numeric(10,2)` | non | — |
| `total_ttc` | `numeric(10,2)` | non | — |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `facture_montant_nuitees_check` | CHECK | `montant_nuitees` | `CHECK (montant_nuitees >= 0::numeric)` | oui |
| `facture_montant_services_check` | CHECK | `montant_services` | `CHECK (montant_services >= 0::numeric)` | oui |
| `facture_montant_taxe_sejour_check` | CHECK | `montant_taxe_sejour` | `CHECK (montant_taxe_sejour >= 0::numeric)` | oui |
| `facture_montant_tva_check` | CHECK | `montant_tva` | `CHECK (montant_tva >= 0::numeric)` | oui |
| `facture_total_ttc_check` | CHECK | `total_ttc` | `CHECK (total_ttc >= 0::numeric)` | oui |
| `facture_num_sejour_fkey` | FK | `num_sejour` | `FOREIGN KEY (num_sejour) REFERENCES sejour(num_sejour) → sejour(num_sejour) ; DELETE NO ACTION` | oui |
| `facture_date_emission_not_null` | n | `date_emission` | `NOT NULL date_emission` | oui |
| `facture_montant_nuitees_not_null` | n | `montant_nuitees` | `NOT NULL montant_nuitees` | oui |
| `facture_montant_services_not_null` | n | `montant_services` | `NOT NULL montant_services` | oui |
| `facture_montant_taxe_sejour_not_null` | n | `montant_taxe_sejour` | `NOT NULL montant_taxe_sejour` | oui |
| `facture_montant_tva_not_null` | n | `montant_tva` | `NOT NULL montant_tva` | oui |
| `facture_num_facture_not_null` | n | `num_facture` | `NOT NULL num_facture` | oui |
| `facture_num_sejour_not_null` | n | `num_sejour` | `NOT NULL num_sejour` | oui |
| `facture_total_ttc_not_null` | n | `total_ttc` | `NOT NULL total_ttc` | oui |
| `facture_pkey` | PK | `num_facture` | `PRIMARY KEY (num_facture)` | oui |
| `facture_num_sejour_key` | UNIQUE | `num_sejour` | `UNIQUE (num_sejour)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `facture_num_sejour_key` | oui | oui | `CREATE UNIQUE INDEX facture_num_sejour_key ON public.facture USING btree (num_sejour)` |
| `facture_pkey` | oui | oui | `CREATE UNIQUE INDEX facture_pkey ON public.facture USING btree (num_facture)` |

### `faq` — 15 lignes
**Rôle :** Questions et réponses d’aide.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_faq` | `integer` | non | `IDENTITY by default` |
| `question` | `character varying(300)` | non | — |
| `reponse` | `text` | non | — |
| `ordre` | `smallint` | non | `0` |
| `actif` | `boolean` | non | `true` |
| `categorie` | `character varying(60)` | oui | `'general'::character varying` |
| `ordre_affichage` | `integer` | non | `0` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `faq_actif_not_null` | n | `actif` | `NOT NULL actif` | oui |
| `faq_id_faq_not_null` | n | `id_faq` | `NOT NULL id_faq` | oui |
| `faq_ordre_affichage_not_null` | n | `ordre_affichage` | `NOT NULL ordre_affichage` | oui |
| `faq_ordre_not_null` | n | `ordre` | `NOT NULL ordre` | oui |
| `faq_question_not_null` | n | `question` | `NOT NULL question` | oui |
| `faq_reponse_not_null` | n | `reponse` | `NOT NULL reponse` | oui |
| `faq_pkey` | PK | `id_faq` | `PRIMARY KEY (id_faq)` | oui |
| `faq_question_key` | UNIQUE | `question` | `UNIQUE (question)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `faq_pkey` | oui | oui | `CREATE UNIQUE INDEX faq_pkey ON public.faq USING btree (id_faq)` |
| `faq_question_key` | oui | oui | `CREATE UNIQUE INDEX faq_question_key ON public.faq USING btree (question)` |

### `forfait` — 15 lignes
**Rôle :** Forfaits proposés à la réservation.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_forfait` | `integer` | non | `nextval('forfait_id_forfait_seq'::regclass)` |
| `id_hotel` | `integer` | non | — |
| `libelle` | `character varying(80)` | non | — |
| `description` | `text` | non | — |
| `prix` | `numeric(8,2)` | non | — |
| `image_url` | `character varying(300)` | oui | — |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `forfait_prix_check` | CHECK | `prix` | `CHECK (prix >= 0::numeric)` | oui |
| `forfait_id_hotel_fkey` | FK | `id_hotel` | `FOREIGN KEY (id_hotel) REFERENCES hotel(id_hotel) → hotel(id_hotel) ; DELETE NO ACTION` | oui |
| `forfait_description_not_null` | n | `description` | `NOT NULL description` | oui |
| `forfait_id_forfait_not_null` | n | `id_forfait` | `NOT NULL id_forfait` | oui |
| `forfait_id_hotel_not_null` | n | `id_hotel` | `NOT NULL id_hotel` | oui |
| `forfait_libelle_not_null` | n | `libelle` | `NOT NULL libelle` | oui |
| `forfait_prix_not_null` | n | `prix` | `NOT NULL prix` | oui |
| `forfait_pkey` | PK | `id_forfait` | `PRIMARY KEY (id_forfait)` | oui |
| `forfait_libelle_key` | UNIQUE | `libelle` | `UNIQUE (libelle)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `forfait_libelle_key` | oui | oui | `CREATE UNIQUE INDEX forfait_libelle_key ON public.forfait USING btree (libelle)` |
| `forfait_pkey` | oui | oui | `CREATE UNIQUE INDEX forfait_pkey ON public.forfait USING btree (id_forfait)` |

### `fusion_archive_reservation_validation` — 0 lignes
**Rôle :** Correspondance et traçabilité de fusion des réservations archivées.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_archive` | `bigint` | non | `IDENTITY by default` |
| `source_database` | `text` | non | — |
| `source_reservation_id` | `integer` | non | — |
| `target_reservation_id` | `integer` | non | — |
| `source_client_email` | `text` | non | — |
| `reason` | `text` | non | — |
| `snapshot` | `jsonb` | non | — |
| `archived_at` | `timestamp with time zone` | non | `now()` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `fusion_archive_reservation_validatio_target_reservation_id_fkey` | FK | `target_reservation_id` | `FOREIGN KEY (target_reservation_id) REFERENCES reservation(num_reservation) → reservation(num_reservation) ; DELETE NO ACTION` | oui |
| `fusion_archive_reservation_valid_source_reservation_id_not_null` | n | `source_reservation_id` | `NOT NULL source_reservation_id` | oui |
| `fusion_archive_reservation_valid_target_reservation_id_not_null` | n | `target_reservation_id` | `NOT NULL target_reservation_id` | oui |
| `fusion_archive_reservation_validat_source_client_email_not_null` | n | `source_client_email` | `NOT NULL source_client_email` | oui |
| `fusion_archive_reservation_validation_archived_at_not_null` | n | `archived_at` | `NOT NULL archived_at` | oui |
| `fusion_archive_reservation_validation_id_archive_not_null` | n | `id_archive` | `NOT NULL id_archive` | oui |
| `fusion_archive_reservation_validation_reason_not_null` | n | `reason` | `NOT NULL reason` | oui |
| `fusion_archive_reservation_validation_snapshot_not_null` | n | `snapshot` | `NOT NULL snapshot` | oui |
| `fusion_archive_reservation_validation_source_database_not_null` | n | `source_database` | `NOT NULL source_database` | oui |
| `fusion_archive_reservation_validation_pkey` | PK | `id_archive` | `PRIMARY KEY (id_archive)` | oui |
| `fusion_archive_reservation_va_source_database_source_reserv_key` | UNIQUE | `source_database`, `source_reservation_id` | `UNIQUE (source_database, source_reservation_id)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `fusion_archive_reservation_va_source_database_source_reserv_key` | oui | oui | `CREATE UNIQUE INDEX fusion_archive_reservation_va_source_database_source_reserv_key ON public.fusion_archive_reservation_validation USING btree (source_database, source_reservation_id)` |
| `fusion_archive_reservation_validation_pkey` | oui | oui | `CREATE UNIQUE INDEX fusion_archive_reservation_validation_pkey ON public.fusion_archive_reservation_validation USING btree (id_archive)` |

### `hero_clip` — 15 lignes
**Rôle :** Médias du bandeau éditorial.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_hero_clip` | `integer` | non | `IDENTITY by default` |
| `ordre` | `integer` | non | — |
| `titre` | `character varying(80)` | non | — |
| `video_url` | `character varying(300)` | non | — |
| `poster_url` | `character varying(300)` | oui | — |
| `lien` | `character varying(200)` | oui | — |
| `duree_s` | `integer` | non | `0` |
| `actif` | `boolean` | non | `true` |
| `created_at` | `timestamp with time zone` | non | `now()` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `hero_clip_actif_not_null` | n | `actif` | `NOT NULL actif` | oui |
| `hero_clip_created_at_not_null` | n | `created_at` | `NOT NULL created_at` | oui |
| `hero_clip_duree_s_not_null` | n | `duree_s` | `NOT NULL duree_s` | oui |
| `hero_clip_id_hero_clip_not_null` | n | `id_hero_clip` | `NOT NULL id_hero_clip` | oui |
| `hero_clip_ordre_not_null` | n | `ordre` | `NOT NULL ordre` | oui |
| `hero_clip_titre_not_null` | n | `titre` | `NOT NULL titre` | oui |
| `hero_clip_video_url_not_null` | n | `video_url` | `NOT NULL video_url` | oui |
| `hero_clip_pkey` | PK | `id_hero_clip` | `PRIMARY KEY (id_hero_clip)` | oui |
| `hero_clip_ordre_unique` | UNIQUE | `ordre` | `UNIQUE (ordre)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `hero_clip_ordre_unique` | oui | oui | `CREATE UNIQUE INDEX hero_clip_ordre_unique ON public.hero_clip USING btree (ordre)` |
| `hero_clip_pkey` | oui | oui | `CREATE UNIQUE INDEX hero_clip_pkey ON public.hero_clip USING btree (id_hero_clip)` |
| `idx_hero_clip_actif` | non | oui | `CREATE INDEX idx_hero_clip_actif ON public.hero_clip USING btree (actif, ordre)` |

### `hotel` — 1 lignes
**Rôle :** Établissements hôteliers.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_hotel` | `integer` | non | `nextval('hotel_id_hotel_seq'::regclass)` |
| `nom` | `character varying(100)` | non | — |
| `adresse` | `character varying(200)` | non | — |
| `ville` | `character varying(60)` | non | — |
| `telephone` | `character varying(20)` | non | — |
| `email` | `character varying(120)` | non | — |
| `taxe_sejour` | `numeric(6,2)` | non | — |
| `taux_tva` | `numeric(4,2)` | non | — |
| `taux_acompte` | `numeric(4,2)` | non | `30` |
| `delai_annulation_heures` | `integer` | non | `48` |
| `delai_remboursement_hotel_jours` | `integer` | non | `4` |
| `points_par_euro` | `numeric(6,2)` | non | `2` |
| `seuil_fidelite_argent` | `integer` | non | `1000` |
| `seuil_fidelite_or` | `integer` | non | `3000` |
| `avantages_fidelite` | `jsonb` | non | `'{}'::jsonb` |
| `adresse_source` | `character varying(300)` | oui | — |
| `telephone_source` | `character varying(50)` | oui | — |
| `email_source` | `character varying(120)` | oui | — |
| `horaires` | `text` | oui | — |
| `devise` | `character varying(10)` | non | `'EUR'::character varying` |
| `heure_arrivee` | `time without time zone` | non | `'15:00:00'::time without time zone` |
| `heure_depart` | `time without time zone` | non | `'12:00:00'::time without time zone` |
| `instagram_url` | `character varying(300)` | oui | — |
| `facebook_url` | `character varying(300)` | oui | — |
| `linkedin_url` | `character varying(300)` | oui | — |
| `hero_video_url` | `character varying(300)` | oui | — |
| `hero_poster_url` | `character varying(300)` | oui | — |
| `hero_audio_url` | `character varying(300)` | oui | — |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `ck_hotel_delais` | CHECK | `delai_annulation_heures`, `delai_remboursement_hotel_jours` | `CHECK (delai_annulation_heures >= 0 AND delai_remboursement_hotel_jours >= 1 AND delai_remboursement_hotel_jours <= 4)` | oui |
| `ck_hotel_fidelite` | CHECK | `points_par_euro`, `seuil_fidelite_argent`, `seuil_fidelite_or` | `CHECK (points_par_euro >= 0::numeric AND seuil_fidelite_argent >= 0 AND seuil_fidelite_or > seuil_fidelite_argent)` | oui |
| `hotel_taux_acompte_check` | CHECK | `taux_acompte` | `CHECK (taux_acompte >= 0::numeric AND taux_acompte <= 100::numeric)` | oui |
| `hotel_taux_tva_check` | CHECK | `taux_tva` | `CHECK (taux_tva >= 0::numeric AND taux_tva <= 30::numeric)` | oui |
| `hotel_taxe_sejour_check` | CHECK | `taxe_sejour` | `CHECK (taxe_sejour >= 0::numeric)` | oui |
| `hotel_adresse_not_null` | n | `adresse` | `NOT NULL adresse` | oui |
| `hotel_avantages_fidelite_not_null` | n | `avantages_fidelite` | `NOT NULL avantages_fidelite` | oui |
| `hotel_delai_annulation_heures_not_null` | n | `delai_annulation_heures` | `NOT NULL delai_annulation_heures` | oui |
| `hotel_delai_remboursement_hotel_jours_not_null` | n | `delai_remboursement_hotel_jours` | `NOT NULL delai_remboursement_hotel_jours` | oui |
| `hotel_devise_not_null` | n | `devise` | `NOT NULL devise` | oui |
| `hotel_email_not_null` | n | `email` | `NOT NULL email` | oui |
| `hotel_heure_arrivee_not_null` | n | `heure_arrivee` | `NOT NULL heure_arrivee` | oui |
| `hotel_heure_depart_not_null` | n | `heure_depart` | `NOT NULL heure_depart` | oui |
| `hotel_id_hotel_not_null` | n | `id_hotel` | `NOT NULL id_hotel` | oui |
| `hotel_nom_not_null` | n | `nom` | `NOT NULL nom` | oui |
| `hotel_points_par_euro_not_null` | n | `points_par_euro` | `NOT NULL points_par_euro` | oui |
| `hotel_seuil_fidelite_argent_not_null` | n | `seuil_fidelite_argent` | `NOT NULL seuil_fidelite_argent` | oui |
| `hotel_seuil_fidelite_or_not_null` | n | `seuil_fidelite_or` | `NOT NULL seuil_fidelite_or` | oui |
| `hotel_taux_acompte_not_null` | n | `taux_acompte` | `NOT NULL taux_acompte` | oui |
| `hotel_taux_tva_not_null` | n | `taux_tva` | `NOT NULL taux_tva` | oui |
| `hotel_taxe_sejour_not_null` | n | `taxe_sejour` | `NOT NULL taxe_sejour` | oui |
| `hotel_telephone_not_null` | n | `telephone` | `NOT NULL telephone` | oui |
| `hotel_ville_not_null` | n | `ville` | `NOT NULL ville` | oui |
| `hotel_pkey` | PK | `id_hotel` | `PRIMARY KEY (id_hotel)` | oui |
| `hotel_email_key` | UNIQUE | `email` | `UNIQUE (email)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `hotel_email_key` | oui | oui | `CREATE UNIQUE INDEX hotel_email_key ON public.hotel USING btree (email)` |
| `hotel_pkey` | oui | oui | `CREATE UNIQUE INDEX hotel_pkey ON public.hotel USING btree (id_hotel)` |

### `images_used` — 23 lignes
**Rôle :** Références d’images utilisées.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id` | `bigint` | non | `IDENTITY always` |
| `image_id` | `character varying(100)` | non | — |
| `source_url` | `character varying(500)` | non | — |
| `section` | `character varying(100)` | non | — |
| `used_at` | `timestamp without time zone` | non | `now()` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `images_used_id_not_null` | n | `id` | `NOT NULL id` | oui |
| `images_used_image_id_not_null` | n | `image_id` | `NOT NULL image_id` | oui |
| `images_used_section_not_null` | n | `section` | `NOT NULL section` | oui |
| `images_used_source_url_not_null` | n | `source_url` | `NOT NULL source_url` | oui |
| `images_used_used_at_not_null` | n | `used_at` | `NOT NULL used_at` | oui |
| `images_used_pkey` | PK | `id` | `PRIMARY KEY (id)` | oui |
| `images_used_image_id_section_key` | UNIQUE | `image_id`, `section` | `UNIQUE (image_id, section)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `images_used_image_id_section_key` | oui | oui | `CREATE UNIQUE INDEX images_used_image_id_section_key ON public.images_used USING btree (image_id, section)` |
| `images_used_pkey` | oui | oui | `CREATE UNIQUE INDEX images_used_pkey ON public.images_used USING btree (id)` |

### `journal_audit` — 507 lignes
**Rôle :** Historique d’audit métier.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_audit` | `bigint` | non | `IDENTITY by default` |
| `date_action` | `timestamp with time zone` | non | `clock_timestamp()` |
| `id_compte` | `integer` | oui | — |
| `utilisateur_base` | `character varying(80)` | non | `CURRENT_USER` |
| `action` | `character varying(80)` | non | — |
| `entite` | `character varying(40)` | non | — |
| `id_entite` | `character varying(120)` | non | — |
| `details` | `jsonb` | non | `'{}'::jsonb` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `journal_audit_id_compte_fkey` | FK | `id_compte` | `FOREIGN KEY (id_compte) REFERENCES compte(id_compte) ON DELETE RESTRICT → compte(id_compte) ; DELETE RESTRICT` | oui |
| `journal_audit_action_not_null` | n | `action` | `NOT NULL action` | oui |
| `journal_audit_date_action_not_null` | n | `date_action` | `NOT NULL date_action` | oui |
| `journal_audit_details_not_null` | n | `details` | `NOT NULL details` | oui |
| `journal_audit_entite_not_null` | n | `entite` | `NOT NULL entite` | oui |
| `journal_audit_id_audit_not_null` | n | `id_audit` | `NOT NULL id_audit` | oui |
| `journal_audit_id_entite_not_null` | n | `id_entite` | `NOT NULL id_entite` | oui |
| `journal_audit_utilisateur_base_not_null` | n | `utilisateur_base` | `NOT NULL utilisateur_base` | oui |
| `journal_audit_pkey` | PK | `id_audit` | `PRIMARY KEY (id_audit)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `idx_journal_audit_compte` | non | oui | `CREATE INDEX idx_journal_audit_compte ON public.journal_audit USING btree (id_compte, date_action DESC)` |
| `idx_journal_audit_date` | non | oui | `CREATE INDEX idx_journal_audit_date ON public.journal_audit USING btree (date_action DESC)` |
| `idx_journal_audit_entite` | non | oui | `CREATE INDEX idx_journal_audit_entite ON public.journal_audit USING btree (entite, id_entite, date_action DESC)` |
| `journal_audit_pkey` | oui | oui | `CREATE UNIQUE INDEX journal_audit_pkey ON public.journal_audit USING btree (id_audit)` |

### `notification_client` — 0 lignes
**Rôle :** Notifications persistées associées → un client.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_notification` | `bigint` | non | `IDENTITY always` |
| `id_client` | `integer` | non | — |
| `type_notification` | `character varying(32)` | non | — |
| `titre` | `character varying(160)` | non | — |
| `message` | `character varying(1500)` | non | — |
| `lien` | `character varying(255)` | oui | — |
| `source_type` | `character varying(32)` | oui | — |
| `source_id` | `character varying(64)` | oui | — |
| `date_creation` | `timestamp without time zone` | non | `now()` |
| `date_lecture` | `timestamp without time zone` | oui | — |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `notification_client_id_client_fkey` | FK | `id_client` | `FOREIGN KEY (id_client) REFERENCES client(id_client) ON DELETE RESTRICT → client(id_client) ; DELETE RESTRICT` | oui |
| `notification_client_date_creation_not_null` | n | `date_creation` | `NOT NULL date_creation` | oui |
| `notification_client_id_client_not_null` | n | `id_client` | `NOT NULL id_client` | oui |
| `notification_client_id_notification_not_null` | n | `id_notification` | `NOT NULL id_notification` | oui |
| `notification_client_message_not_null` | n | `message` | `NOT NULL message` | oui |
| `notification_client_titre_not_null` | n | `titre` | `NOT NULL titre` | oui |
| `notification_client_type_notification_not_null` | n | `type_notification` | `NOT NULL type_notification` | oui |
| `notification_client_pkey` | PK | `id_notification` | `PRIMARY KEY (id_notification)` | oui |
| `uq_notification_client_source` | UNIQUE | `id_client`, `source_type`, `source_id` | `UNIQUE (id_client, source_type, source_id)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `idx_notification_client_recent` | non | oui | `CREATE INDEX idx_notification_client_recent ON public.notification_client USING btree (id_client, date_creation DESC)` |
| `idx_notification_client_unread` | non | oui | `CREATE INDEX idx_notification_client_unread ON public.notification_client USING btree (id_client, date_lecture) WHERE (date_lecture IS NULL)` |
| `notification_client_pkey` | oui | oui | `CREATE UNIQUE INDEX notification_client_pkey ON public.notification_client USING btree (id_notification)` |
| `uq_notification_client_source` | oui | oui | `CREATE UNIQUE INDEX uq_notification_client_source ON public.notification_client USING btree (id_client, source_type, source_id)` |

### `offre` — 19 lignes
**Rôle :** Offres promotionnelles et fidélité.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_offre` | `integer` | non | `nextval('offre_id_offre_seq'::regclass)` |
| `id_hotel` | `integer` | non | — |
| `code_offre` | `character varying(20)` | non | — |
| `titre` | `character varying(100)` | non | — |
| `description` | `text` | non | — |
| `taux_remise` | `numeric(4,2)` | non | `0` |
| `date_debut` | `date` | non | — |
| `date_fin` | `date` | non | — |
| `image` | `character varying(200)` | oui | — |
| `nuits_minimum` | `smallint` | non | `1` |
| `points_requis` | `integer` | non | `0` |
| `image_url` | `character varying(300)` | oui | — |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `ck_offre_eligibilite` | CHECK | `nuits_minimum`, `points_requis` | `CHECK (nuits_minimum >= 1 AND points_requis >= 0)` | oui |
| `offre_check` | CHECK | `date_fin`, `date_debut` | `CHECK (date_fin >= date_debut)` | oui |
| `offre_taux_remise_check` | CHECK | `taux_remise` | `CHECK (taux_remise >= 0::numeric AND taux_remise <= 90::numeric)` | oui |
| `offre_id_hotel_fkey` | FK | `id_hotel` | `FOREIGN KEY (id_hotel) REFERENCES hotel(id_hotel) → hotel(id_hotel) ; DELETE NO ACTION` | oui |
| `offre_code_offre_not_null` | n | `code_offre` | `NOT NULL code_offre` | oui |
| `offre_date_debut_not_null` | n | `date_debut` | `NOT NULL date_debut` | oui |
| `offre_date_fin_not_null` | n | `date_fin` | `NOT NULL date_fin` | oui |
| `offre_description_not_null` | n | `description` | `NOT NULL description` | oui |
| `offre_id_hotel_not_null` | n | `id_hotel` | `NOT NULL id_hotel` | oui |
| `offre_id_offre_not_null` | n | `id_offre` | `NOT NULL id_offre` | oui |
| `offre_nuits_minimum_not_null` | n | `nuits_minimum` | `NOT NULL nuits_minimum` | oui |
| `offre_points_requis_not_null` | n | `points_requis` | `NOT NULL points_requis` | oui |
| `offre_taux_remise_not_null` | n | `taux_remise` | `NOT NULL taux_remise` | oui |
| `offre_titre_not_null` | n | `titre` | `NOT NULL titre` | oui |
| `offre_pkey` | PK | `id_offre` | `PRIMARY KEY (id_offre)` | oui |
| `offre_code_offre_key` | UNIQUE | `code_offre` | `UNIQUE (code_offre)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `offre_code_offre_key` | oui | oui | `CREATE UNIQUE INDEX offre_code_offre_key ON public.offre USING btree (code_offre)` |
| `offre_pkey` | oui | oui | `CREATE UNIQUE INDEX offre_pkey ON public.offre USING btree (id_offre)` |

### `otp_request` — 32 lignes
**Rôle :** Journal des demandes OTP et limites associées.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_otp_request` | `bigint` | non | `nextval('otp_request_id_otp_request_seq'::regclass)` |
| `email` | `character varying(120)` | non | — |
| `usage_code` | `character varying(20)` | non | — |
| `requested_at` | `timestamp with time zone` | non | `now()` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `otp_request_email_not_null` | n | `email` | `NOT NULL email` | oui |
| `otp_request_id_otp_request_not_null` | n | `id_otp_request` | `NOT NULL id_otp_request` | oui |
| `otp_request_requested_at_not_null` | n | `requested_at` | `NOT NULL requested_at` | oui |
| `otp_request_usage_code_not_null` | n | `usage_code` | `NOT NULL usage_code` | oui |
| `otp_request_pkey` | PK | `id_otp_request` | `PRIMARY KEY (id_otp_request)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `idx_otp_request_email_usage_time` | non | oui | `CREATE INDEX idx_otp_request_email_usage_time ON public.otp_request USING btree (email, usage_code, requested_at)` |
| `idx_otp_request_recent` | non | oui | `CREATE INDEX idx_otp_request_recent ON public.otp_request USING btree (email, usage_code, requested_at DESC)` |
| `otp_request_pkey` | oui | oui | `CREATE UNIQUE INDEX otp_request_pkey ON public.otp_request USING btree (id_otp_request)` |

### `paiement` — 33 lignes
**Rôle :** Paiements et remboursements.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_paiement` | `integer` | non | `nextval('paiement_id_paiement_seq'::regclass)` |
| `num_reservation` | `integer` | non | — |
| `id_employe` | `integer` | oui | — |
| `date_paiement` | `timestamp without time zone` | non | `now()` |
| `montant` | `numeric(10,2)` | non | — |
| `type_paiement` | `character varying(16)` | non | — |
| `mode_paiement` | `character varying(20)` | non | — |
| `id_paiement_origine` | `integer` | oui | — |
| `statut_remboursement` | `character varying(16)` | non | `'non_applicable'::character varying` |
| `date_limite_remboursement` | `timestamp with time zone` | oui | — |
| `date_remboursement` | `timestamp with time zone` | oui | — |
| `statut_transaction` | `character varying(24)` | oui | — |
| `reference_transaction` | `character varying(64)` | oui | — |
| `marque_carte` | `character varying(24)` | oui | — |
| `quatre_derniers` | `character varying(4)` | oui | — |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `ck_paiement_remboursement` | CHECK | `type_paiement`, `id_paiement_origine`, `statut_remboursement`, `date_limite_remboursement`, `date_remboursement` | `CHECK (type_paiement::text = 'remboursement'::text AND id_paiement_origine IS NOT NULL AND (statut_remboursement::text = ANY (ARRAY['a_traiter'::character varying::text, 'effectue'::character varying::text])) AND date_limite_remboursement IS NOT NULL AND (statut_remboursement::text = 'effectue'::text) = (date_remboursement IS NOT NULL) OR (type_paiement::text = ANY (ARRAY['acompte'::character varying::text, 'solde'::character varying::text])) AND id_paiement_origine IS NULL AND statut_remboursement::text = 'non_applicable'::text AND date_limite_remboursement IS NULL AND date_remboursement IS NULL)` | oui |
| `ck_paiement_transaction_simulee` | CHECK | `mode_paiement`, `statut_transaction`, `reference_transaction`, `marque_carte`, `quatre_derniers` | `CHECK (mode_paiement::text = 'carte_simulee'::text AND statut_transaction::text = 'simulee_reussie'::text AND reference_transaction IS NOT NULL AND btrim(reference_transaction::text) <> ''::text AND marque_carte IS NOT NULL AND btrim(marque_carte::text) <> ''::text AND quatre_derniers IS NOT NULL AND quatre_derniers::text ~ '^[0-9]{4}$'::text OR mode_paiement::text <> 'carte_simulee'::text AND statut_transaction IS NULL AND reference_transaction IS NULL AND marque_carte IS NULL AND quatre_derniers IS NULL)` | oui |
| `paiement_mode_paiement_check` | CHECK | `mode_paiement` | `CHECK (mode_paiement::text = ANY (ARRAY['carte'::character varying, 'carte_simulee'::character varying, 'especes'::character varying, 'virement'::character varying]::text[]))` | oui |
| `paiement_montant_check` | CHECK | `montant` | `CHECK (montant > 0::numeric)` | oui |
| `paiement_type_paiement_check` | CHECK | `type_paiement` | `CHECK (type_paiement::text = ANY (ARRAY['acompte'::character varying::text, 'solde'::character varying::text, 'remboursement'::character varying::text]))` | oui |
| `fk_paiement_origine` | FK | `id_paiement_origine` | `FOREIGN KEY (id_paiement_origine) REFERENCES paiement(id_paiement) ON DELETE RESTRICT → paiement(id_paiement) ; DELETE RESTRICT` | oui |
| `paiement_id_employe_fkey` | FK | `id_employe` | `FOREIGN KEY (id_employe) REFERENCES employe(id_employe) → employe(id_employe) ; DELETE NO ACTION` | oui |
| `paiement_num_reservation_fkey` | FK | `num_reservation` | `FOREIGN KEY (num_reservation) REFERENCES reservation(num_reservation) → reservation(num_reservation) ; DELETE NO ACTION` | oui |
| `paiement_date_paiement_not_null` | n | `date_paiement` | `NOT NULL date_paiement` | oui |
| `paiement_id_paiement_not_null` | n | `id_paiement` | `NOT NULL id_paiement` | oui |
| `paiement_mode_paiement_not_null` | n | `mode_paiement` | `NOT NULL mode_paiement` | oui |
| `paiement_montant_not_null` | n | `montant` | `NOT NULL montant` | oui |
| `paiement_num_reservation_not_null` | n | `num_reservation` | `NOT NULL num_reservation` | oui |
| `paiement_statut_remboursement_not_null` | n | `statut_remboursement` | `NOT NULL statut_remboursement` | oui |
| `paiement_type_paiement_not_null` | n | `type_paiement` | `NOT NULL type_paiement` | oui |
| `paiement_pkey` | PK | `id_paiement` | `PRIMARY KEY (id_paiement)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `paiement_pkey` | oui | oui | `CREATE UNIQUE INDEX paiement_pkey ON public.paiement USING btree (id_paiement)` |
| `uq_paiement_acompte_reservation` | oui | oui | `CREATE UNIQUE INDEX uq_paiement_acompte_reservation ON public.paiement USING btree (num_reservation) WHERE ((type_paiement)::text = 'acompte'::text)` |
| `uq_paiement_reference_transaction` | oui | oui | `CREATE UNIQUE INDEX uq_paiement_reference_transaction ON public.paiement USING btree (reference_transaction) WHERE (reference_transaction IS NOT NULL)` |

### `planning_shift` — 33 lignes
**Rôle :** Plannings et affectations de service.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_shift` | `bigint` | non | `IDENTITY by default` |
| `id_employe` | `integer` | non | — |
| `jour` | `date` | non | — |
| `heure_debut` | `time without time zone` | non | — |
| `heure_fin` | `time without time zone` | non | — |
| `poste` | `character varying(80)` | non | — |
| `statut` | `character varying(12)` | non | `'planifie'::character varying` |
| `absence` | `boolean` | non | `false` |
| `motif_absence` | `character varying(300)` | oui | — |
| `id_employe_remplacant` | `integer` | oui | — |
| `date_creation` | `timestamp with time zone` | non | `now()` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `planning_shift_check` | CHECK | `heure_fin`, `heure_debut` | `CHECK (heure_fin > heure_debut)` | oui |
| `planning_shift_check1` | CHECK | `id_employe_remplacant`, `absence` | `CHECK (id_employe_remplacant IS NULL OR absence)` | oui |
| `planning_shift_check2` | CHECK | `id_employe_remplacant`, `id_employe` | `CHECK (id_employe_remplacant IS NULL OR id_employe_remplacant <> id_employe)` | oui |
| `planning_shift_statut_check` | CHECK | `statut` | `CHECK (statut::text = ANY (ARRAY['planifie'::character varying::text, 'annulee'::character varying::text]))` | oui |
| `planning_shift_id_employe_fkey` | FK | `id_employe` | `FOREIGN KEY (id_employe) REFERENCES employe(id_employe) ON DELETE RESTRICT → employe(id_employe) ; DELETE RESTRICT` | oui |
| `planning_shift_id_employe_remplacant_fkey` | FK | `id_employe_remplacant` | `FOREIGN KEY (id_employe_remplacant) REFERENCES employe(id_employe) ON DELETE RESTRICT → employe(id_employe) ; DELETE RESTRICT` | oui |
| `planning_shift_absence_not_null` | n | `absence` | `NOT NULL absence` | oui |
| `planning_shift_date_creation_not_null` | n | `date_creation` | `NOT NULL date_creation` | oui |
| `planning_shift_heure_debut_not_null` | n | `heure_debut` | `NOT NULL heure_debut` | oui |
| `planning_shift_heure_fin_not_null` | n | `heure_fin` | `NOT NULL heure_fin` | oui |
| `planning_shift_id_employe_not_null` | n | `id_employe` | `NOT NULL id_employe` | oui |
| `planning_shift_id_shift_not_null` | n | `id_shift` | `NOT NULL id_shift` | oui |
| `planning_shift_jour_not_null` | n | `jour` | `NOT NULL jour` | oui |
| `planning_shift_poste_not_null` | n | `poste` | `NOT NULL poste` | oui |
| `planning_shift_statut_not_null` | n | `statut` | `NOT NULL statut` | oui |
| `planning_shift_pkey` | PK | `id_shift` | `PRIMARY KEY (id_shift)` | oui |
| `planning_shift_id_employe_jour_heure_debut_key` | UNIQUE | `id_employe`, `jour`, `heure_debut` | `UNIQUE (id_employe, jour, heure_debut)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `idx_planning_shift_jour` | non | oui | `CREATE INDEX idx_planning_shift_jour ON public.planning_shift USING btree (jour, heure_debut, id_employe)` |
| `idx_planning_shift_remplacant` | non | oui | `CREATE INDEX idx_planning_shift_remplacant ON public.planning_shift USING btree (id_employe_remplacant, jour, heure_debut) WHERE (id_employe_remplacant IS NOT NULL)` |
| `planning_shift_id_employe_jour_heure_debut_key` | oui | oui | `CREATE UNIQUE INDEX planning_shift_id_employe_jour_heure_debut_key ON public.planning_shift USING btree (id_employe, jour, heure_debut)` |
| `planning_shift_pkey` | oui | oui | `CREATE UNIQUE INDEX planning_shift_pkey ON public.planning_shift USING btree (id_shift)` |

### `reclamation` — 39 lignes
**Rôle :** Réclamations, remarques et contacts clients.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_reclamation` | `integer` | non | `nextval('reclamation_id_reclamation_seq'::regclass)` |
| `id_client` | `integer` | oui | — |
| `id_employe` | `integer` | oui | — |
| `type_concerne` | `character varying(20)` | non | — |
| `message` | `character varying(1500)` | non | — |
| `date_reclamation` | `timestamp without time zone` | non | `now()` |
| `statut` | `character varying(10)` | non | `'ouverte'::character varying` |
| `type_interaction` | `character varying(15)` | non | `'reclamation'::character varying` |
| `nom_contact` | `character varying(120)` | oui | — |
| `email_contact` | `character varying(120)` | oui | — |
| `consentement` | `boolean` | oui | — |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `ck_reclamation_contact` | CHECK | `id_client`, `type_interaction`, `nom_contact`, `email_contact` | `CHECK (id_client IS NOT NULL OR (type_interaction::text = ANY (ARRAY['contact'::character varying::text, 'newsletter'::character varying::text])) AND length(TRIM(BOTH FROM COALESCE(nom_contact, ''::character varying))) > 0 AND length(TRIM(BOTH FROM COALESCE(email_contact, ''::character varying))) > 0)` | oui |
| `ck_reclamation_interaction` | CHECK | `type_interaction` | `CHECK (type_interaction::text = ANY (ARRAY['reclamation'::character varying::text, 'remarque'::character varying::text, 'contact'::character varying::text, 'newsletter'::character varying::text]))` | oui |
| `reclamation_statut_check` | CHECK | `statut` | `CHECK (statut::text = ANY (ARRAY['ouverte'::character varying::text, 'en_cours'::character varying::text, 'resolue'::character varying::text]))` | oui |
| `reclamation_id_client_fkey` | FK | `id_client` | `FOREIGN KEY (id_client) REFERENCES client(id_client) → client(id_client) ; DELETE NO ACTION` | oui |
| `reclamation_id_employe_fkey` | FK | `id_employe` | `FOREIGN KEY (id_employe) REFERENCES employe(id_employe) → employe(id_employe) ; DELETE NO ACTION` | oui |
| `reclamation_date_reclamation_not_null` | n | `date_reclamation` | `NOT NULL date_reclamation` | oui |
| `reclamation_id_reclamation_not_null` | n | `id_reclamation` | `NOT NULL id_reclamation` | oui |
| `reclamation_message_not_null` | n | `message` | `NOT NULL message` | oui |
| `reclamation_statut_not_null` | n | `statut` | `NOT NULL statut` | oui |
| `reclamation_type_concerne_not_null` | n | `type_concerne` | `NOT NULL type_concerne` | oui |
| `reclamation_type_interaction_not_null` | n | `type_interaction` | `NOT NULL type_interaction` | oui |
| `reclamation_pkey` | PK | `id_reclamation` | `PRIMARY KEY (id_reclamation)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `reclamation_pkey` | oui | oui | `CREATE UNIQUE INDEX reclamation_pkey ON public.reclamation USING btree (id_reclamation)` |

### `reservation` — 65 lignes
**Rôle :** Réservations de chambres et règles de séjour.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `num_reservation` | `integer` | non | `nextval('reservation_num_reservation_seq'::regclass)` |
| `id_client` | `integer` | non | — |
| `id_categorie` | `integer` | non | — |
| `num_chambre` | `integer` | oui | — |
| `id_forfait` | `integer` | oui | — |
| `id_employe` | `integer` | oui | — |
| `date_reservation` | `timestamp without time zone` | non | `now()` |
| `date_arrivee` | `date` | non | — |
| `date_depart` | `date` | non | — |
| `nb_adultes` | `smallint` | non | — |
| `nb_enfants` | `smallint` | non | `0` |
| `statut` | `character varying(12)` | non | `'en_attente'::character varying` |
| `montant_prevu` | `numeric(10,2)` | non | `0` |
| `remarques` | `text` | oui | — |
| `id_offre` | `integer` | oui | — |
| `montant_remise` | `numeric(10,2)` | non | `0` |
| `annule_par` | `character varying(12)` | oui | — |
| `motif_annulation` | `text` | oui | — |
| `date_annulation` | `timestamp with time zone` | oui | — |
| `nb_chambres` | `smallint` | non | `1` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `ck_reservation_annulation` | CHECK | `annule_par` | `CHECK (annule_par IS NULL OR (annule_par::text = ANY (ARRAY['client'::character varying::text, 'hotel'::character varying::text, 'employe'::character varying::text])))` | oui |
| `ck_reservation_remise` | CHECK | `montant_remise` | `CHECK (montant_remise >= 0::numeric)` | oui |
| `reservation_check` | CHECK | `date_depart`, `date_arrivee` | `CHECK (date_depart > date_arrivee)` | oui |
| `reservation_montant_prevu_check` | CHECK | `montant_prevu` | `CHECK (montant_prevu >= 0::numeric)` | oui |
| `reservation_nb_adultes_check` | CHECK | `nb_adultes` | `CHECK (nb_adultes >= 1)` | oui |
| `reservation_nb_chambres_check` | CHECK | `nb_chambres` | `CHECK (nb_chambres >= 1 AND nb_chambres <= 4)` | oui |
| `reservation_nb_enfants_check` | CHECK | `nb_enfants` | `CHECK (nb_enfants >= 0)` | oui |
| `reservation_statut_check` | CHECK | `statut` | `CHECK (statut::text = ANY (ARRAY['en_attente'::character varying::text, 'confirmee'::character varying::text, 'en_cours'::character varying::text, 'terminee'::character varying::text, 'annulee'::character varying::text]))` | oui |
| `fk_reservation_offre` | FK | `id_offre` | `FOREIGN KEY (id_offre) REFERENCES offre(id_offre) ON DELETE RESTRICT → offre(id_offre) ; DELETE RESTRICT` | oui |
| `reservation_id_categorie_fkey` | FK | `id_categorie` | `FOREIGN KEY (id_categorie) REFERENCES categorie_chambre(id_categorie) → categorie_chambre(id_categorie) ; DELETE NO ACTION` | oui |
| `reservation_id_client_fkey` | FK | `id_client` | `FOREIGN KEY (id_client) REFERENCES client(id_client) → client(id_client) ; DELETE NO ACTION` | oui |
| `reservation_id_employe_fkey` | FK | `id_employe` | `FOREIGN KEY (id_employe) REFERENCES employe(id_employe) → employe(id_employe) ; DELETE NO ACTION` | oui |
| `reservation_id_forfait_fkey` | FK | `id_forfait` | `FOREIGN KEY (id_forfait) REFERENCES forfait(id_forfait) → forfait(id_forfait) ; DELETE NO ACTION` | oui |
| `reservation_num_chambre_fkey` | FK | `num_chambre` | `FOREIGN KEY (num_chambre) REFERENCES chambre(num_chambre) → chambre(num_chambre) ; DELETE NO ACTION` | oui |
| `reservation_date_arrivee_not_null` | n | `date_arrivee` | `NOT NULL date_arrivee` | oui |
| `reservation_date_depart_not_null` | n | `date_depart` | `NOT NULL date_depart` | oui |
| `reservation_date_reservation_not_null` | n | `date_reservation` | `NOT NULL date_reservation` | oui |
| `reservation_id_categorie_not_null` | n | `id_categorie` | `NOT NULL id_categorie` | oui |
| `reservation_id_client_not_null` | n | `id_client` | `NOT NULL id_client` | oui |
| `reservation_montant_prevu_not_null` | n | `montant_prevu` | `NOT NULL montant_prevu` | oui |
| `reservation_montant_remise_not_null` | n | `montant_remise` | `NOT NULL montant_remise` | oui |
| `reservation_nb_adultes_not_null` | n | `nb_adultes` | `NOT NULL nb_adultes` | oui |
| `reservation_nb_chambres_not_null` | n | `nb_chambres` | `NOT NULL nb_chambres` | oui |
| `reservation_nb_enfants_not_null` | n | `nb_enfants` | `NOT NULL nb_enfants` | oui |
| `reservation_num_reservation_not_null` | n | `num_reservation` | `NOT NULL num_reservation` | oui |
| `reservation_statut_not_null` | n | `statut` | `NOT NULL statut` | oui |
| `reservation_pkey` | PK | `num_reservation` | `PRIMARY KEY (num_reservation)` | oui |
| `reservation_num_chambre_active_daterange_excl` | EXCLUDE | `num_chambre` | `EXCLUDE USING gist (num_chambre WITH =, daterange(date_arrivee, date_depart, '[)'::text) WITH &&) WHERE (statut::text = ANY (ARRAY['en_attente'::character varying::text, 'confirmee'::character varying::text, 'en_cours'::character varying::text]))` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `idx_reservation_category_period` | non | oui | `CREATE INDEX idx_reservation_category_period ON public.reservation USING btree (id_categorie, date_arrivee, date_depart) WHERE ((statut)::text = ANY (ARRAY[('en_attente'::character varying)::text, ('confirmee'::character varying)::text, ('en_cours'::character varying)::text]))` |
| `idx_reservation_client` | non | oui | `CREATE INDEX idx_reservation_client ON public.reservation USING btree (id_client)` |
| `idx_reservation_dates` | non | oui | `CREATE INDEX idx_reservation_dates ON public.reservation USING btree (date_arrivee, date_depart)` |
| `reservation_num_chambre_active_daterange_excl` | non | oui | `CREATE INDEX reservation_num_chambre_active_daterange_excl ON public.reservation USING gist (num_chambre, daterange(date_arrivee, date_depart, '[)'::text)) WHERE ((statut)::text = ANY (ARRAY[('en_attente'::character varying)::text, ('confirmee'::character varying)::text, ('en_cours'::character varying)::text]))` |
| `reservation_pkey` | oui | oui | `CREATE UNIQUE INDEX reservation_pkey ON public.reservation USING btree (num_reservation)` |

### `reservation_restaurant` — 3 lignes
**Rôle :** Réservations restaurant et bar.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_reservation_restaurant` | `integer` | non | `IDENTITY always` |
| `id_client` | `integer` | non | — |
| `num_sejour` | `integer` | oui | — |
| `lieu` | `character varying(20)` | non | — |
| `date_reservation` | `date` | non | — |
| `heure_reservation` | `time without time zone` | non | — |
| `nb_personnes` | `smallint` | non | — |
| `allergies` | `character varying(600)` | oui | — |
| `remarques` | `character varying(1500)` | oui | — |
| `statut` | `character varying(15)` | non | `'demandee'::character varying` |
| `total_precommande` | `numeric(10,2)` | non | `0` |
| `date_creation` | `timestamp without time zone` | non | `now()` |
| `date_modification` | `timestamp without time zone` | non | `now()` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `reservation_restaurant_lieu_check` | CHECK | `lieu` | `CHECK (lieu::text = ANY (ARRAY['restaurant'::character varying, 'bar'::character varying, 'chambre'::character varying]::text[]))` | oui |
| `reservation_restaurant_nb_personnes_check` | CHECK | `nb_personnes` | `CHECK (nb_personnes >= 1 AND nb_personnes <= 12)` | oui |
| `reservation_restaurant_statut_check` | CHECK | `statut` | `CHECK (statut::text = ANY (ARRAY['demandee'::character varying, 'confirmee'::character varying, 'annulee'::character varying, 'terminee'::character varying]::text[]))` | oui |
| `reservation_restaurant_total_precommande_check` | CHECK | `total_precommande` | `CHECK (total_precommande >= 0::numeric)` | oui |
| `reservation_restaurant_id_client_fkey` | FK | `id_client` | `FOREIGN KEY (id_client) REFERENCES client(id_client) → client(id_client) ; DELETE NO ACTION` | oui |
| `reservation_restaurant_num_sejour_fkey` | FK | `num_sejour` | `FOREIGN KEY (num_sejour) REFERENCES sejour(num_sejour) → sejour(num_sejour) ; DELETE NO ACTION` | oui |
| `reservation_restaurant_date_creation_not_null` | n | `date_creation` | `NOT NULL date_creation` | oui |
| `reservation_restaurant_date_modification_not_null` | n | `date_modification` | `NOT NULL date_modification` | oui |
| `reservation_restaurant_date_reservation_not_null` | n | `date_reservation` | `NOT NULL date_reservation` | oui |
| `reservation_restaurant_heure_reservation_not_null` | n | `heure_reservation` | `NOT NULL heure_reservation` | oui |
| `reservation_restaurant_id_client_not_null` | n | `id_client` | `NOT NULL id_client` | oui |
| `reservation_restaurant_id_reservation_restaurant_not_null` | n | `id_reservation_restaurant` | `NOT NULL id_reservation_restaurant` | oui |
| `reservation_restaurant_lieu_not_null` | n | `lieu` | `NOT NULL lieu` | oui |
| `reservation_restaurant_nb_personnes_not_null` | n | `nb_personnes` | `NOT NULL nb_personnes` | oui |
| `reservation_restaurant_statut_not_null` | n | `statut` | `NOT NULL statut` | oui |
| `reservation_restaurant_total_precommande_not_null` | n | `total_precommande` | `NOT NULL total_precommande` | oui |
| `reservation_restaurant_pkey` | PK | `id_reservation_restaurant` | `PRIMARY KEY (id_reservation_restaurant)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `idx_reservation_restaurant_client_date` | non | oui | `CREATE INDEX idx_reservation_restaurant_client_date ON public.reservation_restaurant USING btree (id_client, date_reservation)` |
| `idx_reservation_restaurant_lieu_date` | non | oui | `CREATE INDEX idx_reservation_restaurant_lieu_date ON public.reservation_restaurant USING btree (lieu, date_reservation, heure_reservation)` |
| `reservation_restaurant_pkey` | oui | oui | `CREATE UNIQUE INDEX reservation_restaurant_pkey ON public.reservation_restaurant USING btree (id_reservation_restaurant)` |

### `reservation_restaurant_article` — 0 lignes
**Rôle :** Détails des articles associés aux commandes/réservations restaurant.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_reservation_restaurant_article` | `integer` | non | `IDENTITY always` |
| `id_reservation_restaurant` | `integer` | non | — |
| `id_carte_item` | `integer` | non | — |
| `quantite` | `smallint` | non | — |
| `prix_applique` | `numeric(8,2)` | non | — |
| `total` | `numeric(10,2)` | non | — |
| `actif` | `boolean` | non | `true` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `reservation_restaurant_article_prix_applique_check` | CHECK | `prix_applique` | `CHECK (prix_applique >= 0::numeric)` | oui |
| `reservation_restaurant_article_quantite_check` | CHECK | `quantite` | `CHECK (quantite > 0)` | oui |
| `reservation_restaurant_article_total_check` | CHECK | `total` | `CHECK (total >= 0::numeric)` | oui |
| `reservation_restaurant_article_id_carte_item_fkey` | FK | `id_carte_item` | `FOREIGN KEY (id_carte_item) REFERENCES carte_item(id_item) → carte_item(id_item) ; DELETE NO ACTION` | oui |
| `reservation_restaurant_article_id_reservation_restaurant_fkey` | FK | `id_reservation_restaurant` | `FOREIGN KEY (id_reservation_restaurant) REFERENCES reservation_restaurant(id_reservation_restaurant) → reservation_restaurant(id_reservation_restaurant) ; DELETE NO ACTION` | oui |
| `reservation_restaurant_arti_id_reservation_restaurant__not_null` | n | `id_reservation_restaurant_article` | `NOT NULL id_reservation_restaurant_article` | oui |
| `reservation_restaurant_artic_id_reservation_restaurant_not_null` | n | `id_reservation_restaurant` | `NOT NULL id_reservation_restaurant` | oui |
| `reservation_restaurant_article_actif_not_null` | n | `actif` | `NOT NULL actif` | oui |
| `reservation_restaurant_article_id_carte_item_not_null` | n | `id_carte_item` | `NOT NULL id_carte_item` | oui |
| `reservation_restaurant_article_prix_applique_not_null` | n | `prix_applique` | `NOT NULL prix_applique` | oui |
| `reservation_restaurant_article_quantite_not_null` | n | `quantite` | `NOT NULL quantite` | oui |
| `reservation_restaurant_article_total_not_null` | n | `total` | `NOT NULL total` | oui |
| `reservation_restaurant_article_pkey` | PK | `id_reservation_restaurant_article` | `PRIMARY KEY (id_reservation_restaurant_article)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `reservation_restaurant_article_pkey` | oui | oui | `CREATE UNIQUE INDEX reservation_restaurant_article_pkey ON public.reservation_restaurant_article USING btree (id_reservation_restaurant_article)` |

### `reservation_spa` — 0 lignes
**Rôle :** Réservations de prestations spa.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_reservation_spa` | `integer` | non | `IDENTITY always` |
| `id_client` | `integer` | non | — |
| `num_sejour` | `integer` | non | — |
| `id_service` | `integer` | non | — |
| `date_heure` | `timestamp without time zone` | non | — |
| `nb_personnes` | `smallint` | non | — |
| `statut` | `character varying(15)` | non | `'demandee'::character varying` |
| `date_creation` | `timestamp without time zone` | non | `now()` |
| `date_modification` | `timestamp without time zone` | non | `now()` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `reservation_spa_nb_personnes_check` | CHECK | `nb_personnes` | `CHECK (nb_personnes >= 1 AND nb_personnes <= 12)` | oui |
| `reservation_spa_statut_check` | CHECK | `statut` | `CHECK (statut::text = ANY (ARRAY['demandee'::character varying, 'confirmee'::character varying, 'en_cours'::character varying, 'terminee'::character varying, 'annulee'::character varying]::text[]))` | oui |
| `reservation_spa_id_client_fkey` | FK | `id_client` | `FOREIGN KEY (id_client) REFERENCES client(id_client) → client(id_client) ; DELETE NO ACTION` | oui |
| `reservation_spa_id_service_fkey` | FK | `id_service` | `FOREIGN KEY (id_service) REFERENCES service(id_service) → service(id_service) ; DELETE NO ACTION` | oui |
| `reservation_spa_num_sejour_fkey` | FK | `num_sejour` | `FOREIGN KEY (num_sejour) REFERENCES sejour(num_sejour) → sejour(num_sejour) ; DELETE NO ACTION` | oui |
| `reservation_spa_date_creation_not_null` | n | `date_creation` | `NOT NULL date_creation` | oui |
| `reservation_spa_date_heure_not_null` | n | `date_heure` | `NOT NULL date_heure` | oui |
| `reservation_spa_date_modification_not_null` | n | `date_modification` | `NOT NULL date_modification` | oui |
| `reservation_spa_id_client_not_null` | n | `id_client` | `NOT NULL id_client` | oui |
| `reservation_spa_id_reservation_spa_not_null` | n | `id_reservation_spa` | `NOT NULL id_reservation_spa` | oui |
| `reservation_spa_id_service_not_null` | n | `id_service` | `NOT NULL id_service` | oui |
| `reservation_spa_nb_personnes_not_null` | n | `nb_personnes` | `NOT NULL nb_personnes` | oui |
| `reservation_spa_num_sejour_not_null` | n | `num_sejour` | `NOT NULL num_sejour` | oui |
| `reservation_spa_statut_not_null` | n | `statut` | `NOT NULL statut` | oui |
| `reservation_spa_pkey` | PK | `id_reservation_spa` | `PRIMARY KEY (id_reservation_spa)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `idx_reservation_spa_client` | non | oui | `CREATE INDEX idx_reservation_spa_client ON public.reservation_spa USING btree (id_client, date_heure)` |
| `idx_reservation_spa_service_date` | non | oui | `CREATE INDEX idx_reservation_spa_service_date ON public.reservation_spa USING btree (id_service, date_heure)` |
| `reservation_spa_pkey` | oui | oui | `CREATE UNIQUE INDEX reservation_spa_pkey ON public.reservation_spa USING btree (id_reservation_spa)` |

### `restaurant_parametre` — 3 lignes
**Rôle :** Paramètres d’exploitation du restaurant.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `lieu` | `character varying(20)` | non | — |
| `heure_ouverture` | `time without time zone` | non | — |
| `heure_fermeture` | `time without time zone` | non | — |
| `capacite` | `integer` | non | — |
| `duree_minutes` | `integer` | non | — |
| `actif` | `boolean` | non | `true` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `restaurant_parametre_capacite_check` | CHECK | `capacite` | `CHECK (capacite > 0)` | oui |
| `restaurant_parametre_duree_minutes_check` | CHECK | `duree_minutes` | `CHECK (duree_minutes > 0)` | oui |
| `restaurant_parametre_lieu_check` | CHECK | `lieu` | `CHECK (lieu::text = ANY (ARRAY['restaurant'::character varying, 'bar'::character varying, 'chambre'::character varying]::text[]))` | oui |
| `restaurant_parametre_actif_not_null` | n | `actif` | `NOT NULL actif` | oui |
| `restaurant_parametre_capacite_not_null` | n | `capacite` | `NOT NULL capacite` | oui |
| `restaurant_parametre_duree_minutes_not_null` | n | `duree_minutes` | `NOT NULL duree_minutes` | oui |
| `restaurant_parametre_heure_fermeture_not_null` | n | `heure_fermeture` | `NOT NULL heure_fermeture` | oui |
| `restaurant_parametre_heure_ouverture_not_null` | n | `heure_ouverture` | `NOT NULL heure_ouverture` | oui |
| `restaurant_parametre_lieu_not_null` | n | `lieu` | `NOT NULL lieu` | oui |
| `restaurant_parametre_pkey` | PK | `lieu` | `PRIMARY KEY (lieu)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `restaurant_parametre_pkey` | oui | oui | `CREATE UNIQUE INDEX restaurant_parametre_pkey ON public.restaurant_parametre USING btree (lieu)` |

### `role` — 15 lignes
**Rôle :** Rôles du système.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_role` | `integer` | non | `nextval('role_id_role_seq'::regclass)` |
| `code_role` | `character varying(20)` | non | — |
| `libelle` | `character varying(60)` | non | — |
| `departement` | `character varying(40)` | non | — |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `role_code_role_not_null` | n | `code_role` | `NOT NULL code_role` | oui |
| `role_departement_not_null` | n | `departement` | `NOT NULL departement` | oui |
| `role_id_role_not_null` | n | `id_role` | `NOT NULL id_role` | oui |
| `role_libelle_not_null` | n | `libelle` | `NOT NULL libelle` | oui |
| `role_pkey` | PK | `id_role` | `PRIMARY KEY (id_role)` | oui |
| `role_code_role_key` | UNIQUE | `code_role` | `UNIQUE (code_role)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `role_code_role_key` | oui | oui | `CREATE UNIQUE INDEX role_code_role_key ON public.role USING btree (code_role)` |
| `role_pkey` | oui | oui | `CREATE UNIQUE INDEX role_pkey ON public.role USING btree (id_role)` |

### `role_permission` — 42 lignes
**Rôle :** Permissions attribuées aux rôles.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_role` | `integer` | non | — |
| `code_permission` | `character varying(40)` | non | — |
| `actif` | `boolean` | non | `true` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `role_permission_code_permission_check` | CHECK | `code_permission` | `CHECK (code_permission::text = ANY (ARRAY['users.manage'::character varying::text, 'roles.view'::character varying::text, 'logs.view'::character varying::text, 'stats.global'::character varying::text, 'finance.view'::character varying::text, 'bookings.manage'::character varying::text, 'bookings.view'::character varying::text, 'frontdesk.manage'::character varying::text, 'charges.add'::character varying::text, 'rooms.status'::character varying::text, 'laundry.manage'::character varying::text, 'requests.manage'::character varying::text, 'shifts.manage'::character varying::text]))` | oui |
| `role_permission_id_role_fkey` | FK | `id_role` | `FOREIGN KEY (id_role) REFERENCES role(id_role) ON DELETE RESTRICT → role(id_role) ; DELETE RESTRICT` | oui |
| `role_permission_actif_not_null` | n | `actif` | `NOT NULL actif` | oui |
| `role_permission_code_permission_not_null` | n | `code_permission` | `NOT NULL code_permission` | oui |
| `role_permission_id_role_not_null` | n | `id_role` | `NOT NULL id_role` | oui |
| `role_permission_pkey` | PK | `id_role`, `code_permission` | `PRIMARY KEY (id_role, code_permission)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `role_permission_pkey` | oui | oui | `CREATE UNIQUE INDEX role_permission_pkey ON public.role_permission USING btree (id_role, code_permission)` |

### `saison` — 15 lignes
**Rôle :** Périodes tarifaires saisonnières.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_saison` | `integer` | non | `nextval('saison_id_saison_seq'::regclass)` |
| `libelle` | `character varying(60)` | non | — |
| `date_debut` | `date` | non | — |
| `date_fin` | `date` | non | — |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `ck_saison_dates_strict` | CHECK | `date_fin`, `date_debut` | `CHECK (date_fin > date_debut)` | oui |
| `saison_check` | CHECK | `date_fin`, `date_debut` | `CHECK (date_fin >= date_debut)` | oui |
| `saison_date_debut_not_null` | n | `date_debut` | `NOT NULL date_debut` | oui |
| `saison_date_fin_not_null` | n | `date_fin` | `NOT NULL date_fin` | oui |
| `saison_id_saison_not_null` | n | `id_saison` | `NOT NULL id_saison` | oui |
| `saison_libelle_not_null` | n | `libelle` | `NOT NULL libelle` | oui |
| `saison_pkey` | PK | `id_saison` | `PRIMARY KEY (id_saison)` | oui |
| `saison_libelle_key` | UNIQUE | `libelle` | `UNIQUE (libelle)` | oui |
| `saison_daterange_excl` | EXCLUDE |  | `EXCLUDE USING gist (daterange(date_debut, date_fin, '[]'::text) WITH &&)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `saison_daterange_excl` | non | oui | `CREATE INDEX saison_daterange_excl ON public.saison USING gist (daterange(date_debut, date_fin, '[]'::text))` |
| `saison_libelle_key` | oui | oui | `CREATE UNIQUE INDEX saison_libelle_key ON public.saison USING btree (libelle)` |
| `saison_pkey` | oui | oui | `CREATE UNIQUE INDEX saison_pkey ON public.saison USING btree (id_saison)` |

### `sejour` — 11 lignes
**Rôle :** Séjours issus des réservations.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `num_sejour` | `integer` | non | `nextval('sejour_num_sejour_seq'::regclass)` |
| `num_reservation` | `integer` | non | — |
| `id_employe_arrivee` | `integer` | non | — |
| `id_employe_depart` | `integer` | oui | — |
| `date_checkin` | `timestamp without time zone` | non | `now()` |
| `date_checkout` | `timestamp without time zone` | oui | — |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `sejour_check` | CHECK | `date_checkout`, `date_checkin` | `CHECK (date_checkout IS NULL OR date_checkout >= date_checkin)` | oui |
| `sejour_check1` | CHECK | `date_checkout`, `id_employe_depart` | `CHECK ((date_checkout IS NULL) = (id_employe_depart IS NULL))` | oui |
| `sejour_id_employe_arrivee_fkey` | FK | `id_employe_arrivee` | `FOREIGN KEY (id_employe_arrivee) REFERENCES employe(id_employe) → employe(id_employe) ; DELETE NO ACTION` | oui |
| `sejour_id_employe_depart_fkey` | FK | `id_employe_depart` | `FOREIGN KEY (id_employe_depart) REFERENCES employe(id_employe) → employe(id_employe) ; DELETE NO ACTION` | oui |
| `sejour_num_reservation_fkey` | FK | `num_reservation` | `FOREIGN KEY (num_reservation) REFERENCES reservation(num_reservation) → reservation(num_reservation) ; DELETE NO ACTION` | oui |
| `sejour_date_checkin_not_null` | n | `date_checkin` | `NOT NULL date_checkin` | oui |
| `sejour_id_employe_arrivee_not_null` | n | `id_employe_arrivee` | `NOT NULL id_employe_arrivee` | oui |
| `sejour_num_reservation_not_null` | n | `num_reservation` | `NOT NULL num_reservation` | oui |
| `sejour_num_sejour_not_null` | n | `num_sejour` | `NOT NULL num_sejour` | oui |
| `sejour_pkey` | PK | `num_sejour` | `PRIMARY KEY (num_sejour)` | oui |
| `sejour_num_reservation_key` | UNIQUE | `num_reservation` | `UNIQUE (num_reservation)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `sejour_num_reservation_key` | oui | oui | `CREATE UNIQUE INDEX sejour_num_reservation_key ON public.sejour USING btree (num_reservation)` |
| `sejour_pkey` | oui | oui | `CREATE UNIQUE INDEX sejour_pkey ON public.sejour USING btree (num_sejour)` |

### `service` — 19 lignes
**Rôle :** Catalogue des services de l’hôtel.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_service` | `integer` | non | `nextval('service_id_service_seq'::regclass)` |
| `id_hotel` | `integer` | non | — |
| `libelle` | `character varying(80)` | non | — |
| `type_service` | `character varying(20)` | non | — |
| `prix_unitaire` | `numeric(8,2)` | non | — |
| `disponible` | `boolean` | non | `true` |
| `image_url` | `character varying(300)` | oui | — |
| `description` | `text` | oui | — |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `service_prix_unitaire_check` | CHECK | `prix_unitaire` | `CHECK (prix_unitaire >= 0::numeric)` | oui |
| `service_type_service_check` | CHECK | `type_service` | `CHECK (type_service::text = ANY (ARRAY['restaurant'::character varying::text, 'spa'::character varying::text, 'blanchisserie'::character varying::text, 'chambre'::character varying::text, 'reception'::character varying::text, 'autre'::character varying::text]))` | oui |
| `service_id_hotel_fkey` | FK | `id_hotel` | `FOREIGN KEY (id_hotel) REFERENCES hotel(id_hotel) → hotel(id_hotel) ; DELETE NO ACTION` | oui |
| `service_disponible_not_null` | n | `disponible` | `NOT NULL disponible` | oui |
| `service_id_hotel_not_null` | n | `id_hotel` | `NOT NULL id_hotel` | oui |
| `service_id_service_not_null` | n | `id_service` | `NOT NULL id_service` | oui |
| `service_libelle_not_null` | n | `libelle` | `NOT NULL libelle` | oui |
| `service_prix_unitaire_not_null` | n | `prix_unitaire` | `NOT NULL prix_unitaire` | oui |
| `service_type_service_not_null` | n | `type_service` | `NOT NULL type_service` | oui |
| `service_pkey` | PK | `id_service` | `PRIMARY KEY (id_service)` | oui |
| `service_libelle_key` | UNIQUE | `libelle` | `UNIQUE (libelle)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `service_libelle_key` | oui | oui | `CREATE UNIQUE INDEX service_libelle_key ON public.service USING btree (libelle)` |
| `service_pkey` | oui | oui | `CREATE UNIQUE INDEX service_pkey ON public.service USING btree (id_service)` |

### `spa_parametre` — 8 lignes
**Rôle :** Paramètres et disponibilité des soins spa.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_service` | `integer` | non | — |
| `duree_minutes` | `smallint` | non | — |
| `heure_ouverture` | `time without time zone` | non | — |
| `heure_fermeture` | `time without time zone` | non | — |
| `capacite` | `smallint` | non | — |
| `est_exemple` | `boolean` | non | `true` |
| `conditions` | `character varying(600)` | oui | — |
| `description` | `text` | oui | — |
| `categorie` | `character varying(60)` | oui | — |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `spa_parametre_capacite_check` | CHECK | `capacite` | `CHECK (capacite > 0)` | oui |
| `spa_parametre_duree_minutes_check` | CHECK | `duree_minutes` | `CHECK (duree_minutes > 0)` | oui |
| `spa_parametre_horaires_check` | CHECK | `heure_fermeture`, `heure_ouverture` | `CHECK (heure_fermeture > heure_ouverture)` | oui |
| `spa_parametre_id_service_fkey` | FK | `id_service` | `FOREIGN KEY (id_service) REFERENCES service(id_service) → service(id_service) ; DELETE NO ACTION` | oui |
| `spa_parametre_capacite_not_null` | n | `capacite` | `NOT NULL capacite` | oui |
| `spa_parametre_duree_minutes_not_null` | n | `duree_minutes` | `NOT NULL duree_minutes` | oui |
| `spa_parametre_est_exemple_not_null` | n | `est_exemple` | `NOT NULL est_exemple` | oui |
| `spa_parametre_heure_fermeture_not_null` | n | `heure_fermeture` | `NOT NULL heure_fermeture` | oui |
| `spa_parametre_heure_ouverture_not_null` | n | `heure_ouverture` | `NOT NULL heure_ouverture` | oui |
| `spa_parametre_id_service_not_null` | n | `id_service` | `NOT NULL id_service` | oui |
| `spa_parametre_pkey` | PK | `id_service` | `PRIMARY KEY (id_service)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `spa_parametre_pkey` | oui | oui | `CREATE UNIQUE INDEX spa_parametre_pkey ON public.spa_parametre USING btree (id_service)` |

### `tarif_lavage` — 18 lignes
**Rôle :** Tarifs de blanchisserie.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_article` | `integer` | non | — |
| `id_service` | `integer` | non | — |
| `prix` | `numeric(8,2)` | non | — |
| `express_supplement` | `numeric(8,2)` | non | `0` |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `tarif_lavage_express_supplement_check` | CHECK | `express_supplement` | `CHECK (express_supplement >= 0::numeric)` | oui |
| `tarif_lavage_prix_check` | CHECK | `prix` | `CHECK (prix >= 0::numeric)` | oui |
| `tarif_lavage_id_article_fkey` | FK | `id_article` | `FOREIGN KEY (id_article) REFERENCES article_lavage(id_article) → article_lavage(id_article) ; DELETE NO ACTION` | oui |
| `tarif_lavage_id_service_fkey` | FK | `id_service` | `FOREIGN KEY (id_service) REFERENCES service(id_service) → service(id_service) ; DELETE NO ACTION` | oui |
| `tarif_lavage_express_supplement_not_null` | n | `express_supplement` | `NOT NULL express_supplement` | oui |
| `tarif_lavage_id_article_not_null` | n | `id_article` | `NOT NULL id_article` | oui |
| `tarif_lavage_id_service_not_null` | n | `id_service` | `NOT NULL id_service` | oui |
| `tarif_lavage_prix_not_null` | n | `prix` | `NOT NULL prix` | oui |
| `tarif_lavage_pkey` | PK | `id_article`, `id_service` | `PRIMARY KEY (id_article, id_service)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `tarif_lavage_pkey` | oui | oui | `CREATE UNIQUE INDEX tarif_lavage_pkey ON public.tarif_lavage USING btree (id_article, id_service)` |

### `tarifer` — 85 lignes
**Rôle :** Association de tarification des articles/services.

| Colonne | Type | NULL | Défaut / génération |
|---|---|:---:|---|
| `id_categorie` | `integer` | non | — |
| `id_saison` | `integer` | non | — |
| `prix_nuit` | `numeric(8,2)` | non | — |

**Contraintes**

| Nom | Type | Colonnes | Référence / définition | Validée |
|---|---|---|---|:---:|
| `tarifer_prix_nuit_check` | CHECK | `prix_nuit` | `CHECK (prix_nuit > 0::numeric)` | oui |
| `tarifer_id_categorie_fkey` | FK | `id_categorie` | `FOREIGN KEY (id_categorie) REFERENCES categorie_chambre(id_categorie) → categorie_chambre(id_categorie) ; DELETE NO ACTION` | oui |
| `tarifer_id_saison_fkey` | FK | `id_saison` | `FOREIGN KEY (id_saison) REFERENCES saison(id_saison) → saison(id_saison) ; DELETE NO ACTION` | oui |
| `tarifer_id_categorie_not_null` | n | `id_categorie` | `NOT NULL id_categorie` | oui |
| `tarifer_id_saison_not_null` | n | `id_saison` | `NOT NULL id_saison` | oui |
| `tarifer_prix_nuit_not_null` | n | `prix_nuit` | `NOT NULL prix_nuit` | oui |
| `tarifer_pkey` | PK | `id_categorie`, `id_saison` | `PRIMARY KEY (id_categorie, id_saison)` | oui |

**Index**

| Nom | Unique | Valide | Définition |
|---|:---:|:---:|---|
| `tarifer_pkey` | oui | oui | `CREATE UNIQUE INDEX tarifer_pkey ON public.tarifer USING btree (id_categorie, id_saison)` |

## 3. Relations et cardinalités Merise

Pour chaque FK, la cardinalité côté enfant est **1..1** si ses colonnes sont NOT NULL, sinon **0..1**. Côté parent, c’est **0..1** si la FK est couverte par une contrainte UNIQUE exacte, sinon **0..N**. Les minimums côté parent ne sont pas imposés par une FK et sont donc laissés → zéro sauf règle métier distincte. Les cardinalités issues d’une table d’association sont des déductions du schéma, pas une preuve de participation obligatoire.

### Associations FK

| Table enfant | FK | Cardinalité enfant → parent | Cardinalité parent → enfant | Type |
|---|---|---|---|---|
| `avis` | `avis_num_sejour_fkey` | 1..1 | 0..1 | SIMPLE; DELETE NO ACTION |
| `categorie_chambre` | `categorie_chambre_id_hotel_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `chambre` | `chambre_id_categorie_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `client` | `client_id_compte_fkey` | 0..1 | 0..1 | SIMPLE; DELETE NO ACTION |
| `client_option` | `client_option_id_categorie_fkey` | 0..1 | 0..N | SIMPLE; DELETE RESTRICT |
| `client_option` | `client_option_id_client_fkey` | 1..1 | 0..N | SIMPLE; DELETE RESTRICT |
| `code_otp` | `code_otp_id_compte_fkey` | 1..1 | 0..N | SIMPLE; DELETE CASCADE |
| `comprendre` | `comprendre_id_forfait_fkey` | 1..1 | 0..N | SIMPLE; DELETE CASCADE |
| `comprendre` | `comprendre_id_service_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `consommer` | `consommer_id_article_lavage_fkey` | 0..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `consommer` | `consommer_id_commande_fkey` | 0..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `consommer` | `consommer_id_service_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `consommer` | `consommer_num_sejour_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `demande_lavage` | `demande_lavage_id_client_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `demande_lavage` | `demande_lavage_num_sejour_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `employe` | `employe_id_compte_fkey` | 1..1 | 0..1 | SIMPLE; DELETE NO ACTION |
| `employe` | `employe_id_hotel_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `employe` | `employe_id_role_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `employe_compte` | `employe_compte_id_compte_fkey` | 1..1 | 0..1 | SIMPLE; DELETE CASCADE |
| `employe_compte` | `employe_compte_id_employe_fkey` | 1..1 | 0..N | SIMPLE; DELETE CASCADE |
| `equiper` | `equiper_id_categorie_fkey` | 1..1 | 0..N | SIMPLE; DELETE CASCADE |
| `equiper` | `equiper_id_equipement_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `evenement` | `evenement_id_hotel_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `facture` | `facture_num_sejour_fkey` | 1..1 | 0..1 | SIMPLE; DELETE NO ACTION |
| `forfait` | `forfait_id_hotel_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `fusion_archive_reservation_validation` | `fusion_archive_reservation_validatio_target_reservation_id_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `journal_audit` | `journal_audit_id_compte_fkey` | 0..1 | 0..N | SIMPLE; DELETE RESTRICT |
| `notification_client` | `notification_client_id_client_fkey` | 1..1 | 0..N | SIMPLE; DELETE RESTRICT |
| `offre` | `offre_id_hotel_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `paiement` | `fk_paiement_origine` | 0..1 | 0..N | SIMPLE; DELETE RESTRICT |
| `paiement` | `paiement_id_employe_fkey` | 0..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `paiement` | `paiement_num_reservation_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `planning_shift` | `planning_shift_id_employe_fkey` | 1..1 | 0..N | SIMPLE; DELETE RESTRICT |
| `planning_shift` | `planning_shift_id_employe_remplacant_fkey` | 0..1 | 0..N | SIMPLE; DELETE RESTRICT |
| `reclamation` | `reclamation_id_client_fkey` | 0..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `reclamation` | `reclamation_id_employe_fkey` | 0..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `reservation` | `fk_reservation_offre` | 0..1 | 0..N | SIMPLE; DELETE RESTRICT |
| `reservation` | `reservation_id_categorie_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `reservation` | `reservation_id_client_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `reservation` | `reservation_id_employe_fkey` | 0..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `reservation` | `reservation_id_forfait_fkey` | 0..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `reservation` | `reservation_num_chambre_fkey` | 0..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `reservation_restaurant` | `reservation_restaurant_id_client_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `reservation_restaurant` | `reservation_restaurant_num_sejour_fkey` | 0..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `reservation_restaurant_article` | `reservation_restaurant_article_id_carte_item_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `reservation_restaurant_article` | `reservation_restaurant_article_id_reservation_restaurant_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `reservation_spa` | `reservation_spa_id_client_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `reservation_spa` | `reservation_spa_id_service_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `reservation_spa` | `reservation_spa_num_sejour_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `role_permission` | `role_permission_id_role_fkey` | 1..1 | 0..N | SIMPLE; DELETE RESTRICT |
| `sejour` | `sejour_id_employe_arrivee_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `sejour` | `sejour_id_employe_depart_fkey` | 0..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `sejour` | `sejour_num_reservation_fkey` | 1..1 | 0..1 | SIMPLE; DELETE NO ACTION |
| `service` | `service_id_hotel_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `spa_parametre` | `spa_parametre_id_service_fkey` | 1..1 | 0..1 | SIMPLE; DELETE NO ACTION |
| `tarif_lavage` | `tarif_lavage_id_article_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `tarif_lavage` | `tarif_lavage_id_service_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `tarifer` | `tarifer_id_categorie_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |
| `tarifer` | `tarifer_id_saison_fkey` | 1..1 | 0..N | SIMPLE; DELETE NO ACTION |

### Diagramme Mermaid

```mermaid
erDiagram
  sejour ||--o| avis : avis_num_sejour_fkey
  hotel ||--o{ categorie_chambre : categorie_chambre_id_hotel_fkey
  categorie_chambre ||--o{ chambre : chambre_id_categorie_fkey
  compte o|--o| client : client_id_compte_fkey
  categorie_chambre o|--o{ client_option : client_option_id_categorie_fkey
  client ||--o{ client_option : client_option_id_client_fkey
  compte ||--o{ code_otp : code_otp_id_compte_fkey
  forfait ||--o{ comprendre : comprendre_id_forfait_fkey
  service ||--o{ comprendre : comprendre_id_service_fkey
  article_lavage o|--o{ consommer : consommer_id_article_lavage_fkey
  demande_lavage o|--o{ consommer : consommer_id_commande_fkey
  service ||--o{ consommer : consommer_id_service_fkey
  sejour ||--o{ consommer : consommer_num_sejour_fkey
  client ||--o{ demande_lavage : demande_lavage_id_client_fkey
  sejour ||--o{ demande_lavage : demande_lavage_num_sejour_fkey
  compte ||--o| employe : employe_id_compte_fkey
  hotel ||--o{ employe : employe_id_hotel_fkey
  role ||--o{ employe : employe_id_role_fkey
  compte ||--o| employe_compte : employe_compte_id_compte_fkey
  employe ||--o{ employe_compte : employe_compte_id_employe_fkey
  categorie_chambre ||--o{ equiper : equiper_id_categorie_fkey
  equipement ||--o{ equiper : equiper_id_equipement_fkey
  hotel ||--o{ evenement : evenement_id_hotel_fkey
  sejour ||--o| facture : facture_num_sejour_fkey
  hotel ||--o{ forfait : forfait_id_hotel_fkey
  reservation ||--o{ fusion_archive_reservation_validation : fusion_archive_reservation_validatio_target_reservation_id_fkey
  compte o|--o{ journal_audit : journal_audit_id_compte_fkey
  client ||--o{ notification_client : notification_client_id_client_fkey
  hotel ||--o{ offre : offre_id_hotel_fkey
  paiement o|--o{ paiement : fk_paiement_origine
  employe o|--o{ paiement : paiement_id_employe_fkey
  reservation ||--o{ paiement : paiement_num_reservation_fkey
  employe ||--o{ planning_shift : planning_shift_id_employe_fkey
  employe o|--o{ planning_shift : planning_shift_id_employe_remplacant_fkey
  client o|--o{ reclamation : reclamation_id_client_fkey
  employe o|--o{ reclamation : reclamation_id_employe_fkey
  offre o|--o{ reservation : fk_reservation_offre
  categorie_chambre ||--o{ reservation : reservation_id_categorie_fkey
  client ||--o{ reservation : reservation_id_client_fkey
  employe o|--o{ reservation : reservation_id_employe_fkey
  forfait o|--o{ reservation : reservation_id_forfait_fkey
  chambre o|--o{ reservation : reservation_num_chambre_fkey
  client ||--o{ reservation_restaurant : reservation_restaurant_id_client_fkey
  sejour o|--o{ reservation_restaurant : reservation_restaurant_num_sejour_fkey
  carte_item ||--o{ reservation_restaurant_article : reservation_restaurant_article_id_carte_item_fkey
  reservation_restaurant ||--o{ reservation_restaurant_article : reservation_restaurant_article_id_reservation_restaurant_fkey
  client ||--o{ reservation_spa : reservation_spa_id_client_fkey
  service ||--o{ reservation_spa : reservation_spa_id_service_fkey
  sejour ||--o{ reservation_spa : reservation_spa_num_sejour_fkey
  role ||--o{ role_permission : role_permission_id_role_fkey
  employe ||--o{ sejour : sejour_id_employe_arrivee_fkey
  employe o|--o{ sejour : sejour_id_employe_depart_fkey
  reservation ||--o| sejour : sejour_num_reservation_fkey
  hotel ||--o{ service : service_id_hotel_fkey
  service ||--o| spa_parametre : spa_parametre_id_service_fkey
  article_lavage ||--o{ tarif_lavage : tarif_lavage_id_article_fkey
  service ||--o{ tarif_lavage : tarif_lavage_id_service_fkey
  categorie_chambre ||--o{ tarifer : tarifer_id_categorie_fkey
  saison ||--o{ tarifer : tarifer_id_saison_fkey
```

**Associations M:N déduites :** `comprendre`, `employe_compte`, `equiper`, `tarif_lavage`, `tarifer`. Les règles de participation métier non matérialisées par une contrainte ne sont pas déductibles de manière fiable de la seule base.

## 4. Vues

### `v_ca_par_service`
**Rôle :** Chiffre d’affaires par service

**Requête SQL**
```sql
SELECT id_service,
    libelle,
    type_service,
    chiffre_affaires
   FROM v_ca_service;
```

### `v_ca_service`
**Rôle :** Chiffre d’affaires par service

**Requête SQL**
```sql
SELECT s.id_service,
    s.libelle,
    s.type_service,
    COALESCE(sum(c.quantite::numeric * c.prix_applique), 0::numeric) AS chiffre_affaires
   FROM service s
     LEFT JOIN consommer c ON c.id_service = s.id_service AND (c.statut::text <> ALL (ARRAY['annulee'::character varying::text, 'refusee'::character varying::text])) AND (c.type_flux::text = 'consommation'::text OR c.type_flux::text = 'demande_service'::text AND (c.statut::text = ANY (ARRAY['livree'::character varying::text, 'realisee'::character varying::text])) OR c.type_flux::text = 'blanchisserie'::text AND c.statut::text = 'livree'::text)
  GROUP BY s.id_service, s.libelle, s.type_service;
```

### `v_etat_chambres`
**Rôle :** État des chambres

**Requête SQL**
```sql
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
     LEFT JOIN reservation r ON r.num_chambre = ch.num_chambre AND (r.statut::text = ANY (ARRAY['confirmee'::character varying::text, 'en_cours'::character varying::text])) AND CURRENT_DATE >= r.date_arrivee AND CURRENT_DATE < r.date_depart
     LEFT JOIN sejour s ON s.num_reservation = r.num_reservation AND s.date_checkout IS NULL
     LEFT JOIN client cl USING (id_client);
```

### `v_facture_sejour`
**Rôle :** Factures de séjour

**Requête SQL**
```sql
SELECT num_sejour,
    num_reservation,
    nom,
    prenom,
    num_chambre,
    montant_nuitees,
    montant_services,
    taxe_sejour,
    deja_paye,
    total_ttc,
    reste_a_payer
   FROM v_note_sejour;
```

### `v_fidelite_client`
**Rôle :** Fidélité client

**Requête SQL**
```sql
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
          WHERE p.num_reservation = r.num_reservation AND p.type_paiement::text = 'remboursement'::text AND p.statut_remboursement::text = 'effectue'::text) remb ON true
  GROUP BY cl.id_client, h.points_par_euro, h.seuil_fidelite_argent, h.seuil_fidelite_or;
```

### `v_mouvements_jour`
**Rôle :** Mouvements du jour

**Requête SQL**
```sql
SELECT 'arrivee'::character varying(12) AS type_mouvement,
    r.num_reservation,
    r.date_arrivee AS date_mouvement,
    r.num_chambre,
    c.libelle AS categorie,
    cl.id_client,
    cl.nom,
    cl.prenom
   FROM reservation r
     JOIN client cl USING (id_client)
     JOIN categorie_chambre c USING (id_categorie)
  WHERE r.date_arrivee = CURRENT_DATE AND (r.statut::text = ANY (ARRAY['confirmee'::character varying::text, 'en_cours'::character varying::text]))
UNION ALL
 SELECT 'depart'::character varying(12) AS type_mouvement,
    r.num_reservation,
    r.date_depart AS date_mouvement,
    r.num_chambre,
    c.libelle AS categorie,
    cl.id_client,
    cl.nom,
    cl.prenom
   FROM reservation r
     JOIN client cl USING (id_client)
     JOIN categorie_chambre c USING (id_categorie)
  WHERE r.date_depart = CURRENT_DATE AND (r.statut::text = ANY (ARRAY['confirmee'::character varying::text, 'en_cours'::character varying::text]));
```

### `v_note_sejour`
**Rôle :** Notes des séjours

**Requête SQL**
```sql
SELECT s.num_sejour,
    r.num_reservation,
    cl.nom,
    cl.prenom,
    r.num_chambre,
    r.montant_prevu AS montant_nuitees,
    COALESCE(( SELECT sum(c_1.quantite::numeric * c_1.prix_applique) AS sum
           FROM consommer c_1
          WHERE c_1.num_sejour = s.num_sejour AND (c_1.statut::text <> ALL (ARRAY['annulee'::character varying::text, 'refusee'::character varying::text])) AND (c_1.type_flux::text = 'consommation'::text OR c_1.type_flux::text = 'demande_service'::text AND (c_1.statut::text = ANY (ARRAY['livree'::character varying::text, 'realisee'::character varying::text])) OR c_1.type_flux::text = 'blanchisserie'::text AND c_1.statut::text = 'livree'::text)), 0::numeric) AS montant_services,
    h.taxe_sejour * (r.nb_adultes + r.nb_enfants)::numeric * (r.date_depart - r.date_arrivee)::numeric AS taxe_sejour,
    COALESCE(( SELECT sum(
                CASE
                    WHEN p.type_paiement::text = 'remboursement'::text AND p.statut_remboursement::text = 'effectue'::text THEN - p.montant
                    WHEN p.type_paiement::text = 'remboursement'::text THEN 0::numeric
                    ELSE p.montant
                END) AS sum
           FROM paiement p
          WHERE p.num_reservation = r.num_reservation), 0::numeric) AS deja_paye,
    r.montant_prevu + COALESCE(( SELECT sum(c_1.quantite::numeric * c_1.prix_applique) AS sum
           FROM consommer c_1
          WHERE c_1.num_sejour = s.num_sejour AND (c_1.statut::text <> ALL (ARRAY['annulee'::character varying::text, 'refusee'::character varying::text])) AND (c_1.type_flux::text = 'consommation'::text OR c_1.type_flux::text = 'demande_service'::text AND (c_1.statut::text = ANY (ARRAY['livree'::character varying::text, 'realisee'::character varying::text])) OR c_1.type_flux::text = 'blanchisserie'::text AND c_1.statut::text = 'livree'::text)), 0::numeric) + h.taxe_sejour * (r.nb_adultes + r.nb_enfants)::numeric * (r.date_depart - r.date_arrivee)::numeric AS total_ttc,
    GREATEST(0::numeric, r.montant_prevu + COALESCE(( SELECT sum(c_1.quantite::numeric * c_1.prix_applique) AS sum
           FROM consommer c_1
          WHERE c_1.num_sejour = s.num_sejour AND (c_1.statut::text <> ALL (ARRAY['annulee'::character varying::text, 'refusee'::character varying::text])) AND (c_1.type_flux::text = 'consommation'::text OR c_1.type_flux::text = 'demande_service'::text AND (c_1.statut::text = ANY (ARRAY['livree'::character varying::text, 'realisee'::character varying::text])) OR c_1.type_flux::text = 'blanchisserie'::text AND c_1.statut::text = 'livree'::text)), 0::numeric) + h.taxe_sejour * (r.nb_adultes + r.nb_enfants)::numeric * (r.date_depart - r.date_arrivee)::numeric - COALESCE(( SELECT sum(
                CASE
                    WHEN p.type_paiement::text = 'remboursement'::text AND p.statut_remboursement::text = 'effectue'::text THEN - p.montant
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

### `v_occupation_mensuelle`
**Rôle :** Occupation mensuelle

**Requête SQL**
```sql
SELECT mois,
    nuitees_vendues,
    nuitees_disponibles,
    taux_occupation,
    adr,
    revpar
   FROM v_taux_occupation_mensuel;
```

### `v_remboursements_en_attente`
**Rôle :** Remboursements en attente

**Requête SQL**
```sql
SELECT id_paiement,
    id_paiement_origine,
    num_reservation,
    montant,
    date_paiement,
    date_limite_remboursement,
    statut_remboursement,
    date_limite_remboursement < now() AS delai_depasse
   FROM paiement p
  WHERE type_paiement::text = 'remboursement'::text AND statut_remboursement::text = 'a_traiter'::text;
```

### `v_reste_a_payer`
**Rôle :** Solde restant à payer

**Requête SQL**
```sql
SELECT num_sejour,
    num_reservation,
    montant_nuitees,
    montant_services,
    taxe_sejour,
    total_ttc,
    deja_paye,
    reste_a_payer
   FROM v_note_sejour;
```

### `v_taux_occupation_mensuel`
**Rôle :** Taux d’occupation mensuel

**Requête SQL**
```sql
WITH nuits AS (
         SELECT date_trunc('month'::text, n.nuit)::date AS mois,
            n.nuit::date AS jour,
            GREATEST(0::numeric, f_prix_nuitees(r.id_categorie, n.nuit::date, n.nuit::date + 1) - r.montant_remise / NULLIF(r.date_depart - r.date_arrivee, 0)::numeric) AS revenu_chambre
           FROM reservation r
             CROSS JOIN LATERAL generate_series(r.date_arrivee::timestamp without time zone, r.date_depart::timestamp without time zone - '1 day'::interval, '1 day'::interval) n(nuit)
          WHERE r.statut::text = ANY (ARRAY['confirmee'::character varying::text, 'en_cours'::character varying::text, 'terminee'::character varying::text])
        ), mensuel AS (
         SELECT nuits.mois,
            count(*) AS nuitees_vendues,
            sum(nuits.revenu_chambre) AS revenu_chambre,
            EXTRACT(day FROM nuits.mois + '1 mon -1 days'::interval)::integer AS jours_mois
           FROM nuits
          GROUP BY nuits.mois
        ), inventaire AS (
         SELECT count(*) AS chambres
           FROM chambre
          WHERE chambre.etat::text <> 'hors_service'::text
        )
 SELECT to_char(m.mois::timestamp with time zone, 'YYYY-MM'::text) AS mois,
    m.nuitees_vendues,
    i.chambres * m.jours_mois AS nuitees_disponibles,
    round(100.0 * m.nuitees_vendues::numeric / NULLIF(i.chambres * m.jours_mois, 0)::numeric, 2) AS taux_occupation,
    round(m.revenu_chambre / NULLIF(m.nuitees_vendues, 0)::numeric, 2) AS adr,
    round(m.revenu_chambre / NULLIF(i.chambres * m.jours_mois, 0)::numeric, 2) AS revpar
   FROM mensuel m
     CROSS JOIN inventaire i;
```

## 5. Fonctions et triggers

### Fonctions

- Fonctions : **268**
- Procédures : **0**
- Fonctions fenêtre : **0**

#### `public.armor(bytea)`
```sql
CREATE OR REPLACE FUNCTION public.armor(bytea)
 RETURNS text
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pg_armor$function$
```

#### `public.armor(bytea, text[], text[])`
```sql
CREATE OR REPLACE FUNCTION public.armor(bytea, text[], text[])
 RETURNS text
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pg_armor$function$
```

#### `public.aurel_confirmer_apres_acompte()`
```sql
CREATE OR REPLACE FUNCTION public.aurel_confirmer_apres_acompte()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
  IF NEW.type_paiement = 'acompte' THEN
    UPDATE reservation
    SET statut = 'confirmee'
    WHERE num_reservation = NEW.num_reservation
      AND statut = 'en_attente';
  END IF;
  RETURN NEW;
END $function$
```

#### `public.aurel_creer_remboursement_annulation_client()`
```sql
CREATE OR REPLACE FUNCTION public.aurel_creer_remboursement_annulation_client()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
DECLARE
  v_delai INTEGER;
  v_source paiement%ROWTYPE;
BEGIN
  IF NEW.statut='annulee'
     AND OLD.statut IS DISTINCT FROM 'annulee'
     AND NEW.annule_par='client' THEN
    SELECT h.delai_annulation_heures INTO v_delai
    FROM reservation r
    JOIN categorie_chambre c USING(id_categorie)
    JOIN hotel h USING(id_hotel)
    WHERE r.num_reservation=NEW.num_reservation;
    IF NEW.date_annulation <= NEW.date_arrivee::timestamp - make_interval(hours=>COALESCE(v_delai,48)) THEN
      FOR v_source IN
        SELECT p.* FROM paiement p
        WHERE p.num_reservation=NEW.num_reservation
          AND p.type_paiement='acompte'
          AND NOT EXISTS (
            SELECT 1 FROM paiement remboursement
            WHERE remboursement.type_paiement='remboursement'
              AND remboursement.id_paiement_origine=p.id_paiement
          )
      LOOP
        INSERT INTO paiement(num_reservation,montant,type_paiement,mode_paiement,id_paiement_origine)
        VALUES(NEW.num_reservation,v_source.montant,'remboursement',
               CASE WHEN v_source.mode_paiement='carte_simulee' THEN 'carte'
                    ELSE v_source.mode_paiement END,
               v_source.id_paiement);
      END LOOP;
    END IF;
  END IF;
  RETURN NEW;
END $function$
```

#### `public.aurel_creer_remboursement_annulation_hotel()`
```sql
CREATE OR REPLACE FUNCTION public.aurel_creer_remboursement_annulation_hotel()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
DECLARE
  v_source RECORD;
BEGIN
  IF NEW.statut = 'annulee'
     AND OLD.statut <> 'annulee'
     AND NEW.annule_par = 'hotel' THEN
    FOR v_source IN
      SELECT p.id_paiement, p.montant, p.mode_paiement
      FROM paiement p
      WHERE p.num_reservation = NEW.num_reservation
        AND p.type_paiement = 'acompte'
        AND NOT EXISTS (
          SELECT 1 FROM paiement remboursement
          WHERE remboursement.type_paiement = 'remboursement'
            AND remboursement.id_paiement_origine = p.id_paiement
        )
    LOOP
      INSERT INTO paiement(num_reservation, montant, type_paiement,
                           mode_paiement, id_paiement_origine)
      VALUES (NEW.num_reservation, v_source.montant, 'remboursement',
              v_source.mode_paiement, v_source.id_paiement);
    END LOOP;
  END IF;
  RETURN NEW;
END $function$
```

#### `public.aurel_journaliser_action()`
```sql
CREATE OR REPLACE FUNCTION public.aurel_journaliser_action()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
DECLARE
  v_old JSONB := CASE WHEN TG_OP = 'INSERT' THEN '{}'::jsonb ELSE to_jsonb(OLD) END;
  v_new JSONB := to_jsonb(NEW);
  v_actor_text TEXT;
  v_actor INTEGER;
  v_entity_id TEXT;
  v_details JSONB;
BEGIN
  v_actor_text := NULLIF(current_setting('aurel.id_compte', TRUE), '');
  IF v_actor_text ~ '^[0-9]+$' THEN
    v_actor := v_actor_text::INTEGER;
  END IF;

  v_entity_id := CASE TG_TABLE_NAME
    WHEN 'reservation' THEN v_new->>'num_reservation'
    WHEN 'paiement' THEN v_new->>'id_paiement'
    WHEN 'consommer' THEN concat_ws(':', v_new->>'num_sejour', v_new->>'id_service', v_new->>'date_heure')
    WHEN 'reclamation' THEN v_new->>'id_reclamation'
    WHEN 'planning_shift' THEN v_new->>'id_shift'
    WHEN 'client_option' THEN v_new->>'id_client_option'
    WHEN 'role_permission' THEN concat_ws(':', v_new->>'id_role', v_new->>'code_permission')
    WHEN 'chambre' THEN v_new->>'num_chambre'
    WHEN 'tarifer' THEN concat_ws(':', v_new->>'id_categorie', v_new->>'id_saison')
    WHEN 'client' THEN v_new->>'id_client'
    ELSE 'inconnu'
  END;

  v_details := jsonb_strip_nulls(jsonb_build_object(
    'operation', TG_OP,
    'utilisateur_base', current_user,
    'ancien_statut', v_old->>'statut',
    'nouveau_statut', v_new->>'statut',
    'type_interaction', v_new->>'type_interaction',
    'type_flux', v_new->>'type_flux',
    'type_paiement', v_new->>'type_paiement',
    'montant', v_new->>'montant',
    'id_paiement_origine', v_new->>'id_paiement_origine',
    'id_service', v_new->>'id_service',
    'quantite', v_new->>'quantite',
    'prix_applique', v_new->>'prix_applique',
    'id_commande', v_new->>'id_commande',
    'jour', v_new->>'jour',
    'id_employe', v_new->>'id_employe',
    'id_employe_remplacant', v_new->>'id_employe_remplacant',
    'id_categorie', v_new->>'id_categorie',
    'statut_remboursement', v_new->>'statut_remboursement',
    'annule_par', v_new->>'annule_par',
    'motif_annulation', v_new->>'motif_annulation',
    'etat_chambre', v_new->>'etat',
    'prix_nuit', v_new->>'prix_nuit',
    'statut_compte', v_new->>'statut_compte'
  ));

  INSERT INTO journal_audit (id_compte, action, entite, id_entite, details)
  VALUES (v_actor, lower(TG_TABLE_NAME) || '.' || lower(TG_OP),
          TG_TABLE_NAME, v_entity_id, v_details);
  RETURN NEW;
END $function$
```

#### `public.aurel_valider_paiement()`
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
END $function$
```

#### `public.aurel_verifier_annulation_reservation()`
```sql
CREATE OR REPLACE FUNCTION public.aurel_verifier_annulation_reservation()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NEW.statut <> 'en_attente' THEN
      RAISE EXCEPTION 'Une réservation doit rester en attente avant paiement de l''acompte';
    END IF;
    IF NEW.statut = 'annulee' THEN
      RAISE EXCEPTION 'Une réservation ne peut pas être créée directement comme annulée';
    END IF;
  ELSE
    IF NEW.statut IS DISTINCT FROM OLD.statut THEN
      IF NOT (
        (OLD.statut = 'en_attente' AND NEW.statut IN ('confirmee', 'annulee'))
        OR (OLD.statut = 'confirmee' AND NEW.statut IN ('en_cours', 'annulee'))
        OR (OLD.statut = 'en_cours' AND NEW.statut IN ('terminee', 'annulee'))
      ) THEN
        RAISE EXCEPTION 'Transition de réservation interdite : % vers %', OLD.statut, NEW.statut;
      END IF;
      IF OLD.statut = 'en_attente' AND NEW.statut = 'confirmee'
         AND NOT EXISTS (
           SELECT 1 FROM paiement p
           WHERE p.num_reservation = NEW.num_reservation
             AND p.type_paiement = 'acompte'
         ) THEN
        RAISE EXCEPTION 'La réservation ne peut être confirmée sans acompte encaissé';
      END IF;
    END IF;
  END IF;
  IF NEW.statut = 'annulee' THEN
    IF TG_OP = 'UPDATE' AND OLD.statut = 'annulee' THEN
      RETURN NEW;
    END IF;
    IF NEW.annule_par IS NULL OR length(trim(coalesce(NEW.motif_annulation, ''))) = 0 THEN
      RAISE EXCEPTION 'Une annulation doit indiquer son auteur et son motif';
    END IF;
    NEW.date_annulation := COALESCE(NEW.date_annulation, clock_timestamp());
  END IF;
  RETURN NEW;
END $function$
```

#### `public.aurel_verifier_chevauchement_tarif()`
```sql
CREATE OR REPLACE FUNCTION public.aurel_verifier_chevauchement_tarif()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
DECLARE
  saison_en_cours RECORD;
BEGIN
  SELECT s.* INTO saison_en_cours
  FROM saison s
  WHERE s.id_saison = NEW.id_saison;

  IF EXISTS (
    SELECT 1
    FROM tarifer t
    JOIN saison s ON s.id_saison = t.id_saison
    WHERE t.id_categorie = NEW.id_categorie
      AND t.id_saison <> NEW.id_saison
      AND daterange(s.date_debut, s.date_fin, '[]') &&
          daterange(saison_en_cours.date_debut, saison_en_cours.date_fin, '[]')
  ) THEN
    RAISE EXCEPTION 'Deux tarifs saisonniers se chevauchent pour cette categorie';
  END IF;
  RETURN NEW;
END $function$
```

#### `public.aurel_verifier_etat_chambre()`
```sql
CREATE OR REPLACE FUNCTION public.aurel_verifier_etat_chambre()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
DECLARE
  v_sejour_actif BOOLEAN;
BEGIN
  SELECT EXISTS (
    SELECT 1
    FROM reservation r
    JOIN sejour s USING (num_reservation)
    WHERE r.num_chambre = NEW.num_chambre
      AND s.date_checkout IS NULL
  ) INTO v_sejour_actif;

  IF NEW.etat = 'occupee' AND NOT v_sejour_actif THEN
    RAISE EXCEPTION 'Une chambre ne peut être occupée sans séjour actif';
  END IF;
  IF OLD.etat = 'occupee' AND v_sejour_actif AND NEW.etat <> 'occupee' THEN
    RAISE EXCEPTION 'Une chambre avec un séjour actif ne peut pas changer d''état';
  END IF;
  IF NEW.etat = 'occupee' AND NEW.etat IS DISTINCT FROM OLD.etat
     AND NOT EXISTS (
       SELECT 1
       FROM reservation r
       JOIN sejour s USING (num_reservation)
       WHERE r.num_chambre = NEW.num_chambre
         AND s.date_checkout IS NULL
         AND r.id_categorie = NEW.id_categorie
     ) THEN
    RAISE EXCEPTION 'Affectation de chambre incohérente avec le séjour';
  END IF;
  RETURN NEW;
END $function$
```

#### `public.aurel_verifier_planning_shift()`
```sql
CREATE OR REPLACE FUNCTION public.aurel_verifier_planning_shift()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
DECLARE
  v_employe INTEGER;
  v_departement VARCHAR(40);
  v_departement_remplacant VARCHAR(40);
BEGIN
  IF NEW.statut = 'annulee' THEN
    RETURN NEW;
  END IF;

  PERFORM 1
  FROM employe
  WHERE id_employe IN (NEW.id_employe, NEW.id_employe_remplacant)
  ORDER BY id_employe
  FOR UPDATE;

  SELECT r.departement INTO v_departement
  FROM employe e JOIN role r USING (id_role)
  WHERE e.id_employe = NEW.id_employe;

  IF NEW.id_employe_remplacant IS NOT NULL THEN
    IF NOT NEW.absence THEN
      RAISE EXCEPTION 'Un remplaçant ne peut être affecté qu''à un shift marqué absent';
    END IF;
    SELECT r.departement INTO v_departement_remplacant
    FROM employe e JOIN role r USING (id_role)
    WHERE e.id_employe = NEW.id_employe_remplacant;
    IF v_departement_remplacant IS DISTINCT FROM v_departement THEN
      RAISE EXCEPTION 'Le remplaçant doit appartenir au même département';
    END IF;
  END IF;

  FOR v_employe IN
    SELECT DISTINCT x
    FROM unnest(ARRAY[
      CASE WHEN NOT NEW.absence THEN NEW.id_employe ELSE NULL END,
      NEW.id_employe_remplacant
    ]) AS employees(x)
    WHERE x IS NOT NULL
  LOOP
    IF EXISTS (
      SELECT 1
      FROM planning_shift p
      WHERE p.id_shift IS DISTINCT FROM NEW.id_shift
        AND p.statut <> 'annulee'
        AND p.jour = NEW.jour
        AND tsrange(p.jour + p.heure_debut, p.jour + p.heure_fin, '[)')
            && tsrange(NEW.jour + NEW.heure_debut, NEW.jour + NEW.heure_fin, '[)')
        AND (
          (NOT p.absence AND p.id_employe = v_employe)
          OR p.id_employe_remplacant = v_employe
        )
    ) THEN
      RAISE EXCEPTION 'Employé déjà affecté à un shift sur cette plage horaire';
    END IF;
  END LOOP;

  RETURN NEW;
END $function$
```

#### `public.aurel_verifier_solde_checkout()`
```sql
CREATE OR REPLACE FUNCTION public.aurel_verifier_solde_checkout()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
DECLARE
  v_reservation reservation%ROWTYPE;
  v_taxe NUMERIC(10,2);
  v_services NUMERIC(10,2);
  v_total NUMERIC(10,2);
  v_paye NUMERIC(10,2);
BEGIN
  IF OLD.date_checkout IS NULL AND NEW.date_checkout IS NOT NULL THEN
    SELECT r.* INTO v_reservation
    FROM reservation r
    WHERE r.num_reservation = NEW.num_reservation;
    SELECT h.taxe_sejour INTO v_taxe
    FROM reservation r
    JOIN categorie_chambre c USING (id_categorie)
    JOIN hotel h USING (id_hotel)
    WHERE r.num_reservation = NEW.num_reservation;

    SELECT COALESCE(SUM(c.quantite * c.prix_applique), 0) INTO v_services
    FROM consommer c
    WHERE c.num_sejour = NEW.num_sejour
      AND c.statut NOT IN ('annulee', 'refusee')
      AND (
        c.type_flux = 'consommation'
        OR (c.type_flux = 'demande_service' AND c.statut IN ('livree', 'realisee'))
        OR (c.type_flux = 'blanchisserie' AND c.statut = 'livree')
      );
    v_total := v_reservation.montant_prevu + v_services
      + v_taxe * (v_reservation.nb_adultes + v_reservation.nb_enfants)
        * (v_reservation.date_depart - v_reservation.date_arrivee);
    SELECT COALESCE(SUM(
      CASE WHEN p.type_paiement = 'remboursement' THEN -p.montant ELSE p.montant END
    ), 0) INTO v_paye
    FROM paiement p WHERE p.num_reservation = v_reservation.num_reservation;
    IF v_paye < v_total THEN
      RAISE EXCEPTION 'Check-out refusé : reste à payer %', v_total - v_paye;
    END IF;
  END IF;
  RETURN NEW;
END $function$
```

#### `public.aurel_verifier_transition_consommation()`
```sql
CREATE OR REPLACE FUNCTION public.aurel_verifier_transition_consommation()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
DECLARE
  v_transition_valide BOOLEAN := FALSE;
BEGIN
  IF NEW.statut = OLD.statut THEN
    RETURN NEW;
  END IF;
  IF NEW.type_flux <> OLD.type_flux THEN
    RAISE EXCEPTION 'Le type de workflow d''une consommation est immuable';
  END IF;

  IF NEW.type_flux = 'consommation' THEN
    v_transition_valide :=
      (OLD.statut = 'demandee' AND NEW.statut IN ('en_cours', 'livree', 'annulee'))
      OR (OLD.statut = 'en_cours' AND NEW.statut IN ('livree', 'annulee'));
  ELSIF NEW.type_flux = 'demande_service' THEN
    v_transition_valide :=
      (OLD.statut = 'demandee' AND NEW.statut IN ('confirmee', 'refusee', 'annulee'))
      OR (OLD.statut = 'confirmee' AND NEW.statut IN ('en_cours', 'refusee', 'annulee'))
      OR (OLD.statut = 'en_cours' AND NEW.statut IN ('realisee', 'annulee'));
  ELSIF NEW.type_flux = 'blanchisserie' THEN
    v_transition_valide :=
      (OLD.statut = 'recue' AND NEW.statut IN ('lavage', 'annulee'))
      OR (OLD.statut = 'lavage' AND NEW.statut IN ('sechage', 'annulee'))
      OR (OLD.statut = 'sechage' AND NEW.statut IN ('repassage', 'annulee'))
      OR (OLD.statut = 'repassage' AND NEW.statut IN ('prete', 'annulee'))
      OR (OLD.statut = 'prete' AND NEW.statut IN ('livree', 'annulee'));
  END IF;
  IF NOT v_transition_valide THEN
    RAISE EXCEPTION 'Transition de service invalide : % vers %', OLD.statut, NEW.statut;
  END IF;
  RETURN NEW;
END $function$
```

#### `public.aurel_verifier_transition_reservation()`
```sql
CREATE OR REPLACE FUNCTION public.aurel_verifier_transition_reservation()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
  IF TG_OP = 'UPDATE' AND NEW.statut IS DISTINCT FROM OLD.statut THEN
    IF OLD.statut = 'en_attente' AND NEW.statut NOT IN ('confirmee','annulee') THEN
      RAISE EXCEPTION 'Transition reservation invalide: % -> %', OLD.statut, NEW.statut;
    ELSIF OLD.statut = 'confirmee' AND NEW.statut NOT IN ('en_cours','annulee') THEN
      RAISE EXCEPTION 'Transition reservation invalide: % -> %', OLD.statut, NEW.statut;
    ELSIF OLD.statut = 'en_cours' AND NEW.statut NOT IN ('terminee','annulee') THEN
      RAISE EXCEPTION 'Transition reservation invalide: % -> %', OLD.statut, NEW.statut;
    ELSIF OLD.statut IN ('terminee','annulee') THEN
      RAISE EXCEPTION 'Transition reservation invalide: % -> %', OLD.statut, NEW.statut;
    END IF;
  END IF;
  RETURN NEW;
END $function$
```

#### `public.cash_dist(money, money)`
```sql
CREATE OR REPLACE FUNCTION public.cash_dist(money, money)
 RETURNS money
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$cash_dist$function$
```

#### `public.crypt(text, text)`
```sql
CREATE OR REPLACE FUNCTION public.crypt(text, text)
 RETURNS text
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pg_crypt$function$
```

#### `public.date_dist(date, date)`
```sql
CREATE OR REPLACE FUNCTION public.date_dist(date, date)
 RETURNS integer
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$date_dist$function$
```

#### `public.dearmor(text)`
```sql
CREATE OR REPLACE FUNCTION public.dearmor(text)
 RETURNS bytea
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pg_dearmor$function$
```

#### `public.decrypt(bytea, bytea, text)`
```sql
CREATE OR REPLACE FUNCTION public.decrypt(bytea, bytea, text)
 RETURNS bytea
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pg_decrypt$function$
```

#### `public.decrypt_iv(bytea, bytea, bytea, text)`
```sql
CREATE OR REPLACE FUNCTION public.decrypt_iv(bytea, bytea, bytea, text)
 RETURNS bytea
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pg_decrypt_iv$function$
```

#### `public.digest(text, text)`
```sql
CREATE OR REPLACE FUNCTION public.digest(text, text)
 RETURNS bytea
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pg_digest$function$
```

#### `public.digest(bytea, text)`
```sql
CREATE OR REPLACE FUNCTION public.digest(bytea, text)
 RETURNS bytea
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pg_digest$function$
```

#### `public.encrypt(bytea, bytea, text)`
```sql
CREATE OR REPLACE FUNCTION public.encrypt(bytea, bytea, text)
 RETURNS bytea
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pg_encrypt$function$
```

#### `public.encrypt_iv(bytea, bytea, bytea, text)`
```sql
CREATE OR REPLACE FUNCTION public.encrypt_iv(bytea, bytea, bytea, text)
 RETURNS bytea
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pg_encrypt_iv$function$
```

#### `public.f_chambres_disponibles(p_arrivee date, p_depart date, p_personnes integer)`
```sql
CREATE OR REPLACE FUNCTION public.f_chambres_disponibles(p_arrivee date, p_depart date, p_personnes integer DEFAULT 1)
 RETURNS TABLE(num_chambre integer, categorie character varying, etage smallint, capacite smallint, prix_total numeric)
 LANGUAGE sql
 STABLE
AS $function$
  WITH capacite_chambre AS (
    SELECT c.id_categorie,
           COUNT(ch.num_chambre)::BIGINT AS chambres_utilisables,
           f_prix_nuitees(c.id_categorie,p_arrivee,p_depart) AS prix
    FROM categorie_chambre c
    JOIN chambre ch USING (id_categorie)
    WHERE ch.etat IN ('prete','sale','occupee')
      AND c.capacite >= p_personnes
    GROUP BY c.id_categorie
  ),
  reservations_actives AS (
    SELECT r.id_categorie, COUNT(*)::BIGINT AS reservations
    FROM reservation r
    WHERE r.statut IN ('en_attente','confirmee','en_cours')
      AND r.date_arrivee < p_depart
      AND r.date_depart > p_arrivee
    GROUP BY r.id_categorie
  )
  SELECT ch.num_chambre,c.libelle,ch.etage,c.capacite,cc.prix
  FROM chambre ch
  JOIN categorie_chambre c USING (id_categorie)
  JOIN capacite_chambre cc USING (id_categorie)
  LEFT JOIN reservations_actives ra USING (id_categorie)
  WHERE ch.etat IN ('prete','sale')
    AND COALESCE(ra.reservations,0) < cc.chambres_utilisables
    AND NOT EXISTS (
      SELECT 1 FROM reservation r
      WHERE r.num_chambre = ch.num_chambre
        AND r.statut IN ('en_attente','confirmee','en_cours')
        AND r.date_arrivee < p_depart
        AND r.date_depart > p_arrivee
    )
  ORDER BY c.libelle,ch.num_chambre
$function$
```

#### `public.f_generer_facture(p_sejour integer)`
```sql
CREATE OR REPLACE FUNCTION public.f_generer_facture(p_sejour integer)
 RETURNS facture
 LANGUAGE plpgsql
AS $function$
DECLARE
  v_facture facture%ROWTYPE;
  v_nuitees NUMERIC(10,2);
  v_services NUMERIC(10,2);
  v_taxe NUMERIC(10,2);
  v_tva NUMERIC(4,2);
BEGIN
  SELECT r.montant_prevu,
         h.taxe_sejour * (r.nb_adultes + r.nb_enfants)
           * (r.date_depart - r.date_arrivee),
         h.taux_tva
    INTO v_nuitees, v_taxe, v_tva
  FROM sejour s
  JOIN reservation r USING (num_reservation)
  JOIN categorie_chambre c USING (id_categorie)
  JOIN hotel h USING (id_hotel)
  WHERE s.num_sejour = p_sejour
    AND s.date_checkout IS NOT NULL;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Séjour inexistant ou non clôturé';
  END IF;

  SELECT * INTO v_facture FROM facture WHERE num_sejour = p_sejour;
  IF FOUND THEN
    RETURN v_facture;
  END IF;

  SELECT COALESCE(SUM(c.quantite * c.prix_applique), 0) INTO v_services
  FROM consommer c
  WHERE c.num_sejour = p_sejour
    AND c.statut NOT IN ('annulee', 'refusee')
    AND (
      c.type_flux = 'consommation'
      OR (c.type_flux = 'demande_service' AND c.statut IN ('livree', 'realisee'))
      OR (c.type_flux = 'blanchisserie' AND c.statut = 'livree')
    );

  INSERT INTO facture (
    num_sejour, montant_nuitees, montant_services, montant_tva,
    montant_taxe_sejour, total_ttc
  )
  VALUES (
    p_sejour, v_nuitees, v_services,
    ROUND((v_nuitees + v_services) * v_tva / (100 + v_tva), 2),
    v_taxe, v_nuitees + v_services + v_taxe
  )
  ON CONFLICT (num_sejour) DO NOTHING;
  SELECT * INTO v_facture FROM facture WHERE num_sejour = p_sejour;
  RETURN v_facture;
END $function$
```

#### `public.f_offres_eligibles(p_client integer, p_categorie integer, p_arrivee date, p_depart date)`
```sql
CREATE OR REPLACE FUNCTION public.f_offres_eligibles(p_client integer, p_categorie integer, p_arrivee date, p_depart date)
 RETURNS SETOF offre
 LANGUAGE sql
 STABLE
AS $function$
  SELECT o.*
  FROM offre o
  JOIN categorie_chambre c ON c.id_categorie = p_categorie
  JOIN v_fidelite_client f ON f.id_client = p_client
  WHERE o.id_hotel = c.id_hotel
    AND current_date BETWEEN o.date_debut AND o.date_fin
    AND p_arrivee >= o.date_debut
    AND p_depart - 1 <= o.date_fin
    AND p_depart > p_arrivee
    AND p_depart - p_arrivee >= o.nuits_minimum
    AND f.points >= o.points_requis
  ORDER BY o.titre, o.code_offre
$function$
```

#### `public.f_prix_nuitees(p_categorie integer, p_arrivee date, p_depart date)`
```sql
CREATE OR REPLACE FUNCTION public.f_prix_nuitees(p_categorie integer, p_arrivee date, p_depart date)
 RETURNS numeric
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COALESCE(SUM(COALESCE(t.prix_nuit, c.prix_base)), 0)
  FROM generate_series(p_arrivee::timestamp, p_depart::timestamp - interval '1 day', interval '1 day') AS n(nuit)
  JOIN categorie_chambre c ON c.id_categorie = p_categorie
  LEFT JOIN (tarifer t JOIN saison s ON s.id_saison = t.id_saison)
         ON t.id_categorie = c.id_categorie AND n.nuit::date BETWEEN s.date_debut AND s.date_fin
$function$
```

#### `public.fips_mode()`
```sql
CREATE OR REPLACE FUNCTION public.fips_mode()
 RETURNS boolean
 LANGUAGE c
 PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pg_check_fipsmode$function$
```

#### `public.float4_dist(real, real)`
```sql
CREATE OR REPLACE FUNCTION public.float4_dist(real, real)
 RETURNS real
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$float4_dist$function$
```

#### `public.float8_dist(double precision, double precision)`
```sql
CREATE OR REPLACE FUNCTION public.float8_dist(double precision, double precision)
 RETURNS double precision
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$float8_dist$function$
```

#### `public.gbt_bit_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bit_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bit_compress$function$
```

#### `public.gbt_bit_consistent(internal, bit, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bit_consistent(internal, bit, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bit_consistent$function$
```

#### `public.gbt_bit_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bit_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bit_penalty$function$
```

#### `public.gbt_bit_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bit_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bit_picksplit$function$
```

#### `public.gbt_bit_same(gbtreekey_var, gbtreekey_var, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bit_same(gbtreekey_var, gbtreekey_var, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bit_same$function$
```

#### `public.gbt_bit_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bit_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bit_sortsupport$function$
```

#### `public.gbt_bit_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bit_union(internal, internal)
 RETURNS gbtreekey_var
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bit_union$function$
```

#### `public.gbt_bool_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bool_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bool_compress$function$
```

#### `public.gbt_bool_consistent(internal, boolean, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bool_consistent(internal, boolean, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bool_consistent$function$
```

#### `public.gbt_bool_fetch(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bool_fetch(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bool_fetch$function$
```

#### `public.gbt_bool_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bool_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bool_penalty$function$
```

#### `public.gbt_bool_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bool_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bool_picksplit$function$
```

#### `public.gbt_bool_same(gbtreekey2, gbtreekey2, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bool_same(gbtreekey2, gbtreekey2, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bool_same$function$
```

#### `public.gbt_bool_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bool_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bool_sortsupport$function$
```

#### `public.gbt_bool_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bool_union(internal, internal)
 RETURNS gbtreekey2
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bool_union$function$
```

#### `public.gbt_bpchar_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bpchar_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bpchar_compress$function$
```

#### `public.gbt_bpchar_consistent(internal, character, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bpchar_consistent(internal, character, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bpchar_consistent$function$
```

#### `public.gbt_bpchar_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bpchar_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bpchar_sortsupport$function$
```

#### `public.gbt_bytea_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bytea_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bytea_compress$function$
```

#### `public.gbt_bytea_consistent(internal, bytea, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bytea_consistent(internal, bytea, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bytea_consistent$function$
```

#### `public.gbt_bytea_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bytea_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bytea_penalty$function$
```

#### `public.gbt_bytea_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bytea_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bytea_picksplit$function$
```

#### `public.gbt_bytea_same(gbtreekey_var, gbtreekey_var, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bytea_same(gbtreekey_var, gbtreekey_var, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bytea_same$function$
```

#### `public.gbt_bytea_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bytea_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bytea_sortsupport$function$
```

#### `public.gbt_bytea_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_bytea_union(internal, internal)
 RETURNS gbtreekey_var
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_bytea_union$function$
```

#### `public.gbt_cash_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_cash_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_cash_compress$function$
```

#### `public.gbt_cash_consistent(internal, money, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_cash_consistent(internal, money, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_cash_consistent$function$
```

#### `public.gbt_cash_distance(internal, money, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_cash_distance(internal, money, smallint, oid, internal)
 RETURNS double precision
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_cash_distance$function$
```

#### `public.gbt_cash_fetch(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_cash_fetch(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_cash_fetch$function$
```

#### `public.gbt_cash_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_cash_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_cash_penalty$function$
```

#### `public.gbt_cash_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_cash_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_cash_picksplit$function$
```

#### `public.gbt_cash_same(gbtreekey16, gbtreekey16, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_cash_same(gbtreekey16, gbtreekey16, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_cash_same$function$
```

#### `public.gbt_cash_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_cash_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_cash_sortsupport$function$
```

#### `public.gbt_cash_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_cash_union(internal, internal)
 RETURNS gbtreekey16
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_cash_union$function$
```

#### `public.gbt_date_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_date_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_date_compress$function$
```

#### `public.gbt_date_consistent(internal, date, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_date_consistent(internal, date, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_date_consistent$function$
```

#### `public.gbt_date_distance(internal, date, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_date_distance(internal, date, smallint, oid, internal)
 RETURNS double precision
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_date_distance$function$
```

#### `public.gbt_date_fetch(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_date_fetch(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_date_fetch$function$
```

#### `public.gbt_date_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_date_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_date_penalty$function$
```

#### `public.gbt_date_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_date_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_date_picksplit$function$
```

#### `public.gbt_date_same(gbtreekey8, gbtreekey8, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_date_same(gbtreekey8, gbtreekey8, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_date_same$function$
```

#### `public.gbt_date_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_date_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_date_sortsupport$function$
```

#### `public.gbt_date_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_date_union(internal, internal)
 RETURNS gbtreekey8
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_date_union$function$
```

#### `public.gbt_decompress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_decompress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_decompress$function$
```

#### `public.gbt_enum_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_enum_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_enum_compress$function$
```

#### `public.gbt_enum_consistent(internal, anyenum, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_enum_consistent(internal, anyenum, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_enum_consistent$function$
```

#### `public.gbt_enum_fetch(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_enum_fetch(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_enum_fetch$function$
```

#### `public.gbt_enum_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_enum_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_enum_penalty$function$
```

#### `public.gbt_enum_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_enum_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_enum_picksplit$function$
```

#### `public.gbt_enum_same(gbtreekey8, gbtreekey8, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_enum_same(gbtreekey8, gbtreekey8, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_enum_same$function$
```

#### `public.gbt_enum_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_enum_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_enum_sortsupport$function$
```

#### `public.gbt_enum_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_enum_union(internal, internal)
 RETURNS gbtreekey8
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_enum_union$function$
```

#### `public.gbt_float4_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_float4_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_float4_compress$function$
```

#### `public.gbt_float4_consistent(internal, real, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_float4_consistent(internal, real, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_float4_consistent$function$
```

#### `public.gbt_float4_distance(internal, real, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_float4_distance(internal, real, smallint, oid, internal)
 RETURNS double precision
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_float4_distance$function$
```

#### `public.gbt_float4_fetch(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_float4_fetch(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_float4_fetch$function$
```

#### `public.gbt_float4_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_float4_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_float4_penalty$function$
```

#### `public.gbt_float4_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_float4_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_float4_picksplit$function$
```

#### `public.gbt_float4_same(gbtreekey8, gbtreekey8, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_float4_same(gbtreekey8, gbtreekey8, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_float4_same$function$
```

#### `public.gbt_float4_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_float4_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_float4_sortsupport$function$
```

#### `public.gbt_float4_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_float4_union(internal, internal)
 RETURNS gbtreekey8
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_float4_union$function$
```

#### `public.gbt_float8_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_float8_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_float8_compress$function$
```

#### `public.gbt_float8_consistent(internal, double precision, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_float8_consistent(internal, double precision, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_float8_consistent$function$
```

#### `public.gbt_float8_distance(internal, double precision, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_float8_distance(internal, double precision, smallint, oid, internal)
 RETURNS double precision
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_float8_distance$function$
```

#### `public.gbt_float8_fetch(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_float8_fetch(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_float8_fetch$function$
```

#### `public.gbt_float8_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_float8_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_float8_penalty$function$
```

#### `public.gbt_float8_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_float8_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_float8_picksplit$function$
```

#### `public.gbt_float8_same(gbtreekey16, gbtreekey16, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_float8_same(gbtreekey16, gbtreekey16, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_float8_same$function$
```

#### `public.gbt_float8_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_float8_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_float8_sortsupport$function$
```

#### `public.gbt_float8_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_float8_union(internal, internal)
 RETURNS gbtreekey16
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_float8_union$function$
```

#### `public.gbt_inet_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_inet_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_inet_compress$function$
```

#### `public.gbt_inet_consistent(internal, inet, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_inet_consistent(internal, inet, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_inet_consistent$function$
```

#### `public.gbt_inet_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_inet_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_inet_penalty$function$
```

#### `public.gbt_inet_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_inet_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_inet_picksplit$function$
```

#### `public.gbt_inet_same(gbtreekey16, gbtreekey16, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_inet_same(gbtreekey16, gbtreekey16, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_inet_same$function$
```

#### `public.gbt_inet_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_inet_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_inet_sortsupport$function$
```

#### `public.gbt_inet_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_inet_union(internal, internal)
 RETURNS gbtreekey16
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_inet_union$function$
```

#### `public.gbt_int2_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int2_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int2_compress$function$
```

#### `public.gbt_int2_consistent(internal, smallint, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int2_consistent(internal, smallint, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int2_consistent$function$
```

#### `public.gbt_int2_distance(internal, smallint, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int2_distance(internal, smallint, smallint, oid, internal)
 RETURNS double precision
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int2_distance$function$
```

#### `public.gbt_int2_fetch(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int2_fetch(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int2_fetch$function$
```

#### `public.gbt_int2_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int2_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int2_penalty$function$
```

#### `public.gbt_int2_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int2_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int2_picksplit$function$
```

#### `public.gbt_int2_same(gbtreekey4, gbtreekey4, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int2_same(gbtreekey4, gbtreekey4, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int2_same$function$
```

#### `public.gbt_int2_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int2_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int2_sortsupport$function$
```

#### `public.gbt_int2_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int2_union(internal, internal)
 RETURNS gbtreekey4
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int2_union$function$
```

#### `public.gbt_int4_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int4_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int4_compress$function$
```

#### `public.gbt_int4_consistent(internal, integer, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int4_consistent(internal, integer, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int4_consistent$function$
```

#### `public.gbt_int4_distance(internal, integer, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int4_distance(internal, integer, smallint, oid, internal)
 RETURNS double precision
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int4_distance$function$
```

#### `public.gbt_int4_fetch(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int4_fetch(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int4_fetch$function$
```

#### `public.gbt_int4_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int4_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int4_penalty$function$
```

#### `public.gbt_int4_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int4_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int4_picksplit$function$
```

#### `public.gbt_int4_same(gbtreekey8, gbtreekey8, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int4_same(gbtreekey8, gbtreekey8, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int4_same$function$
```

#### `public.gbt_int4_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int4_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int4_sortsupport$function$
```

#### `public.gbt_int4_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int4_union(internal, internal)
 RETURNS gbtreekey8
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int4_union$function$
```

#### `public.gbt_int8_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int8_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int8_compress$function$
```

#### `public.gbt_int8_consistent(internal, bigint, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int8_consistent(internal, bigint, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int8_consistent$function$
```

#### `public.gbt_int8_distance(internal, bigint, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int8_distance(internal, bigint, smallint, oid, internal)
 RETURNS double precision
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int8_distance$function$
```

#### `public.gbt_int8_fetch(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int8_fetch(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int8_fetch$function$
```

#### `public.gbt_int8_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int8_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int8_penalty$function$
```

#### `public.gbt_int8_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int8_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int8_picksplit$function$
```

#### `public.gbt_int8_same(gbtreekey16, gbtreekey16, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int8_same(gbtreekey16, gbtreekey16, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int8_same$function$
```

#### `public.gbt_int8_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int8_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int8_sortsupport$function$
```

#### `public.gbt_int8_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_int8_union(internal, internal)
 RETURNS gbtreekey16
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_int8_union$function$
```

#### `public.gbt_intv_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_intv_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_intv_compress$function$
```

#### `public.gbt_intv_consistent(internal, interval, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_intv_consistent(internal, interval, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_intv_consistent$function$
```

#### `public.gbt_intv_decompress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_intv_decompress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_intv_decompress$function$
```

#### `public.gbt_intv_distance(internal, interval, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_intv_distance(internal, interval, smallint, oid, internal)
 RETURNS double precision
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_intv_distance$function$
```

#### `public.gbt_intv_fetch(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_intv_fetch(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_intv_fetch$function$
```

#### `public.gbt_intv_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_intv_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_intv_penalty$function$
```

#### `public.gbt_intv_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_intv_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_intv_picksplit$function$
```

#### `public.gbt_intv_same(gbtreekey32, gbtreekey32, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_intv_same(gbtreekey32, gbtreekey32, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_intv_same$function$
```

#### `public.gbt_intv_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_intv_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_intv_sortsupport$function$
```

#### `public.gbt_intv_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_intv_union(internal, internal)
 RETURNS gbtreekey32
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_intv_union$function$
```

#### `public.gbt_macad8_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_macad8_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_macad8_compress$function$
```

#### `public.gbt_macad8_consistent(internal, macaddr8, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_macad8_consistent(internal, macaddr8, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_macad8_consistent$function$
```

#### `public.gbt_macad8_fetch(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_macad8_fetch(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_macad8_fetch$function$
```

#### `public.gbt_macad8_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_macad8_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_macad8_penalty$function$
```

#### `public.gbt_macad8_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_macad8_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_macad8_picksplit$function$
```

#### `public.gbt_macad8_same(gbtreekey16, gbtreekey16, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_macad8_same(gbtreekey16, gbtreekey16, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_macad8_same$function$
```

#### `public.gbt_macad8_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_macad8_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_macad8_sortsupport$function$
```

#### `public.gbt_macad8_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_macad8_union(internal, internal)
 RETURNS gbtreekey16
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_macad8_union$function$
```

#### `public.gbt_macad_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_macad_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_macad_compress$function$
```

#### `public.gbt_macad_consistent(internal, macaddr, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_macad_consistent(internal, macaddr, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_macad_consistent$function$
```

#### `public.gbt_macad_fetch(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_macad_fetch(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_macad_fetch$function$
```

#### `public.gbt_macad_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_macad_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_macad_penalty$function$
```

#### `public.gbt_macad_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_macad_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_macad_picksplit$function$
```

#### `public.gbt_macad_same(gbtreekey16, gbtreekey16, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_macad_same(gbtreekey16, gbtreekey16, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_macad_same$function$
```

#### `public.gbt_macad_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_macad_union(internal, internal)
 RETURNS gbtreekey16
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_macad_union$function$
```

#### `public.gbt_macaddr_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_macaddr_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_macaddr_sortsupport$function$
```

#### `public.gbt_numeric_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_numeric_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_numeric_compress$function$
```

#### `public.gbt_numeric_consistent(internal, numeric, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_numeric_consistent(internal, numeric, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_numeric_consistent$function$
```

#### `public.gbt_numeric_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_numeric_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_numeric_penalty$function$
```

#### `public.gbt_numeric_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_numeric_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_numeric_picksplit$function$
```

#### `public.gbt_numeric_same(gbtreekey_var, gbtreekey_var, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_numeric_same(gbtreekey_var, gbtreekey_var, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_numeric_same$function$
```

#### `public.gbt_numeric_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_numeric_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_numeric_sortsupport$function$
```

#### `public.gbt_numeric_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_numeric_union(internal, internal)
 RETURNS gbtreekey_var
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_numeric_union$function$
```

#### `public.gbt_oid_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_oid_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_oid_compress$function$
```

#### `public.gbt_oid_consistent(internal, oid, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_oid_consistent(internal, oid, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_oid_consistent$function$
```

#### `public.gbt_oid_distance(internal, oid, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_oid_distance(internal, oid, smallint, oid, internal)
 RETURNS double precision
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_oid_distance$function$
```

#### `public.gbt_oid_fetch(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_oid_fetch(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_oid_fetch$function$
```

#### `public.gbt_oid_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_oid_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_oid_penalty$function$
```

#### `public.gbt_oid_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_oid_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_oid_picksplit$function$
```

#### `public.gbt_oid_same(gbtreekey8, gbtreekey8, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_oid_same(gbtreekey8, gbtreekey8, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_oid_same$function$
```

#### `public.gbt_oid_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_oid_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_oid_sortsupport$function$
```

#### `public.gbt_oid_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_oid_union(internal, internal)
 RETURNS gbtreekey8
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_oid_union$function$
```

#### `public.gbt_text_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_text_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_text_compress$function$
```

#### `public.gbt_text_consistent(internal, text, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_text_consistent(internal, text, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_text_consistent$function$
```

#### `public.gbt_text_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_text_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_text_penalty$function$
```

#### `public.gbt_text_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_text_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_text_picksplit$function$
```

#### `public.gbt_text_same(gbtreekey_var, gbtreekey_var, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_text_same(gbtreekey_var, gbtreekey_var, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_text_same$function$
```

#### `public.gbt_text_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_text_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_text_sortsupport$function$
```

#### `public.gbt_text_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_text_union(internal, internal)
 RETURNS gbtreekey_var
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_text_union$function$
```

#### `public.gbt_time_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_time_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_time_compress$function$
```

#### `public.gbt_time_consistent(internal, time without time zone, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_time_consistent(internal, time without time zone, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_time_consistent$function$
```

#### `public.gbt_time_distance(internal, time without time zone, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_time_distance(internal, time without time zone, smallint, oid, internal)
 RETURNS double precision
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_time_distance$function$
```

#### `public.gbt_time_fetch(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_time_fetch(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_time_fetch$function$
```

#### `public.gbt_time_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_time_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_time_penalty$function$
```

#### `public.gbt_time_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_time_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_time_picksplit$function$
```

#### `public.gbt_time_same(gbtreekey16, gbtreekey16, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_time_same(gbtreekey16, gbtreekey16, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_time_same$function$
```

#### `public.gbt_time_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_time_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_time_sortsupport$function$
```

#### `public.gbt_time_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_time_union(internal, internal)
 RETURNS gbtreekey16
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_time_union$function$
```

#### `public.gbt_timetz_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_timetz_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_timetz_compress$function$
```

#### `public.gbt_timetz_consistent(internal, time with time zone, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_timetz_consistent(internal, time with time zone, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_timetz_consistent$function$
```

#### `public.gbt_ts_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_ts_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_ts_compress$function$
```

#### `public.gbt_ts_consistent(internal, timestamp without time zone, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_ts_consistent(internal, timestamp without time zone, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_ts_consistent$function$
```

#### `public.gbt_ts_distance(internal, timestamp without time zone, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_ts_distance(internal, timestamp without time zone, smallint, oid, internal)
 RETURNS double precision
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_ts_distance$function$
```

#### `public.gbt_ts_fetch(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_ts_fetch(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_ts_fetch$function$
```

#### `public.gbt_ts_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_ts_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_ts_penalty$function$
```

#### `public.gbt_ts_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_ts_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_ts_picksplit$function$
```

#### `public.gbt_ts_same(gbtreekey16, gbtreekey16, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_ts_same(gbtreekey16, gbtreekey16, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_ts_same$function$
```

#### `public.gbt_ts_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_ts_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_ts_sortsupport$function$
```

#### `public.gbt_ts_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_ts_union(internal, internal)
 RETURNS gbtreekey16
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_ts_union$function$
```

#### `public.gbt_tstz_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_tstz_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_tstz_compress$function$
```

#### `public.gbt_tstz_consistent(internal, timestamp with time zone, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_tstz_consistent(internal, timestamp with time zone, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_tstz_consistent$function$
```

#### `public.gbt_tstz_distance(internal, timestamp with time zone, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_tstz_distance(internal, timestamp with time zone, smallint, oid, internal)
 RETURNS double precision
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_tstz_distance$function$
```

#### `public.gbt_uuid_compress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_uuid_compress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_uuid_compress$function$
```

#### `public.gbt_uuid_consistent(internal, uuid, smallint, oid, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_uuid_consistent(internal, uuid, smallint, oid, internal)
 RETURNS boolean
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_uuid_consistent$function$
```

#### `public.gbt_uuid_fetch(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_uuid_fetch(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_uuid_fetch$function$
```

#### `public.gbt_uuid_penalty(internal, internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_uuid_penalty(internal, internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_uuid_penalty$function$
```

#### `public.gbt_uuid_picksplit(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_uuid_picksplit(internal, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_uuid_picksplit$function$
```

#### `public.gbt_uuid_same(gbtreekey32, gbtreekey32, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_uuid_same(gbtreekey32, gbtreekey32, internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_uuid_same$function$
```

#### `public.gbt_uuid_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_uuid_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_uuid_sortsupport$function$
```

#### `public.gbt_uuid_union(internal, internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_uuid_union(internal, internal)
 RETURNS gbtreekey32
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_uuid_union$function$
```

#### `public.gbt_var_decompress(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_var_decompress(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_var_decompress$function$
```

#### `public.gbt_var_fetch(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_var_fetch(internal)
 RETURNS internal
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_var_fetch$function$
```

#### `public.gbt_varbit_sortsupport(internal)`
```sql
CREATE OR REPLACE FUNCTION public.gbt_varbit_sortsupport(internal)
 RETURNS void
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbt_varbit_sortsupport$function$
```

#### `public.gbtreekey16_in(cstring)`
```sql
CREATE OR REPLACE FUNCTION public.gbtreekey16_in(cstring)
 RETURNS gbtreekey16
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbtreekey_in$function$
```

#### `public.gbtreekey16_out(gbtreekey16)`
```sql
CREATE OR REPLACE FUNCTION public.gbtreekey16_out(gbtreekey16)
 RETURNS cstring
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbtreekey_out$function$
```

#### `public.gbtreekey2_in(cstring)`
```sql
CREATE OR REPLACE FUNCTION public.gbtreekey2_in(cstring)
 RETURNS gbtreekey2
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbtreekey_in$function$
```

#### `public.gbtreekey2_out(gbtreekey2)`
```sql
CREATE OR REPLACE FUNCTION public.gbtreekey2_out(gbtreekey2)
 RETURNS cstring
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbtreekey_out$function$
```

#### `public.gbtreekey32_in(cstring)`
```sql
CREATE OR REPLACE FUNCTION public.gbtreekey32_in(cstring)
 RETURNS gbtreekey32
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbtreekey_in$function$
```

#### `public.gbtreekey32_out(gbtreekey32)`
```sql
CREATE OR REPLACE FUNCTION public.gbtreekey32_out(gbtreekey32)
 RETURNS cstring
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbtreekey_out$function$
```

#### `public.gbtreekey4_in(cstring)`
```sql
CREATE OR REPLACE FUNCTION public.gbtreekey4_in(cstring)
 RETURNS gbtreekey4
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbtreekey_in$function$
```

#### `public.gbtreekey4_out(gbtreekey4)`
```sql
CREATE OR REPLACE FUNCTION public.gbtreekey4_out(gbtreekey4)
 RETURNS cstring
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbtreekey_out$function$
```

#### `public.gbtreekey8_in(cstring)`
```sql
CREATE OR REPLACE FUNCTION public.gbtreekey8_in(cstring)
 RETURNS gbtreekey8
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbtreekey_in$function$
```

#### `public.gbtreekey8_out(gbtreekey8)`
```sql
CREATE OR REPLACE FUNCTION public.gbtreekey8_out(gbtreekey8)
 RETURNS cstring
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbtreekey_out$function$
```

#### `public.gbtreekey_var_in(cstring)`
```sql
CREATE OR REPLACE FUNCTION public.gbtreekey_var_in(cstring)
 RETURNS gbtreekey_var
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbtreekey_in$function$
```

#### `public.gbtreekey_var_out(gbtreekey_var)`
```sql
CREATE OR REPLACE FUNCTION public.gbtreekey_var_out(gbtreekey_var)
 RETURNS cstring
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gbtreekey_out$function$
```

#### `public.gen_random_bytes(integer)`
```sql
CREATE OR REPLACE FUNCTION public.gen_random_bytes(integer)
 RETURNS bytea
 LANGUAGE c
 PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pg_random_bytes$function$
```

#### `public.gen_random_uuid()`
```sql
CREATE OR REPLACE FUNCTION public.gen_random_uuid()
 RETURNS uuid
 LANGUAGE c
 PARALLEL SAFE
AS '$libdir/pgcrypto', $function$pg_random_uuid$function$
```

#### `public.gen_salt(text)`
```sql
CREATE OR REPLACE FUNCTION public.gen_salt(text)
 RETURNS text
 LANGUAGE c
 PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pg_gen_salt$function$
```

#### `public.gen_salt(text, integer)`
```sql
CREATE OR REPLACE FUNCTION public.gen_salt(text, integer)
 RETURNS text
 LANGUAGE c
 PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pg_gen_salt_rounds$function$
```

#### `public.gist_translate_cmptype_btree(integer)`
```sql
CREATE OR REPLACE FUNCTION public.gist_translate_cmptype_btree(integer)
 RETURNS smallint
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$gist_translate_cmptype_btree$function$
```

#### `public.hmac(text, text, text)`
```sql
CREATE OR REPLACE FUNCTION public.hmac(text, text, text)
 RETURNS bytea
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pg_hmac$function$
```

#### `public.hmac(bytea, bytea, text)`
```sql
CREATE OR REPLACE FUNCTION public.hmac(bytea, bytea, text)
 RETURNS bytea
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pg_hmac$function$
```

#### `public.int2_dist(smallint, smallint)`
```sql
CREATE OR REPLACE FUNCTION public.int2_dist(smallint, smallint)
 RETURNS smallint
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$int2_dist$function$
```

#### `public.int4_dist(integer, integer)`
```sql
CREATE OR REPLACE FUNCTION public.int4_dist(integer, integer)
 RETURNS integer
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$int4_dist$function$
```

#### `public.int8_dist(bigint, bigint)`
```sql
CREATE OR REPLACE FUNCTION public.int8_dist(bigint, bigint)
 RETURNS bigint
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$int8_dist$function$
```

#### `public.interval_dist(interval, interval)`
```sql
CREATE OR REPLACE FUNCTION public.interval_dist(interval, interval)
 RETURNS interval
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$interval_dist$function$
```

#### `public.oid_dist(oid, oid)`
```sql
CREATE OR REPLACE FUNCTION public.oid_dist(oid, oid)
 RETURNS oid
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$oid_dist$function$
```

#### `public.pgp_armor_headers(text, OUT key text, OUT value text)`
```sql
CREATE OR REPLACE FUNCTION public.pgp_armor_headers(text, OUT key text, OUT value text)
 RETURNS SETOF record
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pgp_armor_headers$function$
```

#### `public.pgp_key_id(bytea)`
```sql
CREATE OR REPLACE FUNCTION public.pgp_key_id(bytea)
 RETURNS text
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pgp_key_id_w$function$
```

#### `public.pgp_pub_decrypt(bytea, bytea)`
```sql
CREATE OR REPLACE FUNCTION public.pgp_pub_decrypt(bytea, bytea)
 RETURNS text
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pgp_pub_decrypt_text$function$
```

#### `public.pgp_pub_decrypt(bytea, bytea, text)`
```sql
CREATE OR REPLACE FUNCTION public.pgp_pub_decrypt(bytea, bytea, text)
 RETURNS text
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pgp_pub_decrypt_text$function$
```

#### `public.pgp_pub_decrypt(bytea, bytea, text, text)`
```sql
CREATE OR REPLACE FUNCTION public.pgp_pub_decrypt(bytea, bytea, text, text)
 RETURNS text
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pgp_pub_decrypt_text$function$
```

#### `public.pgp_pub_decrypt_bytea(bytea, bytea)`
```sql
CREATE OR REPLACE FUNCTION public.pgp_pub_decrypt_bytea(bytea, bytea)
 RETURNS bytea
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pgp_pub_decrypt_bytea$function$
```

#### `public.pgp_pub_decrypt_bytea(bytea, bytea, text)`
```sql
CREATE OR REPLACE FUNCTION public.pgp_pub_decrypt_bytea(bytea, bytea, text)
 RETURNS bytea
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pgp_pub_decrypt_bytea$function$
```

#### `public.pgp_pub_decrypt_bytea(bytea, bytea, text, text)`
```sql
CREATE OR REPLACE FUNCTION public.pgp_pub_decrypt_bytea(bytea, bytea, text, text)
 RETURNS bytea
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pgp_pub_decrypt_bytea$function$
```

#### `public.pgp_pub_encrypt(text, bytea)`
```sql
CREATE OR REPLACE FUNCTION public.pgp_pub_encrypt(text, bytea)
 RETURNS bytea
 LANGUAGE c
 PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pgp_pub_encrypt_text$function$
```

#### `public.pgp_pub_encrypt(text, bytea, text)`
```sql
CREATE OR REPLACE FUNCTION public.pgp_pub_encrypt(text, bytea, text)
 RETURNS bytea
 LANGUAGE c
 PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pgp_pub_encrypt_text$function$
```

#### `public.pgp_pub_encrypt_bytea(bytea, bytea)`
```sql
CREATE OR REPLACE FUNCTION public.pgp_pub_encrypt_bytea(bytea, bytea)
 RETURNS bytea
 LANGUAGE c
 PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pgp_pub_encrypt_bytea$function$
```

#### `public.pgp_pub_encrypt_bytea(bytea, bytea, text)`
```sql
CREATE OR REPLACE FUNCTION public.pgp_pub_encrypt_bytea(bytea, bytea, text)
 RETURNS bytea
 LANGUAGE c
 PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pgp_pub_encrypt_bytea$function$
```

#### `public.pgp_sym_decrypt(bytea, text)`
```sql
CREATE OR REPLACE FUNCTION public.pgp_sym_decrypt(bytea, text)
 RETURNS text
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pgp_sym_decrypt_text$function$
```

#### `public.pgp_sym_decrypt(bytea, text, text)`
```sql
CREATE OR REPLACE FUNCTION public.pgp_sym_decrypt(bytea, text, text)
 RETURNS text
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pgp_sym_decrypt_text$function$
```

#### `public.pgp_sym_decrypt_bytea(bytea, text)`
```sql
CREATE OR REPLACE FUNCTION public.pgp_sym_decrypt_bytea(bytea, text)
 RETURNS bytea
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pgp_sym_decrypt_bytea$function$
```

#### `public.pgp_sym_decrypt_bytea(bytea, text, text)`
```sql
CREATE OR REPLACE FUNCTION public.pgp_sym_decrypt_bytea(bytea, text, text)
 RETURNS bytea
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pgp_sym_decrypt_bytea$function$
```

#### `public.pgp_sym_encrypt(text, text)`
```sql
CREATE OR REPLACE FUNCTION public.pgp_sym_encrypt(text, text)
 RETURNS bytea
 LANGUAGE c
 PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pgp_sym_encrypt_text$function$
```

#### `public.pgp_sym_encrypt(text, text, text)`
```sql
CREATE OR REPLACE FUNCTION public.pgp_sym_encrypt(text, text, text)
 RETURNS bytea
 LANGUAGE c
 PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pgp_sym_encrypt_text$function$
```

#### `public.pgp_sym_encrypt_bytea(bytea, text)`
```sql
CREATE OR REPLACE FUNCTION public.pgp_sym_encrypt_bytea(bytea, text)
 RETURNS bytea
 LANGUAGE c
 PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pgp_sym_encrypt_bytea$function$
```

#### `public.pgp_sym_encrypt_bytea(bytea, text, text)`
```sql
CREATE OR REPLACE FUNCTION public.pgp_sym_encrypt_bytea(bytea, text, text)
 RETURNS bytea
 LANGUAGE c
 PARALLEL SAFE STRICT
AS '$libdir/pgcrypto', $function$pgp_sym_encrypt_bytea$function$
```

#### `public.time_dist(time without time zone, time without time zone)`
```sql
CREATE OR REPLACE FUNCTION public.time_dist(time without time zone, time without time zone)
 RETURNS interval
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$time_dist$function$
```

#### `public.trg_consommation()`
```sql
CREATE OR REPLACE FUNCTION public.trg_consommation()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
DECLARE
  v_type_service VARCHAR(20);
  v_prix NUMERIC(8,2);
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM sejour
    WHERE num_sejour = NEW.num_sejour AND date_checkout IS NULL
  ) THEN
    RAISE EXCEPTION 'Séjour clôturé ou inexistant : consommation refusée';
  END IF;

  SELECT type_service, prix_unitaire INTO v_type_service, v_prix
  FROM service
  WHERE id_service = NEW.id_service AND disponible;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Service indisponible ou introuvable';
  END IF;

  IF NEW.type_flux = 'blanchisserie' THEN
    IF v_type_service <> 'blanchisserie'
       OR NEW.id_commande IS NULL
       OR length(trim(coalesce(NEW.article, ''))) = 0 THEN
      RAISE EXCEPTION 'Une ligne de blanchisserie exige un service, une commande et un article';
    END IF;
    IF NEW.statut = 'demandee' THEN
      NEW.statut := 'recue';
    END IF;
    NEW.prix_applique := v_prix * CASE WHEN NEW.express THEN 1.5 ELSE 1 END;
    PERFORM pg_advisory_xact_lock(hashtext(NEW.id_commande::text));
    IF EXISTS (
      SELECT 1 FROM consommer c
      WHERE c.id_commande = NEW.id_commande
        AND (c.num_sejour <> NEW.num_sejour OR c.express <> NEW.express)
    ) THEN
      RAISE EXCEPTION 'Les lignes d''une commande doivent partager séjour et option express';
    END IF;
  ELSE
    IF NEW.id_commande IS NOT NULL OR NEW.express OR NEW.article IS NOT NULL THEN
      RAISE EXCEPTION 'Les champs de commande sont réservés à la blanchisserie';
    END IF;
    IF NEW.prix_applique IS NULL THEN
      NEW.prix_applique := v_prix;
    END IF;
  END IF;
  RETURN NEW;
END $function$
```

#### `public.trg_controle_reservation()`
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
    WHERE id_categorie = NEW.id_categorie AND etat IN ('prete', 'occupee');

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
$function$
```

#### `public.trg_sejour()`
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
END $function$
```

#### `public.ts_dist(timestamp without time zone, timestamp without time zone)`
```sql
CREATE OR REPLACE FUNCTION public.ts_dist(timestamp without time zone, timestamp without time zone)
 RETURNS interval
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$ts_dist$function$
```

#### `public.tstz_dist(timestamp with time zone, timestamp with time zone)`
```sql
CREATE OR REPLACE FUNCTION public.tstz_dist(timestamp with time zone, timestamp with time zone)
 RETURNS interval
 LANGUAGE c
 IMMUTABLE PARALLEL SAFE STRICT
AS '$libdir/btree_gist', $function$tstz_dist$function$
```

### Triggers

| Table | Trigger | Définition |
|---|---|---|
| `chambre` | `t_audit_chambre` | `CREATE TRIGGER t_audit_chambre AFTER UPDATE OF etat ON chambre FOR EACH ROW EXECUTE FUNCTION aurel_journaliser_action()` |
| `chambre` | `t_verifier_etat_chambre` | `CREATE TRIGGER t_verifier_etat_chambre BEFORE UPDATE OF etat ON chambre FOR EACH ROW EXECUTE FUNCTION aurel_verifier_etat_chambre()` |
| `client` | `t_audit_client_statut` | `CREATE TRIGGER t_audit_client_statut AFTER UPDATE OF statut_compte ON client FOR EACH ROW EXECUTE FUNCTION aurel_journaliser_action()` |
| `client_option` | `t_audit_client_option` | `CREATE TRIGGER t_audit_client_option AFTER INSERT OR UPDATE ON client_option FOR EACH ROW EXECUTE FUNCTION aurel_journaliser_action()` |
| `consommer` | `t_audit_consommer` | `CREATE TRIGGER t_audit_consommer AFTER INSERT OR UPDATE ON consommer FOR EACH ROW EXECUTE FUNCTION aurel_journaliser_action()` |
| `consommer` | `t_consommation` | `CREATE TRIGGER t_consommation BEFORE INSERT ON consommer FOR EACH ROW EXECUTE FUNCTION trg_consommation()` |
| `consommer` | `t_verifier_transition_consommation` | `CREATE TRIGGER t_verifier_transition_consommation BEFORE UPDATE ON consommer FOR EACH ROW EXECUTE FUNCTION aurel_verifier_transition_consommation()` |
| `paiement` | `t_audit_paiement` | `CREATE TRIGGER t_audit_paiement AFTER INSERT OR UPDATE ON paiement FOR EACH ROW EXECUTE FUNCTION aurel_journaliser_action()` |
| `paiement` | `t_confirmer_apres_acompte` | `CREATE TRIGGER t_confirmer_apres_acompte AFTER INSERT ON paiement FOR EACH ROW EXECUTE FUNCTION aurel_confirmer_apres_acompte()` |
| `paiement` | `t_valider_paiement` | `CREATE TRIGGER t_valider_paiement BEFORE INSERT OR UPDATE ON paiement FOR EACH ROW EXECUTE FUNCTION aurel_valider_paiement()` |
| `planning_shift` | `t_audit_planning_shift` | `CREATE TRIGGER t_audit_planning_shift AFTER INSERT OR UPDATE ON planning_shift FOR EACH ROW EXECUTE FUNCTION aurel_journaliser_action()` |
| `planning_shift` | `t_verifier_planning_shift` | `CREATE TRIGGER t_verifier_planning_shift BEFORE INSERT OR UPDATE ON planning_shift FOR EACH ROW EXECUTE FUNCTION aurel_verifier_planning_shift()` |
| `reclamation` | `t_audit_reclamation` | `CREATE TRIGGER t_audit_reclamation AFTER INSERT OR UPDATE ON reclamation FOR EACH ROW EXECUTE FUNCTION aurel_journaliser_action()` |
| `reservation` | `t_audit_reservation` | `CREATE TRIGGER t_audit_reservation AFTER INSERT OR UPDATE ON reservation FOR EACH ROW EXECUTE FUNCTION aurel_journaliser_action()` |
| `reservation` | `t_remboursement_annulation_client` | `CREATE TRIGGER t_remboursement_annulation_client AFTER UPDATE OF statut ON reservation FOR EACH ROW EXECUTE FUNCTION aurel_creer_remboursement_annulation_client()` |
| `reservation` | `t_remboursement_annulation_hotel` | `CREATE TRIGGER t_remboursement_annulation_hotel AFTER UPDATE OF statut ON reservation FOR EACH ROW EXECUTE FUNCTION aurel_creer_remboursement_annulation_hotel()` |
| `reservation` | `t_reservation` | `CREATE TRIGGER t_reservation BEFORE INSERT OR UPDATE ON reservation FOR EACH ROW EXECUTE FUNCTION trg_controle_reservation()` |
| `reservation` | `t_verifier_annulation_reservation` | `CREATE TRIGGER t_verifier_annulation_reservation BEFORE INSERT OR UPDATE ON reservation FOR EACH ROW EXECUTE FUNCTION aurel_verifier_annulation_reservation()` |
| `reservation` | `t_verifier_transition_reservation` | `CREATE TRIGGER t_verifier_transition_reservation BEFORE INSERT OR UPDATE OF statut ON reservation FOR EACH ROW EXECUTE FUNCTION aurel_verifier_transition_reservation()` |
| `role_permission` | `t_audit_role_permission` | `CREATE TRIGGER t_audit_role_permission AFTER INSERT OR UPDATE ON role_permission FOR EACH ROW EXECUTE FUNCTION aurel_journaliser_action()` |
| `sejour` | `t_sejour` | `CREATE TRIGGER t_sejour AFTER INSERT OR UPDATE OF date_checkout ON sejour FOR EACH ROW EXECUTE FUNCTION trg_sejour()` |
| `sejour` | `t_verifier_solde_checkout` | `CREATE TRIGGER t_verifier_solde_checkout BEFORE UPDATE OF date_checkout ON sejour FOR EACH ROW EXECUTE FUNCTION aurel_verifier_solde_checkout()` |
| `tarifer` | `t_audit_tarifer` | `CREATE TRIGGER t_audit_tarifer AFTER INSERT OR UPDATE ON tarifer FOR EACH ROW EXECUTE FUNCTION aurel_journaliser_action()` |
| `tarifer` | `t_verifier_chevauchement_tarif` | `CREATE TRIGGER t_verifier_chevauchement_tarif BEFORE INSERT OR UPDATE ON tarifer FOR EACH ROW EXECUTE FUNCTION aurel_verifier_chevauchement_tarif()` |

## 6. Ordre d’insertion et modèles d’INSERT

Ordre parent → enfant dérivé des FK :

```text
`article_lavage` → `carte_item` → `compte` → `equipement` → `faq` → `hero_clip` → `hotel` → `images_used` → `otp_request` → `restaurant_parametre` → `role` → `saison` → `categorie_chambre` → `client` → `code_otp` → `employe` → `evenement` → `forfait` → `journal_audit` → `offre` → `role_permission` → `service` → `chambre` → `client_option` → `comprendre` → `employe_compte` → `equiper` → `notification_client` → `planning_shift` → `reclamation` → `spa_parametre` → `tarif_lavage` → `tarifer` → `reservation` → `fusion_archive_reservation_validation` → `sejour` → `avis` → `demande_lavage` → `facture` → `reservation_restaurant` → `reservation_spa` → `consommer` → `reservation_restaurant_article`
```
**Cycle ou dépendances cycliques à traiter séparément :** `paiement`. Pour ces tables, insérer avec FK NULL lorsque permis, ou utiliser les contraintes DEFERRABLE dans une transaction; vérifier la règle métier avant tout changement.

Les exemples suivants sont des **modèles psql paramétrés**, non exécutés. Définir les paramètres `p_<table>_<colonne>` avant exécution; fournir des valeurs compatibles avec les CHECK/UNIQUE et des FK déjà existantes. Pour `compte.mot_de_passe`, fournir uniquement un hash sûr généré par l’application, jamais un mot de passe en clair. Aucun identifiant ou donnée réelle n’est inclus.

### `article_lavage`
```sql
INSERT INTO public."article_lavage" ("code", "libelle") VALUES (:'p_article_lavage_code', :'p_article_lavage_libelle');
```

### `avis`
```sql
INSERT INTO public."avis" ("num_sejour", "note") VALUES (:'p_avis_num_sejour', :'p_avis_note');
```

### `carte_item`
```sql
INSERT INTO public."carte_item" ("rubrique", "libelle", "description", "prix", "ordre") VALUES (:'p_carte_item_rubrique', :'p_carte_item_libelle', :'p_carte_item_description', :'p_carte_item_prix', :'p_carte_item_ordre');
```

### `categorie_chambre`
```sql
INSERT INTO public."categorie_chambre" ("id_hotel", "libelle", "description", "capacite", "superficie", "type_lit", "prix_base") VALUES (:'p_categorie_chambre_id_hotel', :'p_categorie_chambre_libelle', :'p_categorie_chambre_description', :'p_categorie_chambre_capacite', :'p_categorie_chambre_superficie', :'p_categorie_chambre_type_lit', :'p_categorie_chambre_prix_base');
```

### `chambre`
```sql
INSERT INTO public."chambre" ("num_chambre", "id_categorie", "etage") VALUES (:'p_chambre_num_chambre', :'p_chambre_id_categorie', :'p_chambre_etage');
```

### `client`
```sql
INSERT INTO public."client" ("nom", "prenom", "email", "telephone", "pays") VALUES (:'p_client_nom', :'p_client_prenom', :'p_client_email', :'p_client_telephone', :'p_client_pays');
```

### `client_option`
```sql
INSERT INTO public."client_option" ("id_client", "code_option") VALUES (:'p_client_option_id_client', :'p_client_option_code_option');
```

### `code_otp`
```sql
INSERT INTO public."code_otp" ("id_compte", "code_hache", "usage_code", "date_expiration") VALUES (:'p_code_otp_id_compte', :'p_code_otp_code_hache', :'p_code_otp_usage_code', :'p_code_otp_date_expiration');
```

### `comprendre`
```sql
INSERT INTO public."comprendre" ("id_forfait", "id_service", "quantite_incluse") VALUES (:'p_comprendre_id_forfait', :'p_comprendre_id_service', :'p_comprendre_quantite_incluse');
```

### `compte`
Valeur `mot_de_passe` attendue : hash BCrypt uniquement; aucune valeur réelle reportée.
```sql
INSERT INTO public."compte" ("email", "mot_de_passe") VALUES (:'p_compte_email', :'p_compte_mot_de_passe');
```

### `consommer`
```sql
INSERT INTO public."consommer" ("num_sejour", "id_service", "quantite", "prix_applique") VALUES (:'p_consommer_num_sejour', :'p_consommer_id_service', :'p_consommer_quantite', :'p_consommer_prix_applique');
```

### `demande_lavage`
```sql
INSERT INTO public."demande_lavage" ("id_commande", "num_sejour", "id_client") VALUES (:'p_demande_lavage_id_commande', :'p_demande_lavage_num_sejour', :'p_demande_lavage_id_client');
```

### `employe`
```sql
INSERT INTO public."employe" ("id_compte", "id_role", "id_hotel", "nom", "prenom", "date_embauche") VALUES (:'p_employe_id_compte', :'p_employe_id_role', :'p_employe_id_hotel', :'p_employe_nom', :'p_employe_prenom', :'p_employe_date_embauche');
```

### `employe_compte`
```sql
INSERT INTO public."employe_compte" ("id_employe", "id_compte") VALUES (:'p_employe_compte_id_employe', :'p_employe_compte_id_compte');
```

### `equipement`
```sql
INSERT INTO public."equipement" ("libelle", "type_equipement") VALUES (:'p_equipement_libelle', :'p_equipement_type_equipement');
```

### `equiper`
```sql
INSERT INTO public."equiper" ("id_categorie", "id_equipement") VALUES (:'p_equiper_id_categorie', :'p_equiper_id_equipement');
```

### `evenement`
```sql
INSERT INTO public."evenement" ("titre", "date_evenement", "description", "image_url", "image_alt", "id_hotel", "date_debut") VALUES (:'p_evenement_titre', :'p_evenement_date_evenement', :'p_evenement_description', :'p_evenement_image_url', :'p_evenement_image_alt', :'p_evenement_id_hotel', :'p_evenement_date_debut');
```

### `facture`
```sql
INSERT INTO public."facture" ("num_sejour", "montant_nuitees", "montant_services", "montant_tva", "montant_taxe_sejour", "total_ttc") VALUES (:'p_facture_num_sejour', :'p_facture_montant_nuitees', :'p_facture_montant_services', :'p_facture_montant_tva', :'p_facture_montant_taxe_sejour', :'p_facture_total_ttc');
```

### `faq`
```sql
INSERT INTO public."faq" ("question", "reponse") VALUES (:'p_faq_question', :'p_faq_reponse');
```

### `forfait`
```sql
INSERT INTO public."forfait" ("id_hotel", "libelle", "description", "prix") VALUES (:'p_forfait_id_hotel', :'p_forfait_libelle', :'p_forfait_description', :'p_forfait_prix');
```

### `fusion_archive_reservation_validation`
```sql
INSERT INTO public."fusion_archive_reservation_validation" ("source_database", "source_reservation_id", "target_reservation_id", "source_client_email", "reason", "snapshot") VALUES (:'p_fusion_archive_reservation_validation_source_database', :'p_fusion_archive_reservation_validation_source_reservation_id', :'p_fusion_archive_reservation_validation_target_reservation_id', :'p_fusion_archive_reservation_validation_source_client_email', :'p_fusion_archive_reservation_validation_reason', :'p_fusion_archive_reservation_validation_snapshot');
```

### `hero_clip`
```sql
INSERT INTO public."hero_clip" ("ordre", "titre", "video_url") VALUES (:'p_hero_clip_ordre', :'p_hero_clip_titre', :'p_hero_clip_video_url');
```

### `hotel`
```sql
INSERT INTO public."hotel" ("nom", "adresse", "ville", "telephone", "email", "taxe_sejour", "taux_tva") VALUES (:'p_hotel_nom', :'p_hotel_adresse', :'p_hotel_ville', :'p_hotel_telephone', :'p_hotel_email', :'p_hotel_taxe_sejour', :'p_hotel_taux_tva');
```

### `images_used`
```sql
INSERT INTO public."images_used" ("image_id", "source_url", "section") VALUES (:'p_images_used_image_id', :'p_images_used_source_url', :'p_images_used_section');
```

### `journal_audit`
```sql
INSERT INTO public."journal_audit" ("action", "entite", "id_entite") VALUES (:'p_journal_audit_action', :'p_journal_audit_entite', :'p_journal_audit_id_entite');
```

### `notification_client`
```sql
INSERT INTO public."notification_client" ("id_client", "type_notification", "titre", "message") VALUES (:'p_notification_client_id_client', :'p_notification_client_type_notification', :'p_notification_client_titre', :'p_notification_client_message');
```

### `offre`
```sql
INSERT INTO public."offre" ("id_hotel", "code_offre", "titre", "description", "date_debut", "date_fin") VALUES (:'p_offre_id_hotel', :'p_offre_code_offre', :'p_offre_titre', :'p_offre_description', :'p_offre_date_debut', :'p_offre_date_fin');
```

### `otp_request`
```sql
INSERT INTO public."otp_request" ("email", "usage_code") VALUES (:'p_otp_request_email', :'p_otp_request_usage_code');
```

### `paiement`
```sql
INSERT INTO public."paiement" ("num_reservation", "montant", "type_paiement", "mode_paiement") VALUES (:'p_paiement_num_reservation', :'p_paiement_montant', :'p_paiement_type_paiement', :'p_paiement_mode_paiement');
```

### `planning_shift`
```sql
INSERT INTO public."planning_shift" ("id_employe", "jour", "heure_debut", "heure_fin", "poste") VALUES (:'p_planning_shift_id_employe', :'p_planning_shift_jour', :'p_planning_shift_heure_debut', :'p_planning_shift_heure_fin', :'p_planning_shift_poste');
```

### `reclamation`
```sql
INSERT INTO public."reclamation" ("type_concerne", "message") VALUES (:'p_reclamation_type_concerne', :'p_reclamation_message');
```

### `reservation`
```sql
INSERT INTO public."reservation" ("id_client", "id_categorie", "date_arrivee", "date_depart", "nb_adultes") VALUES (:'p_reservation_id_client', :'p_reservation_id_categorie', :'p_reservation_date_arrivee', :'p_reservation_date_depart', :'p_reservation_nb_adultes');
```

### `reservation_restaurant`
```sql
INSERT INTO public."reservation_restaurant" ("id_client", "lieu", "date_reservation", "heure_reservation", "nb_personnes") VALUES (:'p_reservation_restaurant_id_client', :'p_reservation_restaurant_lieu', :'p_reservation_restaurant_date_reservation', :'p_reservation_restaurant_heure_reservation', :'p_reservation_restaurant_nb_personnes');
```

### `reservation_restaurant_article`
```sql
INSERT INTO public."reservation_restaurant_article" ("id_reservation_restaurant", "id_carte_item", "quantite", "prix_applique", "total") VALUES (:'p_reservation_restaurant_article_id_reservation_restaurant', :'p_reservation_restaurant_article_id_carte_item', :'p_reservation_restaurant_article_quantite', :'p_reservation_restaurant_article_prix_applique', :'p_reservation_restaurant_article_total');
```

### `reservation_spa`
```sql
INSERT INTO public."reservation_spa" ("id_client", "num_sejour", "id_service", "date_heure", "nb_personnes") VALUES (:'p_reservation_spa_id_client', :'p_reservation_spa_num_sejour', :'p_reservation_spa_id_service', :'p_reservation_spa_date_heure', :'p_reservation_spa_nb_personnes');
```

### `restaurant_parametre`
```sql
INSERT INTO public."restaurant_parametre" ("lieu", "heure_ouverture", "heure_fermeture", "capacite", "duree_minutes") VALUES (:'p_restaurant_parametre_lieu', :'p_restaurant_parametre_heure_ouverture', :'p_restaurant_parametre_heure_fermeture', :'p_restaurant_parametre_capacite', :'p_restaurant_parametre_duree_minutes');
```

### `role`
```sql
INSERT INTO public."role" ("code_role", "libelle", "departement") VALUES (:'p_role_code_role', :'p_role_libelle', :'p_role_departement');
```

### `role_permission`
```sql
INSERT INTO public."role_permission" ("id_role", "code_permission") VALUES (:'p_role_permission_id_role', :'p_role_permission_code_permission');
```

### `saison`
```sql
INSERT INTO public."saison" ("libelle", "date_debut", "date_fin") VALUES (:'p_saison_libelle', :'p_saison_date_debut', :'p_saison_date_fin');
```

### `sejour`
```sql
INSERT INTO public."sejour" ("num_reservation", "id_employe_arrivee") VALUES (:'p_sejour_num_reservation', :'p_sejour_id_employe_arrivee');
```

### `service`
```sql
INSERT INTO public."service" ("id_hotel", "libelle", "type_service", "prix_unitaire") VALUES (:'p_service_id_hotel', :'p_service_libelle', :'p_service_type_service', :'p_service_prix_unitaire');
```

### `spa_parametre`
```sql
INSERT INTO public."spa_parametre" ("id_service", "duree_minutes", "heure_ouverture", "heure_fermeture", "capacite") VALUES (:'p_spa_parametre_id_service', :'p_spa_parametre_duree_minutes', :'p_spa_parametre_heure_ouverture', :'p_spa_parametre_heure_fermeture', :'p_spa_parametre_capacite');
```

### `tarif_lavage`
```sql
INSERT INTO public."tarif_lavage" ("id_article", "id_service", "prix") VALUES (:'p_tarif_lavage_id_article', :'p_tarif_lavage_id_service', :'p_tarif_lavage_prix');
```

### `tarifer`
```sql
INSERT INTO public."tarifer" ("id_categorie", "id_saison", "prix_nuit") VALUES (:'p_tarifer_id_categorie', :'p_tarifer_id_saison', :'p_tarifer_prix_nuit');
```

## 7. Index manquants recommandés — non exécutés

Détection conservatrice : FK sans index B-tree valide non partiel commençant par le même ensemble de colonnes. Les index ne sont que proposés; ils n’ont pas été créés.

```sql
CREATE INDEX IF NOT EXISTS "idx_chambre_id_categorie_fk" ON public."chambre" USING btree ("id_categorie");
CREATE INDEX IF NOT EXISTS "idx_client_option_id_categorie_fk" ON public."client_option" USING btree ("id_categorie");
CREATE INDEX IF NOT EXISTS "idx_code_otp_id_compte_fk" ON public."code_otp" USING btree ("id_compte");
CREATE INDEX IF NOT EXISTS "idx_comprendre_id_service_fk" ON public."comprendre" USING btree ("id_service");
CREATE INDEX IF NOT EXISTS "idx_consommer_id_article_lavage_fk" ON public."consommer" USING btree ("id_article_lavage");
CREATE INDEX IF NOT EXISTS "idx_consommer_id_commande_fk" ON public."consommer" USING btree ("id_commande");
CREATE INDEX IF NOT EXISTS "idx_consommer_id_service_fk" ON public."consommer" USING btree ("id_service");
CREATE INDEX IF NOT EXISTS "idx_employe_id_hotel_fk" ON public."employe" USING btree ("id_hotel");
CREATE INDEX IF NOT EXISTS "idx_employe_id_role_fk" ON public."employe" USING btree ("id_role");
CREATE INDEX IF NOT EXISTS "idx_equiper_id_equipement_fk" ON public."equiper" USING btree ("id_equipement");
CREATE INDEX IF NOT EXISTS "idx_evenement_id_hotel_fk" ON public."evenement" USING btree ("id_hotel");
CREATE INDEX IF NOT EXISTS "idx_forfait_id_hotel_fk" ON public."forfait" USING btree ("id_hotel");
CREATE INDEX IF NOT EXISTS "idx_fusion_archive_reservation_validation_target_reservation" ON public."fusion_archive_reservation_validation" USING btree ("target_reservation_id");
CREATE INDEX IF NOT EXISTS "idx_offre_id_hotel_fk" ON public."offre" USING btree ("id_hotel");
CREATE INDEX IF NOT EXISTS "idx_paiement_id_paiement_origine_fk" ON public."paiement" USING btree ("id_paiement_origine");
CREATE INDEX IF NOT EXISTS "idx_paiement_id_employe_fk" ON public."paiement" USING btree ("id_employe");
CREATE INDEX IF NOT EXISTS "idx_paiement_num_reservation_fk" ON public."paiement" USING btree ("num_reservation");
CREATE INDEX IF NOT EXISTS "idx_planning_shift_id_employe_remplacant_fk" ON public."planning_shift" USING btree ("id_employe_remplacant");
CREATE INDEX IF NOT EXISTS "idx_reclamation_id_client_fk" ON public."reclamation" USING btree ("id_client");
CREATE INDEX IF NOT EXISTS "idx_reclamation_id_employe_fk" ON public."reclamation" USING btree ("id_employe");
CREATE INDEX IF NOT EXISTS "idx_reservation_id_offre_fk" ON public."reservation" USING btree ("id_offre");
CREATE INDEX IF NOT EXISTS "idx_reservation_id_categorie_fk" ON public."reservation" USING btree ("id_categorie");
CREATE INDEX IF NOT EXISTS "idx_reservation_id_employe_fk" ON public."reservation" USING btree ("id_employe");
CREATE INDEX IF NOT EXISTS "idx_reservation_id_forfait_fk" ON public."reservation" USING btree ("id_forfait");
CREATE INDEX IF NOT EXISTS "idx_reservation_num_chambre_fk" ON public."reservation" USING btree ("num_chambre");
CREATE INDEX IF NOT EXISTS "idx_reservation_restaurant_num_sejour_fk" ON public."reservation_restaurant" USING btree ("num_sejour");
CREATE INDEX IF NOT EXISTS "idx_reservation_restaurant_article_id_carte_item_fk" ON public."reservation_restaurant_article" USING btree ("id_carte_item");
CREATE INDEX IF NOT EXISTS "idx_reservation_restaurant_article_id_reservation_restaurant" ON public."reservation_restaurant_article" USING btree ("id_reservation_restaurant");
CREATE INDEX IF NOT EXISTS "idx_reservation_spa_num_sejour_fk" ON public."reservation_spa" USING btree ("num_sejour");
CREATE INDEX IF NOT EXISTS "idx_sejour_id_employe_arrivee_fk" ON public."sejour" USING btree ("id_employe_arrivee");
CREATE INDEX IF NOT EXISTS "idx_sejour_id_employe_depart_fk" ON public."sejour" USING btree ("id_employe_depart");
CREATE INDEX IF NOT EXISTS "idx_service_id_hotel_fk" ON public."service" USING btree ("id_hotel");
CREATE INDEX IF NOT EXISTS "idx_tarif_lavage_id_service_fk" ON public."tarif_lavage" USING btree ("id_service");
CREATE INDEX IF NOT EXISTS "idx_tarifer_id_saison_fk" ON public."tarifer" USING btree ("id_saison");
```

Pour les autres indexations, mesurer les requêtes réelles (`EXPLAIN (ANALYZE, BUFFERS)`) avant décision; aucun index additionnel n’est proposé sans preuve de plan/charge.

## 8. Problèmes et contrôles

- Tables vides : **4** / 44.
  - `fusion_archive_reservation_validation`, `notification_client`, `reservation_restaurant_article`, `reservation_spa`
- FK inspectées : **59**; lignes orphelines détectées : **0**.
  - Aucune référence orpheline détectée par requête anti-jointure.
- Contraintes non validées : **0**.
- Index invalides : **0**.
- FK sans couverture d’index détectée : **34**; voir les commandes proposées ci-dessus.
- Notifications : `0` ligne(s) dans `notification_client`; une table vide peut être légitime si aucune notification persistée n’a encore été créée.
- Les règles métier non exprimées par FK/UNIQUE/CHECK/triggers peuvent nécessiter des contrôles applicatifs additionnels; ce rapport n’infère pas d’anomalie à partir de données personnelles.

## Exports associés

- [Structure seule](../db/export_structure.sql) : export `pg_dump --schema-only`.
- [Base complète](../db/export_complet.sql) : dump SQL contenant les données réelles; fichier sensible, à conserver dans un emplacement protégé. Le rapport, lui, n’inclut aucune valeur réelle de compte, aucun hash, aucune coordonnée client.

