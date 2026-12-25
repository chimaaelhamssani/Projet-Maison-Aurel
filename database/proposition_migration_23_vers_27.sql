-- PROPOSITION DE MIGRATION — RELECTURE UNIQUEMENT
-- NE PAS EXECUTER sans validation explicite et sauvegarde PostgreSQL vérifiée.
-- Conserve les 23 tables actuelles et ajoute seulement :
--   role_permission, client_option, planning_shift, journal_audit.
-- Les opérations sont transactionnelles; aucune ligne ni table n'est supprimée.

BEGIN;

-- Précondition : ce script cible le schéma PostgreSQL MAISON AUREL existant.
DO $$
BEGIN
  IF to_regclass('public.hotel') IS NULL
     OR to_regclass('public.role') IS NULL
     OR to_regclass('public.client') IS NULL
     OR to_regclass('public.categorie_chambre') IS NULL
     OR to_regclass('public.reservation') IS NULL
     OR to_regclass('public.sejour') IS NULL
     OR to_regclass('public.consommer') IS NULL
     OR to_regclass('public.paiement') IS NULL
     OR to_regclass('public.reclamation') IS NULL THEN
    RAISE EXCEPTION 'Schéma MAISON AUREL attendu introuvable; migration annulée';
  END IF;
  IF (SELECT count(*) FROM public.hotel) <> 1 THEN
    RAISE EXCEPTION 'Cette proposition suppose l''installation MAISON AUREL à hôtel unique';
  END IF;
END $$;

-- Paramètres hôtel, profil client, offres et annulations.
ALTER TABLE hotel
  ADD COLUMN IF NOT EXISTS delai_annulation_heures INTEGER NOT NULL DEFAULT 48,
  ADD COLUMN IF NOT EXISTS delai_remboursement_hotel_jours INTEGER NOT NULL DEFAULT 4,
  ADD COLUMN IF NOT EXISTS points_par_euro NUMERIC(6,2) NOT NULL DEFAULT 2,
  ADD COLUMN IF NOT EXISTS seuil_fidelite_argent INTEGER NOT NULL DEFAULT 1000,
  ADD COLUMN IF NOT EXISTS seuil_fidelite_or INTEGER NOT NULL DEFAULT 3000,
  ADD COLUMN IF NOT EXISTS avantages_fidelite JSONB NOT NULL DEFAULT '{}'::jsonb;

ALTER TABLE client
  ADD COLUMN IF NOT EXISTS date_naissance DATE,
  ADD COLUMN IF NOT EXISTS adresse VARCHAR(200),
  ADD COLUMN IF NOT EXISTS statut_compte VARCHAR(12) NOT NULL DEFAULT 'actif';

ALTER TABLE offre
  ADD COLUMN IF NOT EXISTS nuits_minimum SMALLINT NOT NULL DEFAULT 1,
  ADD COLUMN IF NOT EXISTS points_requis INTEGER NOT NULL DEFAULT 0;

ALTER TABLE reservation
  ADD COLUMN IF NOT EXISTS id_offre INTEGER,
  ADD COLUMN IF NOT EXISTS montant_remise NUMERIC(10,2) NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS annule_par VARCHAR(12),
  ADD COLUMN IF NOT EXISTS motif_annulation TEXT,
  ADD COLUMN IF NOT EXISTS date_annulation TIMESTAMPTZ;

ALTER TABLE paiement
  ADD COLUMN IF NOT EXISTS id_paiement_origine INTEGER,
  ADD COLUMN IF NOT EXISTS statut_remboursement VARCHAR(16) NOT NULL DEFAULT 'non_applicable',
  ADD COLUMN IF NOT EXISTS date_limite_remboursement TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS date_remboursement TIMESTAMPTZ;

ALTER TABLE consommer
  ADD COLUMN IF NOT EXISTS type_flux VARCHAR(20) NOT NULL DEFAULT 'consommation',
  ADD COLUMN IF NOT EXISTS id_commande UUID,
  ADD COLUMN IF NOT EXISTS article VARCHAR(120),
  ADD COLUMN IF NOT EXISTS express BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE reclamation
  ALTER COLUMN id_client DROP NOT NULL,
  ADD COLUMN IF NOT EXISTS type_interaction VARCHAR(15) NOT NULL DEFAULT 'reclamation',
  ADD COLUMN IF NOT EXISTS nom_contact VARCHAR(120),
  ADD COLUMN IF NOT EXISTS email_contact VARCHAR(120);

CREATE INDEX IF NOT EXISTS idx_reservation_category_period
  ON reservation (id_categorie,date_arrivee,date_depart)
  WHERE statut IN ('en_attente','confirmee','en_cours');

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM reservation a
    JOIN reservation b
      ON a.num_reservation < b.num_reservation
     AND a.num_chambre = b.num_chambre
     AND daterange(a.date_arrivee,a.date_depart,'[)')
         && daterange(b.date_arrivee,b.date_depart,'[)')
    WHERE a.num_chambre IS NOT NULL
      AND a.statut IN ('en_attente','confirmee','en_cours')
      AND b.statut IN ('en_attente','confirmee','en_cours')
  ) THEN
    RAISE EXCEPTION 'Chevauchement actif de chambre détecté; contrainte non modifiée';
  END IF;
END $$;

