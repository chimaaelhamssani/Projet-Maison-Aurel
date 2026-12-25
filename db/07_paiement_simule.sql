BEGIN;

ALTER TABLE public.paiement
  ALTER COLUMN mode_paiement TYPE character varying(20);

ALTER TABLE public.paiement
  ADD COLUMN IF NOT EXISTS statut_transaction character varying(24),
  ADD COLUMN IF NOT EXISTS reference_transaction character varying(64),
  ADD COLUMN IF NOT EXISTS marque_carte character varying(24),
  ADD COLUMN IF NOT EXISTS quatre_derniers character varying(4);

ALTER TABLE public.paiement
  DROP CONSTRAINT IF EXISTS paiement_mode_paiement_check;

ALTER TABLE public.paiement
  ADD CONSTRAINT paiement_mode_paiement_check
  CHECK (mode_paiement IN ('carte', 'carte_simulee', 'especes', 'virement'));

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'ck_paiement_transaction_simulee'
      AND conrelid = 'public.paiement'::regclass
  ) THEN
    ALTER TABLE public.paiement
      ADD CONSTRAINT ck_paiement_transaction_simulee
      CHECK (
        (
          mode_paiement = 'carte_simulee'
          AND statut_transaction = 'simulee_reussie'
          AND reference_transaction IS NOT NULL
          AND btrim(reference_transaction) <> ''
          AND marque_carte IS NOT NULL
          AND btrim(marque_carte) <> ''
          AND quatre_derniers IS NOT NULL
          AND quatre_derniers ~ '^[0-9]{4}$'
        )
        OR
        (
          mode_paiement <> 'carte_simulee'
          AND statut_transaction IS NULL
          AND reference_transaction IS NULL
          AND marque_carte IS NULL
          AND quatre_derniers IS NULL
        )
      );
  END IF;
END $$;

CREATE UNIQUE INDEX IF NOT EXISTS uq_paiement_reference_transaction
  ON public.paiement(reference_transaction)
  WHERE reference_transaction IS NOT NULL;

CREATE OR REPLACE FUNCTION public.aurel_valider_paiement() RETURNS trigger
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

COMMIT;
