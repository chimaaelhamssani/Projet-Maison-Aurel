# Dictionnaire complet des données — MAISON AUREL

Source vérifiée : copie isolée `maison_aurel_work_20261222_014511`.
Périmètre : 32 tables du schéma cible PostgreSQL.
Vues publiques : 11. Triggers publics : 23.

Les tables `hero_clip` et `images_used` sont conservées comme extensions
de la copie de travail mais ne font pas partie des 32 tables du cahier.

## `avis`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_avis` | `integer` | non | `nextval('avis_id_avis_seq'::regclass)` |
| 2 | `num_sejour` | `integer` | non | `—` |
| 3 | `note` | `smallint` | non | `—` |
| 4 | `commentaire` | `text` | oui | `—` |
| 5 | `date_avis` | `date` | non | `CURRENT_DATE` |

Contraintes :

- `avis_date_avis_not_null` (n) — NOT NULL date_avis
- `avis_id_avis_not_null` (n) — NOT NULL id_avis
- `avis_note_check` (c) — CHECK (((note >= 1) AND (note <= 5)))
- `avis_note_not_null` (n) — NOT NULL note
- `avis_num_sejour_fkey` (f) — FOREIGN KEY (num_sejour) REFERENCES sejour(num_sejour)
- `avis_num_sejour_key` (u) — UNIQUE (num_sejour)
- `avis_num_sejour_not_null` (n) — NOT NULL num_sejour
- `avis_pkey` (p) — PRIMARY KEY (id_avis)

## `categorie_chambre`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_categorie` | `integer` | non | `nextval('categorie_chambre_id_categorie_seq'::regclass)` |
| 2 | `id_hotel` | `integer` | non | `—` |
| 3 | `libelle` | `character varying` | non | `—` |
| 4 | `description` | `text` | non | `—` |
| 5 | `capacite` | `smallint` | non | `—` |
| 6 | `superficie` | `smallint` | non | `—` |
| 7 | `type_lit` | `character varying` | non | `—` |
| 8 | `prix_base` | `numeric` | non | `—` |
| 9 | `image` | `character varying` | oui | `—` |

Contraintes :

- `categorie_chambre_capacite_check` (c) — CHECK (((capacite >= 1) AND (capacite <= 8)))
- `categorie_chambre_capacite_not_null` (n) — NOT NULL capacite
- `categorie_chambre_description_not_null` (n) — NOT NULL description
- `categorie_chambre_id_categorie_not_null` (n) — NOT NULL id_categorie
- `categorie_chambre_id_hotel_fkey` (f) — FOREIGN KEY (id_hotel) REFERENCES hotel(id_hotel)
- `categorie_chambre_id_hotel_libelle_key` (u) — UNIQUE (id_hotel, libelle)
- `categorie_chambre_id_hotel_not_null` (n) — NOT NULL id_hotel
- `categorie_chambre_libelle_not_null` (n) — NOT NULL libelle
- `categorie_chambre_pkey` (p) — PRIMARY KEY (id_categorie)
- `categorie_chambre_prix_base_check` (c) — CHECK ((prix_base > (0)::numeric))
- `categorie_chambre_prix_base_not_null` (n) — NOT NULL prix_base
- `categorie_chambre_superficie_check` (c) — CHECK ((superficie > 0))
- `categorie_chambre_superficie_not_null` (n) — NOT NULL superficie
- `categorie_chambre_type_lit_not_null` (n) — NOT NULL type_lit

## `chambre`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `num_chambre` | `integer` | non | `—` |
| 2 | `id_categorie` | `integer` | non | `—` |
| 3 | `etage` | `smallint` | non | `—` |
| 4 | `etat` | `character varying` | non | `'prete'::character varying` |

Contraintes :

- `chambre_etage_check` (c) — CHECK ((etage >= 0))
- `chambre_etage_not_null` (n) — NOT NULL etage
- `chambre_etat_check` (c) — CHECK (((etat)::text = ANY (ARRAY[('prete'::character varying)::text, ('occupee'::character varying)::text, ('sale'::character varying)::text, ('propre'::character varying)::text, ('inspectee'::character varying)::text, ('hors_service'::character varying)::text])))
- `chambre_etat_not_null` (n) — NOT NULL etat
- `chambre_id_categorie_fkey` (f) — FOREIGN KEY (id_categorie) REFERENCES categorie_chambre(id_categorie)
- `chambre_id_categorie_not_null` (n) — NOT NULL id_categorie
- `chambre_num_chambre_not_null` (n) — NOT NULL num_chambre
- `chambre_pkey` (p) — PRIMARY KEY (num_chambre)

## `client`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_client` | `integer` | non | `nextval('client_id_client_seq'::regclass)` |
| 2 | `id_compte` | `integer` | oui | `—` |
| 3 | `civilite` | `character varying` | oui | `—` |
| 4 | `nom` | `character varying` | non | `—` |
| 5 | `prenom` | `character varying` | non | `—` |
| 6 | `email` | `character varying` | non | `—` |
| 7 | `telephone` | `character varying` | non | `—` |
| 8 | `pays` | `character varying` | non | `—` |
| 9 | `num_piece_identite` | `character varying` | oui | `—` |
| 10 | `date_naissance` | `date` | oui | `—` |
| 11 | `adresse` | `character varying` | oui | `—` |
| 12 | `statut_compte` | `character varying` | non | `'actif'::character varying` |

Contraintes :

- `ck_client_statut_compte` (c) — CHECK (((statut_compte)::text = ANY (ARRAY[('actif'::character varying)::text, ('supprime'::character varying)::text])))
- `client_civilite_check` (c) — CHECK (((civilite)::text = ANY (ARRAY[('M.'::character varying)::text, ('Mme'::character varying)::text])))
- `client_email_key` (u) — UNIQUE (email)
- `client_email_not_null` (n) — NOT NULL email
- `client_id_client_not_null` (n) — NOT NULL id_client
- `client_id_compte_fkey` (f) — FOREIGN KEY (id_compte) REFERENCES compte(id_compte)
- `client_id_compte_key` (u) — UNIQUE (id_compte)
- `client_nom_not_null` (n) — NOT NULL nom
- `client_pays_not_null` (n) — NOT NULL pays
- `client_pkey` (p) — PRIMARY KEY (id_client)
- `client_prenom_not_null` (n) — NOT NULL prenom
- `client_statut_compte_not_null` (n) — NOT NULL statut_compte
- `client_telephone_not_null` (n) — NOT NULL telephone

## `client_option`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_client_option` | `bigint` | non | `—` |
| 2 | `id_client` | `integer` | non | `—` |
| 3 | `code_option` | `character varying` | non | `—` |
| 4 | `id_categorie` | `integer` | oui | `—` |
| 5 | `valeur_texte` | `character varying` | oui | `—` |
| 6 | `valeur_booleenne` | `boolean` | oui | `—` |
| 7 | `actif` | `boolean` | non | `true` |
| 8 | `date_modification` | `timestamp with time zone` | non | `now()` |

Contraintes :

