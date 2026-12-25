SET search_path = public, pg_catalog;

DO $migration$
BEGIN
  IF to_regclass('public.parametre') IS NULL THEN
    RAISE NOTICE 'parametre already absent';
    RETURN;
  END IF;

  IF EXISTS (SELECT 1 FROM public.parametre LIMIT 1) THEN
    RAISE EXCEPTION
      'Refusing to remove non-empty public.parametre; review and migrate its rows first';
  END IF;

  DROP TABLE public.parametre;
  RAISE NOTICE 'Removed empty orphan table public.parametre';
END
$migration$;
