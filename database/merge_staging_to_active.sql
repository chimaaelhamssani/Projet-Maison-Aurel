-- One-time active import. A fresh, verified pg_dump is required before execution.
BEGIN;

DO $$
BEGIN
    IF current_database() <> 'maison_aurel' THEN
        RAISE EXCEPTION 'This import is restricted to the approved active database maison_aurel';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'postgres_fdw')
       OR EXISTS (SELECT 1 FROM pg_foreign_server WHERE srvname = 'maison_aurel_stage_source_20261219')
       OR to_regnamespace('merge_stage_src') IS NOT NULL
       OR to_regclass('public.employe_compte') IS NOT NULL
       OR to_regclass('public.fusion_archive_reservation_validation') IS NOT NULL THEN
        RAISE EXCEPTION 'Unexpected FDW or merge objects already exist in the active database';
    END IF;
END $$;

CREATE EXTENSION postgres_fdw;
CREATE SERVER maison_aurel_stage_source_20261219
    FOREIGN DATA WRAPPER postgres_fdw
    OPTIONS (host 'localhost', port '5432', dbname 'maison_aurel_merge_stage_20261219_014200');
CREATE USER MAPPING FOR postgres
    SERVER maison_aurel_stage_source_20261219
    OPTIONS (user 'postgres', password '');
CREATE SCHEMA merge_stage_src;
IMPORT FOREIGN SCHEMA public
    LIMIT TO (
        avis, categorie_chambre, chambre, client, client_option, code_otp,
        comprendre, compte, consommer, employe, employe_compte, equipement,
        equiper, facture, forfait, fusion_archive_reservation_validation,
        hotel, journal_audit, offre, paiement, planning_shift, reclamation,
        reservation, role, role_permission, saison, sejour, service, tarifer
    )
    FROM SERVER maison_aurel_stage_source_20261219
    INTO merge_stage_src;

DO $$
DECLARE
    table_name text;
    mismatch_count bigint;
BEGIN
    FOREACH table_name IN ARRAY ARRAY[
        'avis', 'categorie_chambre', 'chambre', 'client', 'client_option',
        'code_otp', 'comprendre', 'compte', 'consommer', 'employe',
        'equipement', 'equiper', 'facture', 'forfait', 'hotel',
        'journal_audit', 'offre', 'paiement', 'planning_shift',
        'reclamation', 'reservation', 'role', 'role_permission',
        'saison', 'sejour', 'service', 'tarifer'
    ]
    LOOP
        EXECUTE format(
            'SELECT count(*) FROM (SELECT to_jsonb(a) FROM public.%I a EXCEPT SELECT to_jsonb(s) FROM merge_stage_src.%I s) d',
            table_name, table_name
        ) INTO mismatch_count;
        IF mismatch_count <> 0 THEN
            RAISE EXCEPTION 'Active table % has % row(s) missing or different in staging',
                table_name, mismatch_count;
        END IF;
    END LOOP;

    IF (SELECT count(*) FROM merge_stage_src.compte) <> 68
       OR (SELECT count(*) FROM merge_stage_src.client) <> 32
       OR (SELECT count(*) FROM merge_stage_src.employe) <> 27
       OR (SELECT count(*) FROM merge_stage_src.employe_compte) <> 36
       OR (SELECT count(*) FROM merge_stage_src.reservation) <> 24
       OR (SELECT count(*) FROM merge_stage_src.sejour) <> 20
       OR (SELECT count(*) FROM merge_stage_src.facture) <> 19
       OR (SELECT count(*) FROM merge_stage_src.paiement) <> 41
       OR (SELECT count(*) FROM merge_stage_src.consommer) <> 25
       OR (SELECT count(*) FROM merge_stage_src.avis) <> 13
       OR (SELECT count(*) FROM merge_stage_src.reclamation) <> 22
       OR (SELECT count(*) FROM merge_stage_src.client_option) <> 4
       OR (SELECT count(*) FROM merge_stage_src.planning_shift) <> 22
       OR (SELECT count(*) FROM merge_stage_src.fusion_archive_reservation_validation) <> 12
       OR (SELECT count(*) FROM merge_stage_src.journal_audit
           WHERE details->>'source_database' = 'maison_aurel_validation_20261218_142200') <> 80 THEN
        RAISE EXCEPTION 'Staging totals changed since the approved and tested merge';
    END IF;

    IF (SELECT count(*) FROM merge_stage_src.reservation s
        WHERE NOT EXISTS (SELECT 1 FROM public.reservation a WHERE a.num_reservation = s.num_reservation)) <> 4
       OR (SELECT count(*) FROM merge_stage_src.reservation s
           WHERE NOT EXISTS (SELECT 1 FROM public.reservation a WHERE a.num_reservation = s.num_reservation)
             AND s.statut = 'terminee') <> 3
       OR (SELECT count(*) FROM merge_stage_src.reservation s
           WHERE NOT EXISTS (SELECT 1 FROM public.reservation a WHERE a.num_reservation = s.num_reservation)
             AND s.statut = 'confirmee') <> 1
       OR (SELECT count(*) FROM merge_stage_src.paiement s
           WHERE NOT EXISTS (SELECT 1 FROM public.paiement a WHERE a.id_paiement = s.id_paiement)) <> 7
       OR EXISTS (
           SELECT 1
           FROM merge_stage_src.paiement p
           JOIN merge_stage_src.reservation r USING (num_reservation)
           WHERE NOT EXISTS (
               SELECT 1 FROM public.reservation a WHERE a.num_reservation = r.num_reservation
           )
             AND p.type_paiement = 'remboursement'
       ) THEN
        RAISE EXCEPTION 'New reservation or payment graph differs from the verified staging workflow';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM merge_stage_src.compte
        WHERE email = 'api-delete-test@invalid.test'
          AND statut <> 'desactive'
    ) OR EXISTS (
        SELECT 1
        FROM merge_stage_src.client
        WHERE email = 'api-delete-test@invalid.test'
          AND statut_compte <> 'supprime'
    ) THEN
        RAISE EXCEPTION 'The explicitly approved deleted test account state changed in staging';
    END IF;
