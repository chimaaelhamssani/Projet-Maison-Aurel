BEGIN;

CREATE TABLE IF NOT EXISTS employe_compte (
  id_employe   INT NOT NULL REFERENCES employe ON DELETE CASCADE,
  id_compte    INT NOT NULL UNIQUE REFERENCES compte ON DELETE CASCADE,
  principal    BOOLEAN NOT NULL DEFAULT FALSE,
  PRIMARY KEY (id_employe, id_compte)
);

CREATE UNIQUE INDEX IF NOT EXISTS employe_compte_un_compte_principal
  ON employe_compte (id_employe) WHERE principal;

INSERT INTO employe_compte (id_employe, id_compte, principal)
SELECT id_employe, id_compte, TRUE
FROM employe
ON CONFLICT (id_employe, id_compte) DO NOTHING;

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM employe e
    LEFT JOIN employe_compte ec
      ON ec.id_employe=e.id_employe
     AND ec.id_compte=e.id_compte
     AND ec.principal
    WHERE ec.id_compte IS NULL
  ) THEN
    RAISE EXCEPTION 'Chaque employé existant doit garder son compte principal.';
  END IF;
END
$$;

COMMIT;
