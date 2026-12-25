-- Test database only: never run against production or the active database.
-- Run with: psql -v ON_ERROR_STOP=1 -d maison_aurel_test_client_20261224 -f database/reset_passwords_test_accounts.sql
-- This script is generated for review and has not been executed.

BEGIN;

DO $reset_test_passwords$
DECLARE
  eligible_count integer;
  updated_count integer;
  verified_count integer;
BEGIN
  IF current_database() <> 'maison_aurel_test_client_20261224' THEN
    RAISE EXCEPTION 'Refusing password reset outside the designated test database.';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM pg_extension e
    JOIN pg_namespace n ON n.oid = e.extnamespace
    WHERE e.extname = 'pgcrypto'
      AND n.nspname = 'public'
  ) THEN
    RAISE EXCEPTION 'pgcrypto is not installed in the expected schema; no account was changed.';
  END IF;

  SELECT count(*)
  INTO eligible_count
  FROM public.compte
  WHERE statut = 'actif'
    AND email_verifie IS TRUE;

  IF eligible_count <> 65 THEN
    RAISE EXCEPTION 'Expected 65 active, verified test accounts; found %. No account was changed.', eligible_count;
  END IF;

  UPDATE public.compte
  SET mot_de_passe = public.crypt('Test1234!', public.gen_salt('bf', 12))
  WHERE statut = 'actif'
    AND email_verifie IS TRUE;

  GET DIAGNOSTICS updated_count = ROW_COUNT;
  IF updated_count <> 65 THEN
    RAISE EXCEPTION 'Expected to update 65 test accounts; updated %. Transaction will roll back.', updated_count;
  END IF;

  SELECT count(*)
  INTO verified_count
  FROM public.compte
  WHERE statut = 'actif'
    AND email_verifie IS TRUE
    AND public.crypt('Test1234!', mot_de_passe) = mot_de_passe;

  IF verified_count <> 65 THEN
    RAISE EXCEPTION 'Post-update password verification failed for % accounts. Transaction will roll back.', 65 - verified_count;
  END IF;

  RAISE NOTICE 'Reset and verified % active, verified test accounts.', updated_count;
END
$reset_test_passwords$;

COMMIT;
