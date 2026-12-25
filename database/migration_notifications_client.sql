-- Persistence structure for client notifications.

BEGIN;

CREATE TABLE IF NOT EXISTS notification_client (
  id_notification bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  id_client integer NOT NULL REFERENCES client(id_client) ON DELETE RESTRICT,
  type_notification varchar(32) NOT NULL,
  titre varchar(160) NOT NULL,
  message varchar(1500) NOT NULL,
  lien varchar(255),
  source_type varchar(32),
  source_id varchar(64),
  date_creation timestamp NOT NULL DEFAULT now(),
  date_lecture timestamp,
  CONSTRAINT uq_notification_client_source UNIQUE (id_client, source_type, source_id)
);

CREATE INDEX IF NOT EXISTS idx_notification_client_recent
  ON notification_client(id_client, date_creation DESC);

CREATE INDEX IF NOT EXISTS idx_notification_client_unread
  ON notification_client(id_client, date_lecture)
  WHERE date_lecture IS NULL;

COMMIT;