END $$;

CREATE TEMP TABLE merge_new_reservation_status ON COMMIT DROP AS
SELECT s.num_reservation AS source_id, s.statut AS final_status
FROM merge_stage_src.reservation s
WHERE NOT EXISTS (
    SELECT 1 FROM public.reservation a WHERE a.num_reservation = s.num_reservation
);

CREATE TEMP TABLE merge_new_stay ON COMMIT DROP AS
SELECT s.num_sejour AS source_id
FROM merge_stage_src.sejour s
WHERE NOT EXISTS (
    SELECT 1 FROM public.sejour a WHERE a.num_sejour = s.num_sejour
);

INSERT INTO public.compte (
    id_compte, email, mot_de_passe, email_verifie, statut, date_creation
)
SELECT s.id_compte, s.email, s.mot_de_passe, s.email_verifie, s.statut, s.date_creation
FROM merge_stage_src.compte s
WHERE NOT EXISTS (
    SELECT 1 FROM public.compte a WHERE a.id_compte = s.id_compte
);

INSERT INTO public.client (
    id_client, id_compte, civilite, nom, prenom, email, telephone, pays,
    num_piece_identite, date_naissance, adresse, statut_compte
)
SELECT s.id_client, s.id_compte, s.civilite, s.nom, s.prenom, s.email, s.telephone,
       s.pays, s.num_piece_identite, s.date_naissance, s.adresse, s.statut_compte
FROM merge_stage_src.client s
WHERE NOT EXISTS (
    SELECT 1 FROM public.client a WHERE a.id_client = s.id_client
);

INSERT INTO public.employe (
    id_employe, id_compte, id_role, id_hotel, nom, prenom, telephone, date_embauche
)
SELECT s.id_employe, s.id_compte, s.id_role, s.id_hotel, s.nom, s.prenom,
       s.telephone, s.date_embauche
FROM merge_stage_src.employe s
WHERE NOT EXISTS (
    SELECT 1 FROM public.employe a WHERE a.id_employe = s.id_employe
);