- `client_option_actif_not_null` (n) — NOT NULL actif
- `client_option_check` (c) — CHECK (((((code_option)::text = 'favori'::text) AND (id_categorie IS NOT NULL) AND (valeur_texte IS NULL) AND (valeur_booleenne IS NULL)) OR (((code_option)::text = 'type_oreiller'::text) AND (id_categorie IS NULL) AND (valeur_texte IS NOT NULL) AND ((valeur_texte)::text = ANY (ARRAY[('Standard'::character varying)::text, ('Ferme'::character varying)::text, ('Mœlleux'::character varying)::text])) AND (valeur_booleenne IS NULL)) OR (((code_option)::text = 'depart_tardif'::text) AND (id_categorie IS NULL) AND (valeur_texte IS NULL) AND (valeur_booleenne IS NOT NULL)) OR (((code_option)::text = 'autre'::text) AND (id_categorie IS NULL) AND (valeur_texte IS NOT NULL) AND (valeur_booleenne IS NULL))))
- `client_option_code_option_not_null` (n) — NOT NULL code_option
- `client_option_date_modification_not_null` (n) — NOT NULL date_modification
- `client_option_id_categorie_fkey` (f) — FOREIGN KEY (id_categorie) REFERENCES categorie_chambre(id_categorie) ON DELETE RESTRICT
- `client_option_id_client_fkey` (f) — FOREIGN KEY (id_client) REFERENCES client(id_client) ON DELETE RESTRICT
- `client_option_id_client_not_null` (n) — NOT NULL id_client
- `client_option_id_client_option_not_null` (n) — NOT NULL id_client_option
- `client_option_pkey` (p) — PRIMARY KEY (id_client_option)

## `code_otp`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_code` | `integer` | non | `nextval('code_otp_id_code_seq'::regclass)` |
| 2 | `id_compte` | `integer` | non | `—` |
| 3 | `code_hache` | `character varying` | non | `—` |
| 4 | `usage_code` | `character varying` | non | `—` |
| 5 | `date_expiration` | `timestamp without time zone` | non | `—` |
| 6 | `nb_tentatives` | `smallint` | non | `0` |
| 7 | `utilise` | `boolean` | non | `false` |

Contraintes :

- `code_otp_code_hache_not_null` (n) — NOT NULL code_hache
- `code_otp_date_expiration_not_null` (n) — NOT NULL date_expiration
- `code_otp_id_code_not_null` (n) — NOT NULL id_code
- `code_otp_id_compte_fkey` (f) — FOREIGN KEY (id_compte) REFERENCES compte(id_compte) ON DELETE CASCADE
- `code_otp_id_compte_not_null` (n) — NOT NULL id_compte
- `code_otp_nb_tentatives_check` (c) — CHECK (((nb_tentatives >= 0) AND (nb_tentatives <= 5)))
- `code_otp_nb_tentatives_not_null` (n) — NOT NULL nb_tentatives
- `code_otp_pkey` (p) — PRIMARY KEY (id_code)
- `code_otp_usage_code_check` (c) — CHECK (((usage_code)::text = ANY (ARRAY[('inscription'::character varying)::text, ('mot_de_passe'::character varying)::text])))
- `code_otp_usage_code_not_null` (n) — NOT NULL usage_code
- `code_otp_utilise_not_null` (n) — NOT NULL utilise

## `comprendre`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_forfait` | `integer` | non | `—` |
| 2 | `id_service` | `integer` | non | `—` |
| 3 | `quantite_incluse` | `smallint` | non | `—` |

Contraintes :

- `comprendre_id_forfait_fkey` (f) — FOREIGN KEY (id_forfait) REFERENCES forfait(id_forfait) ON DELETE CASCADE
- `comprendre_id_forfait_not_null` (n) — NOT NULL id_forfait
- `comprendre_id_service_fkey` (f) — FOREIGN KEY (id_service) REFERENCES service(id_service)
- `comprendre_id_service_not_null` (n) — NOT NULL id_service
- `comprendre_pkey` (p) — PRIMARY KEY (id_forfait, id_service)
- `comprendre_quantite_incluse_check` (c) — CHECK ((quantite_incluse > 0))
- `comprendre_quantite_incluse_not_null` (n) — NOT NULL quantite_incluse

## `compte`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_compte` | `integer` | non | `nextval('compte_id_compte_seq'::regclass)` |
| 2 | `email` | `character varying` | non | `—` |
| 3 | `mot_de_passe` | `character varying` | non | `—` |
| 4 | `email_verifie` | `boolean` | non | `false` |
| 5 | `statut` | `character varying` | non | `'actif'::character varying` |
| 6 | `date_creation` | `timestamp without time zone` | non | `now()` |

Contraintes :

- `compte_date_creation_not_null` (n) — NOT NULL date_creation
- `compte_email_key` (u) — UNIQUE (email)
- `compte_email_not_null` (n) — NOT NULL email
- `compte_email_verifie_not_null` (n) — NOT NULL email_verifie
- `compte_id_compte_not_null` (n) — NOT NULL id_compte
- `compte_mot_de_passe_not_null` (n) — NOT NULL mot_de_passe
- `compte_pkey` (p) — PRIMARY KEY (id_compte)
- `compte_statut_check` (c) — CHECK (((statut)::text = ANY (ARRAY[('actif'::character varying)::text, ('bloque'::character varying)::text, ('desactive'::character varying)::text])))
- `compte_statut_not_null` (n) — NOT NULL statut

## `consommer`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `num_sejour` | `integer` | non | `—` |
| 2 | `id_service` | `integer` | non | `—` |
| 3 | `date_heure` | `timestamp without time zone` | non | `clock_timestamp()` |
| 4 | `quantite` | `smallint` | non | `—` |
| 5 | `prix_applique` | `numeric` | non | `—` |
| 6 | `statut` | `character varying` | non | `'demandee'::character varying` |
| 7 | `type_flux` | `character varying` | non | `'consommation'::character varying` |
| 8 | `id_commande` | `uuid` | oui | `—` |
| 9 | `article` | `character varying` | oui | `—` |
| 10 | `express` | `boolean` | non | `false` |

Contraintes :

