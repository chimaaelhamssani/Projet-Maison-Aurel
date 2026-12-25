-- =====================================================================
--  MAISON AUREL - Gestion d'un etablissement hotelier (Sujet 3)
--  SGBD : PostgreSQL 14+   |  Auteur : Chaimaa Elhamssani - ENSA Khouribga
--  Execution :  createdb maison_aurel
--               psql -d maison_aurel -v ON_ERROR_STOP=1 -f maison_aurel.sql
-- =====================================================================
SET client_encoding = 'UTF8';
CREATE EXTENSION IF NOT EXISTS btree_gist;   -- anti-chevauchement
CREATE EXTENSION IF NOT EXISTS pgcrypto;     -- hachage des mots de passe

-- ========================= 1. TABLES ==================================
CREATE TABLE hotel (
  id_hotel      SERIAL PRIMARY KEY,
  nom           VARCHAR(100) NOT NULL,
  adresse       VARCHAR(200) NOT NULL,
  ville         VARCHAR(60)  NOT NULL,
  telephone     VARCHAR(20)  NOT NULL,
  email         VARCHAR(120) NOT NULL UNIQUE,
  taxe_sejour   NUMERIC(6,2) NOT NULL CHECK (taxe_sejour >= 0),
  taux_tva      NUMERIC(4,2) NOT NULL CHECK (taux_tva BETWEEN 0 AND 30),
  taux_acompte  NUMERIC(4,2) NOT NULL DEFAULT 30 CHECK (taux_acompte BETWEEN 0 AND 100)
);

CREATE TABLE categorie_chambre (
  id_categorie  SERIAL PRIMARY KEY,
  id_hotel      INT NOT NULL REFERENCES hotel,
  libelle       VARCHAR(60)  NOT NULL,
  description   TEXT         NOT NULL,
  capacite      SMALLINT     NOT NULL CHECK (capacite BETWEEN 1 AND 10),
  superficie    SMALLINT     NOT NULL CHECK (superficie > 0),
  type_lit      VARCHAR(60)  NOT NULL,
  prix_base     NUMERIC(8,2) NOT NULL CHECK (prix_base > 0),
  image         VARCHAR(200),
  UNIQUE (id_hotel, libelle)
);

CREATE TABLE saison (
  id_saison     SERIAL PRIMARY KEY,
  libelle       VARCHAR(60) NOT NULL UNIQUE,
  date_debut    DATE NOT NULL,
  date_fin      DATE NOT NULL,
  CHECK (date_fin >= date_debut),
  EXCLUDE USING gist (daterange(date_debut, date_fin, '[]') WITH &&)
);

CREATE TABLE tarifer (
  id_categorie  INT NOT NULL REFERENCES categorie_chambre,
  id_saison     INT NOT NULL REFERENCES saison,
  prix_nuit     NUMERIC(8,2) NOT NULL CHECK (prix_nuit > 0),
  PRIMARY KEY (id_categorie, id_saison)
);

CREATE TABLE chambre (
  num_chambre   INT PRIMARY KEY,
  id_categorie  INT NOT NULL REFERENCES categorie_chambre,
  etage         SMALLINT NOT NULL CHECK (etage >= 0),
  etat          VARCHAR(20) NOT NULL DEFAULT 'prete'
                CHECK (etat IN ('prete','occupee','sale','propre','inspectee','hors_service'))
);

CREATE TABLE equipement (
  id_equipement SERIAL PRIMARY KEY,
  libelle       VARCHAR(60) NOT NULL UNIQUE,
  type_equipement VARCHAR(30) NOT NULL
);

CREATE TABLE equiper (
  id_categorie  INT NOT NULL REFERENCES categorie_chambre ON DELETE CASCADE,
  id_equipement INT NOT NULL REFERENCES equipement,
  quantite      SMALLINT NOT NULL DEFAULT 1 CHECK (quantite > 0),
  PRIMARY KEY (id_categorie, id_equipement)
);

