# Rapport d'audit v3 — MAISON AUREL

Date : 19 décembre 2026

## 1. Synthèse

### Pile réelle

- Java 17 / Spring Boot 3.4.1
- PostgreSQL
- Frontend HTML/CSS/JavaScript
- Backend validation : port 8083
- Base staging principale : `maison_aurel_merge_stage_20261219_014200`
- Base reproduite : `maison_aurel_validation_prompt3_20261219`
- Backend actif port 8080 : aucune écriture ni modification

### Compteurs calculés par script

Sortie de [calculate_compliance_v3.py](C:/Users/USER/Downloads/MAISON_AUREL/docs/audit/calculate_compliance_v3.py):

```text
RG: Fait 26, Partiel 8, Manquant 0, Non vérifié 0
F: Fait 8, Partiel 7, Manquant 0, Non vérifié 0
T: Fait 10, Partiel 0, Manquant 0, Non vérifié 0
GLOBAL: Fait 44, Partiel 15, Manquant 0, Non vérifié 0
Score: 51.5 / 59
Pourcentage: 87.29 %
```

Méthode : Fait = 1 seulement avec HTTP/SQL/test exécuté; Partiel = 0,5; Manquant = 0; Non vérifié = 0.

## 2. Preuves HTTP réelles

### Inscription, OTP et connexion

- Inscription HTTP : compte créé avec HTTP 200.
- Test staging : compte 72, rôle `client`, e-mail vérifié via OTP connu inséré dans staging.
- Vérification OTP HTTP : HTTP 200.
- Connexion HTTP : HTTP 200, rôle `client`, jeton 36 caractères.
- SQL : compte avec `email_verifie=true`, ligne client liée, code OTP actif.
- Limite : la livraison réelle du message SMTP reste non vérifiée.

### Réservation HTTP

- Disponibilité HTTP : HTTP 200, 14 résultats.
- Création réservation HTTP : réservation 45, client 35, catégorie 1, 2 adultes, montant prévu 360 €.
- SQL : ligne exacte dans `reservation`; paiement initial absent.

### Acompte, check-in, séjour

- Acompte HTTP 108 € : HTTP 200.
- SQL : réservation passée de `en_attente` à `confirmee`; paiement 50.
- Check-in HTTP chambre 103 : HTTP 200.
- SQL : séjour 24, réservation `en_cours`, chambre 103.

### Consommation, solde, checkout

- Consommation HTTP dîner 86 € : HTTP 200.
- SQL : ligne `consommer`, prix 86 €, reste recalculé de 272 € à 358 €.
- Paiement solde HTTP 358 € : HTTP 200.
- SQL : acompte + solde = 466 €, reste 0.
- Checkout HTTP : HTTP 200.
- Facture 23 : nuitées 360 €, services 86 €, TVA 40,55 €, taxe 20 €, total 466 €.
- SQL : séjour clôturé, réservation `terminee`, chambre `sale`, une facture pour séjour 24.

## 3. Cas négatifs exécutés

| Cas | Résultat |
|---|---|
| Mot de passe faible | HTTP 400 |
| Capacité 9 personnes | HTTP 400 |
| Doublon acompte réservation 45 | HTTP 400 |
| Annulation réservation terminée | HTTP 404 |
| Accès client aux stats | HTTP 403 |
| Chambre/série incorrecte au check-in | SQL REFUS |
| Consommation sur séjour terminé | SQL REFUS |
| Checkout impayé | SQL REFUS |
| Remboursement client dans délai 3 jours | SQL ACCEPTÉ |
| Remboursement client à 12 h | SQL REFUSÉ |

## 4. T1-T10

| Réf. | Résultat | Mode | Preuve |
|---|---|---|---|
| T1 | Fait | HTTP + SQL | Disponibilité HTTP 200, lignes disponibles |
| T2 | Fait | SQL strict | Réservation supplémentaire saturée refusée |
| T3 | Fait | HTTP + SQL | HTTP 400 pour 9 personnes; CHECK capacité 1-8 |
| T4 | Fait | HTTP + SQL | Acompte confirme; doublon HTTP 400 |
| T5 | Fait | HTTP + SQL | Check-in 103 accepté; mauvaise chambre refusée |
| T6 | Fait | HTTP + SQL | Dîner 86 €, consommation persistée |
| T7 | Fait | SQL strict | Consommation terminée refusée |
| T8 | Fait | HTTP + SQL | Checkout après solde 466 €, facture 23 |
| T9 | Fait | HTTP + SQL strict | 3 jours accepté; 12 h refusé |
| T10 | Fait | SQL strict | Occupation, ADR, RevPAR présents |

