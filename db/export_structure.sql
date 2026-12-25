--
-- PostgreSQL database dump
--

\restrict dKYo3vsVI0B3kM9qnDi9nfVwhv5ssn4X6sv7eggGeleh1zuy6iShSpIM6WcoZ2h

-- Dumped from database version 19.0
-- Dumped by pg_dump version 19.0

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: btree_gist; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS btree_gist WITH SCHEMA public;


--
-- Name: EXTENSION btree_gist; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION btree_gist IS 'support for indexing common datatypes in GiST';


--
-- Name: pgcrypto; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;


--
-- Name: EXTENSION pgcrypto; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION pgcrypto IS 'cryptographic functions';


--
-- Name: aurel_confirmer_apres_acompte(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.aurel_confirmer_apres_acompte() RETURNS trigger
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


ALTER FUNCTION public.aurel_confirmer_apres_acompte() OWNER TO postgres;

--
-- Name: aurel_creer_remboursement_annulation_client(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.aurel_creer_remboursement_annulation_client() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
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
END $$;


ALTER FUNCTION public.aurel_creer_remboursement_annulation_client() OWNER TO postgres;

--
-- Name: aurel_creer_remboursement_annulation_hotel(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.aurel_creer_remboursement_annulation_hotel() RETURNS trigger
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


ALTER FUNCTION public.aurel_creer_remboursement_annulation_hotel() OWNER TO postgres;

--
-- Name: aurel_journaliser_action(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.aurel_journaliser_action() RETURNS trigger
    LANGUAGE plpgsql
    AS $_$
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
END $_$;


ALTER FUNCTION public.aurel_journaliser_action() OWNER TO postgres;

--
-- Name: aurel_valider_paiement(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.aurel_valider_paiement() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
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
END $$;


ALTER FUNCTION public.aurel_valider_paiement() OWNER TO postgres;

--
-- Name: aurel_verifier_annulation_reservation(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.aurel_verifier_annulation_reservation() RETURNS trigger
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


ALTER FUNCTION public.aurel_verifier_annulation_reservation() OWNER TO postgres;

--
-- Name: aurel_verifier_chevauchement_tarif(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.aurel_verifier_chevauchement_tarif() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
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
END $$;


ALTER FUNCTION public.aurel_verifier_chevauchement_tarif() OWNER TO postgres;

--
-- Name: aurel_verifier_etat_chambre(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.aurel_verifier_etat_chambre() RETURNS trigger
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


ALTER FUNCTION public.aurel_verifier_etat_chambre() OWNER TO postgres;

--
-- Name: aurel_verifier_planning_shift(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.aurel_verifier_planning_shift() RETURNS trigger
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


ALTER FUNCTION public.aurel_verifier_planning_shift() OWNER TO postgres;

--
-- Name: aurel_verifier_solde_checkout(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.aurel_verifier_solde_checkout() RETURNS trigger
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


ALTER FUNCTION public.aurel_verifier_solde_checkout() OWNER TO postgres;

--
-- Name: aurel_verifier_transition_consommation(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.aurel_verifier_transition_consommation() RETURNS trigger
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


ALTER FUNCTION public.aurel_verifier_transition_consommation() OWNER TO postgres;

--
-- Name: aurel_verifier_transition_reservation(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.aurel_verifier_transition_reservation() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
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
END $$;


ALTER FUNCTION public.aurel_verifier_transition_reservation() OWNER TO postgres;

--
-- Name: f_chambres_disponibles(date, date, integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.f_chambres_disponibles(p_arrivee date, p_depart date, p_personnes integer DEFAULT 1) RETURNS TABLE(num_chambre integer, categorie character varying, etage smallint, capacite smallint, prix_total numeric)
    LANGUAGE sql STABLE
    AS $$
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
$$;


ALTER FUNCTION public.f_chambres_disponibles(p_arrivee date, p_depart date, p_personnes integer) OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: facture; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.facture (
    num_facture integer NOT NULL,
    num_sejour integer NOT NULL,
    date_emission timestamp without time zone DEFAULT now() NOT NULL,
    montant_nuitees numeric(10,2) NOT NULL,
    montant_services numeric(10,2) NOT NULL,
    montant_tva numeric(10,2) NOT NULL,
    montant_taxe_sejour numeric(10,2) NOT NULL,
    total_ttc numeric(10,2) NOT NULL,
    CONSTRAINT facture_montant_nuitees_check CHECK ((montant_nuitees >= (0)::numeric)),
    CONSTRAINT facture_montant_services_check CHECK ((montant_services >= (0)::numeric)),
    CONSTRAINT facture_montant_taxe_sejour_check CHECK ((montant_taxe_sejour >= (0)::numeric)),
    CONSTRAINT facture_montant_tva_check CHECK ((montant_tva >= (0)::numeric)),
    CONSTRAINT facture_total_ttc_check CHECK ((total_ttc >= (0)::numeric))
);


ALTER TABLE public.facture OWNER TO postgres;

--
-- Name: f_generer_facture(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.f_generer_facture(p_sejour integer) RETURNS public.facture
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


ALTER FUNCTION public.f_generer_facture(p_sejour integer) OWNER TO postgres;

--
-- Name: offre; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.offre (
    id_offre integer NOT NULL,
    id_hotel integer NOT NULL,
    code_offre character varying(20) NOT NULL,
    titre character varying(100) NOT NULL,
    description text NOT NULL,
    taux_remise numeric(4,2) DEFAULT 0 NOT NULL,
    date_debut date NOT NULL,
    date_fin date NOT NULL,
    image character varying(200),
    nuits_minimum smallint DEFAULT 1 NOT NULL,
    points_requis integer DEFAULT 0 NOT NULL,
    image_url character varying(300),
    CONSTRAINT ck_offre_eligibilite CHECK (((nuits_minimum >= 1) AND (points_requis >= 0))),
    CONSTRAINT offre_check CHECK ((date_fin >= date_debut)),
    CONSTRAINT offre_taux_remise_check CHECK (((taux_remise >= (0)::numeric) AND (taux_remise <= (90)::numeric)))
);


ALTER TABLE public.offre OWNER TO postgres;

--
-- Name: f_offres_eligibles(integer, integer, date, date); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.f_offres_eligibles(p_client integer, p_categorie integer, p_arrivee date, p_depart date) RETURNS SETOF public.offre
    LANGUAGE sql STABLE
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


ALTER FUNCTION public.f_offres_eligibles(p_client integer, p_categorie integer, p_arrivee date, p_depart date) OWNER TO postgres;

--
-- Name: f_prix_nuitees(integer, date, date); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.f_prix_nuitees(p_categorie integer, p_arrivee date, p_depart date) RETURNS numeric
    LANGUAGE sql STABLE
    AS $$
  SELECT COALESCE(SUM(COALESCE(t.prix_nuit, c.prix_base)), 0)
  FROM generate_series(p_arrivee::timestamp, p_depart::timestamp - interval '1 day', interval '1 day') AS n(nuit)
  JOIN categorie_chambre c ON c.id_categorie = p_categorie
  LEFT JOIN (tarifer t JOIN saison s ON s.id_saison = t.id_saison)
         ON t.id_categorie = c.id_categorie AND n.nuit::date BETWEEN s.date_debut AND s.date_fin
$$;


ALTER FUNCTION public.f_prix_nuitees(p_categorie integer, p_arrivee date, p_depart date) OWNER TO postgres;

--
-- Name: trg_consommation(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.trg_consommation() RETURNS trigger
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


ALTER FUNCTION public.trg_consommation() OWNER TO postgres;

--
-- Name: trg_controle_reservation(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.trg_controle_reservation() RETURNS trigger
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
$$;


ALTER FUNCTION public.trg_controle_reservation() OWNER TO postgres;

--
-- Name: trg_sejour(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.trg_sejour() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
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
END $$;


ALTER FUNCTION public.trg_sejour() OWNER TO postgres;

--
-- Name: article_lavage; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.article_lavage (
    id_article integer NOT NULL,
    code character varying(40) NOT NULL,
    libelle character varying(120) NOT NULL,
    actif boolean DEFAULT true NOT NULL
);


ALTER TABLE public.article_lavage OWNER TO postgres;

--
-- Name: article_lavage_id_article_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.article_lavage ALTER COLUMN id_article ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.article_lavage_id_article_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: avis; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.avis (
    id_avis integer NOT NULL,
    num_sejour integer NOT NULL,
    note smallint NOT NULL,
    commentaire text,
    date_avis date DEFAULT CURRENT_DATE NOT NULL,
    CONSTRAINT avis_note_check CHECK (((note >= 1) AND (note <= 5)))
);


ALTER TABLE public.avis OWNER TO postgres;

--
-- Name: avis_id_avis_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.avis_id_avis_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.avis_id_avis_seq OWNER TO postgres;

--
-- Name: avis_id_avis_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.avis_id_avis_seq OWNED BY public.avis.id_avis;


--
-- Name: carte_item; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.carte_item (
    id_item integer NOT NULL,
    rubrique character varying(20) NOT NULL,
    libelle character varying(120) NOT NULL,
    description character varying(300) NOT NULL,
    prix numeric(8,2) NOT NULL,
    ordre integer NOT NULL,
    actif boolean DEFAULT true NOT NULL,
    CONSTRAINT carte_item_prix_check CHECK ((prix >= (0)::numeric)),
    CONSTRAINT carte_item_rubrique_check CHECK (((rubrique)::text = ANY ((ARRAY['restaurant'::character varying, 'bar'::character varying, 'patisserie'::character varying, 'spa'::character varying])::text[])))
);


ALTER TABLE public.carte_item OWNER TO postgres;

--
-- Name: carte_item_id_item_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.carte_item ALTER COLUMN id_item ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.carte_item_id_item_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: categorie_chambre; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.categorie_chambre (
    id_categorie integer NOT NULL,
    id_hotel integer NOT NULL,
    libelle character varying(60) NOT NULL,
    description text NOT NULL,
    capacite smallint NOT NULL,
    superficie smallint NOT NULL,
    type_lit character varying(60) NOT NULL,
    prix_base numeric(8,2) NOT NULL,
    image character varying(200),
    image_url character varying(300),
    CONSTRAINT categorie_chambre_capacite_check CHECK (((capacite >= 1) AND (capacite <= 8))),
    CONSTRAINT categorie_chambre_prix_base_check CHECK ((prix_base > (0)::numeric)),
    CONSTRAINT categorie_chambre_superficie_check CHECK ((superficie > 0))
);


ALTER TABLE public.categorie_chambre OWNER TO postgres;

--
-- Name: categorie_chambre_id_categorie_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.categorie_chambre_id_categorie_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.categorie_chambre_id_categorie_seq OWNER TO postgres;

--
-- Name: categorie_chambre_id_categorie_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.categorie_chambre_id_categorie_seq OWNED BY public.categorie_chambre.id_categorie;


--
-- Name: chambre; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.chambre (
    num_chambre integer NOT NULL,
    id_categorie integer NOT NULL,
    etage smallint NOT NULL,
    etat character varying(20) DEFAULT 'prete'::character varying NOT NULL,
    image_url character varying(300),
    CONSTRAINT chambre_etage_check CHECK ((etage >= 0)),
    CONSTRAINT chambre_etat_check CHECK (((etat)::text = ANY (ARRAY[('prete'::character varying)::text, ('occupee'::character varying)::text, ('sale'::character varying)::text, ('propre'::character varying)::text, ('inspectee'::character varying)::text, ('hors_service'::character varying)::text])))
);


ALTER TABLE public.chambre OWNER TO postgres;

--
-- Name: client; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.client (
    id_client integer NOT NULL,
    id_compte integer,
    civilite character varying(5),
    nom character varying(60) NOT NULL,
    prenom character varying(60) NOT NULL,
    email character varying(120) NOT NULL,
    telephone character varying(20) NOT NULL,
    pays character varying(60) NOT NULL,
    num_piece_identite character varying(30),
    date_naissance date,
    adresse character varying(200),
    statut_compte character varying(12) DEFAULT 'actif'::character varying NOT NULL,
    CONSTRAINT ck_client_statut_compte CHECK (((statut_compte)::text = ANY (ARRAY[('actif'::character varying)::text, ('supprime'::character varying)::text]))),
    CONSTRAINT client_civilite_check CHECK (((civilite)::text = ANY (ARRAY[('M.'::character varying)::text, ('Mme'::character varying)::text])))
);


ALTER TABLE public.client OWNER TO postgres;

--
-- Name: client_id_client_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.client_id_client_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.client_id_client_seq OWNER TO postgres;

--
-- Name: client_id_client_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.client_id_client_seq OWNED BY public.client.id_client;


--
-- Name: client_option; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.client_option (
    id_client_option bigint NOT NULL,
    id_client integer NOT NULL,
    code_option character varying(24) NOT NULL,
    id_categorie integer,
    valeur_texte character varying(1000),
    valeur_booleenne boolean,
    actif boolean DEFAULT true NOT NULL,
    date_modification timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT client_option_check CHECK (((((code_option)::text = 'favori'::text) AND (id_categorie IS NOT NULL) AND (valeur_texte IS NULL) AND (valeur_booleenne IS NULL)) OR (((code_option)::text = 'type_oreiller'::text) AND (id_categorie IS NULL) AND (valeur_texte IS NOT NULL) AND ((valeur_texte)::text = ANY (ARRAY[('Standard'::character varying)::text, ('Ferme'::character varying)::text, ('Mœlleux'::character varying)::text])) AND (valeur_booleenne IS NULL)) OR (((code_option)::text = 'depart_tardif'::text) AND (id_categorie IS NULL) AND (valeur_texte IS NULL) AND (valeur_booleenne IS NOT NULL)) OR (((code_option)::text = 'autre'::text) AND (id_categorie IS NULL) AND (valeur_texte IS NOT NULL) AND (valeur_booleenne IS NULL))))
);


ALTER TABLE public.client_option OWNER TO postgres;

--
-- Name: client_option_id_client_option_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.client_option ALTER COLUMN id_client_option ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.client_option_id_client_option_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: code_otp; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.code_otp (
    id_code integer NOT NULL,
    id_compte integer NOT NULL,
    code_hache character varying(100) NOT NULL,
    usage_code character varying(20) NOT NULL,
    date_expiration timestamp without time zone NOT NULL,
    nb_tentatives smallint DEFAULT 0 NOT NULL,
    utilise boolean DEFAULT false NOT NULL,
    CONSTRAINT code_otp_nb_tentatives_check CHECK (((nb_tentatives >= 0) AND (nb_tentatives <= 5))),
    CONSTRAINT code_otp_usage_code_check CHECK (((usage_code)::text = ANY (ARRAY[('inscription'::character varying)::text, ('mot_de_passe'::character varying)::text])))
);


ALTER TABLE public.code_otp OWNER TO postgres;

--
-- Name: code_otp_id_code_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.code_otp_id_code_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.code_otp_id_code_seq OWNER TO postgres;

--
-- Name: code_otp_id_code_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.code_otp_id_code_seq OWNED BY public.code_otp.id_code;


--
-- Name: comprendre; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.comprendre (
    id_forfait integer NOT NULL,
    id_service integer NOT NULL,
    quantite_incluse smallint NOT NULL,
    CONSTRAINT comprendre_quantite_incluse_check CHECK ((quantite_incluse > 0))
);


ALTER TABLE public.comprendre OWNER TO postgres;

--
-- Name: compte; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.compte (
    id_compte integer NOT NULL,
    email character varying(120) NOT NULL,
    mot_de_passe character varying(100) NOT NULL,
    email_verifie boolean DEFAULT false NOT NULL,
    statut character varying(12) DEFAULT 'actif'::character varying NOT NULL,
    date_creation timestamp without time zone DEFAULT now() NOT NULL,
    CONSTRAINT compte_statut_check CHECK (((statut)::text = ANY (ARRAY[('actif'::character varying)::text, ('bloque'::character varying)::text, ('desactive'::character varying)::text])))
);


ALTER TABLE public.compte OWNER TO postgres;

--
-- Name: compte_id_compte_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.compte_id_compte_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.compte_id_compte_seq OWNER TO postgres;

--
-- Name: compte_id_compte_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.compte_id_compte_seq OWNED BY public.compte.id_compte;


--
-- Name: consommer; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.consommer (
    num_sejour integer NOT NULL,
    id_service integer NOT NULL,
    date_heure timestamp without time zone DEFAULT clock_timestamp() NOT NULL,
    quantite smallint NOT NULL,
    prix_applique numeric(8,2) NOT NULL,
    statut character varying(10) DEFAULT 'demandee'::character varying NOT NULL,
    type_flux character varying(20) DEFAULT 'consommation'::character varying NOT NULL,
    id_commande uuid,
    article character varying(120),
    express boolean DEFAULT false NOT NULL,
    id_article_lavage integer,
    CONSTRAINT ck_consommer_commande CHECK ((((type_flux)::text = 'blanchisserie'::text) = (id_commande IS NOT NULL))),
    CONSTRAINT ck_consommer_flux CHECK (((type_flux)::text = ANY (ARRAY[('consommation'::character varying)::text, ('demande_service'::character varying)::text, ('blanchisserie'::character varying)::text]))),
    CONSTRAINT ck_consommer_statut_flux CHECK (((((type_flux)::text = 'consommation'::text) AND ((statut)::text = ANY ((ARRAY['demandee'::character varying, 'en_cours'::character varying, 'livree'::character varying, 'annulee'::character varying])::text[]))) OR (((type_flux)::text = 'demande_service'::text) AND ((statut)::text = ANY ((ARRAY['demandee'::character varying, 'confirmee'::character varying, 'refusee'::character varying, 'en_cours'::character varying, 'realisee'::character varying, 'annulee'::character varying])::text[]))) OR (((type_flux)::text = 'blanchisserie'::text) AND ((statut)::text = ANY ((ARRAY['demandee'::character varying, 'recue'::character varying, 'collectee'::character varying, 'lavage'::character varying, 'sechage'::character varying, 'repassage'::character varying, 'en_cours'::character varying, 'prete'::character varying, 'livree'::character varying, 'annulee'::character varying])::text[]))))),
    CONSTRAINT consommer_prix_applique_check CHECK ((prix_applique >= (0)::numeric)),
    CONSTRAINT consommer_quantite_check CHECK ((quantite > 0)),
    CONSTRAINT consommer_statut_check CHECK (((statut)::text = ANY (ARRAY[('demandee'::character varying)::text, ('confirmee'::character varying)::text, ('refusee'::character varying)::text, ('en_cours'::character varying)::text, ('recue'::character varying)::text, ('lavage'::character varying)::text, ('sechage'::character varying)::text, ('repassage'::character varying)::text, ('prete'::character varying)::text, ('livree'::character varying)::text, ('realisee'::character varying)::text, ('annulee'::character varying)::text])))
);


ALTER TABLE public.consommer OWNER TO postgres;

--
-- Name: demande_lavage; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.demande_lavage (
    id_commande uuid NOT NULL,
    num_sejour integer NOT NULL,
    id_client integer NOT NULL,
    date_collecte timestamp without time zone,
    date_retour timestamp without time zone,
    num_chambre integer,
    instructions character varying(1500),
    express boolean DEFAULT false NOT NULL,
    statut character varying(15) DEFAULT 'demandee'::character varying NOT NULL,
    total_pieces integer DEFAULT 0 NOT NULL,
    total_prix numeric(10,2) DEFAULT 0 NOT NULL,
    date_demande timestamp without time zone DEFAULT now() NOT NULL,
    date_modification timestamp without time zone DEFAULT now() NOT NULL,
    CONSTRAINT demande_lavage_dates_check CHECK (((date_collecte IS NULL) OR (date_retour IS NULL) OR (date_retour > date_collecte))),
    CONSTRAINT demande_lavage_statut_check CHECK (((statut)::text = ANY ((ARRAY['demandee'::character varying, 'collectee'::character varying, 'en_cours'::character varying, 'prete'::character varying, 'livree'::character varying, 'annulee'::character varying])::text[]))),
    CONSTRAINT demande_lavage_total_pieces_check CHECK ((total_pieces >= 0)),
    CONSTRAINT demande_lavage_total_prix_check CHECK ((total_prix >= (0)::numeric))
);


ALTER TABLE public.demande_lavage OWNER TO postgres;

--
-- Name: employe; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.employe (
    id_employe integer NOT NULL,
    id_compte integer NOT NULL,
    id_role integer NOT NULL,
    id_hotel integer NOT NULL,
    nom character varying(60) NOT NULL,
    prenom character varying(60) NOT NULL,
    telephone character varying(20),
    date_embauche date NOT NULL
);


ALTER TABLE public.employe OWNER TO postgres;

--
-- Name: employe_compte; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.employe_compte (
    id_employe integer NOT NULL,
    id_compte integer NOT NULL,
    principal boolean DEFAULT false NOT NULL
);


ALTER TABLE public.employe_compte OWNER TO postgres;

--
-- Name: employe_id_employe_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.employe_id_employe_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.employe_id_employe_seq OWNER TO postgres;

--
-- Name: employe_id_employe_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.employe_id_employe_seq OWNED BY public.employe.id_employe;


--
-- Name: equipement; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.equipement (
    id_equipement integer NOT NULL,
    libelle character varying(60) NOT NULL,
    type_equipement character varying(30) NOT NULL
);


ALTER TABLE public.equipement OWNER TO postgres;

--
-- Name: equipement_id_equipement_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.equipement_id_equipement_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.equipement_id_equipement_seq OWNER TO postgres;

--
-- Name: equipement_id_equipement_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.equipement_id_equipement_seq OWNED BY public.equipement.id_equipement;


--
-- Name: equiper; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.equiper (
    id_categorie integer NOT NULL,
    id_equipement integer NOT NULL,
    quantite smallint DEFAULT 1 NOT NULL,
    CONSTRAINT equiper_quantite_check CHECK ((quantite > 0))
);


ALTER TABLE public.equiper OWNER TO postgres;

--
-- Name: evenement; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.evenement (
    id_evenement integer NOT NULL,
    titre character varying(120) NOT NULL,
    date_evenement date NOT NULL,
    description text NOT NULL,
    image_url character varying(500) NOT NULL,
    image_alt character varying(200) NOT NULL,
    publie boolean DEFAULT false NOT NULL,
    id_hotel integer NOT NULL,
    date_debut date NOT NULL,
    date_fin date,
    capacite integer,
    actif boolean DEFAULT true NOT NULL
);


ALTER TABLE public.evenement OWNER TO postgres;

--
-- Name: evenement_id_evenement_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.evenement ALTER COLUMN id_evenement ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.evenement_id_evenement_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: facture_num_facture_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.facture_num_facture_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.facture_num_facture_seq OWNER TO postgres;

--
-- Name: facture_num_facture_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.facture_num_facture_seq OWNED BY public.facture.num_facture;


--
-- Name: faq; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.faq (
    id_faq integer NOT NULL,
    question character varying(300) NOT NULL,
    reponse text NOT NULL,
    ordre smallint DEFAULT 0 NOT NULL,
    actif boolean DEFAULT true NOT NULL,
    categorie character varying(60) DEFAULT 'general'::character varying,
    ordre_affichage integer DEFAULT 0 NOT NULL
);


ALTER TABLE public.faq OWNER TO postgres;

--
-- Name: faq_id_faq_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.faq ALTER COLUMN id_faq ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.faq_id_faq_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: forfait; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.forfait (
    id_forfait integer NOT NULL,
    id_hotel integer NOT NULL,
    libelle character varying(80) NOT NULL,
    description text NOT NULL,
    prix numeric(8,2) NOT NULL,
    image_url character varying(300),
    CONSTRAINT forfait_prix_check CHECK ((prix >= (0)::numeric))
);


ALTER TABLE public.forfait OWNER TO postgres;

--
-- Name: forfait_id_forfait_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.forfait_id_forfait_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.forfait_id_forfait_seq OWNER TO postgres;

--
-- Name: forfait_id_forfait_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.forfait_id_forfait_seq OWNED BY public.forfait.id_forfait;


--
-- Name: fusion_archive_reservation_validation; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.fusion_archive_reservation_validation (
    id_archive bigint NOT NULL,
    source_database text NOT NULL,
    source_reservation_id integer CONSTRAINT fusion_archive_reservation_valid_source_reservation_id_not_null NOT NULL,
    target_reservation_id integer CONSTRAINT fusion_archive_reservation_valid_target_reservation_id_not_null NOT NULL,
    source_client_email text CONSTRAINT fusion_archive_reservation_validat_source_client_email_not_null NOT NULL,
    reason text NOT NULL,
    snapshot jsonb NOT NULL,
    archived_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.fusion_archive_reservation_validation OWNER TO postgres;

--
-- Name: fusion_archive_reservation_validation_id_archive_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.fusion_archive_reservation_validation ALTER COLUMN id_archive ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.fusion_archive_reservation_validation_id_archive_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: hero_clip; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.hero_clip (
    id_hero_clip integer NOT NULL,
    ordre integer NOT NULL,
    titre character varying(80) NOT NULL,
    video_url character varying(300) NOT NULL,
    poster_url character varying(300),
    lien character varying(200),
    duree_s integer DEFAULT 0 NOT NULL,
    actif boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.hero_clip OWNER TO postgres;

--
-- Name: hero_clip_id_hero_clip_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.hero_clip ALTER COLUMN id_hero_clip ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.hero_clip_id_hero_clip_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: hotel; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.hotel (
    id_hotel integer NOT NULL,
    nom character varying(100) NOT NULL,
    adresse character varying(200) NOT NULL,
    ville character varying(60) NOT NULL,
    telephone character varying(20) NOT NULL,
    email character varying(120) NOT NULL,
    taxe_sejour numeric(6,2) NOT NULL,
    taux_tva numeric(4,2) NOT NULL,
    taux_acompte numeric(4,2) DEFAULT 30 NOT NULL,
    delai_annulation_heures integer DEFAULT 48 NOT NULL,
    delai_remboursement_hotel_jours integer DEFAULT 4 NOT NULL,
    points_par_euro numeric(6,2) DEFAULT 2 NOT NULL,
    seuil_fidelite_argent integer DEFAULT 1000 NOT NULL,
    seuil_fidelite_or integer DEFAULT 3000 NOT NULL,
    avantages_fidelite jsonb DEFAULT '{}'::jsonb NOT NULL,
    adresse_source character varying(300),
    telephone_source character varying(50),
    email_source character varying(120),
    horaires text,
    devise character varying(10) DEFAULT 'EUR'::character varying NOT NULL,
    heure_arrivee time without time zone DEFAULT '15:00:00'::time without time zone NOT NULL,
    heure_depart time without time zone DEFAULT '12:00:00'::time without time zone NOT NULL,
    instagram_url character varying(300),
    facebook_url character varying(300),
    linkedin_url character varying(300),
    hero_video_url character varying(300),
    hero_poster_url character varying(300),
    hero_audio_url character varying(300),
    CONSTRAINT ck_hotel_delais CHECK (((delai_annulation_heures >= 0) AND ((delai_remboursement_hotel_jours >= 1) AND (delai_remboursement_hotel_jours <= 4)))),
    CONSTRAINT ck_hotel_fidelite CHECK (((points_par_euro >= (0)::numeric) AND (seuil_fidelite_argent >= 0) AND (seuil_fidelite_or > seuil_fidelite_argent))),
    CONSTRAINT hotel_taux_acompte_check CHECK (((taux_acompte >= (0)::numeric) AND (taux_acompte <= (100)::numeric))),
    CONSTRAINT hotel_taux_tva_check CHECK (((taux_tva >= (0)::numeric) AND (taux_tva <= (30)::numeric))),
    CONSTRAINT hotel_taxe_sejour_check CHECK ((taxe_sejour >= (0)::numeric))
);


ALTER TABLE public.hotel OWNER TO postgres;

--
-- Name: hotel_id_hotel_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.hotel_id_hotel_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.hotel_id_hotel_seq OWNER TO postgres;

--
-- Name: hotel_id_hotel_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.hotel_id_hotel_seq OWNED BY public.hotel.id_hotel;


--
-- Name: images_used; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.images_used (
    id bigint NOT NULL,
    image_id character varying(100) NOT NULL,
    source_url character varying(500) NOT NULL,
    section character varying(100) NOT NULL,
    used_at timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.images_used OWNER TO postgres;

--
-- Name: images_used_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.images_used ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.images_used_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: journal_audit; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.journal_audit (
    id_audit bigint NOT NULL,
    date_action timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    id_compte integer,
    utilisateur_base character varying(80) DEFAULT CURRENT_USER NOT NULL,
    action character varying(80) NOT NULL,
    entite character varying(40) NOT NULL,
    id_entite character varying(120) NOT NULL,
    details jsonb DEFAULT '{}'::jsonb NOT NULL
);


ALTER TABLE public.journal_audit OWNER TO postgres;

--
-- Name: journal_audit_id_audit_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.journal_audit ALTER COLUMN id_audit ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.journal_audit_id_audit_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: notification_client; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.notification_client (
    id_notification bigint NOT NULL,
    id_client integer NOT NULL,
    type_notification character varying(32) NOT NULL,
    titre character varying(160) NOT NULL,
    message character varying(1500) NOT NULL,
    lien character varying(255),
    source_type character varying(32),
    source_id character varying(64),
    date_creation timestamp without time zone DEFAULT now() NOT NULL,
    date_lecture timestamp without time zone
);


ALTER TABLE public.notification_client OWNER TO postgres;

--
-- Name: notification_client_id_notification_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.notification_client ALTER COLUMN id_notification ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.notification_client_id_notification_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: offre_id_offre_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.offre_id_offre_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.offre_id_offre_seq OWNER TO postgres;

--
-- Name: offre_id_offre_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.offre_id_offre_seq OWNED BY public.offre.id_offre;


--
-- Name: otp_request; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.otp_request (
    id_otp_request bigint NOT NULL,
    email character varying(120) NOT NULL,
    usage_code character varying(20) NOT NULL,
    requested_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.otp_request OWNER TO postgres;

--
-- Name: otp_request_id_otp_request_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.otp_request_id_otp_request_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.otp_request_id_otp_request_seq OWNER TO postgres;

--
-- Name: otp_request_id_otp_request_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.otp_request_id_otp_request_seq OWNED BY public.otp_request.id_otp_request;


--
-- Name: paiement; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.paiement (
    id_paiement integer NOT NULL,
    num_reservation integer NOT NULL,
    id_employe integer,
    date_paiement timestamp without time zone DEFAULT now() NOT NULL,
    montant numeric(10,2) NOT NULL,
    type_paiement character varying(16) NOT NULL,
    mode_paiement character varying(20) NOT NULL,
    id_paiement_origine integer,
    statut_remboursement character varying(16) DEFAULT 'non_applicable'::character varying NOT NULL,
    date_limite_remboursement timestamp with time zone,
    date_remboursement timestamp with time zone,
    statut_transaction character varying(24),
    reference_transaction character varying(64),
    marque_carte character varying(24),
    quatre_derniers character varying(4),
    CONSTRAINT ck_paiement_remboursement CHECK (((((type_paiement)::text = 'remboursement'::text) AND (id_paiement_origine IS NOT NULL) AND ((statut_remboursement)::text = ANY (ARRAY[('a_traiter'::character varying)::text, ('effectue'::character varying)::text])) AND (date_limite_remboursement IS NOT NULL) AND (((statut_remboursement)::text = 'effectue'::text) = (date_remboursement IS NOT NULL))) OR (((type_paiement)::text = ANY (ARRAY[('acompte'::character varying)::text, ('solde'::character varying)::text])) AND (id_paiement_origine IS NULL) AND ((statut_remboursement)::text = 'non_applicable'::text) AND (date_limite_remboursement IS NULL) AND (date_remboursement IS NULL)))),
    CONSTRAINT ck_paiement_transaction_simulee CHECK (((((mode_paiement)::text = 'carte_simulee'::text) AND ((statut_transaction)::text = 'simulee_reussie'::text) AND (reference_transaction IS NOT NULL) AND (btrim((reference_transaction)::text) <> ''::text) AND (marque_carte IS NOT NULL) AND (btrim((marque_carte)::text) <> ''::text) AND (quatre_derniers IS NOT NULL) AND ((quatre_derniers)::text ~ '^[0-9]{4}$'::text)) OR (((mode_paiement)::text <> 'carte_simulee'::text) AND (statut_transaction IS NULL) AND (reference_transaction IS NULL) AND (marque_carte IS NULL) AND (quatre_derniers IS NULL)))),
    CONSTRAINT paiement_mode_paiement_check CHECK (((mode_paiement)::text = ANY ((ARRAY['carte'::character varying, 'carte_simulee'::character varying, 'especes'::character varying, 'virement'::character varying])::text[]))),
    CONSTRAINT paiement_montant_check CHECK ((montant > (0)::numeric)),
    CONSTRAINT paiement_type_paiement_check CHECK (((type_paiement)::text = ANY (ARRAY[('acompte'::character varying)::text, ('solde'::character varying)::text, ('remboursement'::character varying)::text])))
);


ALTER TABLE public.paiement OWNER TO postgres;

--
-- Name: paiement_id_paiement_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.paiement_id_paiement_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.paiement_id_paiement_seq OWNER TO postgres;

--
-- Name: paiement_id_paiement_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.paiement_id_paiement_seq OWNED BY public.paiement.id_paiement;


--
-- Name: planning_shift; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.planning_shift (
    id_shift bigint NOT NULL,
    id_employe integer NOT NULL,
    jour date NOT NULL,
    heure_debut time without time zone NOT NULL,
    heure_fin time without time zone NOT NULL,
    poste character varying(80) NOT NULL,
    statut character varying(12) DEFAULT 'planifie'::character varying NOT NULL,
    absence boolean DEFAULT false NOT NULL,
    motif_absence character varying(300),
    id_employe_remplacant integer,
    date_creation timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT planning_shift_check CHECK ((heure_fin > heure_debut)),
    CONSTRAINT planning_shift_check1 CHECK (((id_employe_remplacant IS NULL) OR absence)),
    CONSTRAINT planning_shift_check2 CHECK (((id_employe_remplacant IS NULL) OR (id_employe_remplacant <> id_employe))),
    CONSTRAINT planning_shift_statut_check CHECK (((statut)::text = ANY (ARRAY[('planifie'::character varying)::text, ('annulee'::character varying)::text])))
);


ALTER TABLE public.planning_shift OWNER TO postgres;

--
-- Name: planning_shift_id_shift_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.planning_shift ALTER COLUMN id_shift ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.planning_shift_id_shift_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: reclamation; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.reclamation (
    id_reclamation integer NOT NULL,
    id_client integer,
    id_employe integer,
    type_concerne character varying(20) NOT NULL,
    message character varying(1500) NOT NULL,
    date_reclamation timestamp without time zone DEFAULT now() NOT NULL,
    statut character varying(10) DEFAULT 'ouverte'::character varying NOT NULL,
    type_interaction character varying(15) DEFAULT 'reclamation'::character varying NOT NULL,
    nom_contact character varying(120),
    email_contact character varying(120),
    consentement boolean,
    CONSTRAINT ck_reclamation_contact CHECK (((id_client IS NOT NULL) OR (((type_interaction)::text = ANY (ARRAY[('contact'::character varying)::text, ('newsletter'::character varying)::text])) AND (length(TRIM(BOTH FROM COALESCE(nom_contact, ''::character varying))) > 0) AND (length(TRIM(BOTH FROM COALESCE(email_contact, ''::character varying))) > 0)))),
    CONSTRAINT ck_reclamation_interaction CHECK (((type_interaction)::text = ANY (ARRAY[('reclamation'::character varying)::text, ('remarque'::character varying)::text, ('contact'::character varying)::text, ('newsletter'::character varying)::text]))),
    CONSTRAINT reclamation_statut_check CHECK (((statut)::text = ANY (ARRAY[('ouverte'::character varying)::text, ('en_cours'::character varying)::text, ('resolue'::character varying)::text])))
);


ALTER TABLE public.reclamation OWNER TO postgres;

--
-- Name: reclamation_id_reclamation_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.reclamation_id_reclamation_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.reclamation_id_reclamation_seq OWNER TO postgres;

--
-- Name: reclamation_id_reclamation_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.reclamation_id_reclamation_seq OWNED BY public.reclamation.id_reclamation;


--
-- Name: reservation; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.reservation (
    num_reservation integer NOT NULL,
    id_client integer NOT NULL,
    id_categorie integer NOT NULL,
    num_chambre integer,
    id_forfait integer,
    id_employe integer,
    date_reservation timestamp without time zone DEFAULT now() NOT NULL,
    date_arrivee date NOT NULL,
    date_depart date NOT NULL,
    nb_adultes smallint NOT NULL,
    nb_enfants smallint DEFAULT 0 NOT NULL,
    statut character varying(12) DEFAULT 'en_attente'::character varying NOT NULL,
    montant_prevu numeric(10,2) DEFAULT 0 NOT NULL,
    remarques text,
    id_offre integer,
    montant_remise numeric(10,2) DEFAULT 0 NOT NULL,
    annule_par character varying(12),
    motif_annulation text,
    date_annulation timestamp with time zone,
    nb_chambres smallint DEFAULT 1 NOT NULL,
    CONSTRAINT ck_reservation_annulation CHECK (((annule_par IS NULL) OR ((annule_par)::text = ANY (ARRAY[('client'::character varying)::text, ('hotel'::character varying)::text, ('employe'::character varying)::text])))),
    CONSTRAINT ck_reservation_remise CHECK ((montant_remise >= (0)::numeric)),
    CONSTRAINT reservation_check CHECK ((date_depart > date_arrivee)),
    CONSTRAINT reservation_montant_prevu_check CHECK ((montant_prevu >= (0)::numeric)),
    CONSTRAINT reservation_nb_adultes_check CHECK ((nb_adultes >= 1)),
    CONSTRAINT reservation_nb_chambres_check CHECK (((nb_chambres >= 1) AND (nb_chambres <= 4))),
    CONSTRAINT reservation_nb_enfants_check CHECK ((nb_enfants >= 0)),
    CONSTRAINT reservation_statut_check CHECK (((statut)::text = ANY (ARRAY[('en_attente'::character varying)::text, ('confirmee'::character varying)::text, ('en_cours'::character varying)::text, ('terminee'::character varying)::text, ('annulee'::character varying)::text])))
);


ALTER TABLE public.reservation OWNER TO postgres;

--
-- Name: reservation_num_reservation_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.reservation_num_reservation_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.reservation_num_reservation_seq OWNER TO postgres;

--
-- Name: reservation_num_reservation_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.reservation_num_reservation_seq OWNED BY public.reservation.num_reservation;


--
-- Name: reservation_restaurant; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.reservation_restaurant (
    id_reservation_restaurant integer NOT NULL,
    id_client integer NOT NULL,
    num_sejour integer,
    lieu character varying(20) NOT NULL,
    date_reservation date NOT NULL,
    heure_reservation time without time zone NOT NULL,
    nb_personnes smallint NOT NULL,
    allergies character varying(600),
    remarques character varying(1500),
    statut character varying(15) DEFAULT 'demandee'::character varying NOT NULL,
    total_precommande numeric(10,2) DEFAULT 0 NOT NULL,
    date_creation timestamp without time zone DEFAULT now() NOT NULL,
    date_modification timestamp without time zone DEFAULT now() NOT NULL,
    CONSTRAINT reservation_restaurant_lieu_check CHECK (((lieu)::text = ANY ((ARRAY['restaurant'::character varying, 'bar'::character varying, 'chambre'::character varying])::text[]))),
    CONSTRAINT reservation_restaurant_nb_personnes_check CHECK (((nb_personnes >= 1) AND (nb_personnes <= 12))),
    CONSTRAINT reservation_restaurant_statut_check CHECK (((statut)::text = ANY ((ARRAY['demandee'::character varying, 'confirmee'::character varying, 'annulee'::character varying, 'terminee'::character varying])::text[]))),
    CONSTRAINT reservation_restaurant_total_precommande_check CHECK ((total_precommande >= (0)::numeric))
);


ALTER TABLE public.reservation_restaurant OWNER TO postgres;

--
-- Name: reservation_restaurant_article; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.reservation_restaurant_article (
    id_reservation_restaurant_article integer CONSTRAINT reservation_restaurant_arti_id_reservation_restaurant__not_null NOT NULL,
    id_reservation_restaurant integer CONSTRAINT reservation_restaurant_artic_id_reservation_restaurant_not_null NOT NULL,
    id_carte_item integer NOT NULL,
    quantite smallint NOT NULL,
    prix_applique numeric(8,2) NOT NULL,
    total numeric(10,2) NOT NULL,
    actif boolean DEFAULT true NOT NULL,
    CONSTRAINT reservation_restaurant_article_prix_applique_check CHECK ((prix_applique >= (0)::numeric)),
    CONSTRAINT reservation_restaurant_article_quantite_check CHECK ((quantite > 0)),
    CONSTRAINT reservation_restaurant_article_total_check CHECK ((total >= (0)::numeric))
);


ALTER TABLE public.reservation_restaurant_article OWNER TO postgres;

--
-- Name: reservation_restaurant_articl_id_reservation_restaurant_art_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.reservation_restaurant_article ALTER COLUMN id_reservation_restaurant_article ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.reservation_restaurant_articl_id_reservation_restaurant_art_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: reservation_restaurant_id_reservation_restaurant_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.reservation_restaurant ALTER COLUMN id_reservation_restaurant ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.reservation_restaurant_id_reservation_restaurant_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: reservation_spa; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.reservation_spa (
    id_reservation_spa integer NOT NULL,
    id_client integer NOT NULL,
    num_sejour integer NOT NULL,
    id_service integer NOT NULL,
    date_heure timestamp without time zone NOT NULL,
    nb_personnes smallint NOT NULL,
    statut character varying(15) DEFAULT 'demandee'::character varying NOT NULL,
    date_creation timestamp without time zone DEFAULT now() NOT NULL,
    date_modification timestamp without time zone DEFAULT now() NOT NULL,
    CONSTRAINT reservation_spa_nb_personnes_check CHECK (((nb_personnes >= 1) AND (nb_personnes <= 12))),
    CONSTRAINT reservation_spa_statut_check CHECK (((statut)::text = ANY ((ARRAY['demandee'::character varying, 'confirmee'::character varying, 'en_cours'::character varying, 'terminee'::character varying, 'annulee'::character varying])::text[])))
);


ALTER TABLE public.reservation_spa OWNER TO postgres;

--
-- Name: reservation_spa_id_reservation_spa_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.reservation_spa ALTER COLUMN id_reservation_spa ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.reservation_spa_id_reservation_spa_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: restaurant_parametre; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.restaurant_parametre (
    lieu character varying(20) NOT NULL,
    heure_ouverture time without time zone NOT NULL,
    heure_fermeture time without time zone NOT NULL,
    capacite integer NOT NULL,
    duree_minutes integer NOT NULL,
    actif boolean DEFAULT true NOT NULL,
    CONSTRAINT restaurant_parametre_capacite_check CHECK ((capacite > 0)),
    CONSTRAINT restaurant_parametre_duree_minutes_check CHECK ((duree_minutes > 0)),
    CONSTRAINT restaurant_parametre_lieu_check CHECK (((lieu)::text = ANY ((ARRAY['restaurant'::character varying, 'bar'::character varying, 'chambre'::character varying])::text[])))
);


ALTER TABLE public.restaurant_parametre OWNER TO postgres;

--
-- Name: role; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.role (
    id_role integer NOT NULL,
    code_role character varying(20) NOT NULL,
    libelle character varying(60) NOT NULL,
    departement character varying(40) NOT NULL
);


ALTER TABLE public.role OWNER TO postgres;

--
-- Name: role_id_role_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.role_id_role_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.role_id_role_seq OWNER TO postgres;

--
-- Name: role_id_role_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.role_id_role_seq OWNED BY public.role.id_role;


--
-- Name: role_permission; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.role_permission (
    id_role integer NOT NULL,
    code_permission character varying(40) NOT NULL,
    actif boolean DEFAULT true NOT NULL,
    CONSTRAINT role_permission_code_permission_check CHECK (((code_permission)::text = ANY (ARRAY[('users.manage'::character varying)::text, ('roles.view'::character varying)::text, ('logs.view'::character varying)::text, ('stats.global'::character varying)::text, ('finance.view'::character varying)::text, ('bookings.manage'::character varying)::text, ('bookings.view'::character varying)::text, ('frontdesk.manage'::character varying)::text, ('charges.add'::character varying)::text, ('rooms.status'::character varying)::text, ('laundry.manage'::character varying)::text, ('requests.manage'::character varying)::text, ('shifts.manage'::character varying)::text])))
);


ALTER TABLE public.role_permission OWNER TO postgres;

--
-- Name: saison; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.saison (
    id_saison integer NOT NULL,
    libelle character varying(60) NOT NULL,
    date_debut date NOT NULL,
    date_fin date NOT NULL,
    CONSTRAINT ck_saison_dates_strict CHECK ((date_fin > date_debut)),
    CONSTRAINT saison_check CHECK ((date_fin >= date_debut))
);


ALTER TABLE public.saison OWNER TO postgres;

--
-- Name: saison_id_saison_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.saison_id_saison_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.saison_id_saison_seq OWNER TO postgres;

--
-- Name: saison_id_saison_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.saison_id_saison_seq OWNED BY public.saison.id_saison;


--
-- Name: sejour; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.sejour (
    num_sejour integer NOT NULL,
    num_reservation integer NOT NULL,
    id_employe_arrivee integer NOT NULL,
    id_employe_depart integer,
    date_checkin timestamp without time zone DEFAULT now() NOT NULL,
    date_checkout timestamp without time zone,
    CONSTRAINT sejour_check CHECK (((date_checkout IS NULL) OR (date_checkout >= date_checkin))),
    CONSTRAINT sejour_check1 CHECK (((date_checkout IS NULL) = (id_employe_depart IS NULL)))
);


ALTER TABLE public.sejour OWNER TO postgres;

--
-- Name: sejour_num_sejour_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.sejour_num_sejour_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.sejour_num_sejour_seq OWNER TO postgres;

--
-- Name: sejour_num_sejour_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.sejour_num_sejour_seq OWNED BY public.sejour.num_sejour;


--
-- Name: service; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.service (
    id_service integer NOT NULL,
    id_hotel integer NOT NULL,
    libelle character varying(80) NOT NULL,
    type_service character varying(20) NOT NULL,
    prix_unitaire numeric(8,2) NOT NULL,
    disponible boolean DEFAULT true NOT NULL,
    image_url character varying(300),
    description text,
    CONSTRAINT service_prix_unitaire_check CHECK ((prix_unitaire >= (0)::numeric)),
    CONSTRAINT service_type_service_check CHECK (((type_service)::text = ANY (ARRAY[('restaurant'::character varying)::text, ('spa'::character varying)::text, ('blanchisserie'::character varying)::text, ('chambre'::character varying)::text, ('reception'::character varying)::text, ('autre'::character varying)::text])))
);


ALTER TABLE public.service OWNER TO postgres;

--
-- Name: service_id_service_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.service_id_service_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.service_id_service_seq OWNER TO postgres;

--
-- Name: service_id_service_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.service_id_service_seq OWNED BY public.service.id_service;


--
-- Name: spa_parametre; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.spa_parametre (
    id_service integer NOT NULL,
    duree_minutes smallint NOT NULL,
    heure_ouverture time without time zone NOT NULL,
    heure_fermeture time without time zone NOT NULL,
    capacite smallint NOT NULL,
    est_exemple boolean DEFAULT true NOT NULL,
    conditions character varying(600),
    description text,
    categorie character varying(60),
    CONSTRAINT spa_parametre_capacite_check CHECK ((capacite > 0)),
    CONSTRAINT spa_parametre_duree_minutes_check CHECK ((duree_minutes > 0)),
    CONSTRAINT spa_parametre_horaires_check CHECK ((heure_fermeture > heure_ouverture))
);


ALTER TABLE public.spa_parametre OWNER TO postgres;

--
-- Name: tarif_lavage; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.tarif_lavage (
    id_article integer NOT NULL,
    id_service integer NOT NULL,
    prix numeric(8,2) NOT NULL,
    express_supplement numeric(8,2) DEFAULT 0 NOT NULL,
    CONSTRAINT tarif_lavage_express_supplement_check CHECK ((express_supplement >= (0)::numeric)),
    CONSTRAINT tarif_lavage_prix_check CHECK ((prix >= (0)::numeric))
);


ALTER TABLE public.tarif_lavage OWNER TO postgres;

--
-- Name: tarifer; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.tarifer (
    id_categorie integer NOT NULL,
    id_saison integer NOT NULL,
    prix_nuit numeric(8,2) NOT NULL,
    CONSTRAINT tarifer_prix_nuit_check CHECK ((prix_nuit > (0)::numeric))
);


ALTER TABLE public.tarifer OWNER TO postgres;

--
-- Name: v_ca_service; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.v_ca_service AS
 SELECT s.id_service,
    s.libelle,
    s.type_service,
    COALESCE(sum(((c.quantite)::numeric * c.prix_applique)), (0)::numeric) AS chiffre_affaires
   FROM (public.service s
     LEFT JOIN public.consommer c ON (((c.id_service = s.id_service) AND ((c.statut)::text <> ALL (ARRAY[('annulee'::character varying)::text, ('refusee'::character varying)::text])) AND (((c.type_flux)::text = 'consommation'::text) OR (((c.type_flux)::text = 'demande_service'::text) AND ((c.statut)::text = ANY (ARRAY[('livree'::character varying)::text, ('realisee'::character varying)::text]))) OR (((c.type_flux)::text = 'blanchisserie'::text) AND ((c.statut)::text = 'livree'::text))))))
  GROUP BY s.id_service, s.libelle, s.type_service;


ALTER VIEW public.v_ca_service OWNER TO postgres;

--
-- Name: v_ca_par_service; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.v_ca_par_service AS
 SELECT id_service,
    libelle,
    type_service,
    chiffre_affaires
   FROM public.v_ca_service;


ALTER VIEW public.v_ca_par_service OWNER TO postgres;

--
-- Name: v_etat_chambres; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.v_etat_chambres AS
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
   FROM ((((public.chambre ch
     JOIN public.categorie_chambre c USING (id_categorie))
     LEFT JOIN public.reservation r ON (((r.num_chambre = ch.num_chambre) AND ((r.statut)::text = ANY (ARRAY[('confirmee'::character varying)::text, ('en_cours'::character varying)::text])) AND (CURRENT_DATE >= r.date_arrivee) AND (CURRENT_DATE < r.date_depart))))
     LEFT JOIN public.sejour s ON (((s.num_reservation = r.num_reservation) AND (s.date_checkout IS NULL))))
     LEFT JOIN public.client cl USING (id_client));


ALTER VIEW public.v_etat_chambres OWNER TO postgres;

--
-- Name: v_note_sejour; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.v_note_sejour AS
 SELECT s.num_sejour,
    r.num_reservation,
    cl.nom,
    cl.prenom,
    r.num_chambre,
    r.montant_prevu AS montant_nuitees,
    COALESCE(( SELECT sum(((c_1.quantite)::numeric * c_1.prix_applique)) AS sum
           FROM public.consommer c_1
          WHERE ((c_1.num_sejour = s.num_sejour) AND ((c_1.statut)::text <> ALL (ARRAY[('annulee'::character varying)::text, ('refusee'::character varying)::text])) AND (((c_1.type_flux)::text = 'consommation'::text) OR (((c_1.type_flux)::text = 'demande_service'::text) AND ((c_1.statut)::text = ANY (ARRAY[('livree'::character varying)::text, ('realisee'::character varying)::text]))) OR (((c_1.type_flux)::text = 'blanchisserie'::text) AND ((c_1.statut)::text = 'livree'::text))))), (0)::numeric) AS montant_services,
    ((h.taxe_sejour * ((r.nb_adultes + r.nb_enfants))::numeric) * ((r.date_depart - r.date_arrivee))::numeric) AS taxe_sejour,
    COALESCE(( SELECT sum(
                CASE
                    WHEN (((p.type_paiement)::text = 'remboursement'::text) AND ((p.statut_remboursement)::text = 'effectue'::text)) THEN (- p.montant)
                    WHEN ((p.type_paiement)::text = 'remboursement'::text) THEN (0)::numeric
                    ELSE p.montant
                END) AS sum
           FROM public.paiement p
          WHERE (p.num_reservation = r.num_reservation)), (0)::numeric) AS deja_paye,
    ((r.montant_prevu + COALESCE(( SELECT sum(((c_1.quantite)::numeric * c_1.prix_applique)) AS sum
           FROM public.consommer c_1
          WHERE ((c_1.num_sejour = s.num_sejour) AND ((c_1.statut)::text <> ALL (ARRAY[('annulee'::character varying)::text, ('refusee'::character varying)::text])) AND (((c_1.type_flux)::text = 'consommation'::text) OR (((c_1.type_flux)::text = 'demande_service'::text) AND ((c_1.statut)::text = ANY (ARRAY[('livree'::character varying)::text, ('realisee'::character varying)::text]))) OR (((c_1.type_flux)::text = 'blanchisserie'::text) AND ((c_1.statut)::text = 'livree'::text))))), (0)::numeric)) + ((h.taxe_sejour * ((r.nb_adultes + r.nb_enfants))::numeric) * ((r.date_depart - r.date_arrivee))::numeric)) AS total_ttc,
    GREATEST((0)::numeric, (((r.montant_prevu + COALESCE(( SELECT sum(((c_1.quantite)::numeric * c_1.prix_applique)) AS sum
           FROM public.consommer c_1
          WHERE ((c_1.num_sejour = s.num_sejour) AND ((c_1.statut)::text <> ALL (ARRAY[('annulee'::character varying)::text, ('refusee'::character varying)::text])) AND (((c_1.type_flux)::text = 'consommation'::text) OR (((c_1.type_flux)::text = 'demande_service'::text) AND ((c_1.statut)::text = ANY (ARRAY[('livree'::character varying)::text, ('realisee'::character varying)::text]))) OR (((c_1.type_flux)::text = 'blanchisserie'::text) AND ((c_1.statut)::text = 'livree'::text))))), (0)::numeric)) + ((h.taxe_sejour * ((r.nb_adultes + r.nb_enfants))::numeric) * ((r.date_depart - r.date_arrivee))::numeric)) - COALESCE(( SELECT sum(
                CASE
                    WHEN (((p.type_paiement)::text = 'remboursement'::text) AND ((p.statut_remboursement)::text = 'effectue'::text)) THEN (- p.montant)
                    WHEN ((p.type_paiement)::text = 'remboursement'::text) THEN (0)::numeric
                    ELSE p.montant
                END) AS sum
           FROM public.paiement p
          WHERE (p.num_reservation = r.num_reservation)), (0)::numeric))) AS reste_a_payer
   FROM ((((public.sejour s
     JOIN public.reservation r USING (num_reservation))
     JOIN public.client cl USING (id_client))
     JOIN public.categorie_chambre c USING (id_categorie))
     JOIN public.hotel h USING (id_hotel));


ALTER VIEW public.v_note_sejour OWNER TO postgres;

--
-- Name: v_facture_sejour; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.v_facture_sejour AS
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
   FROM public.v_note_sejour;


ALTER VIEW public.v_facture_sejour OWNER TO postgres;

--
-- Name: v_fidelite_client; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.v_fidelite_client AS
SELECT
    NULL::integer AS id_client,
    NULL::character varying(60) AS nom,
    NULL::character varying(60) AS prenom,
    NULL::bigint AS sejours_factures,
    NULL::numeric AS total_depense,
    NULL::numeric AS points,
    NULL::text AS niveau;


ALTER VIEW public.v_fidelite_client OWNER TO postgres;

--
-- Name: v_mouvements_jour; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.v_mouvements_jour AS
 SELECT 'arrivee'::character varying(12) AS type_mouvement,
    r.num_reservation,
    r.date_arrivee AS date_mouvement,
    r.num_chambre,
    c.libelle AS categorie,
    cl.id_client,
    cl.nom,
    cl.prenom
   FROM ((public.reservation r
     JOIN public.client cl USING (id_client))
     JOIN public.categorie_chambre c USING (id_categorie))
  WHERE ((r.date_arrivee = CURRENT_DATE) AND ((r.statut)::text = ANY (ARRAY[('confirmee'::character varying)::text, ('en_cours'::character varying)::text])))
UNION ALL
 SELECT 'depart'::character varying(12) AS type_mouvement,
    r.num_reservation,
    r.date_depart AS date_mouvement,
    r.num_chambre,
    c.libelle AS categorie,
    cl.id_client,
    cl.nom,
    cl.prenom
   FROM ((public.reservation r
     JOIN public.client cl USING (id_client))
     JOIN public.categorie_chambre c USING (id_categorie))
  WHERE ((r.date_depart = CURRENT_DATE) AND ((r.statut)::text = ANY (ARRAY[('confirmee'::character varying)::text, ('en_cours'::character varying)::text])));


ALTER VIEW public.v_mouvements_jour OWNER TO postgres;

--
-- Name: v_taux_occupation_mensuel; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.v_taux_occupation_mensuel AS
 WITH nuits AS (
         SELECT (date_trunc('month'::text, n.nuit))::date AS mois,
            (n.nuit)::date AS jour,
            GREATEST((0)::numeric, (public.f_prix_nuitees(r.id_categorie, (n.nuit)::date, ((n.nuit)::date + 1)) - (r.montant_remise / (NULLIF((r.date_depart - r.date_arrivee), 0))::numeric))) AS revenu_chambre
           FROM (public.reservation r
             CROSS JOIN LATERAL generate_series((r.date_arrivee)::timestamp without time zone, ((r.date_depart)::timestamp without time zone - '1 day'::interval), '1 day'::interval) n(nuit))
          WHERE ((r.statut)::text = ANY (ARRAY[('confirmee'::character varying)::text, ('en_cours'::character varying)::text, ('terminee'::character varying)::text]))
        ), mensuel AS (
         SELECT nuits.mois,
            count(*) AS nuitees_vendues,
            sum(nuits.revenu_chambre) AS revenu_chambre,
            (EXTRACT(day FROM (nuits.mois + '1 mon -1 days'::interval)))::integer AS jours_mois
           FROM nuits
          GROUP BY nuits.mois
        ), inventaire AS (
         SELECT count(*) AS chambres
           FROM public.chambre
          WHERE ((chambre.etat)::text <> 'hors_service'::text)
        )
 SELECT to_char((m.mois)::timestamp with time zone, 'YYYY-MM'::text) AS mois,
    m.nuitees_vendues,
    (i.chambres * m.jours_mois) AS nuitees_disponibles,
    round(((100.0 * (m.nuitees_vendues)::numeric) / (NULLIF((i.chambres * m.jours_mois), 0))::numeric), 2) AS taux_occupation,
    round((m.revenu_chambre / (NULLIF(m.nuitees_vendues, 0))::numeric), 2) AS adr,
    round((m.revenu_chambre / (NULLIF((i.chambres * m.jours_mois), 0))::numeric), 2) AS revpar
   FROM (mensuel m
     CROSS JOIN inventaire i);


ALTER VIEW public.v_taux_occupation_mensuel OWNER TO postgres;

--
-- Name: v_occupation_mensuelle; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.v_occupation_mensuelle AS
 SELECT mois,
    nuitees_vendues,
    nuitees_disponibles,
    taux_occupation,
    adr,
    revpar
   FROM public.v_taux_occupation_mensuel;


ALTER VIEW public.v_occupation_mensuelle OWNER TO postgres;

--
-- Name: v_remboursements_en_attente; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.v_remboursements_en_attente AS
 SELECT id_paiement,
    id_paiement_origine,
    num_reservation,
    montant,
    date_paiement,
    date_limite_remboursement,
    statut_remboursement,
    (date_limite_remboursement < now()) AS delai_depasse
   FROM public.paiement p
  WHERE (((type_paiement)::text = 'remboursement'::text) AND ((statut_remboursement)::text = 'a_traiter'::text));


ALTER VIEW public.v_remboursements_en_attente OWNER TO postgres;

--
-- Name: v_reste_a_payer; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.v_reste_a_payer AS
 SELECT num_sejour,
    num_reservation,
    montant_nuitees,
    montant_services,
    taxe_sejour,
    total_ttc,
    deja_paye,
    reste_a_payer
   FROM public.v_note_sejour;


ALTER VIEW public.v_reste_a_payer OWNER TO postgres;

--
-- Name: avis id_avis; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.avis ALTER COLUMN id_avis SET DEFAULT nextval('public.avis_id_avis_seq'::regclass);


--
-- Name: categorie_chambre id_categorie; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorie_chambre ALTER COLUMN id_categorie SET DEFAULT nextval('public.categorie_chambre_id_categorie_seq'::regclass);


--
-- Name: client id_client; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.client ALTER COLUMN id_client SET DEFAULT nextval('public.client_id_client_seq'::regclass);


--
-- Name: code_otp id_code; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.code_otp ALTER COLUMN id_code SET DEFAULT nextval('public.code_otp_id_code_seq'::regclass);


--
-- Name: compte id_compte; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.compte ALTER COLUMN id_compte SET DEFAULT nextval('public.compte_id_compte_seq'::regclass);


--
-- Name: employe id_employe; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.employe ALTER COLUMN id_employe SET DEFAULT nextval('public.employe_id_employe_seq'::regclass);


--
-- Name: equipement id_equipement; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.equipement ALTER COLUMN id_equipement SET DEFAULT nextval('public.equipement_id_equipement_seq'::regclass);


--
-- Name: facture num_facture; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.facture ALTER COLUMN num_facture SET DEFAULT nextval('public.facture_num_facture_seq'::regclass);


--
-- Name: forfait id_forfait; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.forfait ALTER COLUMN id_forfait SET DEFAULT nextval('public.forfait_id_forfait_seq'::regclass);


--
-- Name: hotel id_hotel; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hotel ALTER COLUMN id_hotel SET DEFAULT nextval('public.hotel_id_hotel_seq'::regclass);


--
-- Name: offre id_offre; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.offre ALTER COLUMN id_offre SET DEFAULT nextval('public.offre_id_offre_seq'::regclass);


--
-- Name: otp_request id_otp_request; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.otp_request ALTER COLUMN id_otp_request SET DEFAULT nextval('public.otp_request_id_otp_request_seq'::regclass);


--
-- Name: paiement id_paiement; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.paiement ALTER COLUMN id_paiement SET DEFAULT nextval('public.paiement_id_paiement_seq'::regclass);


--
-- Name: reclamation id_reclamation; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reclamation ALTER COLUMN id_reclamation SET DEFAULT nextval('public.reclamation_id_reclamation_seq'::regclass);


--
-- Name: reservation num_reservation; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservation ALTER COLUMN num_reservation SET DEFAULT nextval('public.reservation_num_reservation_seq'::regclass);


--
-- Name: role id_role; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.role ALTER COLUMN id_role SET DEFAULT nextval('public.role_id_role_seq'::regclass);


--
-- Name: saison id_saison; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.saison ALTER COLUMN id_saison SET DEFAULT nextval('public.saison_id_saison_seq'::regclass);


--
-- Name: sejour num_sejour; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sejour ALTER COLUMN num_sejour SET DEFAULT nextval('public.sejour_num_sejour_seq'::regclass);


--
-- Name: service id_service; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.service ALTER COLUMN id_service SET DEFAULT nextval('public.service_id_service_seq'::regclass);


--
-- Name: article_lavage article_lavage_code_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.article_lavage
    ADD CONSTRAINT article_lavage_code_key UNIQUE (code);


--
-- Name: article_lavage article_lavage_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.article_lavage
    ADD CONSTRAINT article_lavage_pkey PRIMARY KEY (id_article);


--
-- Name: avis avis_num_sejour_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.avis
    ADD CONSTRAINT avis_num_sejour_key UNIQUE (num_sejour);


--
-- Name: avis avis_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.avis
    ADD CONSTRAINT avis_pkey PRIMARY KEY (id_avis);


--
-- Name: carte_item carte_item_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.carte_item
    ADD CONSTRAINT carte_item_pkey PRIMARY KEY (id_item);


--
-- Name: carte_item carte_item_rubrique_libelle_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.carte_item
    ADD CONSTRAINT carte_item_rubrique_libelle_key UNIQUE (rubrique, libelle);


--
-- Name: categorie_chambre categorie_chambre_id_hotel_libelle_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorie_chambre
    ADD CONSTRAINT categorie_chambre_id_hotel_libelle_key UNIQUE (id_hotel, libelle);


--
-- Name: categorie_chambre categorie_chambre_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorie_chambre
    ADD CONSTRAINT categorie_chambre_pkey PRIMARY KEY (id_categorie);


--
-- Name: chambre chambre_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.chambre
    ADD CONSTRAINT chambre_pkey PRIMARY KEY (num_chambre);


--
-- Name: client client_email_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.client
    ADD CONSTRAINT client_email_key UNIQUE (email);


--
-- Name: client client_id_compte_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.client
    ADD CONSTRAINT client_id_compte_key UNIQUE (id_compte);


--
-- Name: client_option client_option_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.client_option
    ADD CONSTRAINT client_option_pkey PRIMARY KEY (id_client_option);


--
-- Name: client client_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.client
    ADD CONSTRAINT client_pkey PRIMARY KEY (id_client);


--
-- Name: code_otp code_otp_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.code_otp
    ADD CONSTRAINT code_otp_pkey PRIMARY KEY (id_code);


--
-- Name: comprendre comprendre_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comprendre
    ADD CONSTRAINT comprendre_pkey PRIMARY KEY (id_forfait, id_service);


--
-- Name: compte compte_email_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.compte
    ADD CONSTRAINT compte_email_key UNIQUE (email);


--
-- Name: compte compte_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.compte
    ADD CONSTRAINT compte_pkey PRIMARY KEY (id_compte);


--
-- Name: consommer consommer_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.consommer
    ADD CONSTRAINT consommer_pkey PRIMARY KEY (num_sejour, id_service, date_heure);


--
-- Name: demande_lavage demande_lavage_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.demande_lavage
    ADD CONSTRAINT demande_lavage_pkey PRIMARY KEY (id_commande);


--
-- Name: employe_compte employe_compte_id_compte_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.employe_compte
    ADD CONSTRAINT employe_compte_id_compte_key UNIQUE (id_compte);


--
-- Name: employe_compte employe_compte_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.employe_compte
    ADD CONSTRAINT employe_compte_pkey PRIMARY KEY (id_employe, id_compte);


--
-- Name: employe employe_id_compte_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.employe
    ADD CONSTRAINT employe_id_compte_key UNIQUE (id_compte);


--
-- Name: employe employe_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.employe
    ADD CONSTRAINT employe_pkey PRIMARY KEY (id_employe);


--
-- Name: equipement equipement_libelle_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.equipement
    ADD CONSTRAINT equipement_libelle_key UNIQUE (libelle);


--
-- Name: equipement equipement_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.equipement
    ADD CONSTRAINT equipement_pkey PRIMARY KEY (id_equipement);


--
-- Name: equiper equiper_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.equiper
    ADD CONSTRAINT equiper_pkey PRIMARY KEY (id_categorie, id_equipement);


--
-- Name: evenement evenement_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.evenement
    ADD CONSTRAINT evenement_pkey PRIMARY KEY (id_evenement);


--
-- Name: evenement evenement_titre_date_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.evenement
    ADD CONSTRAINT evenement_titre_date_key UNIQUE (titre, date_evenement);


--
-- Name: facture facture_num_sejour_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.facture
    ADD CONSTRAINT facture_num_sejour_key UNIQUE (num_sejour);


--
-- Name: facture facture_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.facture
    ADD CONSTRAINT facture_pkey PRIMARY KEY (num_facture);


--
-- Name: faq faq_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.faq
    ADD CONSTRAINT faq_pkey PRIMARY KEY (id_faq);


--
-- Name: faq faq_question_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.faq
    ADD CONSTRAINT faq_question_key UNIQUE (question);


--
-- Name: forfait forfait_libelle_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.forfait
    ADD CONSTRAINT forfait_libelle_key UNIQUE (libelle);


--
-- Name: forfait forfait_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.forfait
    ADD CONSTRAINT forfait_pkey PRIMARY KEY (id_forfait);


--
-- Name: fusion_archive_reservation_validation fusion_archive_reservation_va_source_database_source_reserv_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.fusion_archive_reservation_validation
    ADD CONSTRAINT fusion_archive_reservation_va_source_database_source_reserv_key UNIQUE (source_database, source_reservation_id);


--
-- Name: fusion_archive_reservation_validation fusion_archive_reservation_validation_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.fusion_archive_reservation_validation
    ADD CONSTRAINT fusion_archive_reservation_validation_pkey PRIMARY KEY (id_archive);


--
-- Name: hero_clip hero_clip_ordre_unique; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hero_clip
    ADD CONSTRAINT hero_clip_ordre_unique UNIQUE (ordre);


--
-- Name: hero_clip hero_clip_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hero_clip
    ADD CONSTRAINT hero_clip_pkey PRIMARY KEY (id_hero_clip);


--
-- Name: hotel hotel_email_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hotel
    ADD CONSTRAINT hotel_email_key UNIQUE (email);


--
-- Name: hotel hotel_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hotel
    ADD CONSTRAINT hotel_pkey PRIMARY KEY (id_hotel);


--
-- Name: images_used images_used_image_id_section_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.images_used
    ADD CONSTRAINT images_used_image_id_section_key UNIQUE (image_id, section);


--
-- Name: images_used images_used_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.images_used
    ADD CONSTRAINT images_used_pkey PRIMARY KEY (id);


--
-- Name: journal_audit journal_audit_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.journal_audit
    ADD CONSTRAINT journal_audit_pkey PRIMARY KEY (id_audit);


--
-- Name: notification_client notification_client_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.notification_client
    ADD CONSTRAINT notification_client_pkey PRIMARY KEY (id_notification);


--
-- Name: offre offre_code_offre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.offre
    ADD CONSTRAINT offre_code_offre_key UNIQUE (code_offre);


--
-- Name: offre offre_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.offre
    ADD CONSTRAINT offre_pkey PRIMARY KEY (id_offre);


--
-- Name: otp_request otp_request_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.otp_request
    ADD CONSTRAINT otp_request_pkey PRIMARY KEY (id_otp_request);


--
-- Name: paiement paiement_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.paiement
    ADD CONSTRAINT paiement_pkey PRIMARY KEY (id_paiement);


--
-- Name: planning_shift planning_shift_id_employe_jour_heure_debut_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.planning_shift
    ADD CONSTRAINT planning_shift_id_employe_jour_heure_debut_key UNIQUE (id_employe, jour, heure_debut);


--
-- Name: planning_shift planning_shift_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.planning_shift
    ADD CONSTRAINT planning_shift_pkey PRIMARY KEY (id_shift);


--
-- Name: reclamation reclamation_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reclamation
    ADD CONSTRAINT reclamation_pkey PRIMARY KEY (id_reclamation);


--
-- Name: reservation reservation_num_chambre_active_daterange_excl; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservation
    ADD CONSTRAINT reservation_num_chambre_active_daterange_excl EXCLUDE USING gist (num_chambre WITH =, daterange(date_arrivee, date_depart, '[)'::text) WITH &&) WHERE (((statut)::text = ANY (ARRAY[('en_attente'::character varying)::text, ('confirmee'::character varying)::text, ('en_cours'::character varying)::text])));


--
-- Name: reservation reservation_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservation
    ADD CONSTRAINT reservation_pkey PRIMARY KEY (num_reservation);


--
-- Name: reservation_restaurant_article reservation_restaurant_article_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservation_restaurant_article
    ADD CONSTRAINT reservation_restaurant_article_pkey PRIMARY KEY (id_reservation_restaurant_article);


--
-- Name: reservation_restaurant reservation_restaurant_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservation_restaurant
    ADD CONSTRAINT reservation_restaurant_pkey PRIMARY KEY (id_reservation_restaurant);


--
-- Name: reservation_spa reservation_spa_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservation_spa
    ADD CONSTRAINT reservation_spa_pkey PRIMARY KEY (id_reservation_spa);


--
-- Name: restaurant_parametre restaurant_parametre_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.restaurant_parametre
    ADD CONSTRAINT restaurant_parametre_pkey PRIMARY KEY (lieu);


--
-- Name: role role_code_role_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.role
    ADD CONSTRAINT role_code_role_key UNIQUE (code_role);


--
-- Name: role_permission role_permission_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.role_permission
    ADD CONSTRAINT role_permission_pkey PRIMARY KEY (id_role, code_permission);


--
-- Name: role role_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.role
    ADD CONSTRAINT role_pkey PRIMARY KEY (id_role);


--
-- Name: saison saison_daterange_excl; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.saison
    ADD CONSTRAINT saison_daterange_excl EXCLUDE USING gist (daterange(date_debut, date_fin, '[]'::text) WITH &&);


--
-- Name: saison saison_libelle_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.saison
    ADD CONSTRAINT saison_libelle_key UNIQUE (libelle);


--
-- Name: saison saison_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.saison
    ADD CONSTRAINT saison_pkey PRIMARY KEY (id_saison);


--
-- Name: sejour sejour_num_reservation_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sejour
    ADD CONSTRAINT sejour_num_reservation_key UNIQUE (num_reservation);


--
-- Name: sejour sejour_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sejour
    ADD CONSTRAINT sejour_pkey PRIMARY KEY (num_sejour);


--
-- Name: service service_libelle_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.service
    ADD CONSTRAINT service_libelle_key UNIQUE (libelle);


--
-- Name: service service_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.service
    ADD CONSTRAINT service_pkey PRIMARY KEY (id_service);


--
-- Name: spa_parametre spa_parametre_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.spa_parametre
    ADD CONSTRAINT spa_parametre_pkey PRIMARY KEY (id_service);


--
-- Name: tarif_lavage tarif_lavage_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.tarif_lavage
    ADD CONSTRAINT tarif_lavage_pkey PRIMARY KEY (id_article, id_service);


--
-- Name: tarifer tarifer_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.tarifer
    ADD CONSTRAINT tarifer_pkey PRIMARY KEY (id_categorie, id_saison);


--
-- Name: notification_client uq_notification_client_source; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.notification_client
    ADD CONSTRAINT uq_notification_client_source UNIQUE (id_client, source_type, source_id);


--
-- Name: employe_compte_un_compte_principal; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX employe_compte_un_compte_principal ON public.employe_compte USING btree (id_employe) WHERE principal;


--
-- Name: evenement_publie_date_idx; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX evenement_publie_date_idx ON public.evenement USING btree (date_evenement) WHERE publie;


--
-- Name: idx_client_option_client; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_client_option_client ON public.client_option USING btree (id_client, code_option);


--
-- Name: idx_demande_lavage_client; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_demande_lavage_client ON public.demande_lavage USING btree (id_client);


--
-- Name: idx_demande_lavage_sejour; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_demande_lavage_sejour ON public.demande_lavage USING btree (num_sejour);


--
-- Name: idx_hero_clip_actif; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_hero_clip_actif ON public.hero_clip USING btree (actif, ordre);


--
-- Name: idx_journal_audit_compte; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_journal_audit_compte ON public.journal_audit USING btree (id_compte, date_action DESC);


--
-- Name: idx_journal_audit_date; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_journal_audit_date ON public.journal_audit USING btree (date_action DESC);


--
-- Name: idx_journal_audit_entite; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_journal_audit_entite ON public.journal_audit USING btree (entite, id_entite, date_action DESC);


--
-- Name: idx_notification_client_recent; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_notification_client_recent ON public.notification_client USING btree (id_client, date_creation DESC);


--
-- Name: idx_notification_client_unread; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_notification_client_unread ON public.notification_client USING btree (id_client, date_lecture) WHERE (date_lecture IS NULL);


--
-- Name: idx_otp_request_email_usage_time; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_otp_request_email_usage_time ON public.otp_request USING btree (email, usage_code, requested_at);


--
-- Name: idx_otp_request_recent; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_otp_request_recent ON public.otp_request USING btree (email, usage_code, requested_at DESC);


--
-- Name: idx_planning_shift_jour; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_planning_shift_jour ON public.planning_shift USING btree (jour, heure_debut, id_employe);


--
-- Name: idx_planning_shift_remplacant; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_planning_shift_remplacant ON public.planning_shift USING btree (id_employe_remplacant, jour, heure_debut) WHERE (id_employe_remplacant IS NOT NULL);


--
-- Name: idx_reservation_category_period; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_reservation_category_period ON public.reservation USING btree (id_categorie, date_arrivee, date_depart) WHERE ((statut)::text = ANY (ARRAY[('en_attente'::character varying)::text, ('confirmee'::character varying)::text, ('en_cours'::character varying)::text]));


--
-- Name: idx_reservation_client; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_reservation_client ON public.reservation USING btree (id_client);


--
-- Name: idx_reservation_dates; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_reservation_dates ON public.reservation USING btree (date_arrivee, date_depart);


--
-- Name: idx_reservation_restaurant_client_date; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_reservation_restaurant_client_date ON public.reservation_restaurant USING btree (id_client, date_reservation);


--
-- Name: idx_reservation_restaurant_lieu_date; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_reservation_restaurant_lieu_date ON public.reservation_restaurant USING btree (lieu, date_reservation, heure_reservation);


--
-- Name: idx_reservation_spa_client; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_reservation_spa_client ON public.reservation_spa USING btree (id_client, date_heure);


--
-- Name: idx_reservation_spa_service_date; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_reservation_spa_service_date ON public.reservation_spa USING btree (id_service, date_heure);


--
-- Name: uq_client_option_favori; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_client_option_favori ON public.client_option USING btree (id_client, id_categorie) WHERE (((code_option)::text = 'favori'::text) AND actif);


--
-- Name: uq_client_option_preference; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_client_option_preference ON public.client_option USING btree (id_client, code_option) WHERE (((code_option)::text <> 'favori'::text) AND actif);


--
-- Name: uq_paiement_acompte_reservation; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_paiement_acompte_reservation ON public.paiement USING btree (num_reservation) WHERE ((type_paiement)::text = 'acompte'::text);


--
-- Name: uq_paiement_reference_transaction; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_paiement_reference_transaction ON public.paiement USING btree (reference_transaction) WHERE (reference_transaction IS NOT NULL);


--
-- Name: v_fidelite_client _RETURN; Type: RULE; Schema: public; Owner: postgres
--

CREATE OR REPLACE VIEW public.v_fidelite_client AS
 SELECT cl.id_client,
    cl.nom,
    cl.prenom,
    count(f.num_facture) AS sejours_factures,
    COALESCE(sum((f.total_ttc - COALESCE(remb.montant_rembourse, (0)::numeric))), (0)::numeric) AS total_depense,
    COALESCE(round(sum(((f.total_ttc - COALESCE(remb.montant_rembourse, (0)::numeric)) * h.points_par_euro))), (0)::numeric) AS points,
        CASE
            WHEN (COALESCE(sum(((f.total_ttc - COALESCE(remb.montant_rembourse, (0)::numeric)) * h.points_par_euro)), (0)::numeric) >= (h.seuil_fidelite_or)::numeric) THEN 'Or'::text
            WHEN (COALESCE(sum(((f.total_ttc - COALESCE(remb.montant_rembourse, (0)::numeric)) * h.points_par_euro)), (0)::numeric) >= (h.seuil_fidelite_argent)::numeric) THEN 'Argent'::text
            ELSE 'Classique'::text
        END AS niveau
   FROM (((((public.client cl
     JOIN public.hotel h ON (true))
     LEFT JOIN public.reservation r ON ((r.id_client = cl.id_client)))
     LEFT JOIN public.sejour s ON ((s.num_reservation = r.num_reservation)))
     LEFT JOIN public.facture f ON ((f.num_sejour = s.num_sejour)))
     LEFT JOIN LATERAL ( SELECT sum(p.montant) AS montant_rembourse
           FROM public.paiement p
          WHERE ((p.num_reservation = r.num_reservation) AND ((p.type_paiement)::text = 'remboursement'::text) AND ((p.statut_remboursement)::text = 'effectue'::text))) remb ON (true))
  GROUP BY cl.id_client, h.points_par_euro, h.seuil_fidelite_argent, h.seuil_fidelite_or;


--
-- Name: chambre t_audit_chambre; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_audit_chambre AFTER UPDATE OF etat ON public.chambre FOR EACH ROW EXECUTE FUNCTION public.aurel_journaliser_action();


--
-- Name: client_option t_audit_client_option; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_audit_client_option AFTER INSERT OR UPDATE ON public.client_option FOR EACH ROW EXECUTE FUNCTION public.aurel_journaliser_action();


--
-- Name: client t_audit_client_statut; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_audit_client_statut AFTER UPDATE OF statut_compte ON public.client FOR EACH ROW EXECUTE FUNCTION public.aurel_journaliser_action();


--
-- Name: consommer t_audit_consommer; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_audit_consommer AFTER INSERT OR UPDATE ON public.consommer FOR EACH ROW EXECUTE FUNCTION public.aurel_journaliser_action();


--
-- Name: paiement t_audit_paiement; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_audit_paiement AFTER INSERT OR UPDATE ON public.paiement FOR EACH ROW EXECUTE FUNCTION public.aurel_journaliser_action();


--
-- Name: planning_shift t_audit_planning_shift; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_audit_planning_shift AFTER INSERT OR UPDATE ON public.planning_shift FOR EACH ROW EXECUTE FUNCTION public.aurel_journaliser_action();


--
-- Name: reclamation t_audit_reclamation; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_audit_reclamation AFTER INSERT OR UPDATE ON public.reclamation FOR EACH ROW EXECUTE FUNCTION public.aurel_journaliser_action();


--
-- Name: reservation t_audit_reservation; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_audit_reservation AFTER INSERT OR UPDATE ON public.reservation FOR EACH ROW EXECUTE FUNCTION public.aurel_journaliser_action();


--
-- Name: role_permission t_audit_role_permission; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_audit_role_permission AFTER INSERT OR UPDATE ON public.role_permission FOR EACH ROW EXECUTE FUNCTION public.aurel_journaliser_action();


--
-- Name: tarifer t_audit_tarifer; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_audit_tarifer AFTER INSERT OR UPDATE ON public.tarifer FOR EACH ROW EXECUTE FUNCTION public.aurel_journaliser_action();


--
-- Name: paiement t_confirmer_apres_acompte; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_confirmer_apres_acompte AFTER INSERT ON public.paiement FOR EACH ROW EXECUTE FUNCTION public.aurel_confirmer_apres_acompte();


--
-- Name: consommer t_consommation; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_consommation BEFORE INSERT ON public.consommer FOR EACH ROW EXECUTE FUNCTION public.trg_consommation();


--
-- Name: reservation t_remboursement_annulation_client; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_remboursement_annulation_client AFTER UPDATE OF statut ON public.reservation FOR EACH ROW EXECUTE FUNCTION public.aurel_creer_remboursement_annulation_client();


--
-- Name: reservation t_remboursement_annulation_hotel; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_remboursement_annulation_hotel AFTER UPDATE OF statut ON public.reservation FOR EACH ROW EXECUTE FUNCTION public.aurel_creer_remboursement_annulation_hotel();


--
-- Name: reservation t_reservation; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_reservation BEFORE INSERT OR UPDATE ON public.reservation FOR EACH ROW EXECUTE FUNCTION public.trg_controle_reservation();


--
-- Name: sejour t_sejour; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_sejour AFTER INSERT OR UPDATE OF date_checkout ON public.sejour FOR EACH ROW EXECUTE FUNCTION public.trg_sejour();


--
-- Name: paiement t_valider_paiement; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_valider_paiement BEFORE INSERT OR UPDATE ON public.paiement FOR EACH ROW EXECUTE FUNCTION public.aurel_valider_paiement();


--
-- Name: reservation t_verifier_annulation_reservation; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_verifier_annulation_reservation BEFORE INSERT OR UPDATE ON public.reservation FOR EACH ROW EXECUTE FUNCTION public.aurel_verifier_annulation_reservation();


--
-- Name: tarifer t_verifier_chevauchement_tarif; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_verifier_chevauchement_tarif BEFORE INSERT OR UPDATE ON public.tarifer FOR EACH ROW EXECUTE FUNCTION public.aurel_verifier_chevauchement_tarif();


--
-- Name: chambre t_verifier_etat_chambre; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_verifier_etat_chambre BEFORE UPDATE OF etat ON public.chambre FOR EACH ROW EXECUTE FUNCTION public.aurel_verifier_etat_chambre();


--
-- Name: planning_shift t_verifier_planning_shift; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_verifier_planning_shift BEFORE INSERT OR UPDATE ON public.planning_shift FOR EACH ROW EXECUTE FUNCTION public.aurel_verifier_planning_shift();


--
-- Name: sejour t_verifier_solde_checkout; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_verifier_solde_checkout BEFORE UPDATE OF date_checkout ON public.sejour FOR EACH ROW EXECUTE FUNCTION public.aurel_verifier_solde_checkout();


--
-- Name: consommer t_verifier_transition_consommation; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_verifier_transition_consommation BEFORE UPDATE ON public.consommer FOR EACH ROW EXECUTE FUNCTION public.aurel_verifier_transition_consommation();


--
-- Name: reservation t_verifier_transition_reservation; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER t_verifier_transition_reservation BEFORE INSERT OR UPDATE OF statut ON public.reservation FOR EACH ROW EXECUTE FUNCTION public.aurel_verifier_transition_reservation();


--
-- Name: avis avis_num_sejour_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.avis
    ADD CONSTRAINT avis_num_sejour_fkey FOREIGN KEY (num_sejour) REFERENCES public.sejour(num_sejour);


--
-- Name: categorie_chambre categorie_chambre_id_hotel_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorie_chambre
    ADD CONSTRAINT categorie_chambre_id_hotel_fkey FOREIGN KEY (id_hotel) REFERENCES public.hotel(id_hotel);


--
-- Name: chambre chambre_id_categorie_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.chambre
    ADD CONSTRAINT chambre_id_categorie_fkey FOREIGN KEY (id_categorie) REFERENCES public.categorie_chambre(id_categorie);


--
-- Name: client client_id_compte_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.client
    ADD CONSTRAINT client_id_compte_fkey FOREIGN KEY (id_compte) REFERENCES public.compte(id_compte);


--
-- Name: client_option client_option_id_categorie_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.client_option
    ADD CONSTRAINT client_option_id_categorie_fkey FOREIGN KEY (id_categorie) REFERENCES public.categorie_chambre(id_categorie) ON DELETE RESTRICT;


--
-- Name: client_option client_option_id_client_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.client_option
    ADD CONSTRAINT client_option_id_client_fkey FOREIGN KEY (id_client) REFERENCES public.client(id_client) ON DELETE RESTRICT;


--
-- Name: code_otp code_otp_id_compte_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.code_otp
    ADD CONSTRAINT code_otp_id_compte_fkey FOREIGN KEY (id_compte) REFERENCES public.compte(id_compte) ON DELETE CASCADE;


--
-- Name: comprendre comprendre_id_forfait_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comprendre
    ADD CONSTRAINT comprendre_id_forfait_fkey FOREIGN KEY (id_forfait) REFERENCES public.forfait(id_forfait) ON DELETE CASCADE;


--
-- Name: comprendre comprendre_id_service_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comprendre
    ADD CONSTRAINT comprendre_id_service_fkey FOREIGN KEY (id_service) REFERENCES public.service(id_service);


--
-- Name: consommer consommer_id_article_lavage_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.consommer
    ADD CONSTRAINT consommer_id_article_lavage_fkey FOREIGN KEY (id_article_lavage) REFERENCES public.article_lavage(id_article);


--
-- Name: consommer consommer_id_commande_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.consommer
    ADD CONSTRAINT consommer_id_commande_fkey FOREIGN KEY (id_commande) REFERENCES public.demande_lavage(id_commande);


--
-- Name: consommer consommer_id_service_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.consommer
    ADD CONSTRAINT consommer_id_service_fkey FOREIGN KEY (id_service) REFERENCES public.service(id_service);


--
-- Name: consommer consommer_num_sejour_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.consommer
    ADD CONSTRAINT consommer_num_sejour_fkey FOREIGN KEY (num_sejour) REFERENCES public.sejour(num_sejour);


--
-- Name: demande_lavage demande_lavage_id_client_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.demande_lavage
    ADD CONSTRAINT demande_lavage_id_client_fkey FOREIGN KEY (id_client) REFERENCES public.client(id_client);


--
-- Name: demande_lavage demande_lavage_num_sejour_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.demande_lavage
    ADD CONSTRAINT demande_lavage_num_sejour_fkey FOREIGN KEY (num_sejour) REFERENCES public.sejour(num_sejour);


--
-- Name: employe_compte employe_compte_id_compte_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.employe_compte
    ADD CONSTRAINT employe_compte_id_compte_fkey FOREIGN KEY (id_compte) REFERENCES public.compte(id_compte) ON DELETE CASCADE;


--
-- Name: employe_compte employe_compte_id_employe_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.employe_compte
    ADD CONSTRAINT employe_compte_id_employe_fkey FOREIGN KEY (id_employe) REFERENCES public.employe(id_employe) ON DELETE CASCADE;


--
-- Name: employe employe_id_compte_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.employe
    ADD CONSTRAINT employe_id_compte_fkey FOREIGN KEY (id_compte) REFERENCES public.compte(id_compte);


--
-- Name: employe employe_id_hotel_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.employe
    ADD CONSTRAINT employe_id_hotel_fkey FOREIGN KEY (id_hotel) REFERENCES public.hotel(id_hotel);


--
-- Name: employe employe_id_role_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.employe
    ADD CONSTRAINT employe_id_role_fkey FOREIGN KEY (id_role) REFERENCES public.role(id_role);


--
-- Name: equiper equiper_id_categorie_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.equiper
    ADD CONSTRAINT equiper_id_categorie_fkey FOREIGN KEY (id_categorie) REFERENCES public.categorie_chambre(id_categorie) ON DELETE CASCADE;


--
-- Name: equiper equiper_id_equipement_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.equiper
    ADD CONSTRAINT equiper_id_equipement_fkey FOREIGN KEY (id_equipement) REFERENCES public.equipement(id_equipement);


--
-- Name: evenement evenement_id_hotel_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.evenement
    ADD CONSTRAINT evenement_id_hotel_fkey FOREIGN KEY (id_hotel) REFERENCES public.hotel(id_hotel);


--
-- Name: facture facture_num_sejour_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.facture
    ADD CONSTRAINT facture_num_sejour_fkey FOREIGN KEY (num_sejour) REFERENCES public.sejour(num_sejour);


--
-- Name: paiement fk_paiement_origine; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.paiement
    ADD CONSTRAINT fk_paiement_origine FOREIGN KEY (id_paiement_origine) REFERENCES public.paiement(id_paiement) ON DELETE RESTRICT;


--
-- Name: reservation fk_reservation_offre; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservation
    ADD CONSTRAINT fk_reservation_offre FOREIGN KEY (id_offre) REFERENCES public.offre(id_offre) ON DELETE RESTRICT;


--
-- Name: forfait forfait_id_hotel_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.forfait
    ADD CONSTRAINT forfait_id_hotel_fkey FOREIGN KEY (id_hotel) REFERENCES public.hotel(id_hotel);


--
-- Name: fusion_archive_reservation_validation fusion_archive_reservation_validatio_target_reservation_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.fusion_archive_reservation_validation
    ADD CONSTRAINT fusion_archive_reservation_validatio_target_reservation_id_fkey FOREIGN KEY (target_reservation_id) REFERENCES public.reservation(num_reservation);


--
-- Name: journal_audit journal_audit_id_compte_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.journal_audit
    ADD CONSTRAINT journal_audit_id_compte_fkey FOREIGN KEY (id_compte) REFERENCES public.compte(id_compte) ON DELETE RESTRICT;


--
-- Name: notification_client notification_client_id_client_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.notification_client
    ADD CONSTRAINT notification_client_id_client_fkey FOREIGN KEY (id_client) REFERENCES public.client(id_client) ON DELETE RESTRICT;


--
-- Name: offre offre_id_hotel_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.offre
    ADD CONSTRAINT offre_id_hotel_fkey FOREIGN KEY (id_hotel) REFERENCES public.hotel(id_hotel);


--
-- Name: paiement paiement_id_employe_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.paiement
    ADD CONSTRAINT paiement_id_employe_fkey FOREIGN KEY (id_employe) REFERENCES public.employe(id_employe);


--
-- Name: paiement paiement_num_reservation_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.paiement
    ADD CONSTRAINT paiement_num_reservation_fkey FOREIGN KEY (num_reservation) REFERENCES public.reservation(num_reservation);


--
-- Name: planning_shift planning_shift_id_employe_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.planning_shift
    ADD CONSTRAINT planning_shift_id_employe_fkey FOREIGN KEY (id_employe) REFERENCES public.employe(id_employe) ON DELETE RESTRICT;


--
-- Name: planning_shift planning_shift_id_employe_remplacant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.planning_shift
    ADD CONSTRAINT planning_shift_id_employe_remplacant_fkey FOREIGN KEY (id_employe_remplacant) REFERENCES public.employe(id_employe) ON DELETE RESTRICT;


--
-- Name: reclamation reclamation_id_client_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reclamation
    ADD CONSTRAINT reclamation_id_client_fkey FOREIGN KEY (id_client) REFERENCES public.client(id_client);


--
-- Name: reclamation reclamation_id_employe_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reclamation
    ADD CONSTRAINT reclamation_id_employe_fkey FOREIGN KEY (id_employe) REFERENCES public.employe(id_employe);


--
-- Name: reservation reservation_id_categorie_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservation
    ADD CONSTRAINT reservation_id_categorie_fkey FOREIGN KEY (id_categorie) REFERENCES public.categorie_chambre(id_categorie);


--
-- Name: reservation reservation_id_client_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservation
    ADD CONSTRAINT reservation_id_client_fkey FOREIGN KEY (id_client) REFERENCES public.client(id_client);


--
-- Name: reservation reservation_id_employe_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservation
    ADD CONSTRAINT reservation_id_employe_fkey FOREIGN KEY (id_employe) REFERENCES public.employe(id_employe);


--
-- Name: reservation reservation_id_forfait_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservation
    ADD CONSTRAINT reservation_id_forfait_fkey FOREIGN KEY (id_forfait) REFERENCES public.forfait(id_forfait);


--
-- Name: reservation reservation_num_chambre_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservation
    ADD CONSTRAINT reservation_num_chambre_fkey FOREIGN KEY (num_chambre) REFERENCES public.chambre(num_chambre);


--
-- Name: reservation_restaurant_article reservation_restaurant_article_id_carte_item_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservation_restaurant_article
    ADD CONSTRAINT reservation_restaurant_article_id_carte_item_fkey FOREIGN KEY (id_carte_item) REFERENCES public.carte_item(id_item);


--
-- Name: reservation_restaurant_article reservation_restaurant_article_id_reservation_restaurant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservation_restaurant_article
    ADD CONSTRAINT reservation_restaurant_article_id_reservation_restaurant_fkey FOREIGN KEY (id_reservation_restaurant) REFERENCES public.reservation_restaurant(id_reservation_restaurant);


--
-- Name: reservation_restaurant reservation_restaurant_id_client_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservation_restaurant
    ADD CONSTRAINT reservation_restaurant_id_client_fkey FOREIGN KEY (id_client) REFERENCES public.client(id_client);


--
-- Name: reservation_restaurant reservation_restaurant_num_sejour_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservation_restaurant
    ADD CONSTRAINT reservation_restaurant_num_sejour_fkey FOREIGN KEY (num_sejour) REFERENCES public.sejour(num_sejour);


--
-- Name: reservation_spa reservation_spa_id_client_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservation_spa
    ADD CONSTRAINT reservation_spa_id_client_fkey FOREIGN KEY (id_client) REFERENCES public.client(id_client);


--
-- Name: reservation_spa reservation_spa_id_service_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservation_spa
    ADD CONSTRAINT reservation_spa_id_service_fkey FOREIGN KEY (id_service) REFERENCES public.service(id_service);


--
-- Name: reservation_spa reservation_spa_num_sejour_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservation_spa
    ADD CONSTRAINT reservation_spa_num_sejour_fkey FOREIGN KEY (num_sejour) REFERENCES public.sejour(num_sejour);


--
-- Name: role_permission role_permission_id_role_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.role_permission
    ADD CONSTRAINT role_permission_id_role_fkey FOREIGN KEY (id_role) REFERENCES public.role(id_role) ON DELETE RESTRICT;


--
-- Name: sejour sejour_id_employe_arrivee_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sejour
    ADD CONSTRAINT sejour_id_employe_arrivee_fkey FOREIGN KEY (id_employe_arrivee) REFERENCES public.employe(id_employe);


--
-- Name: sejour sejour_id_employe_depart_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sejour
    ADD CONSTRAINT sejour_id_employe_depart_fkey FOREIGN KEY (id_employe_depart) REFERENCES public.employe(id_employe);


--
-- Name: sejour sejour_num_reservation_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sejour
    ADD CONSTRAINT sejour_num_reservation_fkey FOREIGN KEY (num_reservation) REFERENCES public.reservation(num_reservation);


--
-- Name: service service_id_hotel_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.service
    ADD CONSTRAINT service_id_hotel_fkey FOREIGN KEY (id_hotel) REFERENCES public.hotel(id_hotel);


--
-- Name: spa_parametre spa_parametre_id_service_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.spa_parametre
    ADD CONSTRAINT spa_parametre_id_service_fkey FOREIGN KEY (id_service) REFERENCES public.service(id_service);


--
-- Name: tarif_lavage tarif_lavage_id_article_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.tarif_lavage
    ADD CONSTRAINT tarif_lavage_id_article_fkey FOREIGN KEY (id_article) REFERENCES public.article_lavage(id_article);


--
-- Name: tarif_lavage tarif_lavage_id_service_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.tarif_lavage
    ADD CONSTRAINT tarif_lavage_id_service_fkey FOREIGN KEY (id_service) REFERENCES public.service(id_service);


--
-- Name: tarifer tarifer_id_categorie_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.tarifer
    ADD CONSTRAINT tarifer_id_categorie_fkey FOREIGN KEY (id_categorie) REFERENCES public.categorie_chambre(id_categorie);


--
-- Name: tarifer tarifer_id_saison_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.tarifer
    ADD CONSTRAINT tarifer_id_saison_fkey FOREIGN KEY (id_saison) REFERENCES public.saison(id_saison);


--
-- PostgreSQL database dump complete
--

\unrestrict dKYo3vsVI0B3kM9qnDi9nfVwhv5ssn4X6sv7eggGeleh1zuy6iShSpIM6WcoZ2h