- `ck_consommer_commande` (c) — CHECK ((((type_flux)::text = 'blanchisserie'::text) = (id_commande IS NOT NULL)))
- `ck_consommer_flux` (c) — CHECK (((type_flux)::text = ANY (ARRAY[('consommation'::character varying)::text, ('demande_service'::character varying)::text, ('blanchisserie'::character varying)::text])))
- `ck_consommer_statut_flux` (c) — CHECK (((((type_flux)::text = 'consommation'::text) AND ((statut)::text = ANY (ARRAY[('demandee'::character varying)::text, ('en_cours'::character varying)::text, ('livree'::character varying)::text, ('annulee'::character varying)::text]))) OR (((type_flux)::text = 'demande_service'::text) AND ((statut)::text = ANY (ARRAY[('demandee'::character varying)::text, ('confirmee'::character varying)::text, ('refusee'::character varying)::text, ('en_cours'::character varying)::text, ('realisee'::character varying)::text, ('annulee'::character varying)::text]))) OR (((type_flux)::text = 'blanchisserie'::text) AND ((statut)::text = ANY (ARRAY[('recue'::character varying)::text, ('lavage'::character varying)::text, ('sechage'::character varying)::text, ('repassage'::character varying)::text, ('prete'::character varying)::text, ('livree'::character varying)::text, ('annulee'::character varying)::text])))))
- `consommer_date_heure_not_null` (n) — NOT NULL date_heure
- `consommer_express_not_null` (n) — NOT NULL express
- `consommer_id_service_fkey` (f) — FOREIGN KEY (id_service) REFERENCES service(id_service)
- `consommer_id_service_not_null` (n) — NOT NULL id_service
- `consommer_num_sejour_fkey` (f) — FOREIGN KEY (num_sejour) REFERENCES sejour(num_sejour)
- `consommer_num_sejour_not_null` (n) — NOT NULL num_sejour
- `consommer_pkey` (p) — PRIMARY KEY (num_sejour, id_service, date_heure)
- `consommer_prix_applique_check` (c) — CHECK ((prix_applique >= (0)::numeric))
- `consommer_prix_applique_not_null` (n) — NOT NULL prix_applique
- `consommer_quantite_check` (c) — CHECK ((quantite > 0))
- `consommer_quantite_not_null` (n) — NOT NULL quantite
- `consommer_statut_check` (c) — CHECK (((statut)::text = ANY (ARRAY[('demandee'::character varying)::text, ('confirmee'::character varying)::text, ('refusee'::character varying)::text, ('en_cours'::character varying)::text, ('recue'::character varying)::text, ('lavage'::character varying)::text, ('sechage'::character varying)::text, ('repassage'::character varying)::text, ('prete'::character varying)::text, ('livree'::character varying)::text, ('realisee'::character varying)::text, ('annulee'::character varying)::text])))
- `consommer_statut_not_null` (n) — NOT NULL statut
- `consommer_type_flux_not_null` (n) — NOT NULL type_flux

## `employe`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_employe` | `integer` | non | `nextval('employe_id_employe_seq'::regclass)` |
| 2 | `id_compte` | `integer` | non | `—` |
| 3 | `id_role` | `integer` | non | `—` |
| 4 | `id_hotel` | `integer` | non | `—` |
| 5 | `nom` | `character varying` | non | `—` |
| 6 | `prenom` | `character varying` | non | `—` |
| 7 | `telephone` | `character varying` | oui | `—` |
| 8 | `date_embauche` | `date` | non | `—` |

Contraintes :

- `employe_date_embauche_not_null` (n) — NOT NULL date_embauche
- `employe_id_compte_fkey` (f) — FOREIGN KEY (id_compte) REFERENCES compte(id_compte)
- `employe_id_compte_key` (u) — UNIQUE (id_compte)
- `employe_id_compte_not_null` (n) — NOT NULL id_compte
- `employe_id_employe_not_null` (n) — NOT NULL id_employe
- `employe_id_hotel_fkey` (f) — FOREIGN KEY (id_hotel) REFERENCES hotel(id_hotel)
- `employe_id_hotel_not_null` (n) — NOT NULL id_hotel
- `employe_id_role_fkey` (f) — FOREIGN KEY (id_role) REFERENCES role(id_role)
- `employe_id_role_not_null` (n) — NOT NULL id_role
- `employe_nom_not_null` (n) — NOT NULL nom
- `employe_pkey` (p) — PRIMARY KEY (id_employe)
- `employe_prenom_not_null` (n) — NOT NULL prenom

## `employe_compte`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_employe` | `integer` | non | `—` |
| 2 | `id_compte` | `integer` | non | `—` |
| 3 | `principal` | `boolean` | non | `false` |

Contraintes :

- `employe_compte_id_compte_fkey` (f) — FOREIGN KEY (id_compte) REFERENCES compte(id_compte) ON DELETE CASCADE
- `employe_compte_id_compte_key` (u) — UNIQUE (id_compte)
- `employe_compte_id_compte_not_null` (n) — NOT NULL id_compte
- `employe_compte_id_employe_fkey` (f) — FOREIGN KEY (id_employe) REFERENCES employe(id_employe) ON DELETE CASCADE
- `employe_compte_id_employe_not_null` (n) — NOT NULL id_employe
- `employe_compte_pkey` (p) — PRIMARY KEY (id_employe, id_compte)
- `employe_compte_principal_not_null` (n) — NOT NULL principal

## `equipement`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_equipement` | `integer` | non | `nextval('equipement_id_equipement_seq'::regclass)` |
| 2 | `libelle` | `character varying` | non | `—` |
| 3 | `type_equipement` | `character varying` | non | `—` |

Contraintes :

- `equipement_id_equipement_not_null` (n) — NOT NULL id_equipement
- `equipement_libelle_key` (u) — UNIQUE (libelle)
- `equipement_libelle_not_null` (n) — NOT NULL libelle
- `equipement_pkey` (p) — PRIMARY KEY (id_equipement)
- `equipement_type_equipement_not_null` (n) — NOT NULL type_equipement

## `equiper`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_categorie` | `integer` | non | `—` |
| 2 | `id_equipement` | `integer` | non | `—` |
| 3 | `quantite` | `smallint` | non | `1` |

Contraintes :

- `equiper_id_categorie_fkey` (f) — FOREIGN KEY (id_categorie) REFERENCES categorie_chambre(id_categorie) ON DELETE CASCADE
- `equiper_id_categorie_not_null` (n) — NOT NULL id_categorie
- `equiper_id_equipement_fkey` (f) — FOREIGN KEY (id_equipement) REFERENCES equipement(id_equipement)
- `equiper_id_equipement_not_null` (n) — NOT NULL id_equipement
- `equiper_pkey` (p) — PRIMARY KEY (id_categorie, id_equipement)
- `equiper_quantite_check` (c) — CHECK ((quantite > 0))
- `equiper_quantite_not_null` (n) — NOT NULL quantite

## `evenement`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_evenement` | `integer` | non | `nextval('evenement_id_evenement_seq'::regclass)` |
| 2 | `id_hotel` | `integer` | non | `—` |
| 3 | `titre` | `character varying` | non | `—` |
| 4 | `description` | `text` | non | `—` |
| 5 | `date_debut` | `date` | oui | `—` |
| 6 | `date_fin` | `date` | oui | `—` |
| 7 | `capacite` | `integer` | oui | `—` |
| 8 | `image_url` | `character varying` | oui | `—` |
| 9 | `actif` | `boolean` | non | `true` |

Contraintes :

- `evenement_actif_not_null` (n) — NOT NULL actif
- `evenement_description_not_null` (n) — NOT NULL description
- `evenement_id_evenement_not_null` (n) — NOT NULL id_evenement
- `evenement_id_hotel_fkey` (f) — FOREIGN KEY (id_hotel) REFERENCES hotel(id_hotel)
- `evenement_id_hotel_not_null` (n) — NOT NULL id_hotel
- `evenement_pkey` (p) — PRIMARY KEY (id_evenement)
- `evenement_titre_not_null` (n) — NOT NULL titre