ALTER TABLE reservation
  DROP CONSTRAINT IF EXISTS reservation_num_chambre_daterange_excl;
ALTER TABLE reservation
  DROP CONSTRAINT IF EXISTS reservation_num_chambre_active_daterange_excl;
ALTER TABLE reservation
  ADD CONSTRAINT reservation_num_chambre_active_daterange_excl
  EXCLUDE USING gist (
    num_chambre WITH =,
    daterange(date_arrivee,date_depart,'[)') WITH &&
  )
  WHERE (statut IN ('en_attente','confirmee','en_cours'));

CREATE OR REPLACE FUNCTION f_chambres_disponibles(
  p_arrivee DATE,
  p_depart DATE,
  p_personnes INTEGER DEFAULT 1
)
RETURNS TABLE (
  num_chambre INTEGER,
  categorie VARCHAR,
  etage SMALLINT,
  capacite SMALLINT,
  prix_total NUMERIC
)
LANGUAGE sql
STABLE
AS $$
  WITH capacite_chambre AS (
    SELECT c.id_categorie,
           COUNT(ch.num_chambre)::BIGINT AS chambres_utilisables,
           f_prix_nuitees(c.id_categorie,p_arrivee,p_depart) AS prix
    FROM categorie_chambre c
    JOIN chambre ch USING (id_categorie)
    WHERE ch.etat IN ('prete','occupee')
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
  WHERE ch.etat = 'prete'
    AND COALESCE(ra.reservations,0) < cc.chambres_utilisables
    AND NOT EXISTS (
      SELECT 1 FROM reservation r
      WHERE r.num_chambre = ch.num_chambre
        AND r.statut IN ('en_attente','confirmee','en_cours')
        AND r.date_arrivee < p_depart
        AND r.date_depart > p_arrivee
    )
  ORDER BY c.libelle,ch.num_chambre
$$;

-- Le département reste celui du rôle employé; aucune table departement redondante.
-- Les préférences et seuils fréquemment utilisés restent rattachés à leurs propriétaires.

CREATE TABLE IF NOT EXISTS role_permission (
  id_role          INTEGER NOT NULL REFERENCES role(id_role) ON DELETE RESTRICT,
  code_permission  VARCHAR(40) NOT NULL,
  actif            BOOLEAN NOT NULL DEFAULT TRUE,
  PRIMARY KEY (id_role, code_permission),
  CHECK (code_permission IN (
    'users.manage', 'roles.view', 'logs.view', 'stats.global',
    'finance.view', 'bookings.manage', 'bookings.view',
    'frontdesk.manage', 'charges.add', 'rooms.status',
    'laundry.manage', 'requests.manage', 'shifts.manage'
  ))
);

CREATE TABLE IF NOT EXISTS client_option (
  id_client_option BIGINT GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
  id_client        INTEGER NOT NULL REFERENCES client(id_client) ON DELETE RESTRICT,
  code_option      VARCHAR(24) NOT NULL,
  id_categorie     INTEGER REFERENCES categorie_chambre(id_categorie) ON DELETE RESTRICT,
  valeur_texte     VARCHAR(1000),
  valeur_booleenne BOOLEAN,
  actif            BOOLEAN NOT NULL DEFAULT TRUE,
  date_modification TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (
    (code_option = 'favori'
      AND id_categorie IS NOT NULL
      AND valeur_texte IS NULL
      AND valeur_booleenne IS NULL)
    OR
    (code_option = 'type_oreiller'
      AND id_categorie IS NULL
      AND valeur_texte IS NOT NULL
      AND valeur_texte IN ('Standard', 'Ferme', 'Mœlleux')
      AND valeur_booleenne IS NULL)
    OR
    (code_option = 'depart_tardif'
      AND id_categorie IS NULL
      AND valeur_texte IS NULL
      AND valeur_booleenne IS NOT NULL)
    OR
    (code_option = 'autre'
      AND id_categorie IS NULL
      AND valeur_texte IS NOT NULL
      AND valeur_booleenne IS NULL)
  )
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_client_option_favori
  ON client_option (id_client, id_categorie)
  WHERE code_option = 'favori' AND actif;
CREATE UNIQUE INDEX IF NOT EXISTS uq_client_option_preference
  ON client_option (id_client, code_option)
  WHERE code_option <> 'favori' AND actif;
CREATE INDEX IF NOT EXISTS idx_client_option_client
  ON client_option (id_client, code_option);

CREATE TABLE IF NOT EXISTS planning_shift (
  id_shift                  BIGINT GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
  id_employe                INTEGER NOT NULL REFERENCES employe(id_employe) ON DELETE RESTRICT,
  jour                      DATE NOT NULL,
  heure_debut               TIME NOT NULL,
  heure_fin                 TIME NOT NULL,
  poste                     VARCHAR(80) NOT NULL,
  statut                    VARCHAR(12) NOT NULL DEFAULT 'planifie',
  absence                   BOOLEAN NOT NULL DEFAULT FALSE,
  motif_absence             VARCHAR(300),
  id_employe_remplacant     INTEGER REFERENCES employe(id_employe) ON DELETE RESTRICT,
  date_creation             TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (heure_fin > heure_debut),
  CHECK (statut IN ('planifie', 'annulee')),
  CHECK (id_employe_remplacant IS NULL OR absence),
  CHECK (id_employe_remplacant IS NULL OR id_employe_remplacant <> id_employe),
  UNIQUE (id_employe, jour, heure_debut)
);

CREATE INDEX IF NOT EXISTS idx_planning_shift_jour
  ON planning_shift (jour, heure_debut, id_employe);
CREATE INDEX IF NOT EXISTS idx_planning_shift_remplacant
  ON planning_shift (id_employe_remplacant, jour, heure_debut)
  WHERE id_employe_remplacant IS NOT NULL;

CREATE TABLE IF NOT EXISTS journal_audit (
  id_audit       BIGINT GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
  date_action    TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
  id_compte      INTEGER REFERENCES compte(id_compte) ON DELETE RESTRICT,
  utilisateur_base VARCHAR(80) NOT NULL DEFAULT current_user,
  action         VARCHAR(80) NOT NULL,
  entite         VARCHAR(40) NOT NULL,
  id_entite      VARCHAR(120) NOT NULL,
  details        JSONB NOT NULL DEFAULT '{}'::jsonb
);

CREATE INDEX IF NOT EXISTS idx_journal_audit_date
  ON journal_audit (date_action DESC);
CREATE INDEX IF NOT EXISTS idx_journal_audit_entite
  ON journal_audit (entite, id_entite, date_action DESC);
CREATE INDEX IF NOT EXISTS idx_journal_audit_compte
  ON journal_audit (id_compte, date_action DESC);

-- Contraintes additives sur les tables existantes.
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_reservation_offre'
                 AND conrelid = 'public.reservation'::regclass) THEN
    ALTER TABLE reservation ADD CONSTRAINT fk_reservation_offre
      FOREIGN KEY (id_offre) REFERENCES offre(id_offre) ON DELETE RESTRICT;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_paiement_origine'
                 AND conrelid = 'public.paiement'::regclass) THEN
    ALTER TABLE paiement ADD CONSTRAINT fk_paiement_origine
      FOREIGN KEY (id_paiement_origine) REFERENCES paiement(id_paiement) ON DELETE RESTRICT;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'ck_hotel_delais'
                 AND conrelid = 'public.hotel'::regclass) THEN
    ALTER TABLE hotel ADD CONSTRAINT ck_hotel_delais
      CHECK (delai_annulation_heures >= 0 AND delai_remboursement_hotel_jours BETWEEN 1 AND 4);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'ck_hotel_fidelite'
                 AND conrelid = 'public.hotel'::regclass) THEN
    ALTER TABLE hotel ADD CONSTRAINT ck_hotel_fidelite
      CHECK (points_par_euro >= 0 AND seuil_fidelite_argent >= 0
             AND seuil_fidelite_or > seuil_fidelite_argent);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'ck_client_statut_compte'
                 AND conrelid = 'public.client'::regclass) THEN
    ALTER TABLE client ADD CONSTRAINT ck_client_statut_compte
      CHECK (statut_compte IN ('actif', 'supprime'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'ck_saison_dates_strict'
                 AND conrelid = 'public.saison'::regclass) THEN
    ALTER TABLE saison ADD CONSTRAINT ck_saison_dates_strict
      CHECK (date_fin > date_debut);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'ck_offre_eligibilite'
                 AND conrelid = 'public.offre'::regclass) THEN
    ALTER TABLE offre ADD CONSTRAINT ck_offre_eligibilite
      CHECK (nuits_minimum >= 1 AND points_requis >= 0);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'ck_reservation_remise'
                 AND conrelid = 'public.reservation'::regclass) THEN
    ALTER TABLE reservation ADD CONSTRAINT ck_reservation_remise
      CHECK (montant_remise >= 0);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'ck_reservation_annulation'
                 AND conrelid = 'public.reservation'::regclass) THEN
    ALTER TABLE reservation ADD CONSTRAINT ck_reservation_annulation
      CHECK (annule_par IS NULL OR annule_par IN ('client', 'hotel', 'employe'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'ck_consommer_flux'
                 AND conrelid = 'public.consommer'::regclass) THEN
    ALTER TABLE consommer ADD CONSTRAINT ck_consommer_flux
      CHECK (type_flux IN ('consommation', 'demande_service', 'blanchisserie'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'ck_consommer_commande'
                 AND conrelid = 'public.consommer'::regclass) THEN
    ALTER TABLE consommer ADD CONSTRAINT ck_consommer_commande
      CHECK ((type_flux = 'blanchisserie') = (id_commande IS NOT NULL));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'ck_reclamation_interaction'
                 AND conrelid = 'public.reclamation'::regclass) THEN
    ALTER TABLE reclamation ADD CONSTRAINT ck_reclamation_interaction
      CHECK (type_interaction IN ('reclamation', 'remarque', 'contact', 'newsletter'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'ck_reclamation_contact'
                 AND conrelid = 'public.reclamation'::regclass) THEN
    ALTER TABLE reclamation ADD CONSTRAINT ck_reclamation_contact
      CHECK (
        id_client IS NOT NULL
        OR (
          type_interaction IN ('contact', 'newsletter')
          AND length(trim(coalesce(nom_contact, ''))) > 0
          AND length(trim(coalesce(email_contact, ''))) > 0
        )
      );
  END IF;
END $$;

CREATE OR REPLACE FUNCTION aurel_verifier_chevauchement_tarif()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
  v_debut DATE;
  v_fin DATE;
BEGIN
  SELECT date_debut,date_fin INTO v_debut,v_fin
  FROM saison WHERE id_saison=NEW.id_saison;
  IF NOT FOUND OR v_fin <= v_debut THEN
    RAISE EXCEPTION 'Période saisonnière invalide';
  END IF;
  IF EXISTS (
    SELECT 1
    FROM tarifer t
    JOIN saison s USING (id_saison)
    WHERE t.id_categorie=NEW.id_categorie
      AND t.id_saison<>NEW.id_saison
      AND daterange(s.date_debut,s.date_fin,'[]')
          && daterange(v_debut,v_fin,'[]')
  ) THEN
    RAISE EXCEPTION 'Deux tarifs d''une même catégorie ne peuvent pas se chevaucher';
  END IF;
  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS t_verifier_chevauchement_tarif ON tarifer;
CREATE TRIGGER t_verifier_chevauchement_tarif
BEFORE INSERT OR UPDATE ON tarifer
FOR EACH ROW EXECUTE FUNCTION aurel_verifier_chevauchement_tarif();

-- Les remboursements restent des opérations de paiement distinctes, reliées à leur paiement source.
-- Cette vue dépend de paiement.type_paiement et sera recréée plus bas.
DROP VIEW IF EXISTS v_note_sejour;
ALTER TABLE paiement DROP CONSTRAINT IF EXISTS paiement_type_paiement_check;
ALTER TABLE paiement ALTER COLUMN type_paiement TYPE VARCHAR(16);
ALTER TABLE paiement ADD CONSTRAINT paiement_type_paiement_check
  CHECK (type_paiement IN ('acompte', 'solde', 'remboursement'));

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'ck_paiement_remboursement'
                 AND conrelid = 'public.paiement'::regclass) THEN
    ALTER TABLE paiement ADD CONSTRAINT ck_paiement_remboursement
      CHECK (
        (
          type_paiement = 'remboursement'
          AND id_paiement_origine IS NOT NULL
          AND statut_remboursement IN ('a_traiter', 'effectue')
          AND date_limite_remboursement IS NOT NULL
          AND ((statut_remboursement = 'effectue') = (date_remboursement IS NOT NULL))
        )
        OR
        (
          type_paiement IN ('acompte', 'solde')
          AND id_paiement_origine IS NULL
          AND statut_remboursement = 'non_applicable'
          AND date_limite_remboursement IS NULL
          AND date_remboursement IS NULL
        )
      );
  END IF;
END $$;

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM paiement
    WHERE type_paiement = 'acompte'
    GROUP BY num_reservation
    HAVING count(*) > 1
  ) THEN
    RAISE EXCEPTION 'Plusieurs acomptes existent pour une réservation; index unique non créé';
  END IF;
