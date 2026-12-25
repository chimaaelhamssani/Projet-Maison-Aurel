BEGIN;

ALTER TABLE public.client
  ADD COLUMN IF NOT EXISTS type_client VARCHAR(20) NOT NULL DEFAULT 'STANDARD';

CREATE OR REPLACE FUNCTION public.f_service_facturable(
  p_type_flux VARCHAR,
  p_statut VARCHAR
) RETURNS BOOLEAN
LANGUAGE sql
IMMUTABLE
PARALLEL SAFE
AS $$
  SELECT CASE p_type_flux
    WHEN 'consommation' THEN p_statut = 'livree'
    WHEN 'demande_service' THEN p_statut IN ('livree', 'realisee')
    WHEN 'blanchisserie' THEN p_statut = 'livree'
    ELSE FALSE
  END
$$;

CREATE OR REPLACE VIEW public.v_note_sejour AS
SELECT s.num_sejour,
       r.num_reservation,
       cl.nom,
       cl.prenom,
       r.num_chambre,
       r.montant_prevu AS montant_nuitees,
       service_total.montant_services,
       h.taxe_sejour * (r.nb_adultes + r.nb_enfants)::numeric
         * (r.date_depart - r.date_arrivee)::numeric AS taxe_sejour,
       paiement_total.deja_paye,
       r.montant_prevu + service_total.montant_services
         + h.taxe_sejour * (r.nb_adultes + r.nb_enfants)::numeric
           * (r.date_depart - r.date_arrivee)::numeric AS total_ttc,
       GREATEST(
         0::numeric,
         r.montant_prevu + service_total.montant_services
           + h.taxe_sejour * (r.nb_adultes + r.nb_enfants)::numeric
             * (r.date_depart - r.date_arrivee)::numeric
           - paiement_total.deja_paye
       ) AS reste_a_payer
FROM public.sejour s
JOIN public.reservation r USING (num_reservation)
JOIN public.client cl USING (id_client)
JOIN public.categorie_chambre c USING (id_categorie)
JOIN public.hotel h USING (id_hotel)
CROSS JOIN LATERAL (
  SELECT COALESCE(SUM(cons.quantite * cons.prix_applique), 0::numeric) AS montant_services
  FROM public.consommer cons
  WHERE cons.num_sejour = s.num_sejour
    AND public.f_service_facturable(cons.type_flux, cons.statut)
) service_total
CROSS JOIN LATERAL (
  SELECT COALESCE(SUM(
    CASE
      WHEN p.type_paiement = 'remboursement'
        AND p.statut_remboursement = 'effectue' THEN -p.montant
      WHEN p.type_paiement = 'remboursement' THEN 0::numeric
      ELSE p.montant
    END
  ), 0::numeric) AS deja_paye
  FROM public.paiement p
  WHERE p.num_reservation = r.num_reservation
) paiement_total;

CREATE OR REPLACE VIEW public.v_ca_service AS
SELECT s.id_service,
       s.libelle,
       s.type_service,
       COALESCE(SUM(cons.quantite::numeric * cons.prix_applique), 0::numeric) AS chiffre_affaires
FROM public.service s
LEFT JOIN public.consommer cons
  ON cons.id_service = s.id_service
 AND public.f_service_facturable(cons.type_flux, cons.statut)
GROUP BY s.id_service, s.libelle, s.type_service;

CREATE OR REPLACE FUNCTION public.f_generer_facture(p_sejour INTEGER)
RETURNS public.facture
LANGUAGE plpgsql
AS $$
DECLARE
  v_facture public.facture%ROWTYPE;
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
  FROM public.sejour s
  JOIN public.reservation r USING (num_reservation)
  JOIN public.categorie_chambre c USING (id_categorie)
  JOIN public.hotel h USING (id_hotel)
  WHERE s.num_sejour = p_sejour
    AND s.date_checkout IS NOT NULL;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Séjour inexistant ou non clôturé';
  END IF;

  SELECT * INTO v_facture
  FROM public.facture
  WHERE num_sejour = p_sejour;
  IF FOUND THEN
    RETURN v_facture;
  END IF;

  SELECT COALESCE(SUM(cons.quantite * cons.prix_applique), 0)
    INTO v_services
  FROM public.consommer cons
  WHERE cons.num_sejour = p_sejour
    AND public.f_service_facturable(cons.type_flux, cons.statut);

  INSERT INTO public.facture (
    num_sejour, montant_nuitees, montant_services, montant_tva,
    montant_taxe_sejour, total_ttc
  )
  VALUES (
    p_sejour, v_nuitees, v_services,
    ROUND((v_nuitees + v_services) * v_tva / (100 + v_tva), 2),
    v_taxe, v_nuitees + v_services + v_taxe
  )
  ON CONFLICT (num_sejour) DO NOTHING;

  SELECT * INTO v_facture
  FROM public.facture
  WHERE num_sejour = p_sejour;
  RETURN v_facture;
END
$$;

CREATE OR REPLACE FUNCTION public.aurel_verifier_solde_checkout()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
  v_reservation public.reservation%ROWTYPE;
  v_taxe NUMERIC(10,2);
  v_services NUMERIC(10,2);
  v_total NUMERIC(10,2);
  v_paye NUMERIC(10,2);
BEGIN
  IF OLD.date_checkout IS NULL AND NEW.date_checkout IS NOT NULL THEN
    SELECT r.* INTO v_reservation
    FROM public.reservation r
    WHERE r.num_reservation = NEW.num_reservation;

    SELECT h.taxe_sejour INTO v_taxe
    FROM public.reservation r
    JOIN public.categorie_chambre c USING (id_categorie)
    JOIN public.hotel h USING (id_hotel)
    WHERE r.num_reservation = NEW.num_reservation;

    SELECT COALESCE(SUM(cons.quantite * cons.prix_applique), 0)
      INTO v_services
    FROM public.consommer cons
    WHERE cons.num_sejour = NEW.num_sejour
      AND public.f_service_facturable(cons.type_flux, cons.statut);

    v_total := v_reservation.montant_prevu + v_services
      + v_taxe * (v_reservation.nb_adultes + v_reservation.nb_enfants)
        * (v_reservation.date_depart - v_reservation.date_arrivee);

    SELECT COALESCE(SUM(
      CASE
        WHEN p.type_paiement = 'remboursement'
          AND p.statut_remboursement = 'effectue' THEN -p.montant
        WHEN p.type_paiement = 'remboursement' THEN 0::numeric
        ELSE p.montant
      END
    ), 0) INTO v_paye
    FROM public.paiement p
    WHERE p.num_reservation = v_reservation.num_reservation;

    IF v_paye < v_total THEN
      RAISE EXCEPTION 'Check-out refusé : reste à payer %', v_total - v_paye;
    END IF;
  END IF;
  RETURN NEW;
END
$$;

COMMIT;