## `facture`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `num_facture` | `integer` | non | `nextval('facture_num_facture_seq'::regclass)` |
| 2 | `num_sejour` | `integer` | non | `—` |
| 3 | `date_emission` | `timestamp without time zone` | non | `now()` |
| 4 | `montant_nuitees` | `numeric` | non | `—` |
| 5 | `montant_services` | `numeric` | non | `—` |
| 6 | `montant_tva` | `numeric` | non | `—` |
| 7 | `montant_taxe_sejour` | `numeric` | non | `—` |
| 8 | `total_ttc` | `numeric` | non | `—` |

Contraintes :

- `facture_date_emission_not_null` (n) — NOT NULL date_emission
- `facture_montant_nuitees_check` (c) — CHECK ((montant_nuitees >= (0)::numeric))
- `facture_montant_nuitees_not_null` (n) — NOT NULL montant_nuitees
- `facture_montant_services_check` (c) — CHECK ((montant_services >= (0)::numeric))
- `facture_montant_services_not_null` (n) — NOT NULL montant_services
- `facture_montant_taxe_sejour_check` (c) — CHECK ((montant_taxe_sejour >= (0)::numeric))
- `facture_montant_taxe_sejour_not_null` (n) — NOT NULL montant_taxe_sejour
- `facture_montant_tva_check` (c) — CHECK ((montant_tva >= (0)::numeric))
- `facture_montant_tva_not_null` (n) — NOT NULL montant_tva
- `facture_num_facture_not_null` (n) — NOT NULL num_facture
- `facture_num_sejour_fkey` (f) — FOREIGN KEY (num_sejour) REFERENCES sejour(num_sejour)
- `facture_num_sejour_key` (u) — UNIQUE (num_sejour)
- `facture_num_sejour_not_null` (n) — NOT NULL num_sejour
- `facture_pkey` (p) — PRIMARY KEY (num_facture)
- `facture_total_ttc_check` (c) — CHECK ((total_ttc >= (0)::numeric))
- `facture_total_ttc_not_null` (n) — NOT NULL total_ttc

## `faq`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_faq` | `integer` | non | `nextval('faq_id_faq_seq'::regclass)` |
| 2 | `question` | `text` | non | `—` |
| 3 | `reponse` | `text` | non | `—` |
| 4 | `categorie` | `character varying` | oui | `—` |
| 5 | `ordre_affichage` | `integer` | non | `0` |
| 6 | `actif` | `boolean` | non | `true` |

Contraintes :

- `faq_actif_not_null` (n) — NOT NULL actif
- `faq_id_faq_not_null` (n) — NOT NULL id_faq
- `faq_ordre_affichage_not_null` (n) — NOT NULL ordre_affichage
- `faq_pkey` (p) — PRIMARY KEY (id_faq)
- `faq_question_not_null` (n) — NOT NULL question
- `faq_reponse_not_null` (n) — NOT NULL reponse

## `forfait`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_forfait` | `integer` | non | `nextval('forfait_id_forfait_seq'::regclass)` |
| 2 | `id_hotel` | `integer` | non | `—` |
| 3 | `libelle` | `character varying` | non | `—` |
| 4 | `description` | `text` | non | `—` |
| 5 | `prix` | `numeric` | non | `—` |

Contraintes :

- `forfait_description_not_null` (n) — NOT NULL description
- `forfait_id_forfait_not_null` (n) — NOT NULL id_forfait
- `forfait_id_hotel_fkey` (f) — FOREIGN KEY (id_hotel) REFERENCES hotel(id_hotel)
- `forfait_id_hotel_not_null` (n) — NOT NULL id_hotel
- `forfait_libelle_key` (u) — UNIQUE (libelle)
- `forfait_libelle_not_null` (n) — NOT NULL libelle
- `forfait_pkey` (p) — PRIMARY KEY (id_forfait)
- `forfait_prix_check` (c) — CHECK ((prix >= (0)::numeric))
- `forfait_prix_not_null` (n) — NOT NULL prix

## `fusion_archive_reservation_validation`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_archive` | `bigint` | non | `—` |
| 2 | `source_database` | `text` | non | `—` |
| 3 | `source_reservation_id` | `integer` | non | `—` |
| 4 | `target_reservation_id` | `integer` | non | `—` |
| 5 | `source_client_email` | `text` | non | `—` |
| 6 | `reason` | `text` | non | `—` |
| 7 | `snapshot` | `jsonb` | non | `—` |
| 8 | `archived_at` | `timestamp with time zone` | non | `now()` |

Contraintes :

- `fusion_archive_reservation_va_source_database_source_reserv_key` (u) — UNIQUE (source_database, source_reservation_id)
- `fusion_archive_reservation_valid_source_reservation_id_not_null` (n) — NOT NULL source_reservation_id
- `fusion_archive_reservation_valid_target_reservation_id_not_null` (n) — NOT NULL target_reservation_id
- `fusion_archive_reservation_validat_source_client_email_not_null` (n) — NOT NULL source_client_email
- `fusion_archive_reservation_validatio_target_reservation_id_fkey` (f) — FOREIGN KEY (target_reservation_id) REFERENCES reservation(num_reservation)
- `fusion_archive_reservation_validation_archived_at_not_null` (n) — NOT NULL archived_at
- `fusion_archive_reservation_validation_id_archive_not_null` (n) — NOT NULL id_archive
- `fusion_archive_reservation_validation_pkey` (p) — PRIMARY KEY (id_archive)
- `fusion_archive_reservation_validation_reason_not_null` (n) — NOT NULL reason
- `fusion_archive_reservation_validation_snapshot_not_null` (n) — NOT NULL snapshot
- `fusion_archive_reservation_validation_source_database_not_null` (n) — NOT NULL source_database

## `hotel`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_hotel` | `integer` | non | `nextval('hotel_id_hotel_seq'::regclass)` |
| 2 | `nom` | `character varying` | non | `—` |
| 3 | `adresse` | `character varying` | non | `—` |
| 4 | `ville` | `character varying` | non | `—` |
| 5 | `telephone` | `character varying` | non | `—` |
| 6 | `email` | `character varying` | non | `—` |
| 7 | `taxe_sejour` | `numeric` | non | `—` |
| 8 | `taux_tva` | `numeric` | non | `—` |
| 9 | `taux_acompte` | `numeric` | non | `30` |
| 10 | `delai_annulation_heures` | `integer` | non | `48` |
| 11 | `delai_remboursement_hotel_jours` | `integer` | non | `4` |
| 12 | `points_par_euro` | `numeric` | non | `2` |
| 13 | `seuil_fidelite_argent` | `integer` | non | `1000` |
| 14 | `seuil_fidelite_or` | `integer` | non | `3000` |
| 15 | `avantages_fidelite` | `jsonb` | non | `'{}'::jsonb` |
| 16 | `horaires` | `text` | oui | `—` |
| 17 | `adresse_source` | `character varying` | oui | `—` |
| 18 | `telephone_source` | `character varying` | oui | `—` |
| 19 | `email_source` | `character varying` | oui | `—` |
| 20 | `devise` | `character varying` | non | `'EUR'::character varying` |
| 21 | `heure_arrivee` | `time without time zone` | non | `'15:00:00'::time without time zone` |
| 22 | `heure_depart` | `time without time zone` | non | `'12:00:00'::time without time zone` |
| 23 | `instagram_url` | `character varying` | oui | `—` |
| 24 | `facebook_url` | `character varying` | oui | `—` |
| 25 | `linkedin_url` | `character varying` | oui | `—` |
| 26 | `hero_video_url` | `character varying` | oui | `—` |
| 27 | `hero_poster_url` | `character varying` | oui | `—` |
| 28 | `hero_audio_url` | `character varying` | oui | `—` |

