-- MAISON AUREL - compléments idempotents pour PostgreSQL

SET search_path = public, pg_catalog;

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'categorie_chambre_capacite_check'
      AND conrelid = 'categorie_chambre'::regclass
  ) THEN
    ALTER TABLE categorie_chambre DROP CONSTRAINT categorie_chambre_capacite_check;
  END IF;
  ALTER TABLE categorie_chambre
    ADD CONSTRAINT categorie_chambre_capacite_check
    CHECK (capacite BETWEEN 1 AND 8);
END $$;

CREATE OR REPLACE FUNCTION aurel_verifier_chevauchement_tarif()
RETURNS trigger LANGUAGE plpgsql AS $$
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

DROP TRIGGER IF EXISTS t_verifier_chevauchement_tarif ON tarifer;
CREATE TRIGGER t_verifier_chevauchement_tarif
BEFORE INSERT OR UPDATE ON tarifer
FOR EACH ROW EXECUTE FUNCTION aurel_verifier_chevauchement_tarif();

CREATE OR REPLACE FUNCTION aurel_verifier_transition_reservation()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'UPDATE' AND NEW.statut IS DISTINCT FROM OLD.statut THEN
    IF OLD.statut = 'en_attente'
       AND NEW.statut NOT IN ('confirmee', 'annulee') THEN
      RAISE EXCEPTION 'Transition invalide: en_attente ne peut devenir que confirmee ou annulee';
    END IF;
    IF OLD.statut = 'confirmee'
       AND NEW.statut NOT IN ('en_cours', 'terminee', 'annulee') THEN
      RAISE EXCEPTION 'Transition invalide: confirmee ne peut devenir que en_cours, terminee ou annulee';
    END IF;
    IF OLD.statut IN ('terminee', 'annulee') THEN
      RAISE EXCEPTION 'Une reservation terminee ou annulee ne peut plus changer de statut';
    END IF;
  END IF;
  IF TG_OP = 'INSERT' AND NEW.statut IS DISTINCT FROM 'en_attente' THEN
    RAISE EXCEPTION 'Une nouvelle reservation doit etre en attente';
  END IF;
  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS t_verifier_transition_reservation ON reservation;
CREATE TRIGGER t_verifier_transition_reservation
BEFORE INSERT OR UPDATE OF statut ON reservation
FOR EACH ROW EXECUTE FUNCTION aurel_verifier_transition_reservation();

-- Paramètres complémentaires exigés par le cahier des charges.
ALTER TABLE hotel
  ADD COLUMN IF NOT EXISTS delai_annulation_heures integer NOT NULL DEFAULT 48,
  ADD COLUMN IF NOT EXISTS taux_tva numeric(4,2) NOT NULL DEFAULT 10;

-- Vues de compatibilité demandées par le cahier des charges.
CREATE OR REPLACE VIEW public.v_reste_a_payer AS
SELECT num_sejour, num_reservation, montant_nuitees, montant_services,
       taxe_sejour, total_ttc, deja_paye, reste_a_payer
FROM public.v_note_sejour;

CREATE OR REPLACE VIEW public.v_ca_par_service AS
SELECT id_service, libelle, type_service, chiffre_affaires
FROM public.v_ca_service;

-- Noms historiques exigés par le cahier des charges.
CREATE OR REPLACE VIEW public.v_facture_sejour AS
SELECT * FROM public.v_note_sejour;

CREATE OR REPLACE VIEW public.v_occupation_mensuelle AS
SELECT * FROM public.v_taux_occupation_mensuel;

CREATE OR REPLACE FUNCTION public.aurel_creer_remboursement_annulation_client()
RETURNS trigger LANGUAGE plpgsql AS $$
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

DROP TRIGGER IF EXISTS t_remboursement_annulation_client ON reservation;
CREATE TRIGGER t_remboursement_annulation_client
AFTER UPDATE OF statut ON reservation
FOR EACH ROW EXECUTE FUNCTION public.aurel_creer_remboursement_annulation_client();