CREATE TABLE compte (
  id_compte      SERIAL PRIMARY KEY,
  email          VARCHAR(120) NOT NULL UNIQUE,
  mot_de_passe   VARCHAR(100) NOT NULL,           -- hache (bcrypt), jamais en clair
  email_verifie  BOOLEAN NOT NULL DEFAULT FALSE,
  statut         VARCHAR(12) NOT NULL DEFAULT 'actif'
                 CHECK (statut IN ('actif','bloque','desactive')),
  date_creation  TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE code_otp (
  id_code        SERIAL PRIMARY KEY,
  id_compte      INT NOT NULL REFERENCES compte ON DELETE CASCADE,
  code_hache     VARCHAR(100) NOT NULL,
  usage_code     VARCHAR(20) NOT NULL CHECK (usage_code IN ('inscription','mot_de_passe')),
  date_expiration TIMESTAMP NOT NULL,
  nb_tentatives  SMALLINT NOT NULL DEFAULT 0 CHECK (nb_tentatives BETWEEN 0 AND 5),
  utilise        BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE role (
  id_role       SERIAL PRIMARY KEY,
  code_role     VARCHAR(20) NOT NULL UNIQUE,
  libelle       VARCHAR(60) NOT NULL,
  departement   VARCHAR(40) NOT NULL
);

CREATE TABLE employe (
  id_employe    SERIAL PRIMARY KEY,
  id_compte     INT NOT NULL UNIQUE REFERENCES compte,
  id_role       INT NOT NULL REFERENCES role,
  id_hotel      INT NOT NULL REFERENCES hotel,
  nom           VARCHAR(60) NOT NULL,
  prenom        VARCHAR(60) NOT NULL,
  telephone     VARCHAR(20),
  date_embauche DATE NOT NULL
);

CREATE TABLE employe_compte (
  id_employe   INT NOT NULL REFERENCES employe ON DELETE CASCADE,
  id_compte    INT NOT NULL UNIQUE REFERENCES compte ON DELETE CASCADE,
  principal    BOOLEAN NOT NULL DEFAULT FALSE,
  PRIMARY KEY (id_employe, id_compte)
);
CREATE UNIQUE INDEX employe_compte_un_compte_principal
  ON employe_compte (id_employe) WHERE principal;

CREATE TABLE client (
  id_client     SERIAL PRIMARY KEY,
  id_compte     INT UNIQUE REFERENCES compte,      -- NULL : client sans compte en ligne
  civilite      VARCHAR(5) CHECK (civilite IN ('M.','Mme')),
  nom           VARCHAR(60) NOT NULL,
  prenom        VARCHAR(60) NOT NULL,
  email         VARCHAR(120) NOT NULL UNIQUE,
  telephone     VARCHAR(20) NOT NULL,
  pays          VARCHAR(60) NOT NULL,
  type_client   VARCHAR(20) NOT NULL DEFAULT 'STANDARD',
  num_piece_identite VARCHAR(30)
);

CREATE TABLE forfait (
  id_forfait    SERIAL PRIMARY KEY,
  id_hotel      INT NOT NULL REFERENCES hotel,
  libelle       VARCHAR(80) NOT NULL UNIQUE,
  description   TEXT NOT NULL,
  prix          NUMERIC(8,2) NOT NULL CHECK (prix >= 0)
);

CREATE TABLE service (
  id_service    SERIAL PRIMARY KEY,
  id_hotel      INT NOT NULL REFERENCES hotel,
  libelle       VARCHAR(80) NOT NULL UNIQUE,
  type_service  VARCHAR(20) NOT NULL
                CHECK (type_service IN ('restaurant','spa','blanchisserie','chambre','reception','autre')),
  prix_unitaire NUMERIC(8,2) NOT NULL CHECK (prix_unitaire >= 0),
  disponible    BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE comprendre (
  id_forfait    INT NOT NULL REFERENCES forfait ON DELETE CASCADE,
  id_service    INT NOT NULL REFERENCES service,
  quantite_incluse SMALLINT NOT NULL CHECK (quantite_incluse > 0),
  PRIMARY KEY (id_forfait, id_service)
);

CREATE TABLE offre (
  id_offre      SERIAL PRIMARY KEY,
  id_hotel      INT NOT NULL REFERENCES hotel,
  code_offre    VARCHAR(20) NOT NULL UNIQUE,
  titre         VARCHAR(100) NOT NULL,
  description   TEXT NOT NULL,
  taux_remise   NUMERIC(4,2) NOT NULL DEFAULT 0 CHECK (taux_remise BETWEEN 0 AND 90),
  date_debut    DATE NOT NULL,
  date_fin      DATE NOT NULL,
  image         VARCHAR(200),
  nuits_minimum SMALLINT NOT NULL DEFAULT 1 CHECK (nuits_minimum > 0),
  points_requis INT NOT NULL DEFAULT 0 CHECK (points_requis >= 0),
  CHECK (date_fin >= date_debut)
);

CREATE TABLE reservation (
  num_reservation  SERIAL PRIMARY KEY,
  id_client        INT NOT NULL REFERENCES client,
  id_categorie     INT NOT NULL REFERENCES categorie_chambre,
  num_chambre      INT REFERENCES chambre,
  id_forfait       INT REFERENCES forfait,
  id_employe       INT REFERENCES employe,          -- NULL : reservation faite en ligne
  date_reservation TIMESTAMP NOT NULL DEFAULT now(),
  date_arrivee     DATE NOT NULL,
  date_depart      DATE NOT NULL,
  nb_adultes       SMALLINT NOT NULL CHECK (nb_adultes >= 1),
  nb_enfants       SMALLINT NOT NULL DEFAULT 0 CHECK (nb_enfants >= 0),
  statut           VARCHAR(12) NOT NULL DEFAULT 'en_attente'
                   CHECK (statut IN ('en_attente','confirmee','en_cours','terminee','annulee')),
  montant_prevu    NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (montant_prevu >= 0),
  remarques        TEXT,
  CHECK (date_depart > date_arrivee),
  -- une meme chambre ne peut pas etre attribuee a deux sejours qui se chevauchent
  EXCLUDE USING gist (num_chambre WITH =, daterange(date_arrivee, date_depart) WITH &&)
    WHERE (statut IN ('en_attente','confirmee','en_cours'))
);

CREATE TABLE sejour (
  num_sejour       SERIAL PRIMARY KEY,
  num_reservation  INT NOT NULL UNIQUE REFERENCES reservation,
  id_employe_arrivee INT NOT NULL REFERENCES employe,
  id_employe_depart  INT REFERENCES employe,
  date_checkin     TIMESTAMP NOT NULL DEFAULT now(),
  date_checkout    TIMESTAMP,
  CHECK (date_checkout IS NULL OR date_checkout >= date_checkin),
  CHECK ((date_checkout IS NULL) = (id_employe_depart IS NULL))
);

CREATE TABLE consommer (
  num_sejour     INT NOT NULL REFERENCES sejour,
  id_service     INT NOT NULL REFERENCES service,
  date_heure     TIMESTAMP NOT NULL DEFAULT clock_timestamp(),
  quantite       SMALLINT NOT NULL CHECK (quantite > 0),
  prix_applique  NUMERIC(8,2) NOT NULL CHECK (prix_applique >= 0),
  statut         VARCHAR(10) NOT NULL DEFAULT 'demandee'
                 CHECK (statut IN ('demandee','en_cours','livree','annulee')),
  PRIMARY KEY (num_sejour, id_service, date_heure)
);

CREATE TABLE facture (
  num_facture     SERIAL PRIMARY KEY,
  num_sejour      INT NOT NULL UNIQUE REFERENCES sejour,
  date_emission   TIMESTAMP NOT NULL DEFAULT now(),
  montant_nuitees NUMERIC(10,2) NOT NULL CHECK (montant_nuitees >= 0),
  montant_services NUMERIC(10,2) NOT NULL CHECK (montant_services >= 0),
  montant_tva     NUMERIC(10,2) NOT NULL CHECK (montant_tva >= 0),
  montant_taxe_sejour NUMERIC(10,2) NOT NULL CHECK (montant_taxe_sejour >= 0),
  total_ttc       NUMERIC(10,2) NOT NULL CHECK (total_ttc >= 0)
);

CREATE TABLE paiement (
  id_paiement     SERIAL PRIMARY KEY,
  num_reservation INT NOT NULL REFERENCES reservation,
  id_employe      INT REFERENCES employe,          -- NULL : paiement en ligne
  date_paiement   TIMESTAMP NOT NULL DEFAULT now(),
  montant         NUMERIC(10,2) NOT NULL CHECK (montant > 0),
  type_paiement   VARCHAR(10) NOT NULL CHECK (type_paiement IN ('acompte','solde')),
  mode_paiement   VARCHAR(10) NOT NULL CHECK (mode_paiement IN ('carte','especes','virement'))
);

CREATE TABLE avis (
  id_avis       SERIAL PRIMARY KEY,
  num_sejour    INT NOT NULL UNIQUE REFERENCES sejour,
  note          SMALLINT NOT NULL CHECK (note BETWEEN 1 AND 5),
  commentaire   TEXT,
  date_avis     DATE NOT NULL DEFAULT CURRENT_DATE
);

CREATE TABLE reclamation (
  id_reclamation SERIAL PRIMARY KEY,
  id_client      INT REFERENCES client,
  id_employe     INT REFERENCES employe,
  type_concerne  VARCHAR(20) NOT NULL,
  message        VARCHAR(1500) NOT NULL,
  date_reclamation TIMESTAMP NOT NULL DEFAULT now(),
  statut         VARCHAR(10) NOT NULL DEFAULT 'ouverte'
                 CHECK (statut IN ('ouverte','en_cours','resolue')),
  type_interaction VARCHAR(15) NOT NULL DEFAULT 'reclamation'
                   CHECK (type_interaction IN ('reclamation','remarque','contact','newsletter')),
  nom_contact    VARCHAR(120),
  email_contact  VARCHAR(120),
  consentement   BOOLEAN,
  CHECK (id_client IS NOT NULL OR (
    type_interaction IN ('contact','newsletter')
    AND length(trim(coalesce(nom_contact,''))) > 0
    AND length(trim(coalesce(email_contact,''))) > 0
  ))
);

CREATE INDEX idx_reservation_dates ON reservation (date_arrivee, date_depart);
CREATE INDEX idx_reservation_client ON reservation (id_client);
CREATE INDEX idx_reclamation_client_type_date ON reclamation
  (id_client,type_interaction,date_reclamation DESC);

-- ========================= 2. FONCTIONS ===============================
-- Cout des nuitees : tarif de la saison qui couvre chaque nuit, sinon prix de base.
CREATE FUNCTION f_prix_nuitees(p_categorie INT, p_arrivee DATE, p_depart DATE)
RETURNS NUMERIC LANGUAGE sql STABLE AS $$
  SELECT COALESCE(SUM(COALESCE(t.prix_nuit, c.prix_base)), 0)
  FROM generate_series(p_arrivee::timestamp, p_depart::timestamp - interval '1 day', interval '1 day') AS n(nuit)
  JOIN categorie_chambre c ON c.id_categorie = p_categorie
  LEFT JOIN (tarifer t JOIN saison s ON s.id_saison = t.id_saison)
         ON t.id_categorie = c.id_categorie AND n.nuit::date BETWEEN s.date_debut AND s.date_fin
$$;

-- Recherche des chambres libres sur une periode.
CREATE FUNCTION f_chambres_disponibles(p_arrivee DATE, p_depart DATE, p_personnes INT DEFAULT 1)
RETURNS TABLE (num_chambre INT, categorie VARCHAR, etage SMALLINT, capacite SMALLINT, prix_total NUMERIC)
LANGUAGE sql STABLE AS $$
  WITH capacite_chambre AS (
    SELECT c.id_categorie,
           COUNT(ch.num_chambre)::BIGINT AS chambres_utilisables,
           f_prix_nuitees(c.id_categorie,p_arrivee,p_depart) AS prix
    FROM categorie_chambre c
    JOIN chambre ch USING (id_categorie)
    WHERE ch.etat IN ('prete','occupee')
      AND c.capacite >= p_personnes
    GROUP BY c.id_categorie
  ),
  reservations_actives AS (
    SELECT r.id_categorie, COUNT(*)::BIGINT AS reservations
    FROM reservation r
    WHERE r.statut IN ('en_attente','confirmee','en_cours')
      AND r.date_arrivee < p_depart
      AND r.date_depart > p_arrivee
    GROUP BY r.id_categorie
  )
  SELECT ch.num_chambre,c.libelle,ch.etage,c.capacite,cc.prix
  FROM chambre ch
  JOIN categorie_chambre c USING (id_categorie)
  JOIN capacite_chambre cc USING (id_categorie)
  LEFT JOIN reservations_actives ra USING (id_categorie)
  WHERE ch.etat = 'prete'
    AND COALESCE(ra.reservations,0) < cc.chambres_utilisables
    AND NOT EXISTS (
      SELECT 1 FROM reservation r
      WHERE r.num_chambre = ch.num_chambre
        AND r.statut IN ('en_attente','confirmee','en_cours')
        AND r.date_arrivee < p_depart
        AND r.date_depart > p_arrivee
    )
  ORDER BY c.libelle,ch.num_chambre
$$;

-- ========================= 3. TRIGGERS ================================
-- T1 : controle des regles d'une reservation + calcul du montant prevu.
CREATE FUNCTION trg_controle_reservation() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_cap INT; v_total INT; v_pris INT;
BEGIN
  IF NEW.statut = 'annulee' THEN RETURN NEW; END IF;
  -- verrou sur la categorie : evite deux reservations simultanees de la derniere chambre
  SELECT capacite INTO v_cap FROM categorie_chambre WHERE id_categorie = NEW.id_categorie FOR UPDATE;
  IF NEW.nb_adultes + NEW.nb_enfants > v_cap THEN
    RAISE EXCEPTION 'Capacite depassee : % personnes maximum', v_cap;
  END IF;
  IF NEW.num_chambre IS NOT NULL AND NOT EXISTS (
       SELECT 1 FROM chambre WHERE num_chambre = NEW.num_chambre
         AND id_categorie = NEW.id_categorie AND etat <> 'hors_service') THEN
    RAISE EXCEPTION 'La chambre % est hors service ou d''une autre categorie', NEW.num_chambre;
  END IF;
  IF TG_OP = 'INSERT' OR (NEW.date_arrivee, NEW.date_depart, NEW.id_categorie)
       IS DISTINCT FROM (OLD.date_arrivee, OLD.date_depart, OLD.id_categorie) THEN
    SELECT COUNT(*) INTO v_total FROM chambre
      WHERE id_categorie = NEW.id_categorie AND etat IN ('prete','occupee');
    -- pire nuit de la periode demandee
    SELECT COALESCE(MAX(occupees), 0) INTO v_pris FROM (
      SELECT COUNT(r.num_reservation) AS occupees
      FROM generate_series(NEW.date_arrivee::timestamp, NEW.date_depart::timestamp - interval '1 day', interval '1 day') n(nuit)
      LEFT JOIN reservation r ON r.id_categorie = NEW.id_categorie
        AND r.statut IN ('en_attente','confirmee','en_cours')
        AND r.num_reservation <> NEW.num_reservation
        AND n.nuit::date >= r.date_arrivee AND n.nuit::date < r.date_depart
      GROUP BY n.nuit) q;
    IF v_pris >= v_total THEN
      RAISE EXCEPTION 'Aucune chambre de cette categorie disponible sur la periode';
    END IF;
    NEW.montant_prevu := f_prix_nuitees(NEW.id_categorie, NEW.date_arrivee, NEW.date_depart)
      + COALESCE((SELECT prix FROM forfait WHERE id_forfait = NEW.id_forfait), 0);
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER t_reservation BEFORE INSERT OR UPDATE ON reservation
  FOR EACH ROW EXECUTE FUNCTION trg_controle_reservation();

-- T2 : check-in / check-out mettent a jour la reservation et la chambre.
CREATE FUNCTION trg_sejour() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE r reservation%ROWTYPE;
BEGIN
  SELECT * INTO r FROM reservation WHERE num_reservation = NEW.num_reservation;
  IF TG_OP = 'INSERT' THEN
    IF r.statut <> 'confirmee' OR r.num_chambre IS NULL THEN
      RAISE EXCEPTION 'Check-in : reservation confirmee et chambre attribuee obligatoires';
    END IF;
    UPDATE reservation SET statut = 'en_cours' WHERE num_reservation = r.num_reservation;
    UPDATE chambre SET etat = 'occupee' WHERE num_chambre = r.num_chambre;
  END IF;
  IF NEW.date_checkout IS NOT NULL THEN
    UPDATE reservation SET statut = 'terminee' WHERE num_reservation = r.num_reservation;
    UPDATE chambre SET etat = 'sale' WHERE num_chambre = r.num_chambre;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER t_sejour AFTER INSERT OR UPDATE OF date_checkout ON sejour
  FOR EACH ROW EXECUTE FUNCTION trg_sejour();

-- T3 : une consommation n'est ajoutee que sur un sejour en cours, au prix du jour.
CREATE FUNCTION trg_consommation() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF EXISTS (SELECT 1 FROM sejour WHERE num_sejour = NEW.num_sejour AND date_checkout IS NOT NULL) THEN
    RAISE EXCEPTION 'Sejour cloture : consommation refusee';
  END IF;
  IF NEW.prix_applique IS NULL THEN
    SELECT prix_unitaire INTO NEW.prix_applique FROM service WHERE id_service = NEW.id_service;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER t_consommation BEFORE INSERT ON consommer
  FOR EACH ROW EXECUTE FUNCTION trg_consommation();

-- Generation de la facture finale (prix TTC ; la TVA affichee est la part incluse).
CREATE FUNCTION f_generer_facture(p_sejour INT) RETURNS facture LANGUAGE plpgsql AS $$
DECLARE f facture%ROWTYPE; v_nuit NUMERIC; v_serv NUMERIC; v_taxe NUMERIC; v_tva NUMERIC;
BEGIN
  SELECT r.montant_prevu,
         h.taxe_sejour * (r.nb_adultes + r.nb_enfants) * (r.date_depart - r.date_arrivee),
         h.taux_tva
    INTO v_nuit, v_taxe, v_tva
  FROM sejour s
  JOIN reservation r USING (num_reservation)
  JOIN categorie_chambre c USING (id_categorie)
  JOIN hotel h USING (id_hotel)
  WHERE s.num_sejour = p_sejour AND s.date_checkout IS NOT NULL;
  IF NOT FOUND THEN RAISE EXCEPTION 'Sejour % introuvable', p_sejour; END IF;
  SELECT * INTO f FROM facture WHERE num_sejour = p_sejour;
  IF FOUND THEN RETURN f; END IF;
  SELECT COALESCE(SUM(quantite * prix_applique), 0) INTO v_serv
    FROM consommer WHERE num_sejour = p_sejour AND statut = 'livree';
  INSERT INTO facture (num_sejour, montant_nuitees, montant_services, montant_tva, montant_taxe_sejour, total_ttc)
  VALUES (p_sejour, v_nuit, v_serv,
          ROUND((v_nuit + v_serv) * v_tva / (100 + v_tva), 2), v_taxe, v_nuit + v_serv + v_taxe)
  ON CONFLICT (num_sejour) DO NOTHING;
  SELECT * INTO f FROM facture WHERE num_sejour = p_sejour;
  RETURN f;
END $$;

-- ========================= 4. VUES ====================================
CREATE VIEW v_note_sejour AS
SELECT s.num_sejour, r.num_reservation, cl.nom, cl.prenom, r.num_chambre,
       r.montant_prevu AS montant_nuitees,
       COALESCE((SELECT SUM(quantite*prix_applique) FROM consommer c
                 WHERE c.num_sejour = s.num_sejour AND c.statut = 'livree'), 0) AS montant_services,
       h.taxe_sejour * (r.nb_adultes + r.nb_enfants) * (r.date_depart - r.date_arrivee) AS taxe_sejour,
       COALESCE((SELECT SUM(montant) FROM paiement p WHERE p.num_reservation = r.num_reservation), 0) AS deja_paye
FROM sejour s
JOIN reservation r USING (num_reservation)
JOIN client cl USING (id_client)
JOIN categorie_chambre cc USING (id_categorie)
JOIN hotel h USING (id_hotel);

CREATE VIEW v_taux_occupation_mensuel AS
SELECT to_char(n.nuit, 'YYYY-MM') AS mois,
       COUNT(*) AS nuitees_vendues,
       (SELECT COUNT(*) FROM chambre) *
         EXTRACT(DAY FROM date_trunc('month', MIN(n.nuit)) + interval '1 month - 1 day')::int AS nuitees_disponibles,
       ROUND(100.0 * COUNT(*) / ((SELECT COUNT(*) FROM chambre) *
         EXTRACT(DAY FROM date_trunc('month', MIN(n.nuit)) + interval '1 month - 1 day')), 2) AS taux_occupation
FROM reservation r
CROSS JOIN LATERAL generate_series(r.date_arrivee::timestamp, r.date_depart::timestamp - interval '1 day', interval '1 day') n(nuit)
WHERE r.statut IN ('confirmee','en_cours','terminee')
GROUP BY to_char(n.nuit, 'YYYY-MM');

CREATE VIEW v_fidelite_client AS
SELECT cl.id_client, cl.nom, cl.prenom,
       COUNT(f.num_facture) AS sejours_factures,
       COALESCE(SUM(f.total_ttc), 0) AS total_depense,
       COALESCE(ROUND(SUM(f.total_ttc) * 2), 0) AS points,
       CASE WHEN COALESCE(SUM(f.total_ttc),0)*2 >= 3000 THEN 'Or'
            WHEN COALESCE(SUM(f.total_ttc),0)*2 >= 1000 THEN 'Argent'
            ELSE 'Classique' END AS niveau
FROM client cl
LEFT JOIN reservation r ON r.id_client = cl.id_client
LEFT JOIN sejour s ON s.num_reservation = r.num_reservation
LEFT JOIN facture f ON f.num_sejour = s.num_sejour
GROUP BY cl.id_client;

-- ========================= 5. DONNEES DE TEST =========================
INSERT INTO hotel (nom, adresse, ville, telephone, email, taxe_sejour, taux_tva)
VALUES ('MAISON AUREL','12 rue des Lumières','Paris','+33 1 00 00 00 00','contact@maison-aurel.com',5,10);

INSERT INTO categorie_chambre (id_hotel,libelle,description,capacite,superficie,type_lit,prix_base,image) VALUES
(1,'Chambre Classique','Chambre calme sur cour, salle de bain en marbre blanc.',2,22,'Lit double 160 cm',180,'images/room1.jpg'),
(1,'Chambre Supérieure','Plus d''espace, un vrai bureau et une grande fenêtre sur rue.',2,28,'Lit King 180 cm',240,'images/room2.jpg'),
(1,'Chambre Deluxe','Coin salon, baignoire sur pieds, vue sur jardin.',3,35,'Lit King + canapé-lit',320,'images/room3.jpg'),
(1,'Suite Junior','Chambre et salon ouverts, dressing et terrasse.',3,45,'Lit King 200 cm',420,'images/room4.jpg'),
(1,'Suite Aurel','Deux chambres, terrasse privée et accès direct au spa.',4,70,'Lit King + lit double',690,'images/room5.jpg');

INSERT INTO saison (libelle,date_debut,date_fin) VALUES
('Été 2026','2026-07-01','2026-08-31'),('Fêtes 2026-2027','2026-12-20','2027-01-05');
INSERT INTO tarifer VALUES (1,1,210),(2,1,280),(3,1,370),(4,1,480),(5,1,780),
                           (1,2,230),(2,2,300),(3,2,390),(4,2,480),(5,2,850);

INSERT INTO chambre (num_chambre,id_categorie,etage)
SELECT c*100+i, c, c FROM (VALUES (1,6),(2,5),(3,4),(4,3),(5,1)) v(c,n), generate_series(1,v.n) i;

INSERT INTO equipement (libelle,type_equipement) VALUES
('Wi-Fi','connectivité'),('Coffre-fort','sécurité'),('Minibar','confort'),('Machine à café','confort'),
('Climatisation','confort'),('Baignoire sur pieds','salle de bain'),('Terrasse privée','espace'),('Bureau','travail');
INSERT INTO equiper (id_categorie,id_equipement)
SELECT c.id_categorie, e.id_equipement FROM categorie_chambre c CROSS JOIN equipement e
WHERE e.id_equipement IN (1,2,5) OR (c.id_categorie >= 2 AND e.id_equipement IN (4,8))
   OR (c.id_categorie >= 3 AND e.id_equipement = 3) OR (c.id_categorie = 3 AND e.id_equipement = 6)
   OR (c.id_categorie >= 4 AND e.id_equipement = 7);

INSERT INTO role (code_role,libelle,departement) VALUES
('admin','Administrateur système','IT & Administration'),('dg','Directeur Général','Direction'),
('operations','Directeur des opérations','Direction'),('reception','Réceptionniste','Front Office'),
('reservation','Agent de réservation','Front Office'),('housekeeping','Housekeeping','Housekeeping'),
('laundry','Blanchisserie','Blanchisserie'),('fnb','Restaurant / Spa','F&B et Spa'),('finance','Finance / Caisse','Finance');

-- Comptes : 1 a 9 = employes (mot de passe Test@2026), 10 a 15 = clients (mot de passe Client@2026)
INSERT INTO compte (email,mot_de_passe,email_verifie)
SELECT code_role || '@maison-aurel.test', crypt('Test@2026', gen_salt('bf',10)), TRUE FROM role ORDER BY id_role;
INSERT INTO compte (email,mot_de_passe,email_verifie)
SELECT e, crypt('Client@2026', gen_salt('bf',10)), TRUE FROM (VALUES
('salma.bennani@example.com'),('youssef.alaoui@example.com'),('claire.martin@example.com'),
('omar.tazi@example.com'),('ines.moreau@example.com'),('mehdi.chraibi@example.com')) v(e);

INSERT INTO employe (id_compte,id_role,id_hotel,nom,prenom,telephone,date_embauche) VALUES
(1,1,1,'Idrissi','Karim','+33 6 10 00 00 01','2024-01-15'),(2,2,1,'Dubois','Hélène','+33 6 10 00 00 02','2023-03-01'),
(3,3,1,'Amrani','Nadia','+33 6 10 00 00 03','2023-06-12'),(4,4,1,'Petit','Lucas','+33 6 10 00 00 04','2025-02-01'),
(5,5,1,'El Fassi','Sara','+33 6 10 00 00 05','2025-05-20'),(6,6,1,'Garcia','Maria','+33 6 10 00 00 06','2024-09-09'),
(7,7,1,'Benali','Rachid','+33 6 10 00 00 07','2024-11-04'),(8,8,1,'Leroy','Thomas','+33 6 10 00 00 08','2025-01-13'),
(9,9,1,'Ziani','Hind','+33 6 10 00 00 09','2023-10-02');

INSERT INTO employe_compte (id_employe,id_compte,principal)
SELECT id_employe,id_compte,TRUE FROM employe;

INSERT INTO client (id_compte,civilite,nom,prenom,email,telephone,pays) VALUES
(10,'Mme','Bennani','Salma','salma.bennani@example.com','+212 600 000 001','Maroc'),
(11,'M.','Alaoui','Youssef','youssef.alaoui@example.com','+212 600 000 002','Maroc'),
(12,'Mme','Martin','Claire','claire.martin@example.com','+33 6 00 00 00 03','France'),
(13,'M.','Tazi','Omar','omar.tazi@example.com','+212 600 000 004','Maroc'),
(14,'Mme','Moreau','Inès','ines.moreau@example.com','+32 470 00 00 05','Belgique'),
(15,'M.','Chraibi','Mehdi','mehdi.chraibi@example.com','+212 600 000 006','Maroc');

INSERT INTO service (id_hotel,libelle,type_service,prix_unitaire) VALUES
(1,'Petit-déjeuner','restaurant',22),(1,'Dîner trois plats','restaurant',86),(1,'Soin du corps 60 min','spa',120),
(1,'Accès spa','spa',40),(1,'Pressing (pièce)','blanchisserie',7),(1,'Repassage express (pièce)','blanchisserie',5),
(1,'Room service','chambre',18),(1,'Transfert aéroport','reception',75);

INSERT INTO forfait (id_hotel,libelle,description,prix) VALUES
(1,'Renaissance','Spa et un soin du corps.',130),(1,'Parenthèse à deux','Deux petits-déjeuners et un dîner à deux.',180);
INSERT INTO comprendre VALUES (1,3,1),(1,4,2),(2,1,2),(2,2,2);

INSERT INTO offre (id_hotel,code_offre,titre,description,taux_remise,date_debut,date_fin,image,nuits_minimum,points_requis) VALUES
(1,'RENAISSANCE','Rituel Renaissance','Remise dès deux nuits.',15,'2026-01-01','2027-12-31','images/exp-renaissance.jpg',2,0),
(1,'NOEL26','Les marchés de Noël','Chocolat chaud et départ tardif.',0,'2026-11-25','2027-01-05','images/offer-hiver.jpg',1,0),
(1,'LINGE5','Blanchisserie express offerte','Cinq pièces dès 5 nuits.',0,'2026-01-01','2027-12-31','images/offer-laundry.jpg',5,0);

-- Sejours passes (octobre et novembre 2026), un en cours, des reservations a venir
INSERT INTO reservation (id_client,id_categorie,num_chambre,id_forfait,id_employe,date_reservation,date_arrivee,date_depart,nb_adultes,nb_enfants,statut) VALUES
(1,1,101,NULL,NULL,'2026-09-20','2026-10-05','2026-10-09',2,0,'confirmee'),
(2,3,301,1,5,'2026-09-28','2026-10-18','2026-10-21',2,1,'confirmee'),
(3,2,201,NULL,NULL,'2026-10-25','2026-11-10','2026-11-14',1,0,'confirmee'),
(4,4,401,2,5,'2026-11-01','2026-11-22','2026-11-25',2,0,'confirmee'),
(5,1,102,NULL,NULL,'2026-11-30','2026-12-13','2026-12-17',2,0,'confirmee'),
(6,5,501,NULL,NULL,'2026-12-01','2026-12-22','2026-12-27',4,0,'confirmee'),
(1,2,NULL,NULL,NULL,'2026-12-10','2027-01-10','2027-01-13',2,0,'en_attente'),
(2,1,NULL,NULL,NULL,'2026-12-11','2026-12-28','2026-12-30',1,0,'annulee');

-- check-in des sejours 1 a 5 (le trigger met a jour chambre et reservation)
INSERT INTO sejour (num_reservation,id_employe_arrivee,date_checkin)
SELECT num_reservation, 4, date_arrivee + time '15:00' FROM reservation WHERE num_reservation <= 5 ORDER BY 1;

INSERT INTO consommer (num_sejour,id_service,date_heure,quantite,statut) VALUES
(1,1,'2026-10-06 08:30',2,'livree'),(1,5,'2026-10-07 10:00',4,'livree'),
(2,3,'2026-10-19 16:00',1,'livree'),(2,2,'2026-10-19 20:00',2,'livree'),
(3,7,'2026-11-11 21:00',1,'livree'),(4,8,'2026-11-22 13:00',1,'livree'),(4,2,'2026-11-23 20:30',2,'livree'),
(5,1,'2026-12-14 08:15',2,'livree'),(5,6,'2026-12-15 09:00',3,'demandee');

-- check-out des 4 premiers sejours puis factures et paiements
UPDATE sejour s SET date_checkout = r.date_depart + time '11:00', id_employe_depart = 4
FROM reservation r WHERE r.num_reservation = s.num_reservation AND s.num_sejour <= 4;
SELECT f_generer_facture(i) FROM generate_series(1,4) i;

INSERT INTO paiement (num_reservation,date_paiement,montant,type_paiement,mode_paiement)
SELECT num_reservation, date_reservation, ROUND(montant_prevu*0.30,2), 'acompte', 'carte'
FROM reservation WHERE statut <> 'annulee' AND statut <> 'en_attente';
INSERT INTO paiement (num_reservation,id_employe,date_paiement,montant,type_paiement,mode_paiement)
SELECT s.num_reservation, 9, s.date_checkout, f.total_ttc - p.montant, 'solde', 'carte'
FROM facture f JOIN sejour s USING (num_sejour)
JOIN paiement p ON p.num_reservation = s.num_reservation AND p.type_paiement = 'acompte';

INSERT INTO avis (num_sejour,note,commentaire,date_avis) VALUES
(1,5,'Très calme, accueil parfait.','2026-10-10'),(2,4,'Spa excellent.','2026-10-22'),(4,5,'Suite magnifique.','2026-11-26');
INSERT INTO reclamation (id_client,id_employe,type_concerne,message,statut) VALUES
(3,3,'chambre','Le chauffage de la chambre mettait du temps à démarrer.','resolue'),
(5,NULL,'blanchisserie','Ma commande de repassage est-elle prête ?','ouverte');