Contraintes :

- `ck_hotel_delais` (c) — CHECK (((delai_annulation_heures >= 0) AND ((delai_remboursement_hotel_jours >= 1) AND (delai_remboursement_hotel_jours <= 4))))
- `ck_hotel_fidelite` (c) — CHECK (((points_par_euro >= (0)::numeric) AND (seuil_fidelite_argent >= 0) AND (seuil_fidelite_or > seuil_fidelite_argent)))
- `hotel_adresse_not_null` (n) — NOT NULL adresse
- `hotel_avantages_fidelite_not_null` (n) — NOT NULL avantages_fidelite
- `hotel_delai_annulation_heures_not_null` (n) — NOT NULL delai_annulation_heures
- `hotel_delai_remboursement_hotel_jours_not_null` (n) — NOT NULL delai_remboursement_hotel_jours
- `hotel_devise_not_null` (n) — NOT NULL devise
- `hotel_email_key` (u) — UNIQUE (email)
- `hotel_email_not_null` (n) — NOT NULL email
- `hotel_heure_arrivee_not_null` (n) — NOT NULL heure_arrivee
- `hotel_heure_depart_not_null` (n) — NOT NULL heure_depart
- `hotel_id_hotel_not_null` (n) — NOT NULL id_hotel
- `hotel_nom_not_null` (n) — NOT NULL nom
- `hotel_pkey` (p) — PRIMARY KEY (id_hotel)
- `hotel_points_par_euro_not_null` (n) — NOT NULL points_par_euro
- `hotel_seuil_fidelite_argent_not_null` (n) — NOT NULL seuil_fidelite_argent
- `hotel_seuil_fidelite_or_not_null` (n) — NOT NULL seuil_fidelite_or
- `hotel_taux_acompte_check` (c) — CHECK (((taux_acompte >= (0)::numeric) AND (taux_acompte <= (100)::numeric)))
- `hotel_taux_acompte_not_null` (n) — NOT NULL taux_acompte
- `hotel_taux_tva_check` (c) — CHECK (((taux_tva >= (0)::numeric) AND (taux_tva <= (30)::numeric)))
- `hotel_taux_tva_not_null` (n) — NOT NULL taux_tva
- `hotel_taxe_sejour_check` (c) — CHECK ((taxe_sejour >= (0)::numeric))
- `hotel_taxe_sejour_not_null` (n) — NOT NULL taxe_sejour
- `hotel_telephone_not_null` (n) — NOT NULL telephone
- `hotel_ville_not_null` (n) — NOT NULL ville

## `journal_audit`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_audit` | `bigint` | non | `—` |
| 2 | `date_action` | `timestamp with time zone` | non | `clock_timestamp()` |
| 3 | `id_compte` | `integer` | oui | `—` |
| 4 | `utilisateur_base` | `character varying` | non | `CURRENT_USER` |
| 5 | `action` | `character varying` | non | `—` |
| 6 | `entite` | `character varying` | non | `—` |
| 7 | `id_entite` | `character varying` | non | `—` |
| 8 | `details` | `jsonb` | non | `'{}'::jsonb` |

Contraintes :

- `journal_audit_action_not_null` (n) — NOT NULL action
- `journal_audit_date_action_not_null` (n) — NOT NULL date_action
- `journal_audit_details_not_null` (n) — NOT NULL details
- `journal_audit_entite_not_null` (n) — NOT NULL entite
- `journal_audit_id_audit_not_null` (n) — NOT NULL id_audit
- `journal_audit_id_compte_fkey` (f) — FOREIGN KEY (id_compte) REFERENCES compte(id_compte) ON DELETE RESTRICT
- `journal_audit_id_entite_not_null` (n) — NOT NULL id_entite
- `journal_audit_pkey` (p) — PRIMARY KEY (id_audit)
- `journal_audit_utilisateur_base_not_null` (n) — NOT NULL utilisateur_base

## `offre`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_offre` | `integer` | non | `nextval('offre_id_offre_seq'::regclass)` |
| 2 | `id_hotel` | `integer` | non | `—` |
| 3 | `code_offre` | `character varying` | non | `—` |
| 4 | `titre` | `character varying` | non | `—` |
| 5 | `description` | `text` | non | `—` |
| 6 | `taux_remise` | `numeric` | non | `0` |
| 7 | `date_debut` | `date` | non | `—` |
| 8 | `date_fin` | `date` | non | `—` |
| 9 | `image` | `character varying` | oui | `—` |
| 10 | `nuits_minimum` | `smallint` | non | `1` |
| 11 | `points_requis` | `integer` | non | `0` |

Contraintes :

- `ck_offre_eligibilite` (c) — CHECK (((nuits_minimum >= 1) AND (points_requis >= 0)))
- `offre_check` (c) — CHECK ((date_fin >= date_debut))
- `offre_code_offre_key` (u) — UNIQUE (code_offre)
- `offre_code_offre_not_null` (n) — NOT NULL code_offre
- `offre_date_debut_not_null` (n) — NOT NULL date_debut
- `offre_date_fin_not_null` (n) — NOT NULL date_fin
- `offre_description_not_null` (n) — NOT NULL description
- `offre_id_hotel_fkey` (f) — FOREIGN KEY (id_hotel) REFERENCES hotel(id_hotel)
- `offre_id_hotel_not_null` (n) — NOT NULL id_hotel
- `offre_id_offre_not_null` (n) — NOT NULL id_offre
- `offre_nuits_minimum_not_null` (n) — NOT NULL nuits_minimum
- `offre_pkey` (p) — PRIMARY KEY (id_offre)
- `offre_points_requis_not_null` (n) — NOT NULL points_requis
- `offre_taux_remise_check` (c) — CHECK (((taux_remise >= (0)::numeric) AND (taux_remise <= (90)::numeric)))
- `offre_taux_remise_not_null` (n) — NOT NULL taux_remise
- `offre_titre_not_null` (n) — NOT NULL titre

## `otp_request`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_otp_request` | `bigint` | non | `nextval('otp_request_id_otp_request_seq'::regclass)` |
| 2 | `email` | `character varying` | non | `—` |
| 3 | `usage_code` | `character varying` | non | `—` |
| 4 | `requested_at` | `timestamp with time zone` | non | `now()` |

Contraintes :