END $$;
CREATE UNIQUE INDEX IF NOT EXISTS uq_paiement_acompte_reservation
  ON paiement (num_reservation)
  WHERE type_paiement = 'acompte';

ALTER TABLE consommer DROP CONSTRAINT IF EXISTS consommer_statut_check;
ALTER TABLE consommer ADD CONSTRAINT consommer_statut_check
  CHECK (statut IN (
    'demandee', 'confirmee', 'refusee', 'en_cours', 'recue',
    'lavage', 'sechage', 'repassage', 'prete', 'livree', 'realisee', 'annulee'
  ));
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'ck_consommer_statut_flux'
                 AND conrelid = 'public.consommer'::regclass) THEN
    ALTER TABLE consommer ADD CONSTRAINT ck_consommer_statut_flux
      CHECK (
        (type_flux = 'consommation' AND statut IN ('demandee', 'en_cours', 'livree', 'annulee'))
        OR
        (type_flux = 'demande_service' AND statut IN
          ('demandee', 'confirmee', 'refusee', 'en_cours', 'realisee', 'annulee'))
        OR
        (type_flux = 'blanchisserie' AND statut IN
          ('recue', 'lavage', 'sechage', 'repassage', 'prete', 'livree', 'annulee'))
      );
  END IF;
END $$;

