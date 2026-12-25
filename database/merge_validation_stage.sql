-- One-time import for the freshly restored staging copy; archive conflicts first.
BEGIN;

DO $$
DECLARE
    expected_conflicts integer;
    archived_conflicts integer;
BEGIN
    IF current_database() <> 'maison_aurel_merge_stage_20261219_014200' THEN
        RAISE EXCEPTION 'This merge is restricted to the approved merge staging database';
    END IF;

    SELECT count(*) INTO archived_conflicts
    FROM public.fusion_archive_reservation_validation
    WHERE source_database = 'maison_aurel_validation_20261218_142200';

    SELECT count(*) INTO expected_conflicts
    FROM validation_src.reservation v
    JOIN public.reservation a USING (num_reservation)
    JOIN validation_src.client vc ON vc.id_client = v.id_client
    JOIN public.client ac ON ac.id_client = a.id_client
    WHERE v.num_chambre = a.num_chambre
      AND v.date_arrivee = a.date_arrivee
      AND v.date_depart = a.date_depart
      AND lower(vc.email) <> lower(ac.email);

    IF archived_conflicts <> 12 OR expected_conflicts <> 12 THEN
        RAISE EXCEPTION 'Expected 12 archived and 12 source conflicts; found % and %',
            archived_conflicts, expected_conflicts;
    END IF;
END $$;

SELECT setval(pg_get_serial_sequence('public.compte', 'id_compte'),
              COALESCE(max(id_compte), 1), max(id_compte) IS NOT NULL) FROM public.compte;
SELECT setval(pg_get_serial_sequence('public.client', 'id_client'),
              COALESCE(max(id_client), 1), max(id_client) IS NOT NULL) FROM public.client;
SELECT setval(pg_get_serial_sequence('public.employe', 'id_employe'),
              COALESCE(max(id_employe), 1), max(id_employe) IS NOT NULL) FROM public.employe;
SELECT setval(pg_get_serial_sequence('public.reservation', 'num_reservation'),
              COALESCE(max(num_reservation), 1), max(num_reservation) IS NOT NULL) FROM public.reservation;
SELECT setval(pg_get_serial_sequence('public.sejour', 'num_sejour'),
              COALESCE(max(num_sejour), 1), max(num_sejour) IS NOT NULL) FROM public.sejour;
SELECT setval(pg_get_serial_sequence('public.facture', 'num_facture'),
              COALESCE(max(num_facture), 1), max(num_facture) IS NOT NULL) FROM public.facture;
SELECT setval(pg_get_serial_sequence('public.paiement', 'id_paiement'),
              COALESCE(max(id_paiement), 1), max(id_paiement) IS NOT NULL) FROM public.paiement;
SELECT setval(pg_get_serial_sequence('public.avis', 'id_avis'),
              COALESCE(max(id_avis), 1), max(id_avis) IS NOT NULL) FROM public.avis;
SELECT setval(pg_get_serial_sequence('public.reclamation', 'id_reclamation'),
              COALESCE(max(id_reclamation), 1), max(id_reclamation) IS NOT NULL) FROM public.reclamation;
SELECT setval(pg_get_serial_sequence('public.client_option', 'id_client_option'),
              COALESCE(max(id_client_option), 1), max(id_client_option) IS NOT NULL) FROM public.client_option;
SELECT setval(pg_get_serial_sequence('public.planning_shift', 'id_shift'),
              COALESCE(max(id_shift), 1), max(id_shift) IS NOT NULL) FROM public.planning_shift;
SELECT setval(pg_get_serial_sequence('public.journal_audit', 'id_audit'),
              COALESCE(max(id_audit), 1), max(id_audit) IS NOT NULL) FROM public.journal_audit;

DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM validation_src.compte v
        JOIN public.compte a ON lower(a.email) = lower(v.email)
        WHERE (a.mot_de_passe, a.email_verifie, a.statut, a.date_creation)
              IS DISTINCT FROM
              (v.mot_de_passe, v.email_verifie, v.statut, v.date_creation)
    ) THEN
        RAISE EXCEPTION 'A shared account email has conflicting credentials or status';
    END IF;

    IF EXISTS (
        SELECT lower(email)
        FROM validation_src.compte
        GROUP BY lower(email)
        HAVING count(*) > 1
    ) THEN
        RAISE EXCEPTION 'Validation contains duplicate account emails';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM validation_src.client v
        JOIN public.client a ON lower(a.email) = lower(v.email)
        WHERE (to_jsonb(v) - 'id_client' - 'id_compte')
              IS DISTINCT FROM
              (to_jsonb(a) - 'id_client' - 'id_compte')
    ) THEN
        RAISE EXCEPTION 'A shared client email has a conflicting client profile';
    END IF;
END $$;

INSERT INTO public.compte (email, mot_de_passe, email_verifie, statut, date_creation)
SELECT v.email, v.mot_de_passe, v.email_verifie, v.statut, v.date_creation
FROM validation_src.compte v
WHERE NOT EXISTS (
    SELECT 1 FROM public.compte a WHERE lower(a.email) = lower(v.email)
);

CREATE TEMP TABLE fusion_map_compte (
    source_id integer PRIMARY KEY,
    target_id integer NOT NULL UNIQUE
) ON COMMIT DROP;

INSERT INTO fusion_map_compte (source_id, target_id)
SELECT v.id_compte, a.id_compte
FROM validation_src.compte v
JOIN public.compte a ON lower(a.email) = lower(v.email);