- `otp_request_email_not_null` (n) — NOT NULL email
- `otp_request_id_otp_request_not_null` (n) — NOT NULL id_otp_request
- `otp_request_pkey` (p) — PRIMARY KEY (id_otp_request)
- `otp_request_requested_at_not_null` (n) — NOT NULL requested_at
- `otp_request_usage_code_not_null` (n) — NOT NULL usage_code

## `paiement`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_paiement` | `integer` | non | `nextval('paiement_id_paiement_seq'::regclass)` |
| 2 | `num_reservation` | `integer` | non | `—` |
| 3 | `id_employe` | `integer` | oui | `—` |
| 4 | `date_paiement` | `timestamp without time zone` | non | `now()` |
| 5 | `montant` | `numeric` | non | `—` |
| 6 | `type_paiement` | `character varying` | non | `—` |
| 7 | `mode_paiement` | `character varying` | non | `—` |
| 8 | `id_paiement_origine` | `integer` | oui | `—` |
| 9 | `statut_remboursement` | `character varying` | non | `'non_applicable'::character varying` |
| 10 | `date_limite_remboursement` | `timestamp with time zone` | oui | `—` |
| 11 | `date_remboursement` | `timestamp with time zone` | oui | `—` |
| 12 | `statut_transaction` | `character varying` | oui | `—` |
| 13 | `reference_transaction` | `character varying` | oui | `—` |
| 14 | `marque_carte` | `character varying` | oui | `—` |
| 15 | `quatre_derniers` | `character varying` | oui | `—` |

Contraintes :

- `ck_paiement_remboursement` (c) — CHECK (((((type_paiement)::text = 'remboursement'::text) AND (id_paiement_origine IS NOT NULL) AND ((statut_remboursement)::text = ANY (ARRAY[('a_traiter'::character varying)::text, ('effectue'::character varying)::text])) AND (date_limite_remboursement IS NOT NULL) AND (((statut_remboursement)::text = 'effectue'::text) = (date_remboursement IS NOT NULL))) OR (((type_paiement)::text = ANY (ARRAY[('acompte'::character varying)::text, ('solde'::character varying)::text])) AND (id_paiement_origine IS NULL) AND ((statut_remboursement)::text = 'non_applicable'::text) AND (date_limite_remboursement IS NULL) AND (date_remboursement IS NULL))))
- `ck_paiement_transaction_simulee` (c) — CHECK (((((mode_paiement)::text = 'carte_simulee'::text) AND ((statut_transaction)::text = 'simulee_reussie'::text) AND (reference_transaction IS NOT NULL) AND (btrim((reference_transaction)::text) <> ''::text) AND (marque_carte IS NOT NULL) AND (btrim((marque_carte)::text) <> ''::text) AND (quatre_derniers IS NOT NULL) AND ((quatre_derniers)::text ~ '^[0-9]{4}$'::text)) OR (((mode_paiement)::text <> 'carte_simulee'::text) AND (statut_transaction IS NULL) AND (reference_transaction IS NULL) AND (marque_carte IS NULL) AND (quatre_derniers IS NULL))))
- `fk_paiement_origine` (f) — FOREIGN KEY (id_paiement_origine) REFERENCES paiement(id_paiement) ON DELETE RESTRICT
- `paiement_date_paiement_not_null` (n) — NOT NULL date_paiement
- `paiement_id_employe_fkey` (f) — FOREIGN KEY (id_employe) REFERENCES employe(id_employe)
- `paiement_id_paiement_not_null` (n) — NOT NULL id_paiement
- `paiement_mode_paiement_check` (c) — CHECK (((mode_paiement)::text = ANY ((ARRAY['carte'::character varying, 'carte_simulee'::character varying, 'especes'::character varying, 'virement'::character varying])::text[])))
- `paiement_mode_paiement_not_null` (n) — NOT NULL mode_paiement
- `paiement_montant_check` (c) — CHECK ((montant > (0)::numeric))
- `paiement_montant_not_null` (n) — NOT NULL montant
- `paiement_num_reservation_fkey` (f) — FOREIGN KEY (num_reservation) REFERENCES reservation(num_reservation)
- `paiement_num_reservation_not_null` (n) — NOT NULL num_reservation
- `paiement_pkey` (p) — PRIMARY KEY (id_paiement)
- `paiement_statut_remboursement_not_null` (n) — NOT NULL statut_remboursement
- `paiement_type_paiement_check` (c) — CHECK (((type_paiement)::text = ANY (ARRAY[('acompte'::character varying)::text, ('solde'::character varying)::text, ('remboursement'::character varying)::text])))
- `paiement_type_paiement_not_null` (n) — NOT NULL type_paiement

## `planning_shift`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_shift` | `bigint` | non | `—` |
| 2 | `id_employe` | `integer` | non | `—` |
| 3 | `jour` | `date` | non | `—` |
| 4 | `heure_debut` | `time without time zone` | non | `—` |
| 5 | `heure_fin` | `time without time zone` | non | `—` |
| 6 | `poste` | `character varying` | non | `—` |
| 7 | `statut` | `character varying` | non | `'planifie'::character varying` |
| 8 | `absence` | `boolean` | non | `false` |
| 9 | `motif_absence` | `character varying` | oui | `—` |
| 10 | `id_employe_remplacant` | `integer` | oui | `—` |
| 11 | `date_creation` | `timestamp with time zone` | non | `now()` |

Contraintes :

- `planning_shift_absence_not_null` (n) — NOT NULL absence
- `planning_shift_check` (c) — CHECK ((heure_fin > heure_debut))
- `planning_shift_check1` (c) — CHECK (((id_employe_remplacant IS NULL) OR absence))
- `planning_shift_check2` (c) — CHECK (((id_employe_remplacant IS NULL) OR (id_employe_remplacant <> id_employe)))
- `planning_shift_date_creation_not_null` (n) — NOT NULL date_creation
- `planning_shift_heure_debut_not_null` (n) — NOT NULL heure_debut
- `planning_shift_heure_fin_not_null` (n) — NOT NULL heure_fin
- `planning_shift_id_employe_fkey` (f) — FOREIGN KEY (id_employe) REFERENCES employe(id_employe) ON DELETE RESTRICT
- `planning_shift_id_employe_jour_heure_debut_key` (u) — UNIQUE (id_employe, jour, heure_debut)
- `planning_shift_id_employe_not_null` (n) — NOT NULL id_employe
- `planning_shift_id_employe_remplacant_fkey` (f) — FOREIGN KEY (id_employe_remplacant) REFERENCES employe(id_employe) ON DELETE RESTRICT
- `planning_shift_id_shift_not_null` (n) — NOT NULL id_shift
- `planning_shift_jour_not_null` (n) — NOT NULL jour
- `planning_shift_pkey` (p) — PRIMARY KEY (id_shift)
- `planning_shift_poste_not_null` (n) — NOT NULL poste
- `planning_shift_statut_check` (c) — CHECK (((statut)::text = ANY (ARRAY[('planifie'::character varying)::text, ('annulee'::character varying)::text])))
- `planning_shift_statut_not_null` (n) — NOT NULL statut