## 5. Corrections vérifiées

- RG03 : contrainte staging 1-8 dans [04_complements.sql](C:/Users/USER/Downloads/MAISON_AUREL/db/04_complements.sql:1).
- RG04 : trigger de chevauchement tarifaire ajouté; test par catégorie restant à étendre.
- RG09 : transitions SQL testées.
- RG12 : remboursement 48 h testé.
- RG29 : mot de passe harmonisé inscription/reset; faible mot de passe HTTP 400.
- OTP : e-mail envoyé après transaction, et échec SMTP n'annule plus l'écriture par rollback interne.
- RG27 : facture unique vérifiée sur séjour 24.
- F11 : occupation/ADR/RevPAR présents dans l'API/views.

## 6. Base PostgreSQL reproductible

Scripts créés :

- [db/01_schema.sql](C:/Users/USER/Downloads/MAISON_AUREL/db/01_schema.sql): dump `--schema-only` réel de staging
- [db/02_donnees_base.sql](C:/Users/USER/Downloads/MAISON_AUREL/db/02_donnees_base.sql): données référence/comptes
- [db/03_donnees_activite.sql](C:/Users/USER/Downloads/MAISON_AUREL/db/03_donnees_activite.sql): données activité, dumps avec triggers désactivés
- [db/04_complements.sql](C:/Users/USER/Downloads/MAISON_AUREL/db/04_complements.sql): compléments idempotents

Preuve reproduction :

```text
Nouvelle base : maison_aurel_validation_prompt3_20261219
Tables : 29
Vues : 7
Comptes : 72
Réservations : 27
Séjours : 21
Paiements : 46
Factures : 20
HTTP disponibilité sur cette base : 200
```

## 7. Permissions

La matrice des 72 routes est disponible dans :

- [permissions_72_routes.csv](C:/Users/USER/Downloads/MAISON_AUREL/docs/audit/permissions_72_routes.csv)
- [permissions_72_routes.md](C:/Users/USER/Downloads/MAISON_AUREL/docs/audit/permissions_72_routes.md)

Cas réel vérifié : client sur stats HTTP 403. Les POST/PUT/DELETE restent principalement non exécutés; la matrice distingue attendu et obtenu.

## 8. Merise

- [MCD/MLD/MPD](C:/Users/USER/Downloads/MAISON_AUREL/docs/merise/MCD_MLD_MPD_MAISON_AUREL.md)
- [Dictionnaire de données](C:/Users/USER/Downloads/MAISON_AUREL/docs/merise/Dictionnaire_donnees_merise.md)

Correspondance principale : `tarif_saisonnier` -> saison/tarifer; `otp_code` -> code_otp; consommation -> consommer; facture/sejour/réservation = mêmes entités comportementales.

## 9. Table résiduelle

`fusion_archive_reservation_validation` est conservée comme archive technique. Elle n'a été ni supprimée ni modifiée destructivement.

## 10. Port 5000

Voir [port_5000.md](C:/Users/USER/Downloads/MAISON_AUREL/docs/audit/port_5000.md).

Résultat : PID 31672 est Python hors dépôt. `application/server.js` est confirmé comme serveur Node du dépôt. L'ambiguïté peut être supprimée en arrêtant Python si inutilisé ou en déplaçant Node sur un port séparé.

## 11. Plan de production

[apply_to_prod.ps1](C:/Users/USER/Downloads/MAISON_AUREL/apply_to_prod.ps1) est prêt mais non exécuté.

Il prévoit :

1. pg_dump de `maison_aurel` dans `backups/`;
2. application de `db/04_complements.sql`;
3. rebuild Maven;
4. fichier de procédure de retour arrière.

## 12. Non vérifié / non fait

- Livraison réelle SMTP/OTP dans une boîte e-mail : non vérifié.
- Passage complet des 72 routes avec les 5 familles de rôle : non exécuté.
- CRUD employé complet: partiel.
- CRUD référentiels complet: partiel.
- RG23 passerelle bancaire réelle: non intégré.
- RG30 quotas OTP persistés après redémarrage: non vérifié.
- RG31 compte employé bloqué: non rejoué HTTP.
- RG33 profil complet: partiel.
- Port 5000: attribution Python incomplète hors ligne de commande.