CREATE TEMP TABLE fusion_map_hotel ON COMMIT DROP AS
SELECT v.id_hotel AS source_id, a.id_hotel AS target_id
FROM validation_src.hotel v
JOIN public.hotel a ON lower(a.email) = lower(v.email);
ALTER TABLE fusion_map_hotel ADD PRIMARY KEY (source_id);

CREATE TEMP TABLE fusion_map_role ON COMMIT DROP AS
SELECT v.id_role AS source_id, a.id_role AS target_id
FROM validation_src.role v
JOIN public.role a ON a.code_role = v.code_role;
ALTER TABLE fusion_map_role ADD PRIMARY KEY (source_id);

CREATE TEMP TABLE fusion_map_categorie ON COMMIT DROP AS
SELECT v.id_categorie AS source_id, a.id_categorie AS target_id
FROM validation_src.categorie_chambre v
JOIN fusion_map_hotel h ON h.source_id = v.id_hotel
JOIN public.categorie_chambre a
  ON a.id_hotel = h.target_id
 AND lower(a.libelle) = lower(v.libelle);
ALTER TABLE fusion_map_categorie ADD PRIMARY KEY (source_id);

CREATE TEMP TABLE fusion_map_forfait ON COMMIT DROP AS
SELECT v.id_forfait AS source_id, a.id_forfait AS target_id
FROM validation_src.forfait v
JOIN fusion_map_hotel h ON h.source_id = v.id_hotel
JOIN public.forfait a
  ON a.id_hotel = h.target_id
 AND lower(a.libelle) = lower(v.libelle);
ALTER TABLE fusion_map_forfait ADD PRIMARY KEY (source_id);

CREATE TEMP TABLE fusion_map_offre ON COMMIT DROP AS
SELECT v.id_offre AS source_id, a.id_offre AS target_id
FROM validation_src.offre v
JOIN fusion_map_hotel h ON h.source_id = v.id_hotel
JOIN public.offre a
  ON a.id_hotel = h.target_id
 AND a.code_offre = v.code_offre;
ALTER TABLE fusion_map_offre ADD PRIMARY KEY (source_id);

CREATE TEMP TABLE fusion_map_service ON COMMIT DROP AS
SELECT v.id_service AS source_id, a.id_service AS target_id
FROM validation_src.service v
JOIN fusion_map_hotel h ON h.source_id = v.id_hotel
JOIN public.service a
  ON a.id_hotel = h.target_id
 AND lower(a.libelle) = lower(v.libelle);
ALTER TABLE fusion_map_service ADD PRIMARY KEY (source_id);

DO $$
BEGIN
    IF (SELECT count(*) FROM fusion_map_compte) <> 47
       OR (SELECT count(*) FROM fusion_map_hotel) <> (SELECT count(*) FROM validation_src.hotel)
       OR (SELECT count(*) FROM fusion_map_role) <> (SELECT count(*) FROM validation_src.role)
       OR (SELECT count(*) FROM fusion_map_categorie) <> (SELECT count(*) FROM validation_src.categorie_chambre)
       OR (SELECT count(*) FROM fusion_map_forfait) <> (SELECT count(*) FROM validation_src.forfait)
       OR (SELECT count(*) FROM fusion_map_offre) <> (SELECT count(*) FROM validation_src.offre)
       OR (SELECT count(*) FROM fusion_map_service) <> (SELECT count(*) FROM validation_src.service) THEN
        RAISE EXCEPTION 'A source reference row could not be mapped to the staging reference data';
    END IF;
END $$;

INSERT INTO public.client (
    id_compte, civilite, nom, prenom, email, telephone, pays,
    num_piece_identite, date_naissance, adresse, statut_compte
)
SELECT mc.target_id, v.civilite, v.nom, v.prenom, v.email, v.telephone, v.pays,
       v.num_piece_identite, v.date_naissance, v.adresse, v.statut_compte
FROM validation_src.client v
LEFT JOIN fusion_map_compte mc ON mc.source_id = v.id_compte
WHERE NOT EXISTS (
    SELECT 1 FROM public.client a WHERE lower(a.email) = lower(v.email)
);

CREATE TEMP TABLE fusion_map_client ON COMMIT DROP AS
SELECT v.id_client AS source_id, a.id_client AS target_id
FROM validation_src.client v
JOIN public.client a ON lower(a.email) = lower(v.email);
ALTER TABLE fusion_map_client ADD PRIMARY KEY (source_id);

DO $$
BEGIN
    IF (SELECT count(*) FROM fusion_map_client) <> 20 THEN
        RAISE EXCEPTION 'Expected to map all 20 validation clients';
    END IF;
END $$;

DO $$
BEGIN
    IF EXISTS (
        SELECT v.id_employe
        FROM validation_src.employe v
        JOIN fusion_map_role mr ON mr.source_id = v.id_role
        JOIN fusion_map_hotel mh ON mh.source_id = v.id_hotel
        JOIN public.employe a
          ON lower(a.nom) = lower(v.nom)
         AND lower(a.prenom) = lower(v.prenom)
         AND a.telephone IS NOT DISTINCT FROM v.telephone
         AND a.date_embauche = v.date_embauche
         AND a.id_role = mr.target_id
         AND a.id_hotel = mh.target_id
        GROUP BY v.id_employe
        HAVING count(*) > 1
    ) THEN
        RAISE EXCEPTION 'An employee profile maps ambiguously to multiple staging employees';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM validation_src.employe v
        JOIN fusion_map_compte mc ON mc.source_id = v.id_compte
        JOIN public.employe a ON a.id_compte = mc.target_id
        LEFT JOIN public.employe_compte ec
          ON ec.id_employe = a.id_employe AND ec.id_compte = mc.target_id
        WHERE ec.id_compte IS NULL
          AND NOT EXISTS (
              SELECT 1
              FROM public.employe e
              JOIN fusion_map_role mr ON mr.source_id = v.id_role
              JOIN fusion_map_hotel mh ON mh.source_id = v.id_hotel
              WHERE lower(e.nom) = lower(v.nom)
                AND lower(e.prenom) = lower(v.prenom)
                AND e.telephone IS NOT DISTINCT FROM v.telephone
                AND e.date_embauche = v.date_embauche
                AND e.id_role = mr.target_id
                AND e.id_hotel = mh.target_id
          )
    ) THEN
        RAISE EXCEPTION 'A validation employee account is already assigned to another employee';
    END IF;