-- L'association rôle/permission contient seulement des codes autorisés.
INSERT INTO role_permission (id_role, code_permission)
SELECT r.id_role, v.code_permission
FROM (
  VALUES
    ('admin', 'users.manage'), ('admin', 'roles.view'), ('admin', 'logs.view'),
    ('admin', 'stats.global'), ('admin', 'finance.view'), ('admin', 'bookings.manage'),
    ('admin', 'bookings.view'), ('admin', 'frontdesk.manage'), ('admin', 'charges.add'),
    ('admin', 'rooms.status'), ('admin', 'laundry.manage'), ('admin', 'requests.manage'),
    ('admin', 'shifts.manage'),
    ('dg', 'stats.global'), ('dg', 'finance.view'), ('dg', 'bookings.view'),
    ('dg', 'requests.manage'),
    ('operations', 'stats.global'), ('operations', 'bookings.view'),
    ('operations', 'rooms.status'), ('operations', 'requests.manage'),
    ('reception', 'bookings.view'), ('reception', 'bookings.manage'), ('reception', 'frontdesk.manage'),
    ('reception', 'charges.add'), ('reception', 'rooms.status'),
    ('reception', 'requests.manage'),
    ('reservation', 'bookings.view'), ('reservation', 'bookings.manage'),
    ('housekeeping', 'rooms.status'), ('housekeeping', 'requests.manage'),
    ('dg', 'shifts.manage'), ('operations', 'shifts.manage'),
    ('laundry', 'laundry.manage'), ('laundry', 'charges.add'), ('laundry', 'requests.manage'),
    ('fnb', 'charges.add'), ('fnb', 'bookings.view'), ('fnb', 'requests.manage'),
    ('finance', 'finance.view'), ('finance', 'bookings.view'), ('finance', 'stats.global')
) AS v(code_role, code_permission)
JOIN role r ON r.code_role = v.code_role
ON CONFLICT (id_role, code_permission) DO NOTHING;