CREATE TABLE public.employe_compte (
    id_employe integer NOT NULL REFERENCES public.employe ON DELETE CASCADE,
    id_compte integer NOT NULL UNIQUE REFERENCES public.compte ON DELETE CASCADE,
    principal boolean NOT NULL DEFAULT false,
    PRIMARY KEY (id_employe, id_compte)
);
CREATE UNIQUE INDEX employe_compte_un_compte_principal
    ON public.employe_compte (id_employe) WHERE principal;

INSERT INTO public.employe_compte (id_employe, id_compte, principal)
SELECT s.id_employe, s.id_compte, s.principal
FROM merge_stage_src.employe_compte s;

INSERT INTO public.reservation (
    num_reservation, id_client, id_categorie, num_chambre, id_forfait, id_employe,
    date_reservation, date_arrivee, date_depart, nb_adultes, nb_enfants, statut,
    montant_prevu, remarques, id_offre, montant_remise, annule_par, motif_annulation,
    date_annulation
)
SELECT s.num_reservation, s.id_client, s.id_categorie, s.num_chambre, s.id_forfait,
       s.id_employe, s.date_reservation, s.date_arrivee, s.date_depart, s.nb_adultes,
       s.nb_enfants, 'en_attente', s.montant_prevu, s.remarques, s.id_offre,
       s.montant_remise, s.annule_par, s.motif_annulation, s.date_annulation
FROM merge_stage_src.reservation s
JOIN merge_new_reservation_status n ON n.source_id = s.num_reservation;

INSERT INTO public.paiement (
    id_paiement, num_reservation, id_employe, date_paiement, montant, type_paiement,
    mode_paiement, id_paiement_origine, statut_remboursement,
    date_limite_remboursement, date_remboursement
)
SELECT s.id_paiement, s.num_reservation, s.id_employe, s.date_paiement, s.montant,
       s.type_paiement, s.mode_paiement, NULL, s.statut_remboursement,
       s.date_limite_remboursement, s.date_remboursement
FROM merge_stage_src.paiement s
WHERE s.id_paiement_origine IS NULL
  AND NOT EXISTS (
      SELECT 1 FROM public.paiement a WHERE a.id_paiement = s.id_paiement
  )
ORDER BY s.id_paiement;

INSERT INTO public.paiement (
    id_paiement, num_reservation, id_employe, date_paiement, montant, type_paiement,
    mode_paiement, id_paiement_origine, statut_remboursement,
    date_limite_remboursement, date_remboursement
)
SELECT s.id_paiement, s.num_reservation, s.id_employe, s.date_paiement, s.montant,
       s.type_paiement, s.mode_paiement, s.id_paiement_origine, s.statut_remboursement,
       s.date_limite_remboursement, s.date_remboursement
FROM merge_stage_src.paiement s
WHERE s.id_paiement_origine IS NOT NULL
  AND NOT EXISTS (
      SELECT 1 FROM public.paiement a WHERE a.id_paiement = s.id_paiement
  )
ORDER BY s.id_paiement;

DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM merge_new_reservation_status n
        JOIN public.reservation r ON r.num_reservation = n.source_id
        WHERE n.final_status IN ('confirmee', 'en_cours', 'terminee')
          AND r.statut <> 'confirmee'
    ) THEN
        RAISE EXCEPTION 'A new reservation requiring check-in lacks a validated deposit';
    END IF;
END $$;

INSERT INTO public.sejour (
    num_sejour, num_reservation, id_employe_arrivee, id_employe_depart,
    date_checkin, date_checkout
)
SELECT s.num_sejour, s.num_reservation, s.id_employe_arrivee, NULL,
       s.date_checkin, NULL
FROM merge_stage_src.sejour s
JOIN merge_new_stay n ON n.source_id = s.num_sejour;

INSERT INTO public.consommer (
    num_sejour, id_service, date_heure, quantite, prix_applique, statut,
    type_flux, id_commande, article, express
)
SELECT s.num_sejour, s.id_service, s.date_heure, s.quantite, s.prix_applique,
       s.statut, s.type_flux, s.id_commande, s.article, s.express
FROM merge_stage_src.consommer s
WHERE NOT EXISTS (
    SELECT 1
    FROM public.consommer a
    WHERE a.num_sejour = s.num_sejour
      AND a.id_service = s.id_service
      AND a.date_heure = s.date_heure
);