END $$;

INSERT INTO public.employe (id_compte, id_role, id_hotel, nom, prenom, telephone, date_embauche)
SELECT mc.target_id, mr.target_id, mh.target_id, v.nom, v.prenom, v.telephone, v.date_embauche
FROM validation_src.employe v
JOIN fusion_map_compte mc ON mc.source_id = v.id_compte
JOIN fusion_map_role mr ON mr.source_id = v.id_role
JOIN fusion_map_hotel mh ON mh.source_id = v.id_hotel
WHERE NOT EXISTS (
    SELECT 1
    FROM public.employe a
    WHERE lower(a.nom) = lower(v.nom)
      AND lower(a.prenom) = lower(v.prenom)
      AND a.telephone IS NOT DISTINCT FROM v.telephone
      AND a.date_embauche = v.date_embauche
      AND a.id_role = mr.target_id
      AND a.id_hotel = mh.target_id
);

CREATE TEMP TABLE fusion_map_employe ON COMMIT DROP AS
SELECT v.id_employe AS source_id, a.id_employe AS target_id
FROM validation_src.employe v
JOIN fusion_map_role mr ON mr.source_id = v.id_role
JOIN fusion_map_hotel mh ON mh.source_id = v.id_hotel
JOIN public.employe a
  ON lower(a.nom) = lower(v.nom)
 AND lower(a.prenom) = lower(v.prenom)
 AND a.telephone IS NOT DISTINCT FROM v.telephone
 AND a.date_embauche = v.date_embauche
 AND a.id_role = mr.target_id
 AND a.id_hotel = mh.target_id;
ALTER TABLE fusion_map_employe ADD PRIMARY KEY (source_id);

INSERT INTO public.employe_compte (id_employe, id_compte, principal)
SELECT me.target_id, mc.target_id, (e.id_compte = mc.target_id)
FROM validation_src.employe v
JOIN fusion_map_employe me ON me.source_id = v.id_employe
JOIN fusion_map_compte mc ON mc.source_id = v.id_compte
JOIN public.employe e ON e.id_employe = me.target_id
ON CONFLICT (id_employe, id_compte) DO NOTHING;

DO $$
BEGIN
    IF (SELECT count(*) FROM fusion_map_employe) <> 27
       OR (SELECT count(*) FROM public.employe) <> 27
       OR (SELECT count(*) FROM public.employe_compte) <> 36
       OR EXISTS (
           SELECT 1 FROM public.employe e
           LEFT JOIN public.employe_compte ec
             ON ec.id_employe = e.id_employe AND ec.principal
           WHERE ec.id_compte IS NULL
       ) THEN
        RAISE EXCEPTION 'Employee profiles or multi-account links do not match the approved merge counts';
    END IF;
END $$;

CREATE TEMP TABLE fusion_map_reservation (
    source_id integer PRIMARY KEY,
    target_id integer NOT NULL,
    disposition text NOT NULL CHECK (disposition IN ('duplicate', 'archived', 'imported'))
) ON COMMIT DROP;

INSERT INTO fusion_map_reservation (source_id, target_id, disposition)
SELECT v.num_reservation, a.num_reservation, 'duplicate'
FROM validation_src.reservation v
JOIN fusion_map_client mc ON mc.source_id = v.id_client
JOIN fusion_map_categorie mcat ON mcat.source_id = v.id_categorie
LEFT JOIN fusion_map_forfait mf ON mf.source_id = v.id_forfait
LEFT JOIN fusion_map_employe me ON me.source_id = v.id_employe
LEFT JOIN fusion_map_offre mo ON mo.source_id = v.id_offre
JOIN public.reservation a
  ON a.id_client = mc.target_id
 AND a.id_categorie = mcat.target_id
 AND a.num_chambre IS NOT DISTINCT FROM v.num_chambre
 AND a.id_forfait IS NOT DISTINCT FROM mf.target_id
 AND a.id_employe IS NOT DISTINCT FROM me.target_id
 AND a.date_reservation = v.date_reservation
 AND a.date_arrivee = v.date_arrivee
 AND a.date_depart = v.date_depart
 AND a.nb_adultes = v.nb_adultes
 AND a.nb_enfants = v.nb_enfants
 AND a.statut = v.statut
 AND a.montant_prevu = v.montant_prevu
 AND a.remarques IS NOT DISTINCT FROM v.remarques
 AND a.id_offre IS NOT DISTINCT FROM mo.target_id
 AND a.montant_remise = v.montant_remise
 AND a.annule_par IS NOT DISTINCT FROM v.annule_par
 AND a.motif_annulation IS NOT DISTINCT FROM v.motif_annulation
 AND a.date_annulation IS NOT DISTINCT FROM v.date_annulation;

INSERT INTO fusion_map_reservation (source_id, target_id, disposition)
SELECT source_reservation_id, target_reservation_id, 'archived'
FROM public.fusion_archive_reservation_validation
WHERE source_database = 'maison_aurel_validation_20261218_142200'
ON CONFLICT (source_id) DO NOTHING;

