\set ON_ERROR_STOP on
\getenv admin_password MAISON_AUREL_ADMIN_PASSWORD

\if :{?admin_password}
\else
\echo 'MAISON_AUREL_ADMIN_PASSWORD is required.'
\quit 3
\endif

SELECT (length(:'admin_password') >= 12 AND :'admin_password' ~ '[0-9]')
       AS admin_password_valid
\gset
\if :admin_password_valid
\else
\echo 'Admin password must be at least 12 characters and contain a digit.'
\quit 3
\endif

SELECT NOT EXISTS (
  SELECT 1
  FROM public.employe e
  JOIN public.role r ON r.id_role=e.id_role
  WHERE r.code_role='admin'
) AS seed_allowed
\gset
\if :seed_allowed
\else
\echo 'Refusing to seed an admin: an admin employee already exists.'
\quit 3
\endif

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;

INSERT INTO public.compte(email, mot_de_passe, email_verifie, statut)
VALUES (
  'admin@maison-aurel.test',
  crypt(:'admin_password', gen_salt('bf', 12)),
  true,
  'actif'
)
RETURNING id_compte
\gset

INSERT INTO public.employe(id_compte, id_role, id_hotel, nom, prenom, telephone, date_embauche)
SELECT :id_compte, r.id_role, h.id_hotel, 'Administrateur', 'Initial', NULL, current_date
FROM public.role r
CROSS JOIN public.hotel h
WHERE r.code_role = 'admin'
  AND h.id_hotel = 1
RETURNING id_employe
\gset

INSERT INTO public.employe_compte(id_employe, id_compte, principal)
VALUES (:id_employe, :id_compte, true);
