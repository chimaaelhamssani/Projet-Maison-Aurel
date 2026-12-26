ALTER TABLE hotel ADD COLUMN IF NOT EXISTS horaires TEXT;
UPDATE hotel
SET adresse='12 rue des Lumières',
    ville='75004 Paris',
    telephone='+33 1 99 00 00 00',
    email='reservation@maison-aurel.fr',
    horaires='Réception 24 h/24 · Petit-déjeuner 7 h – 11 h · Spa 6 h 30 – 21 h · Rooftop jeudi–dimanche, dès 17 h'
WHERE id_hotel=1;
CREATE TABLE IF NOT EXISTS images_used (
  id SERIAL PRIMARY KEY,
  image_id VARCHAR(120) UNIQUE NOT NULL,
  source_url TEXT,
  section VARCHAR(100),
  used_at TIMESTAMP DEFAULT NOW()
);
SELECT id_hotel, nom, adresse, ville, telephone, email, horaires FROM hotel;