INSERT INTO fusion_map_reservation (source_id, target_id, disposition)
SELECT v.num_reservation,
       nextval(pg_get_serial_sequence('public.reservation', 'num_reservation')),
       'imported'
FROM validation_src.reservation v
WHERE NOT EXISTS (
    SELECT 1 FROM fusion_map_reservation m WHERE m.source_id = v.num_reservation
);

CREATE TEMP TABLE fusion_source_reservation_status ON COMMIT DROP AS
SELECT v.num_reservation AS source_id, v.statut AS final_status
FROM validation_src.reservation v
JOIN fusion_map_reservation mr ON mr.source_id = v.num_reservation
WHERE mr.disposition = 'imported';

INSERT INTO public.reservation (
    num_reservation, id_client, id_categorie, num_chambre, id_forfait, id_employe,
    date_reservation, date_arrivee, date_depart, nb_adultes, nb_enfants, statut,
    montant_prevu, remarques, id_offre, montant_remise, annule_par, motif_annulation,
    date_annulation
)
SELECT mr.target_id, mc.target_id, mcat.target_id, v.num_chambre, mf.target_id, me.target_id,
       v.date_reservation, v.date_arrivee, v.date_depart, v.nb_adultes, v.nb_enfants,
       'en_attente', v.montant_prevu, v.remarques, mo.target_id, v.montant_remise,
       v.annule_par, v.motif_annulation, v.date_annulation
FROM validation_src.reservation v
JOIN fusion_map_reservation mr ON mr.source_id = v.num_reservation AND mr.disposition = 'imported'
JOIN fusion_map_client mc ON mc.source_id = v.id_client
JOIN fusion_map_categorie mcat ON mcat.source_id = v.id_categorie
LEFT JOIN fusion_map_forfait mf ON mf.source_id = v.id_forfait
LEFT JOIN fusion_map_employe me ON me.source_id = v.id_employe
LEFT JOIN fusion_map_offre mo ON mo.source_id = v.id_offre;

DO $$
BEGIN
    IF (SELECT count(*) FROM fusion_map_reservation) <> 24
       OR (SELECT count(*) FROM fusion_map_reservation WHERE disposition = 'duplicate') <> 8
       OR (SELECT count(*) FROM fusion_map_reservation WHERE disposition = 'archived') <> 12
       OR (SELECT count(*) FROM fusion_map_reservation WHERE disposition = 'imported') <> 4
       OR (SELECT count(*) FROM public.reservation) <> 24 THEN
        RAISE EXCEPTION 'Reservation mapping did not produce the expected 8/12/4 split';
    END IF;
END $$;

CREATE TEMP TABLE fusion_map_paiement (
    source_id integer PRIMARY KEY,
    target_id integer NOT NULL,
    disposition text NOT NULL CHECK (disposition IN ('duplicate', 'archived', 'imported'))
) ON COMMIT DROP;

INSERT INTO fusion_map_paiement (source_id, target_id, disposition)
SELECT v.id_paiement, a.id_paiement, 'duplicate'
FROM validation_src.paiement v
JOIN fusion_map_reservation mr ON mr.source_id = v.num_reservation
LEFT JOIN fusion_map_employe me ON me.source_id = v.id_employe
JOIN public.paiement a
  ON a.num_reservation = mr.target_id
 AND a.id_employe IS NOT DISTINCT FROM me.target_id
 AND a.date_paiement = v.date_paiement
 AND a.montant = v.montant
 AND a.type_paiement = v.type_paiement
 AND a.mode_paiement = v.mode_paiement
 AND a.id_paiement_origine IS NULL
 AND a.statut_remboursement = v.statut_remboursement
 AND a.date_limite_remboursement IS NOT DISTINCT FROM v.date_limite_remboursement
 AND a.date_remboursement IS NOT DISTINCT FROM v.date_remboursement
WHERE mr.disposition <> 'archived'
  AND v.id_paiement_origine IS NULL;

INSERT INTO fusion_map_paiement (source_id, target_id, disposition)
SELECT v.id_paiement,
       nextval(pg_get_serial_sequence('public.paiement', 'id_paiement')),
       'imported'
FROM validation_src.paiement v
JOIN fusion_map_reservation mr ON mr.source_id = v.num_reservation
WHERE mr.disposition <> 'archived'
  AND v.id_paiement_origine IS NULL
  AND NOT EXISTS (
      SELECT 1 FROM fusion_map_paiement m WHERE m.source_id = v.id_paiement
  );

INSERT INTO public.paiement (
    id_paiement, num_reservation, id_employe, date_paiement, montant, type_paiement,
    mode_paiement, id_paiement_origine, statut_remboursement,
    date_limite_remboursement, date_remboursement
)
SELECT mp.target_id, mr.target_id, me.target_id, v.date_paiement, v.montant, v.type_paiement,
       v.mode_paiement, NULL, v.statut_remboursement,
       v.date_limite_remboursement, v.date_remboursement
FROM validation_src.paiement v
JOIN fusion_map_paiement mp ON mp.source_id = v.id_paiement AND mp.disposition = 'imported'
JOIN fusion_map_reservation mr ON mr.source_id = v.num_reservation
LEFT JOIN fusion_map_employe me ON me.source_id = v.id_employe
WHERE v.id_paiement_origine IS NULL;