UPDATE public.sejour target
SET date_checkout = source_stay.date_checkout,
    id_employe_depart = source_stay.id_employe_depart
FROM merge_stage_src.sejour source_stay
JOIN merge_new_stay n ON n.source_id = source_stay.num_sejour
WHERE target.num_sejour = source_stay.num_sejour
  AND source_stay.date_checkout IS NOT NULL
  AND target.date_checkout IS NULL;

UPDATE public.reservation target
SET statut = 'en_cours'
FROM merge_new_reservation_status n
WHERE target.num_reservation = n.source_id
  AND n.final_status = 'en_cours'
  AND target.statut = 'confirmee';

UPDATE public.reservation target
SET statut = 'terminee'
FROM merge_new_reservation_status n
WHERE target.num_reservation = n.source_id
  AND n.final_status = 'terminee'
  AND target.statut = 'en_cours';

UPDATE public.chambre
SET etat = 'prete'
WHERE num_chambre IN (103, 104, 105)
  AND etat <> 'prete';

INSERT INTO public.facture (
    num_facture, num_sejour, date_emission, montant_nuitees, montant_services,
    montant_tva, montant_taxe_sejour, total_ttc
)
SELECT s.num_facture, s.num_sejour, s.date_emission, s.montant_nuitees,
       s.montant_services, s.montant_tva, s.montant_taxe_sejour, s.total_ttc
FROM merge_stage_src.facture s
WHERE NOT EXISTS (
    SELECT 1 FROM public.facture a WHERE a.num_facture = s.num_facture
);

INSERT INTO public.reclamation (
    id_reclamation, id_client, id_employe, type_concerne, message,
    date_reclamation, statut, type_interaction, nom_contact, email_contact
)
SELECT s.id_reclamation, s.id_client, s.id_employe, s.type_concerne, s.message,
       s.date_reclamation, s.statut, s.type_interaction, s.nom_contact, s.email_contact
FROM merge_stage_src.reclamation s
WHERE NOT EXISTS (
    SELECT 1 FROM public.reclamation a WHERE a.id_reclamation = s.id_reclamation
);

INSERT INTO public.client_option (
    id_client_option, id_client, code_option, id_categorie, valeur_texte,
    valeur_booleenne, actif, date_modification
)
SELECT s.id_client_option, s.id_client, s.code_option, s.id_categorie,
       s.valeur_texte, s.valeur_booleenne, s.actif, s.date_modification
FROM merge_stage_src.client_option s
WHERE NOT EXISTS (
    SELECT 1 FROM public.client_option a WHERE a.id_client_option = s.id_client_option
);

INSERT INTO public.planning_shift (
    id_shift, id_employe, jour, heure_debut, heure_fin, poste, statut, absence,
    motif_absence, id_employe_remplacant, date_creation
)
SELECT s.id_shift, s.id_employe, s.jour, s.heure_debut, s.heure_fin, s.poste,
       s.statut, s.absence, s.motif_absence, s.id_employe_remplacant, s.date_creation
FROM merge_stage_src.planning_shift s
WHERE NOT EXISTS (
    SELECT 1 FROM public.planning_shift a WHERE a.id_shift = s.id_shift
);

CREATE TABLE public.fusion_archive_reservation_validation (
    id_archive bigint GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    source_database text NOT NULL,
    source_reservation_id integer NOT NULL,
    target_reservation_id integer NOT NULL REFERENCES public.reservation (num_reservation),
    source_client_email text NOT NULL,
    reason text NOT NULL,
    snapshot jsonb NOT NULL,
    archived_at timestamp with time zone NOT NULL DEFAULT now(),
    UNIQUE (source_database, source_reservation_id)
);

INSERT INTO public.fusion_archive_reservation_validation (
    source_database, source_reservation_id, target_reservation_id,
    source_client_email, reason, snapshot, archived_at
)
SELECT s.source_database, s.source_reservation_id, s.target_reservation_id,
       s.source_client_email, s.reason, s.snapshot, s.archived_at
FROM merge_stage_src.fusion_archive_reservation_validation s;

