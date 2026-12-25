-- Align reservation-trigger inventory with f_chambres_disponibles.
-- 'sale' rooms can be booked; 'hors_service' rooms remain excluded.
BEGIN;

DO $$
DECLARE
  function_definition text;
  old_inventory_predicate text :=
    'WHERE id_categorie = NEW.id_categorie AND etat IN (''prete'', ''occupee'')';
  new_inventory_predicate text :=
    'WHERE id_categorie = NEW.id_categorie AND etat IN (''prete'', ''sale'', ''occupee'')';
BEGIN
  SELECT pg_get_functiondef(p.oid)
    INTO function_definition
    FROM pg_proc p
   WHERE p.pronamespace = 'public'::regnamespace
     AND p.proname = 'trg_controle_reservation'
     AND p.prokind = 'f'
   LIMIT 1;

  IF function_definition IS NULL THEN
    RAISE EXCEPTION 'public.trg_controle_reservation() is missing';
  ELSIF position(new_inventory_predicate IN function_definition) > 0 THEN
    RETURN;
  ELSIF position(old_inventory_predicate IN function_definition) = 0 THEN
    RAISE EXCEPTION 'The expected inventory predicate was not found in trg_controle_reservation()';
  END IF;

  function_definition := replace(
    function_definition, old_inventory_predicate, new_inventory_predicate);
  EXECUTE function_definition;
END
$$;

COMMIT;