INSERT INTO fusion_map_paiement (source_id, target_id, disposition)
SELECT v.id_paiement, a.id_paiement, 'duplicate'
FROM validation_src.paiement v
JOIN fusion_map_reservation mr ON mr.source_id = v.num_reservation
JOIN fusion_map_paiement parent_map ON parent_map.source_id = v.id_paiement_origine
LEFT JOIN fusion_map_employe me ON me.source_id = v.id_employe
JOIN public.paiement a
  ON a.num_reservation = mr.target_id
 AND a.id_employe IS NOT DISTINCT FROM me.target_id
 AND a.date_paiement = v.date_paiement
 AND a.montant = v.montant
 AND a.type_paiement = v.type_paiement
 AND a.mode_paiement = v.mode_paiement
 AND a.id_paiement_origine = parent_map.target_id
 AND a.statut_remboursement = v.statut_remboursement
 AND a.date_limite_remboursement IS NOT DISTINCT FROM v.date_limite_remboursement
 AND a.date_remboursement IS NOT DISTINCT FROM v.date_remboursement
WHERE mr.disposition <> 'archived'
  AND v.id_paiement_origine IS NOT NULL;

INSERT INTO fusion_map_paiement (source_id, target_id, disposition)
SELECT v.id_paiement,
       nextval(pg_get_serial_sequence('public.paiement', 'id_paiement')),
       'imported'
FROM validation_src.paiement v
JOIN fusion_map_reservation mr ON mr.source_id = v.num_reservation
JOIN fusion_map_paiement parent_map ON parent_map.source_id = v.id_paiement_origine
WHERE mr.disposition <> 'archived'
  AND v.id_paiement_origine IS NOT NULL
  AND NOT EXISTS (
      SELECT 1 FROM fusion_map_paiement m WHERE m.source_id = v.id_paiement
  );

INSERT INTO public.paiement (
    id_paiement, num_reservation, id_employe, date_paiement, montant, type_paiement,
    mode_paiement, id_paiement_origine, statut_remboursement,
    date_limite_remboursement, date_remboursement
)
SELECT mp.target_id, mr.target_id, me.target_id, v.date_paiement, v.montant, v.type_paiement,
       v.mode_paiement, parent_map.target_id, v.statut_remboursement,
       v.date_limite_remboursement, v.date_remboursement
FROM validation_src.paiement v
JOIN fusion_map_paiement mp ON mp.source_id = v.id_paiement AND mp.disposition = 'imported'
JOIN fusion_map_reservation mr ON mr.source_id = v.num_reservation
JOIN fusion_map_paiement parent_map ON parent_map.source_id = v.id_paiement_origine
LEFT JOIN fusion_map_employe me ON me.source_id = v.id_employe
WHERE v.id_paiement_origine IS NOT NULL;

DO $$
DECLARE
    expected_payments integer;
BEGIN
    SELECT count(*) INTO expected_payments
    FROM validation_src.paiement v
    JOIN fusion_map_reservation mr ON mr.source_id = v.num_reservation
    WHERE mr.disposition <> 'archived';

    IF (SELECT count(*) FROM fusion_map_paiement) <> expected_payments
       OR (SELECT count(*) FROM fusion_map_paiement WHERE disposition = 'imported') <> 7
       OR (SELECT count(*) FROM public.paiement) <> 41 THEN
        RAISE EXCEPTION 'Payment mapping did not produce the expected 41 operational payments';
    END IF;
END $$;

DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM fusion_source_reservation_status source_status
        JOIN fusion_map_reservation mr ON mr.source_id = source_status.source_id
        JOIN public.reservation target ON target.num_reservation = mr.target_id
        WHERE source_status.final_status IN ('confirmee', 'en_cours', 'terminee')
          AND target.statut <> 'confirmee'
    ) THEN
        RAISE EXCEPTION 'A source reservation requiring check-in was not confirmed by its deposit';
    END IF;
END $$;

CREATE TEMP TABLE fusion_map_sejour (
    source_id integer PRIMARY KEY,
    target_id integer NOT NULL,
    disposition text NOT NULL CHECK (disposition IN ('duplicate', 'archived', 'imported'))
) ON COMMIT DROP;

INSERT INTO fusion_map_sejour (source_id, target_id, disposition)
SELECT v.num_sejour, a.num_sejour,
       CASE WHEN mr.disposition = 'archived' THEN 'archived' ELSE 'duplicate' END
FROM validation_src.sejour v
JOIN fusion_map_reservation mr ON mr.source_id = v.num_reservation
JOIN public.sejour a ON a.num_reservation = mr.target_id;

INSERT INTO fusion_map_sejour (source_id, target_id, disposition)
SELECT v.num_sejour,
       nextval(pg_get_serial_sequence('public.sejour', 'num_sejour')),
       'imported'
FROM validation_src.sejour v
WHERE NOT EXISTS (
    SELECT 1 FROM fusion_map_sejour m WHERE m.source_id = v.num_sejour
);

INSERT INTO public.sejour (
    num_sejour, num_reservation, id_employe_arrivee, id_employe_depart, date_checkin, date_checkout
)
SELECT ms.target_id, mr.target_id, mea.target_id, NULL, v.date_checkin, NULL
FROM validation_src.sejour v
JOIN fusion_map_sejour ms ON ms.source_id = v.num_sejour AND ms.disposition = 'imported'
JOIN fusion_map_reservation mr ON mr.source_id = v.num_reservation
JOIN fusion_map_employe mea ON mea.source_id = v.id_employe_arrivee
LEFT JOIN fusion_map_employe med ON med.source_id = v.id_employe_depart;