INSERT INTO public.journal_audit (
    date_action, id_compte, utilisateur_base, action, entite, id_entite, details
)
SELECT s.date_action, s.id_compte, s.utilisateur_base, s.action, s.entite,
       s.id_entite, s.details
FROM merge_stage_src.journal_audit s
WHERE s.details->>'source_database' = 'maison_aurel_validation_20261218_142200';

DO $$
BEGIN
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
       OR (SELECT count(*) FROM public.fusion_archive_reservation_validation) <> 12
       OR (SELECT count(*) FROM public.journal_audit
           WHERE details->>'source_database' = 'maison_aurel_validation_20261218_142200') <> 80 THEN
        RAISE EXCEPTION 'Active merge totals differ from the approved staging result';
    END IF;

    IF (SELECT count(*) FROM public.compte WHERE statut = 'actif' AND email_verifie) <> 67
       OR (SELECT count(*) FROM public.compte
           WHERE email = 'api-delete-test@invalid.test' AND statut = 'desactive') <> 1
       OR (SELECT count(*) FROM public.client
           WHERE email = 'api-delete-test@invalid.test' AND statut_compte = 'supprime') <> 1 THEN
        RAISE EXCEPTION 'The approved account status and soft-deletion states were not preserved';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM merge_new_reservation_status n
        JOIN public.reservation r ON r.num_reservation = n.source_id
        WHERE r.statut IS DISTINCT FROM n.final_status
    ) THEN
        RAISE EXCEPTION 'A newly imported reservation did not reach its verified staging status';
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.chambre
        WHERE num_chambre IN (103, 104, 105) AND etat <> 'prete'
    ) THEN
        RAISE EXCEPTION 'Approved active room states for rooms 103-105 were not preserved';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public.reservation a
        JOIN public.reservation b
          ON a.num_reservation < b.num_reservation
         AND a.num_chambre = b.num_chambre
         AND daterange(a.date_arrivee, a.date_depart, '[)')
             && daterange(b.date_arrivee, b.date_depart, '[)')
        WHERE a.num_chambre IS NOT NULL
          AND a.statut IN ('en_attente', 'confirmee', 'en_cours')
          AND b.statut IN ('en_attente', 'confirmee', 'en_cours')
    ) THEN
        RAISE EXCEPTION 'Active room-date capacity overlaps after the import';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public.reservation r
        JOIN public.sejour s USING (num_reservation)
        JOIN public.facture f USING (num_sejour)
        LEFT JOIN public.paiement p USING (num_reservation)
        WHERE r.statut = 'terminee'
        GROUP BY r.num_reservation, f.total_ttc
        HAVING f.total_ttc <> COALESCE(SUM(
            CASE WHEN p.type_paiement = 'remboursement' THEN -p.montant ELSE p.montant END
        ), 0)
    ) THEN
        RAISE EXCEPTION 'A completed stay has a non-zero invoice balance';
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.employe e
        WHERE NOT EXISTS (
            SELECT 1 FROM public.employe_compte ec
            WHERE ec.id_employe = e.id_employe
              AND ec.id_compte = e.id_compte
              AND ec.principal
        )
    ) THEN
        RAISE EXCEPTION 'An employee has no principal account link';
    END IF;

    IF EXISTS (
        SELECT lower(email) FROM public.compte
        GROUP BY lower(email) HAVING count(*) > 1
    ) THEN
        RAISE EXCEPTION 'Duplicate account emails found after import';
    END IF;

    IF EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE connamespace = 'public'::regnamespace
          AND contype = 'f'
          AND NOT convalidated
    ) THEN
        RAISE EXCEPTION 'An unvalidated foreign key remains after import';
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
SELECT setval(pg_get_serial_sequence('public.fusion_archive_reservation_validation', 'id_archive'),
              COALESCE(max(id_archive), 1), max(id_archive) IS NOT NULL)
FROM public.fusion_archive_reservation_validation;

DROP SCHEMA merge_stage_src CASCADE;
DROP USER MAPPING FOR postgres SERVER maison_aurel_stage_source_20261219;
DROP SERVER maison_aurel_stage_source_20261219;
DROP EXTENSION postgres_fdw;

COMMIT;
