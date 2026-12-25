-- Optimisation des performances MAISON AUREL
-- Sauvegarde prealable : .db-backups/maison_aurel_pre_optimisation_20261225_061941.dump
-- Aucune donnee n'est supprimee : index et statistiques uniquement.

CREATE INDEX IF NOT EXISTS idx_compte_email_lower ON compte (lower(email));
CREATE INDEX IF NOT EXISTS idx_client_email_lower ON client (lower(email));

CREATE INDEX IF NOT EXISTS idx_reservation_client_dates
  ON reservation (id_client, date_arrivee DESC, date_depart DESC);
DROP INDEX IF EXISTS idx_reservation_client;

CREATE INDEX IF NOT EXISTS idx_reservation_statut_dates
  ON reservation (statut, date_arrivee, date_depart);

CREATE INDEX IF NOT EXISTS idx_reservation_restaurant_client_dates
  ON reservation_restaurant (id_client, date_reservation DESC, heure_reservation DESC);
DROP INDEX IF EXISTS idx_reservation_restaurant_client_date;

CREATE INDEX IF NOT EXISTS idx_reservation_restaurant_capacity
  ON reservation_restaurant (lieu, date_reservation, statut)
  INCLUDE (heure_reservation, nb_personnes);

CREATE INDEX IF NOT EXISTS idx_reservation_restaurant_date
  ON reservation_restaurant (date_reservation DESC, heure_reservation DESC);

CREATE INDEX IF NOT EXISTS idx_reservation_spa_date
  ON reservation_spa (date_heure DESC);

CREATE INDEX IF NOT EXISTS idx_paiement_reservation_date
  ON paiement (num_reservation, date_paiement DESC);

CREATE INDEX IF NOT EXISTS idx_consommer_commande
  ON consommer (id_commande) WHERE id_commande IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_consommer_resa_spa
  ON consommer (id_reservation_spa) WHERE id_reservation_spa IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_consommer_resa_restaurant
  ON consommer (id_reservation_restaurant) WHERE id_reservation_restaurant IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_demande_lavage_client_date
  ON demande_lavage (id_client, date_demande DESC);
DROP INDEX IF EXISTS idx_demande_lavage_client;

CREATE INDEX IF NOT EXISTS idx_reclamation_client_date
  ON reclamation (id_client, date_reclamation DESC);
CREATE INDEX IF NOT EXISTS idx_reclamation_type_date
  ON reclamation (type_interaction, date_reclamation DESC);

CREATE INDEX IF NOT EXISTS idx_journal_audit_deleted_employee
  ON journal_audit (id_entite)
  WHERE entite = 'employe' AND action = 'admin.delete'
    AND details->>'suppression_logique' = 'true';

CREATE INDEX IF NOT EXISTS idx_evenement_actif_date_debut
  ON evenement (date_debut, titre) WHERE actif;

CREATE INDEX IF NOT EXISTS idx_offre_dates
  ON offre (date_debut, date_fin, points_requis);

CREATE INDEX IF NOT EXISTS idx_service_type_dispo
  ON service (type_service, disponible, libelle);

CREATE INDEX IF NOT EXISTS idx_chambre_categorie_etat
  ON chambre (id_categorie, etat, num_chambre);

CREATE INDEX IF NOT EXISTS idx_facture_date_emission
  ON facture (date_emission DESC);

ANALYZE;