DO $$
BEGIN
    IF (SELECT count(*) FROM fusion_map_sejour) <> 20
       OR (SELECT count(*) FROM fusion_map_sejour WHERE disposition = 'imported') <> 3
       OR (SELECT count(*) FROM public.sejour) <> 20 THEN
        RAISE EXCEPTION 'Stay mapping did not produce the expected 20 operational stays';
    END IF;
END $$;

CREATE TEMP TABLE fusion_map_facture (
    source_id integer PRIMARY KEY,
    target_id integer NOT NULL,
    disposition text NOT NULL CHECK (disposition IN ('duplicate', 'archived', 'imported'))
) ON COMMIT DROP;

INSERT INTO fusion_map_facture (source_id, target_id, disposition)
SELECT v.num_facture, a.num_facture,
       CASE WHEN mr.disposition = 'archived' THEN 'archived' ELSE 'duplicate' END
FROM validation_src.facture v
JOIN validation_src.sejour vs ON vs.num_sejour = v.num_sejour
JOIN fusion_map_reservation mr ON mr.source_id = vs.num_reservation
JOIN fusion_map_sejour ms ON ms.source_id = vs.num_sejour
JOIN public.facture a ON a.num_sejour = ms.target_id;

INSERT INTO fusion_map_facture (source_id, target_id, disposition)
SELECT v.num_facture,
       nextval(pg_get_serial_sequence('public.facture', 'num_facture')),
       'imported'
FROM validation_src.facture v
JOIN validation_src.sejour vs ON vs.num_sejour = v.num_sejour
JOIN fusion_map_reservation mr ON mr.source_id = vs.num_reservation
WHERE mr.disposition <> 'archived'
  AND NOT EXISTS (
      SELECT 1 FROM fusion_map_facture m WHERE m.source_id = v.num_facture
  );

INSERT INTO public.facture (
    num_facture, num_sejour, date_emission, montant_nuitees, montant_services,
    montant_tva, montant_taxe_sejour, total_ttc
)
SELECT mf.target_id, ms.target_id, v.date_emission, v.montant_nuitees, v.montant_services,
       v.montant_tva, v.montant_taxe_sejour, v.total_ttc
FROM validation_src.facture v
JOIN fusion_map_facture mf ON mf.source_id = v.num_facture AND mf.disposition = 'imported'
JOIN fusion_map_sejour ms ON ms.source_id = v.num_sejour;

DO $$
BEGIN
    IF (SELECT count(*) FROM fusion_map_facture) <> 19
       OR (SELECT count(*) FROM fusion_map_facture WHERE disposition = 'imported') <> 3
       OR (SELECT count(*) FROM public.facture) <> 19 THEN
        RAISE EXCEPTION 'Invoice mapping did not produce the expected 19 operational invoices';
    END IF;
END $$;

DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM validation_src.facture v
        JOIN validation_src.sejour vs ON vs.num_sejour = v.num_sejour
        JOIN fusion_map_reservation mr ON mr.source_id = vs.num_reservation
        JOIN fusion_map_sejour ms ON ms.source_id = vs.num_sejour
        JOIN public.facture a ON a.num_sejour = ms.target_id
        WHERE mr.disposition <> 'archived'
          AND (a.date_emission, a.montant_nuitees, a.montant_services, a.montant_tva,
               a.montant_taxe_sejour, a.total_ttc)
              IS DISTINCT FROM
              (v.date_emission, v.montant_nuitees, v.montant_services, v.montant_tva,
               v.montant_taxe_sejour, v.total_ttc)
    ) THEN
        RAISE EXCEPTION 'A source invoice conflicts with an existing invoice for the mapped stay';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM validation_src.consommer v
        JOIN fusion_map_sejour ms ON ms.source_id = v.num_sejour
        JOIN validation_src.sejour vs ON vs.num_sejour = v.num_sejour
        JOIN fusion_map_reservation mr ON mr.source_id = vs.num_reservation
        JOIN fusion_map_service mservice ON mservice.source_id = v.id_service
        JOIN public.consommer a
          ON a.num_sejour = ms.target_id
         AND a.id_service = mservice.target_id
         AND a.date_heure = v.date_heure
        WHERE mr.disposition <> 'archived'
          AND (a.quantite, a.prix_applique, a.statut, a.type_flux, a.id_commande,
               a.article, a.express)
              IS DISTINCT FROM
              (v.quantite, v.prix_applique, v.statut, v.type_flux, v.id_commande,
               v.article, v.express)
    ) THEN
        RAISE EXCEPTION 'A source consumption conflicts with an existing event for the mapped stay';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM validation_src.avis v
        JOIN fusion_map_sejour ms ON ms.source_id = v.num_sejour
        JOIN validation_src.sejour vs ON vs.num_sejour = v.num_sejour
        JOIN fusion_map_reservation mr ON mr.source_id = vs.num_reservation
        JOIN public.avis a ON a.num_sejour = ms.target_id
        WHERE mr.disposition <> 'archived'
          AND (a.note, a.commentaire, a.date_avis)
              IS DISTINCT FROM (v.note, v.commentaire, v.date_avis)
    ) THEN
        RAISE EXCEPTION 'A source review conflicts with an existing review for the mapped stay';
    END IF;
END $$;

INSERT INTO public.consommer (
    num_sejour, id_service, date_heure, quantite, prix_applique, statut,
    type_flux, id_commande, article, express
)
SELECT ms.target_id, mservice.target_id, v.date_heure, v.quantite, v.prix_applique,
       v.statut, v.type_flux, v.id_commande, v.article, v.express