## `reclamation`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_reclamation` | `integer` | non | `nextval('reclamation_id_reclamation_seq'::regclass)` |
| 2 | `id_client` | `integer` | oui | `—` |
| 3 | `id_employe` | `integer` | oui | `—` |
| 4 | `type_concerne` | `character varying` | non | `—` |
| 5 | `message` | `character varying` | non | `—` |
| 6 | `date_reclamation` | `timestamp without time zone` | non | `now()` |
| 7 | `statut` | `character varying` | non | `'ouverte'::character varying` |
| 8 | `type_interaction` | `character varying` | non | `'reclamation'::character varying` |
| 9 | `nom_contact` | `character varying` | oui | `—` |
| 10 | `email_contact` | `character varying` | oui | `—` |

Contraintes :

- `ck_reclamation_contact` (c) — CHECK (((id_client IS NOT NULL) OR (((type_interaction)::text = ANY (ARRAY[('contact'::character varying)::text, ('newsletter'::character varying)::text])) AND (length(TRIM(BOTH FROM COALESCE(nom_contact, ''::character varying))) > 0) AND (length(TRIM(BOTH FROM COALESCE(email_contact, ''::character varying))) > 0))))
- `ck_reclamation_interaction` (c) — CHECK (((type_interaction)::text = ANY (ARRAY[('reclamation'::character varying)::text, ('remarque'::character varying)::text, ('contact'::character varying)::text, ('newsletter'::character varying)::text])))
- `reclamation_date_reclamation_not_null` (n) — NOT NULL date_reclamation
- `reclamation_id_client_fkey` (f) — FOREIGN KEY (id_client) REFERENCES client(id_client)
- `reclamation_id_employe_fkey` (f) — FOREIGN KEY (id_employe) REFERENCES employe(id_employe)
- `reclamation_id_reclamation_not_null` (n) — NOT NULL id_reclamation
- `reclamation_message_not_null` (n) — NOT NULL message
- `reclamation_pkey` (p) — PRIMARY KEY (id_reclamation)
- `reclamation_statut_check` (c) — CHECK (((statut)::text = ANY (ARRAY[('ouverte'::character varying)::text, ('en_cours'::character varying)::text, ('resolue'::character varying)::text])))
- `reclamation_statut_not_null` (n) — NOT NULL statut
- `reclamation_type_concerne_not_null` (n) — NOT NULL type_concerne
- `reclamation_type_interaction_not_null` (n) — NOT NULL type_interaction

## `reservation`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `num_reservation` | `integer` | non | `nextval('reservation_num_reservation_seq'::regclass)` |
| 2 | `id_client` | `integer` | non | `—` |
| 3 | `id_categorie` | `integer` | non | `—` |
| 4 | `num_chambre` | `integer` | oui | `—` |
| 5 | `id_forfait` | `integer` | oui | `—` |
| 6 | `id_employe` | `integer` | oui | `—` |
| 7 | `date_reservation` | `timestamp without time zone` | non | `now()` |
| 8 | `date_arrivee` | `date` | non | `—` |
| 9 | `date_depart` | `date` | non | `—` |
| 10 | `nb_adultes` | `smallint` | non | `—` |
| 11 | `nb_enfants` | `smallint` | non | `0` |
| 12 | `statut` | `character varying` | non | `'en_attente'::character varying` |
| 13 | `montant_prevu` | `numeric` | non | `0` |
| 14 | `remarques` | `text` | oui | `—` |
| 15 | `id_offre` | `integer` | oui | `—` |
| 16 | `montant_remise` | `numeric` | non | `0` |
| 17 | `annule_par` | `character varying` | oui | `—` |
| 18 | `motif_annulation` | `text` | oui | `—` |
| 19 | `date_annulation` | `timestamp with time zone` | oui | `—` |
| 20 | `nb_chambres` | `smallint` | non | `1` |

Contraintes :

- `ck_reservation_annulation` (c) — CHECK (((annule_par IS NULL) OR ((annule_par)::text = ANY (ARRAY[('client'::character varying)::text, ('hotel'::character varying)::text, ('employe'::character varying)::text]))))
- `ck_reservation_remise` (c) — CHECK ((montant_remise >= (0)::numeric))
- `fk_reservation_offre` (f) — FOREIGN KEY (id_offre) REFERENCES offre(id_offre) ON DELETE RESTRICT
- `reservation_check` (c) — CHECK ((date_depart > date_arrivee))
- `reservation_date_arrivee_not_null` (n) — NOT NULL date_arrivee
- `reservation_date_depart_not_null` (n) — NOT NULL date_depart
- `reservation_date_reservation_not_null` (n) — NOT NULL date_reservation
- `reservation_id_categorie_fkey` (f) — FOREIGN KEY (id_categorie) REFERENCES categorie_chambre(id_categorie)
- `reservation_id_categorie_not_null` (n) — NOT NULL id_categorie
- `reservation_id_client_fkey` (f) — FOREIGN KEY (id_client) REFERENCES client(id_client)
- `reservation_id_client_not_null` (n) — NOT NULL id_client
- `reservation_id_employe_fkey` (f) — FOREIGN KEY (id_employe) REFERENCES employe(id_employe)
- `reservation_id_forfait_fkey` (f) — FOREIGN KEY (id_forfait) REFERENCES forfait(id_forfait)
- `reservation_montant_prevu_check` (c) — CHECK ((montant_prevu >= (0)::numeric))
- `reservation_montant_prevu_not_null` (n) — NOT NULL montant_prevu
- `reservation_montant_remise_not_null` (n) — NOT NULL montant_remise
- `reservation_nb_adultes_check` (c) — CHECK ((nb_adultes >= 1))
- `reservation_nb_adultes_not_null` (n) — NOT NULL nb_adultes
- `reservation_nb_chambres_check` (c) — CHECK (((nb_chambres >= 1) AND (nb_chambres <= 4)))
- `reservation_nb_chambres_not_null` (n) — NOT NULL nb_chambres
- `reservation_nb_enfants_check` (c) — CHECK ((nb_enfants >= 0))
- `reservation_nb_enfants_not_null` (n) — NOT NULL nb_enfants
- `reservation_num_chambre_active_daterange_excl` (x) — EXCLUDE USING gist (num_chambre WITH =, daterange(date_arrivee, date_depart, '[)'::text) WITH &&) WHERE (((statut)::text = ANY (ARRAY[('en_attente'::character varying)::text, ('confirmee'::character varying)::text, ('en_cours'::character varying)::text])))
- `reservation_num_chambre_fkey` (f) — FOREIGN KEY (num_chambre) REFERENCES chambre(num_chambre)
- `reservation_num_reservation_not_null` (n) — NOT NULL num_reservation
- `reservation_pkey` (p) — PRIMARY KEY (num_reservation)
- `reservation_statut_check` (c) — CHECK (((statut)::text = ANY (ARRAY[('en_attente'::character varying)::text, ('confirmee'::character varying)::text, ('en_cours'::character varying)::text, ('terminee'::character varying)::text, ('annulee'::character varying)::text])))
- `reservation_statut_not_null` (n) — NOT NULL statut