CREATE OR REPLACE FUNCTION aurel_verifier_etat_chambre()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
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
END $$;

DROP TRIGGER IF EXISTS t_verifier_etat_chambre ON chambre;
CREATE TRIGGER t_verifier_etat_chambre
BEFORE UPDATE OF etat ON chambre
FOR EACH ROW EXECUTE FUNCTION aurel_verifier_etat_chambre();

-- Une ligne de service reste facturable dans consommer; type_flux sépare les trois workflows.
CREATE OR REPLACE FUNCTION trg_consommation()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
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
END $$;

CREATE OR REPLACE FUNCTION aurel_verifier_transition_consommation()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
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
END $$;

DROP TRIGGER IF EXISTS t_verifier_transition_consommation ON consommer;
CREATE TRIGGER t_verifier_transition_consommation
BEFORE UPDATE ON consommer
FOR EACH ROW EXECUTE FUNCTION aurel_verifier_transition_consommation();

-- La réservation reste en attente jusqu'à l'encaissement de l'acompte.
CREATE OR REPLACE FUNCTION trg_controle_reservation()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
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
BEGIN
  IF NEW.statut = 'annulee' THEN
    RETURN NEW;
  END IF;

  SELECT c.capacite, c.id_hotel INTO v_capacite, v_hotel
  FROM categorie_chambre c
  WHERE c.id_categorie = NEW.id_categorie
  FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Catégorie de chambre introuvable';
  END IF;
  IF NEW.nb_adultes + NEW.nb_enfants > v_capacite THEN
    RAISE EXCEPTION 'Capacité dépassée : % personnes maximum', v_capacite;
  END IF;

  IF TG_OP = 'INSERT' THEN
    v_recalculer := TRUE;
    v_verifier_chambre := TRUE;
  ELSE
    v_recalculer :=
      (NEW.date_arrivee, NEW.date_depart, NEW.id_categorie, NEW.id_client,
       NEW.id_forfait, NEW.id_offre)
      IS DISTINCT FROM
      (OLD.date_arrivee, OLD.date_depart, OLD.id_categorie, OLD.id_client,
       OLD.id_forfait, OLD.id_offre);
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
    RAISE EXCEPTION 'La chambre n''est pas prête ou appartient à une autre catégorie';
  END IF;

  IF v_recalculer THEN
    SELECT COUNT(*) INTO v_chambres
    FROM chambre
    WHERE id_categorie = NEW.id_categorie AND etat IN ('prete', 'occupee');

    SELECT COALESCE(MAX(occupees), 0) INTO v_occupees
    FROM (
      SELECT COUNT(r.num_reservation) AS occupees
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
    IF v_occupees >= v_chambres THEN
      RAISE EXCEPTION 'Aucune chambre de cette catégorie disponible sur la période';
    END IF;

    v_nuitees := f_prix_nuitees(NEW.id_categorie, NEW.date_arrivee, NEW.date_depart);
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
        RAISE EXCEPTION 'Offre non valide pour cet hôtel, cette période ou cette durée';
      END IF;
      SELECT COALESCE(points, 0)::INTEGER INTO v_points
      FROM v_fidelite_client WHERE id_client = NEW.id_client;
      IF v_points < v_offre.points_requis THEN
        RAISE EXCEPTION 'Le client ne possède pas les points requis pour cette offre';
      END IF;
      v_remise := ROUND(v_nuitees * v_offre.taux_remise / 100, 2);
    END IF;

    SELECT COALESCE(prix, 0) INTO v_forfait
    FROM forfait WHERE id_forfait = NEW.id_forfait;
    v_forfait := COALESCE(v_forfait, 0);
    NEW.montant_remise := v_remise;
    NEW.montant_prevu := v_nuitees - v_remise + v_forfait;
  END IF;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION aurel_verifier_annulation_reservation()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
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
END $$;

DROP TRIGGER IF EXISTS t_verifier_annulation_reservation ON reservation;
CREATE TRIGGER t_verifier_annulation_reservation
BEFORE INSERT OR UPDATE ON reservation
FOR EACH ROW EXECUTE FUNCTION aurel_verifier_annulation_reservation();

CREATE OR REPLACE FUNCTION aurel_creer_remboursement_annulation_hotel()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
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
END $$;

DROP TRIGGER IF EXISTS t_remboursement_annulation_hotel ON reservation;
CREATE TRIGGER t_remboursement_annulation_hotel
AFTER UPDATE OF statut ON reservation
FOR EACH ROW EXECUTE FUNCTION aurel_creer_remboursement_annulation_hotel();

CREATE OR REPLACE FUNCTION aurel_valider_paiement()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
  v_statut_reservation VARCHAR(12);
  v_annule_par VARCHAR(12);
  v_date_annulation TIMESTAMPTZ;
  v_delai_annulation INTEGER;
  v_taux_acompte NUMERIC(4,2);
  v_delai_remboursement INTEGER;
  v_categorie INTEGER;
  v_arrivee DATE;
  v_depart DATE;
  v_remise NUMERIC(10,2);
  v_nuitees NUMERIC(10,2);
  v_acompte_attendu NUMERIC(10,2);
  v_date_limite_max TIMESTAMPTZ;
  v_source paiement%ROWTYPE;
  v_rembourse_deja NUMERIC(10,2);
BEGIN
  SELECT r.statut, r.annule_par, r.date_annulation, r.id_categorie,
         r.date_arrivee, r.date_depart, r.montant_remise,
         h.taux_acompte, h.delai_annulation_heures,
         h.delai_remboursement_hotel_jours
    INTO v_statut_reservation, v_annule_par, v_date_annulation, v_categorie,
         v_arrivee, v_depart, v_remise, v_taux_acompte,
         v_delai_annulation, v_delai_remboursement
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
      v_nuitees := f_prix_nuitees(v_categorie, v_arrivee, v_depart) - v_remise;
      v_acompte_attendu := ROUND(v_nuitees * v_taux_acompte / 100, 2);
      IF NEW.montant <> v_acompte_attendu OR NEW.montant > v_nuitees THEN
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
END $$;

DROP TRIGGER IF EXISTS t_valider_paiement ON paiement;
CREATE TRIGGER t_valider_paiement
BEFORE INSERT OR UPDATE ON paiement
FOR EACH ROW EXECUTE FUNCTION aurel_valider_paiement();

CREATE OR REPLACE FUNCTION aurel_confirmer_apres_acompte()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  IF NEW.type_paiement = 'acompte' THEN
    UPDATE reservation
    SET statut = 'confirmee'
    WHERE num_reservation = NEW.num_reservation
      AND statut = 'en_attente';
  END IF;
  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS t_confirmer_apres_acompte ON paiement;
CREATE TRIGGER t_confirmer_apres_acompte
AFTER INSERT ON paiement
FOR EACH ROW EXECUTE FUNCTION aurel_confirmer_apres_acompte();

CREATE OR REPLACE FUNCTION aurel_verifier_solde_checkout()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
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
END $$;

DROP TRIGGER IF EXISTS t_verifier_solde_checkout ON sejour;
CREATE TRIGGER t_verifier_solde_checkout
BEFORE UPDATE OF date_checkout ON sejour
FOR EACH ROW EXECUTE FUNCTION aurel_verifier_solde_checkout();

CREATE OR REPLACE FUNCTION f_generer_facture(p_sejour INTEGER)
RETURNS facture
LANGUAGE plpgsql
AS $$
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
END $$;

-- Une absence et son remplaçant sont portés par le même shift.
CREATE OR REPLACE FUNCTION aurel_verifier_planning_shift()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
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
END $$;

DROP TRIGGER IF EXISTS t_verifier_planning_shift ON planning_shift;
CREATE TRIGGER t_verifier_planning_shift
BEFORE INSERT OR UPDATE ON planning_shift
FOR EACH ROW EXECUTE FUNCTION aurel_verifier_planning_shift();

-- Journalise les changements sans copier les messages, mots de passe ou données de profil.
CREATE OR REPLACE FUNCTION aurel_journaliser_action()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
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
END $$;

DROP TRIGGER IF EXISTS t_audit_reservation ON reservation;
CREATE TRIGGER t_audit_reservation AFTER INSERT OR UPDATE ON reservation
FOR EACH ROW EXECUTE FUNCTION aurel_journaliser_action();
DROP TRIGGER IF EXISTS t_audit_paiement ON paiement;
CREATE TRIGGER t_audit_paiement AFTER INSERT OR UPDATE ON paiement
FOR EACH ROW EXECUTE FUNCTION aurel_journaliser_action();
DROP TRIGGER IF EXISTS t_audit_consommer ON consommer;
CREATE TRIGGER t_audit_consommer AFTER INSERT OR UPDATE ON consommer
FOR EACH ROW EXECUTE FUNCTION aurel_journaliser_action();
DROP TRIGGER IF EXISTS t_audit_reclamation ON reclamation;
CREATE TRIGGER t_audit_reclamation AFTER INSERT OR UPDATE ON reclamation
FOR EACH ROW EXECUTE FUNCTION aurel_journaliser_action();
DROP TRIGGER IF EXISTS t_audit_planning_shift ON planning_shift;
CREATE TRIGGER t_audit_planning_shift AFTER INSERT OR UPDATE ON planning_shift
FOR EACH ROW EXECUTE FUNCTION aurel_journaliser_action();
DROP TRIGGER IF EXISTS t_audit_client_option ON client_option;
CREATE TRIGGER t_audit_client_option AFTER INSERT OR UPDATE ON client_option
FOR EACH ROW EXECUTE FUNCTION aurel_journaliser_action();
DROP TRIGGER IF EXISTS t_audit_role_permission ON role_permission;
CREATE TRIGGER t_audit_role_permission AFTER INSERT OR UPDATE ON role_permission
FOR EACH ROW EXECUTE FUNCTION aurel_journaliser_action();
DROP TRIGGER IF EXISTS t_audit_chambre ON chambre;
CREATE TRIGGER t_audit_chambre AFTER UPDATE OF etat ON chambre
FOR EACH ROW EXECUTE FUNCTION aurel_journaliser_action();
DROP TRIGGER IF EXISTS t_audit_tarifer ON tarifer;
CREATE TRIGGER t_audit_tarifer AFTER INSERT OR UPDATE ON tarifer
FOR EACH ROW EXECUTE FUNCTION aurel_journaliser_action();
DROP TRIGGER IF EXISTS t_audit_client_statut ON client;
CREATE TRIGGER t_audit_client_statut AFTER UPDATE OF statut_compte ON client
FOR EACH ROW EXECUTE FUNCTION aurel_journaliser_action();

-- Une offre n'est retournée que si sa période, ses nuits et les points sont éligibles.
CREATE OR REPLACE FUNCTION f_offres_eligibles(
  p_client INTEGER,
  p_categorie INTEGER,
  p_arrivee DATE,
  p_depart DATE
)
RETURNS SETOF offre
LANGUAGE sql
STABLE
AS $$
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
$$;

-- Reste dû, taxes sur adultes + enfants et remboursements nets.
CREATE OR REPLACE VIEW v_note_sejour AS
SELECT s.num_sejour, r.num_reservation, cl.nom, cl.prenom, r.num_chambre,
       r.montant_prevu AS montant_nuitees,
       COALESCE((
         SELECT SUM(c.quantite * c.prix_applique)
         FROM consommer c
         WHERE c.num_sejour = s.num_sejour
           AND c.statut NOT IN ('annulee', 'refusee')
           AND (
             c.type_flux = 'consommation'
             OR (c.type_flux = 'demande_service' AND c.statut IN ('livree', 'realisee'))
             OR (c.type_flux = 'blanchisserie' AND c.statut = 'livree')
           )
       ), 0) AS montant_services,
       h.taxe_sejour * (r.nb_adultes + r.nb_enfants)
         * (r.date_depart - r.date_arrivee) AS taxe_sejour,
       COALESCE((
         SELECT SUM(
           CASE
             WHEN p.type_paiement = 'remboursement' AND p.statut_remboursement = 'effectue' THEN -p.montant
             WHEN p.type_paiement = 'remboursement' THEN 0
             ELSE p.montant
           END
         )
         FROM paiement p WHERE p.num_reservation = r.num_reservation
       ), 0) AS deja_paye,
       r.montant_prevu
         + COALESCE((
             SELECT SUM(c.quantite * c.prix_applique)
             FROM consommer c
             WHERE c.num_sejour = s.num_sejour
               AND c.statut NOT IN ('annulee', 'refusee')
               AND (
                 c.type_flux = 'consommation'
                 OR (c.type_flux = 'demande_service' AND c.statut IN ('livree', 'realisee'))
                 OR (c.type_flux = 'blanchisserie' AND c.statut = 'livree')
               )
           ), 0)
         + h.taxe_sejour * (r.nb_adultes + r.nb_enfants)
           * (r.date_depart - r.date_arrivee) AS total_ttc,
       GREATEST(
         0,
         r.montant_prevu
           + COALESCE((
               SELECT SUM(c.quantite * c.prix_applique)
               FROM consommer c
               WHERE c.num_sejour = s.num_sejour
                 AND c.statut NOT IN ('annulee', 'refusee')
                 AND (
                   c.type_flux = 'consommation'
                   OR (c.type_flux = 'demande_service' AND c.statut IN ('livree', 'realisee'))
                   OR (c.type_flux = 'blanchisserie' AND c.statut = 'livree')
                 )
             ), 0)
           + h.taxe_sejour * (r.nb_adultes + r.nb_enfants)
             * (r.date_depart - r.date_arrivee)
           - COALESCE((
               SELECT SUM(
                 CASE
                   WHEN p.type_paiement = 'remboursement' AND p.statut_remboursement = 'effectue' THEN -p.montant
                   WHEN p.type_paiement = 'remboursement' THEN 0
                   ELSE p.montant
                 END
               )
               FROM paiement p WHERE p.num_reservation = r.num_reservation
             ), 0)
       ) AS reste_a_payer
FROM sejour s
JOIN reservation r USING (num_reservation)
JOIN client cl USING (id_client)
JOIN categorie_chambre c USING (id_categorie)
JOIN hotel h USING (id_hotel);

CREATE OR REPLACE VIEW v_remboursements_en_attente AS
SELECT p.id_paiement, p.id_paiement_origine, p.num_reservation, p.montant,
       p.date_paiement, p.date_limite_remboursement, p.statut_remboursement,
       (p.date_limite_remboursement < now()) AS delai_depasse
FROM paiement p
WHERE p.type_paiement = 'remboursement'
  AND p.statut_remboursement = 'a_traiter';

CREATE OR REPLACE VIEW v_ca_service AS
SELECT s.id_service, s.libelle, s.type_service,
       COALESCE(SUM(c.quantite * c.prix_applique), 0) AS chiffre_affaires
FROM service s
LEFT JOIN consommer c ON c.id_service = s.id_service
  AND c.statut NOT IN ('annulee', 'refusee')
  AND (
    c.type_flux = 'consommation'
    OR (c.type_flux = 'demande_service' AND c.statut IN ('livree', 'realisee'))
    OR (c.type_flux = 'blanchisserie' AND c.statut = 'livree')
  )
GROUP BY s.id_service, s.libelle, s.type_service;

CREATE OR REPLACE VIEW v_taux_occupation_mensuel AS
WITH nuits AS (
  SELECT date_trunc('month', n.nuit)::date AS mois,
         n.nuit::date AS jour,
         GREATEST(
           0,
           f_prix_nuitees(r.id_categorie,n.nuit::date,n.nuit::date + 1)
           - r.montant_remise / NULLIF(r.date_depart - r.date_arrivee,0)
         ) AS revenu_chambre
  FROM reservation r
  CROSS JOIN LATERAL generate_series(
    r.date_arrivee::timestamp,
    r.date_depart::timestamp - interval '1 day',
    interval '1 day'
  ) n(nuit)
  WHERE r.statut IN ('confirmee','en_cours','terminee')
), mensuel AS (
  SELECT mois, COUNT(*)::BIGINT AS nuitees_vendues,
         SUM(revenu_chambre) AS revenu_chambre,
         EXTRACT(DAY FROM mois + interval '1 month - 1 day')::INTEGER AS jours_mois
  FROM nuits
  GROUP BY mois
), inventaire AS (
  SELECT COUNT(*)::BIGINT AS chambres
  FROM chambre WHERE etat <> 'hors_service'
)
SELECT to_char(m.mois,'YYYY-MM') AS mois,
       m.nuitees_vendues,
       i.chambres * m.jours_mois AS nuitees_disponibles,
       ROUND(100.0 * m.nuitees_vendues / NULLIF(i.chambres * m.jours_mois,0),2) AS taux_occupation,
       ROUND(m.revenu_chambre / NULLIF(m.nuitees_vendues,0),2) AS adr,
       ROUND(m.revenu_chambre / NULLIF(i.chambres * m.jours_mois,0),2) AS revpar
FROM mensuel m CROSS JOIN inventaire i;

CREATE OR REPLACE VIEW v_mouvements_jour AS
SELECT 'arrivee'::VARCHAR(12) AS type_mouvement,
       r.num_reservation,r.date_arrivee AS date_mouvement,
       r.num_chambre,c.libelle AS categorie,cl.id_client,cl.nom,cl.prenom
FROM reservation r
JOIN client cl USING (id_client)
JOIN categorie_chambre c USING (id_categorie)
WHERE r.date_arrivee = current_date AND r.statut IN ('confirmee','en_cours')
UNION ALL
SELECT 'depart'::VARCHAR(12),r.num_reservation,r.date_depart,
       r.num_chambre,c.libelle,cl.id_client,cl.nom,cl.prenom
FROM reservation r
JOIN client cl USING (id_client)
JOIN categorie_chambre c USING (id_categorie)
WHERE r.date_depart = current_date AND r.statut IN ('confirmee','en_cours');

CREATE OR REPLACE VIEW v_etat_chambres AS
SELECT ch.num_chambre,ch.etage,ch.etat,c.id_categorie,c.libelle AS categorie,
       r.num_reservation,r.statut AS statut_reservation,
       s.num_sejour,cl.nom,cl.prenom
FROM chambre ch
JOIN categorie_chambre c USING (id_categorie)
LEFT JOIN reservation r ON r.num_chambre = ch.num_chambre
  AND r.statut IN ('confirmee','en_cours')
  AND current_date >= r.date_arrivee AND current_date < r.date_depart
LEFT JOIN sejour s ON s.num_reservation = r.num_reservation AND s.date_checkout IS NULL
LEFT JOIN client cl USING (id_client);

-- Les niveaux restent configurés dans hotel, sans table de niveaux supplémentaire.
CREATE OR REPLACE VIEW v_fidelite_client AS
SELECT cl.id_client, cl.nom, cl.prenom,
       COUNT(f.num_facture) AS sejours_factures,
       COALESCE(SUM(f.total_ttc - COALESCE(remb.montant_rembourse, 0)), 0) AS total_depense,
       COALESCE(ROUND(SUM(
         (f.total_ttc - COALESCE(remb.montant_rembourse, 0)) * h.points_par_euro
       )), 0) AS points,
       CASE
         WHEN COALESCE(SUM(
           (f.total_ttc - COALESCE(remb.montant_rembourse, 0)) * h.points_par_euro
         ), 0) >= h.seuil_fidelite_or THEN 'Or'
         WHEN COALESCE(SUM(
           (f.total_ttc - COALESCE(remb.montant_rembourse, 0)) * h.points_par_euro
         ), 0) >= h.seuil_fidelite_argent THEN 'Argent'
         ELSE 'Classique'
       END AS niveau
FROM client cl
JOIN hotel h ON TRUE
LEFT JOIN reservation r ON r.id_client = cl.id_client
LEFT JOIN sejour s ON s.num_reservation = r.num_reservation
LEFT JOIN facture f ON f.num_sejour = s.num_sejour
LEFT JOIN LATERAL (
  SELECT SUM(p.montant) AS montant_rembourse
  FROM paiement p
  WHERE p.num_reservation = r.num_reservation
    AND p.type_paiement = 'remboursement'
    AND p.statut_remboursement = 'effectue'
) remb ON TRUE
GROUP BY cl.id_client, h.points_par_euro, h.seuil_fidelite_argent, h.seuil_fidelite_or;

COMMIT;