FROM validation_src.consommer v
JOIN fusion_map_sejour ms ON ms.source_id = v.num_sejour
JOIN validation_src.sejour vs ON vs.num_sejour = v.num_sejour
JOIN fusion_map_reservation mr ON mr.source_id = vs.num_reservation AND mr.disposition <> 'archived'
JOIN fusion_map_service mservice ON mservice.source_id = v.id_service
WHERE NOT EXISTS (
    SELECT 1
    FROM public.consommer a
    WHERE a.num_sejour = ms.target_id
      AND a.id_service = mservice.target_id
      AND a.date_heure = v.date_heure
);

UPDATE public.sejour target
SET date_checkout = source_stay.date_checkout,
    id_employe_depart = med.target_id
FROM validation_src.sejour source_stay
JOIN fusion_map_sejour ms ON ms.source_id = source_stay.num_sejour AND ms.disposition = 'imported'
JOIN fusion_map_reservation mr ON mr.source_id = source_stay.num_reservation
LEFT JOIN fusion_map_employe med ON med.source_id = source_stay.id_employe_depart
WHERE target.num_sejour = ms.target_id
  AND source_stay.date_checkout IS NOT NULL
  AND target.date_checkout IS NULL;

UPDATE public.reservation target
SET statut = 'en_cours'
FROM fusion_source_reservation_status source_status
JOIN fusion_map_reservation mr ON mr.source_id = source_status.source_id
WHERE target.num_reservation = mr.target_id
  AND source_status.final_status = 'en_cours'
  AND target.statut = 'confirmee';

UPDATE public.reservation target
SET statut = 'terminee'
FROM fusion_source_reservation_status source_status
JOIN fusion_map_reservation mr ON mr.source_id = source_status.source_id
WHERE target.num_reservation = mr.target_id
  AND source_status.final_status = 'terminee'
  AND target.statut = 'en_cours';

UPDATE public.reservation target
SET statut = 'annulee'
FROM fusion_source_reservation_status source_status
JOIN fusion_map_reservation mr ON mr.source_id = source_status.source_id
WHERE target.num_reservation = mr.target_id
  AND source_status.final_status = 'annulee'
  AND target.statut IN ('en_attente', 'confirmee');

UPDATE public.chambre
SET etat = 'prete'
WHERE num_chambre IN (103, 104, 105)
  AND etat <> 'prete';

DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM fusion_source_reservation_status source_status
        JOIN fusion_map_reservation mr ON mr.source_id = source_status.source_id
        JOIN public.reservation target ON target.num_reservation = mr.target_id
        WHERE target.statut IS DISTINCT FROM source_status.final_status
    ) THEN
        RAISE EXCEPTION 'An imported reservation did not reach its source workflow status';
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.chambre
        WHERE num_chambre IN (103, 104, 105) AND etat <> 'prete'
    ) THEN
        RAISE EXCEPTION 'The approved active room states for rooms 103-105 were not preserved';
    END IF;
END $$;

INSERT INTO public.avis (num_sejour, note, commentaire, date_avis)
SELECT ms.target_id, v.note, v.commentaire, v.date_avis
FROM validation_src.avis v
JOIN fusion_map_sejour ms ON ms.source_id = v.num_sejour
JOIN validation_src.sejour vs ON vs.num_sejour = v.num_sejour
JOIN fusion_map_reservation mr ON mr.source_id = vs.num_reservation AND mr.disposition <> 'archived'
WHERE NOT EXISTS (
    SELECT 1 FROM public.avis a WHERE a.num_sejour = ms.target_id
);

INSERT INTO public.reclamation (
    id_client, id_employe, type_concerne, message, date_reclamation, statut,
    type_interaction, nom_contact, email_contact
)
SELECT mc.target_id, me.target_id, v.type_concerne, v.message, v.date_reclamation,
       v.statut, v.type_interaction, v.nom_contact, v.email_contact
FROM validation_src.reclamation v
LEFT JOIN fusion_map_client mc ON mc.source_id = v.id_client
LEFT JOIN fusion_map_employe me ON me.source_id = v.id_employe
WHERE NOT EXISTS (
    SELECT 1
    FROM public.reclamation a
    WHERE a.id_client IS NOT DISTINCT FROM mc.target_id
      AND a.id_employe IS NOT DISTINCT FROM me.target_id
      AND a.type_concerne = v.type_concerne
      AND a.message = v.message
      AND a.date_reclamation = v.date_reclamation
      AND a.statut = v.statut
      AND a.type_interaction = v.type_interaction
      AND a.nom_contact IS NOT DISTINCT FROM v.nom_contact
      AND a.email_contact IS NOT DISTINCT FROM v.email_contact
);

INSERT INTO public.client_option (
    id_client, code_option, id_categorie, valeur_texte, valeur_booleenne, actif, date_modification
)
SELECT mc.target_id, v.code_option, mcat.target_id, v.valeur_texte, v.valeur_booleenne,
       v.actif, v.date_modification
FROM validation_src.client_option v
JOIN fusion_map_client mc ON mc.source_id = v.id_client
LEFT JOIN fusion_map_categorie mcat ON mcat.source_id = v.id_categorie;

INSERT INTO public.planning_shift (
    id_employe, jour, heure_debut, heure_fin, poste, statut, absence,
    motif_absence, id_employe_remplacant, date_creation
)
SELECT me.target_id, v.jour, v.heure_debut, v.heure_fin, v.poste, v.statut,
       v.absence, v.motif_absence, mer.target_id, v.date_creation
FROM validation_src.planning_shift v
JOIN fusion_map_employe me ON me.source_id = v.id_employe
LEFT JOIN fusion_map_employe mer ON mer.source_id = v.id_employe_remplacant;

DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM validation_src.reclamation v
        LEFT JOIN fusion_map_client mc ON mc.source_id = v.id_client
        LEFT JOIN fusion_map_employe me ON me.source_id = v.id_employe
        WHERE (v.id_client IS NOT NULL AND mc.target_id IS NULL)
           OR (v.id_employe IS NOT NULL AND me.target_id IS NULL)
    ) THEN
        RAISE EXCEPTION 'A complaint references an unmapped client or employee';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM validation_src.planning_shift v
        LEFT JOIN fusion_map_employe me ON me.source_id = v.id_employe
        LEFT JOIN fusion_map_employe mer ON mer.source_id = v.id_employe_remplacant
        WHERE me.target_id IS NULL
           OR (v.id_employe_remplacant IS NOT NULL AND mer.target_id IS NULL)
    ) THEN
        RAISE EXCEPTION 'A shift references an unmapped employee';
    END IF;
END $$;

INSERT INTO public.journal_audit (
    date_action, id_compte, utilisateur_base, action, entite, id_entite, details
)
SELECT v.date_action, mc.target_id, v.utilisateur_base, v.action, v.entite,
       'validation:' || v.id_entite,
       COALESCE(v.details, '{}'::jsonb) ||
       jsonb_build_object(
           'source_database', 'maison_aurel_validation_20261218_142200',
           'source_audit_id', v.id_audit,
           'source_entity_id', v.id_entite
       )
FROM validation_src.journal_audit v
LEFT JOIN fusion_map_compte mc ON mc.source_id = v.id_compte;

DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM validation_src.journal_audit v
        LEFT JOIN fusion_map_compte mc ON mc.source_id = v.id_compte
        WHERE v.id_compte IS NOT NULL AND mc.target_id IS NULL
    ) THEN
        RAISE EXCEPTION 'An audit entry references an unmapped account';
    END IF;

    IF (SELECT count(*) FROM public.compte) <> 68
       OR (SELECT count(*) FROM public.client) <> 32
       OR (SELECT count(*) FROM public.employe) <> 27
       OR (SELECT count(*) FROM public.employe_compte) <> 36
       OR (SELECT count(*) FROM public.reservation) <> 24
       OR (SELECT count(*) FROM public.sejour) <> 20
       OR (SELECT count(*) FROM public.facture) <> 19
       OR (SELECT count(*) FROM public.paiement) <> 41
       OR (SELECT count(*) FROM public.consommer) <> 25
       OR (SELECT count(*) FROM public.avis) <> 13
       OR (SELECT count(*) FROM public.reclamation) <> 22
       OR (SELECT count(*) FROM public.client_option) <> 4
       OR (SELECT count(*) FROM public.planning_shift) <> 22
       OR (SELECT count(*) FROM public.fusion_archive_reservation_validation
           WHERE source_database = 'maison_aurel_validation_20261218_142200') <> 12
       OR (SELECT count(*) FROM public.journal_audit
           WHERE details->>'source_database' = 'maison_aurel_validation_20261218_142200') <> 80 THEN
        RAISE EXCEPTION 'Staging merge totals do not match the verified expected counts';
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.chambre
        WHERE num_chambre IN (103, 104, 105) AND etat <> 'prete'
    ) THEN
        RAISE EXCEPTION 'The approved active room states for rooms 103-105 were not preserved';
    END IF;
END $$;

SELECT setval(pg_get_serial_sequence('public.compte', 'id_compte'),
              COALESCE(max(id_compte), 1), max(id_compte) IS NOT NULL) FROM public.compte;
SELECT setval(pg_get_serial_sequence('public.client', 'id_client'),
              COALESCE(max(id_client), 1), max(id_client) IS NOT NULL) FROM public.client;
SELECT setval(pg_get_serial_sequence('public.employe', 'id_employe'),
              COALESCE(max(id_employe), 1), max(id_employe) IS NOT NULL) FROM public.employe;
SELECT setval(pg_get_serial_sequence('public.reservation', 'num_reservation'),
              COALESCE(max(num_reservation), 1), max(num_reservation) IS NOT NULL) FROM public.reservation;
SELECT setval(pg_get_serial_sequence('public.sejour', 'num_sejour'),
              COALESCE(max(num_sejour), 1), max(num_sejour) IS NOT NULL) FROM public.sejour;
SELECT setval(pg_get_serial_sequence('public.facture', 'num_facture'),
              COALESCE(max(num_facture), 1), max(num_facture) IS NOT NULL) FROM public.facture;
SELECT setval(pg_get_serial_sequence('public.paiement', 'id_paiement'),
              COALESCE(max(id_paiement), 1), max(id_paiement) IS NOT NULL) FROM public.paiement;
SELECT setval(pg_get_serial_sequence('public.avis', 'id_avis'),
              COALESCE(max(id_avis), 1), max(id_avis) IS NOT NULL) FROM public.avis;
SELECT setval(pg_get_serial_sequence('public.reclamation', 'id_reclamation'),
              COALESCE(max(id_reclamation), 1), max(id_reclamation) IS NOT NULL) FROM public.reclamation;
SELECT setval(pg_get_serial_sequence('public.client_option', 'id_client_option'),
              COALESCE(max(id_client_option), 1), max(id_client_option) IS NOT NULL) FROM public.client_option;
SELECT setval(pg_get_serial_sequence('public.planning_shift', 'id_shift'),
              COALESCE(max(id_shift), 1), max(id_shift) IS NOT NULL) FROM public.planning_shift;
SELECT setval(pg_get_serial_sequence('public.journal_audit', 'id_audit'),
              COALESCE(max(id_audit), 1), max(id_audit) IS NOT NULL) FROM public.journal_audit;

COMMIT;