## `role`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_role` | `integer` | non | `nextval('role_id_role_seq'::regclass)` |
| 2 | `code_role` | `character varying` | non | `—` |
| 3 | `libelle` | `character varying` | non | `—` |
| 4 | `departement` | `character varying` | non | `—` |

Contraintes :

- `role_code_role_key` (u) — UNIQUE (code_role)
- `role_code_role_not_null` (n) — NOT NULL code_role
- `role_departement_not_null` (n) — NOT NULL departement
- `role_id_role_not_null` (n) — NOT NULL id_role
- `role_libelle_not_null` (n) — NOT NULL libelle
- `role_pkey` (p) — PRIMARY KEY (id_role)

## `role_permission`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_role` | `integer` | non | `—` |
| 2 | `code_permission` | `character varying` | non | `—` |
| 3 | `actif` | `boolean` | non | `true` |

Contraintes :

- `role_permission_actif_not_null` (n) — NOT NULL actif
- `role_permission_code_permission_check` (c) — CHECK (((code_permission)::text = ANY (ARRAY[('users.manage'::character varying)::text, ('roles.view'::character varying)::text, ('logs.view'::character varying)::text, ('stats.global'::character varying)::text, ('finance.view'::character varying)::text, ('bookings.manage'::character varying)::text, ('bookings.view'::character varying)::text, ('frontdesk.manage'::character varying)::text, ('charges.add'::character varying)::text, ('rooms.status'::character varying)::text, ('laundry.manage'::character varying)::text, ('requests.manage'::character varying)::text, ('shifts.manage'::character varying)::text])))
- `role_permission_code_permission_not_null` (n) — NOT NULL code_permission
- `role_permission_id_role_fkey` (f) — FOREIGN KEY (id_role) REFERENCES role(id_role) ON DELETE RESTRICT
- `role_permission_id_role_not_null` (n) — NOT NULL id_role
- `role_permission_pkey` (p) — PRIMARY KEY (id_role, code_permission)

## `saison`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_saison` | `integer` | non | `nextval('saison_id_saison_seq'::regclass)` |
| 2 | `libelle` | `character varying` | non | `—` |
| 3 | `date_debut` | `date` | non | `—` |
| 4 | `date_fin` | `date` | non | `—` |

Contraintes :

- `ck_saison_dates_strict` (c) — CHECK ((date_fin > date_debut))
- `saison_check` (c) — CHECK ((date_fin >= date_debut))
- `saison_date_debut_not_null` (n) — NOT NULL date_debut
- `saison_date_fin_not_null` (n) — NOT NULL date_fin
- `saison_daterange_excl` (x) — EXCLUDE USING gist (daterange(date_debut, date_fin, '[]'::text) WITH &&)
- `saison_id_saison_not_null` (n) — NOT NULL id_saison
- `saison_libelle_key` (u) — UNIQUE (libelle)
- `saison_libelle_not_null` (n) — NOT NULL libelle
- `saison_pkey` (p) — PRIMARY KEY (id_saison)

## `sejour`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `num_sejour` | `integer` | non | `nextval('sejour_num_sejour_seq'::regclass)` |
| 2 | `num_reservation` | `integer` | non | `—` |
| 3 | `id_employe_arrivee` | `integer` | non | `—` |
| 4 | `id_employe_depart` | `integer` | oui | `—` |
| 5 | `date_checkin` | `timestamp without time zone` | non | `now()` |
| 6 | `date_checkout` | `timestamp without time zone` | oui | `—` |

Contraintes :

- `sejour_check` (c) — CHECK (((date_checkout IS NULL) OR (date_checkout >= date_checkin)))
- `sejour_check1` (c) — CHECK (((date_checkout IS NULL) = (id_employe_depart IS NULL)))
- `sejour_date_checkin_not_null` (n) — NOT NULL date_checkin
- `sejour_id_employe_arrivee_fkey` (f) — FOREIGN KEY (id_employe_arrivee) REFERENCES employe(id_employe)
- `sejour_id_employe_arrivee_not_null` (n) — NOT NULL id_employe_arrivee
- `sejour_id_employe_depart_fkey` (f) — FOREIGN KEY (id_employe_depart) REFERENCES employe(id_employe)
- `sejour_num_reservation_fkey` (f) — FOREIGN KEY (num_reservation) REFERENCES reservation(num_reservation)
- `sejour_num_reservation_key` (u) — UNIQUE (num_reservation)
- `sejour_num_reservation_not_null` (n) — NOT NULL num_reservation
- `sejour_num_sejour_not_null` (n) — NOT NULL num_sejour
- `sejour_pkey` (p) — PRIMARY KEY (num_sejour)

## `service`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_service` | `integer` | non | `nextval('service_id_service_seq'::regclass)` |
| 2 | `id_hotel` | `integer` | non | `—` |
| 3 | `libelle` | `character varying` | non | `—` |
| 4 | `type_service` | `character varying` | non | `—` |
| 5 | `prix_unitaire` | `numeric` | non | `—` |
| 6 | `disponible` | `boolean` | non | `true` |

Contraintes :

- `service_disponible_not_null` (n) — NOT NULL disponible
- `service_id_hotel_fkey` (f) — FOREIGN KEY (id_hotel) REFERENCES hotel(id_hotel)
- `service_id_hotel_not_null` (n) — NOT NULL id_hotel
- `service_id_service_not_null` (n) — NOT NULL id_service
- `service_libelle_key` (u) — UNIQUE (libelle)
- `service_libelle_not_null` (n) — NOT NULL libelle
- `service_pkey` (p) — PRIMARY KEY (id_service)
- `service_prix_unitaire_check` (c) — CHECK ((prix_unitaire >= (0)::numeric))
- `service_prix_unitaire_not_null` (n) — NOT NULL prix_unitaire
- `service_type_service_check` (c) — CHECK (((type_service)::text = ANY (ARRAY[('restaurant'::character varying)::text, ('spa'::character varying)::text, ('blanchisserie'::character varying)::text, ('chambre'::character varying)::text, ('reception'::character varying)::text, ('autre'::character varying)::text])))
- `service_type_service_not_null` (n) — NOT NULL type_service

## `tarifer`

| # | Colonne | Type | Nullable | Défaut |
|---:|---|---|---|---|
| 1 | `id_categorie` | `integer` | non | `—` |
| 2 | `id_saison` | `integer` | non | `—` |
| 3 | `prix_nuit` | `numeric` | non | `—` |

Contraintes :

- `tarifer_id_categorie_fkey` (f) — FOREIGN KEY (id_categorie) REFERENCES categorie_chambre(id_categorie)
- `tarifer_id_categorie_not_null` (n) — NOT NULL id_categorie
- `tarifer_id_saison_fkey` (f) — FOREIGN KEY (id_saison) REFERENCES saison(id_saison)
- `tarifer_id_saison_not_null` (n) — NOT NULL id_saison
- `tarifer_pkey` (p) — PRIMARY KEY (id_categorie, id_saison)
- `tarifer_prix_nuit_check` (c) — CHECK ((prix_nuit > (0)::numeric))
- `tarifer_prix_nuit_not_null` (n) — NOT NULL prix_nuit
