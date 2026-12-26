# Rapport d'audit — MAISON AUREL

Date de l'audit : 19 décembre 2026

## 1. Page de synthese

### Pile réelle

- Backend : Java 17 / Spring Boot 3.4.1
- Base : PostgreSQL
- Frontend : HTML, CSS et JavaScript modules
- Serveur Node statique/proxy : port 5000 par défaut
- Backend actif observé précédemment : port 8080
- Backend de validation observé précédemment : port 8083
- État actuel des ports : seul le port 5000 répondait à la vérification du 19 décembre 2026 ; les ports 8080 et 8083 n'étaient pas en écoute. Aucune modification du backend actif ni de la base active n'a été faite.

### Compteurs

| Domaine | Fait | Partiel | Manquant | Non vérifié | Total |
|---|---:|---:|---:|---:|---:|
| RG01-RG34 | 18 | 16 | 0 | 0 | 34 |
| F01-F15 | 9 | 6 | 0 | 0 | 15 |
| T1-T10 | 1 | 0 | 0 | 9 | 10 |

Méthode : « Fait » exige une implémentation visible dans le code et, idéalement, un test réel ; « Partiel » signifie que l'implémentation existe mais reste incomplète ou non confirmée ; « Manquant » signifie qu'aucune implémentation vérifiable n'a été trouvée ; « Non vérifié » signifie que l'absence du service de validation ou de la base de test empêche le test.

Prêt du projet : **61 %** selon une méthode pondérée conservatrice : Fait = 1, Partiel = 0,5, Manquant = 0, Non vérifié = 0. Sur les 59 éléments RG/F/T, le score est 18 × 1 + 16 × 0,5 + 9 × 1 + 6 × 0,5 + 1 × 1 = 36 / 59, soit **61 %**.

Cette valeur mesure surtout le niveau d'évidence vérifié, pas l'ensemble du cahier des charges ni la qualité commerciale complète.

### Dix points les plus urgents

1. Déclarer explicitement quelle pile est livrée : le dépôt est Spring Boot/PostgreSQL, pas Flask/SQLite.
2. Restaurer ou démarrer le backend de validation sur 8083 avant les tests d'écriture.
3. Obtenir ou installer le cahier PDF officiel dans `docs/` pour transformer les éléments « non vérifiés » en preuves vérifiables.
4. Vérifier et corriger les tests T2-T10 sur une base isolée.
5. Ajouter ou vérifier un script complet de création PostgreSQL, les données de base, les données d'activité et les compléments.
6. Tester réellement inscription + OTP sur la base de validation sans écrire dans `maison_aurel`.
7. Tester réellement création, modification, annulation et isolation des réservations sur plusieurs clients.
8. Fermer les écarts RG09, RG12, RG23, RG27, RG29-RG34.
9. Compléter les permissions de chaque route pro et les actions sensibles du journal d'audit.
10. Vérifier la reproductibilité des migrations, des vues, des triggers et des scripts de sauvegarde/restauration.

## 2. Tableau de conformité — règles RG

Les preuves ci-dessous sont issues du dépôt réel ou des tests historiques déjà documentés. Le seul test refait à la date de cet audit est l'inventaire PostgreSQL en lecture seule ; 8083 était arrêté.

| Réf. | Énoncé court | Statut | Application | Fichier:ligne | Preuve | Explication | Reste à faire |
|---|---|---|---|---|---|---|---|
| RG01 | Une catégorie par chambre; numéro unique | Fait | FK chambre->categorie, clé primaire unique | [maison_aurel.sql](C:/Users/USER/Downloads/MAISON_AUREL/database/maison_aurel.sql:54) | [Code vu] | La chambre est reliée à une seule catégorie. | Test négatif supplémentaire. |
| RG02 | États de chambre limités | Fait | CHECK sur `chambre.etat` | [maison_aurel.sql](C:/Users/USER/Downloads/MAISON_AUREL/database/maison_aurel.sql:58) | [Code vu] | Les états autorisés sont définis en base. | Rejouer les transitions négatives. |
| RG03 | Prix, capacité et surface valide | Partiel | CHECK capacité 1-10, alors que le cahier demande 1-8 | [maison_aurel.sql](C:/Users/USER/Downloads/MAISON_AUREL/database/maison_aurel.sql:24) | [Code vu] | La règle est proche mais trop permissive. | Ramener la capacité maximale à 8 si elle correspond au cahier. |
| RG04 | Tarifs sans chevauchement | Partiel | EXCLUDE global sur les périodes saisonnières | [maison_aurel.sql](C:/Users/USER/Downloads/MAISON_AUREL/database/maison_aurel.sql:32) | [Code vu] | La contrainte existe mais empêche potentiellement des chevauchements légitimes entre catégories. | Vérifier le périmètre prévu par catégorie. |
| RG05 | Prix nuit en saison sinon prix de base | Fait | Fonction SQL de tarification | [maison_aurel.sql](C:/Users/USER/Downloads/MAISON_AUREL/database/maison_aurel.sql) | [Code vu] | Le calcul est placé dans les fonctions SQL. | Rejouer sur la base isolée. |
| RG06 | Réservation sur catégorie, départ après arrivée | Fait | CHECK; réservation porte sur `id_categorie` | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:164) | [Code vu] | Arrivée/départ sont contrôlés côté API. | Test négatif. |
| RG07 | Pas de surréservation | Partiel | Fonction disponibilité et trigger/contraintes | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:141) | [Code vu] | Une protection existe; la concurrence et tous les cas négatifs ne sont pas démontrés. | Test simultané sur base isolée. |
| RG08 | Personnes <= capacité | Fait | Validation Java et trigger SQL | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:164) | [Code vu] | Création et modification contrôlées dans le code. | Rejouer T3 en négatif. |
| RG09 | Cycle de vie strict | Partiel | Enum/CHECK mais pas de contrôle complet des transitions | Base/tables métier | [Code vu] | Les statuts existent, sans preuve complète des transitions. | Ajouter ou confirmer la garde SQL de transition. |
| RG10 | Acompte 30 %, confirmation unique | Partiel | Trigger paiement et règle acompte | Triggers/contrôleur paiement | [Code vu] | Implémentation visible; doublon et plafond ne sont pas tous rejoués. | Exécuter T4 sur validation. |
| RG11 | Annulation horodatée et auditée | Fait | Champs d'annulation et triggers d'audit | Base PostgreSQL | [Code vu] | La traçabilité existe dans les triggers. | Test récent sur copie isolée. |
| RG12 | Annulation/remboursement à 48 h | Partiel | Paramètres et vues de remboursement | Migration SQL | [Code vu] | La politique est prévue; l'exécution 48 h n'est pas prouvée. | Exécuter T9. |
| RG13 | Offre promotionnelle | Fait | Fonction SQL d'éligibilité et appel API | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:101) | [Code vu] | Éligibilité par période, catégorie et nombre de nuits. | Rejouer le calcul négatif. |
| RG14 | Check-in seulement confirmé | Fait | Contrôle dans le service/triggers | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:303) | [Code vu] | Le parcours exige une réservation confirmée. | Test négatif T5. |
| RG15 | Chambre libre, bonne catégorie | Partiel | Sélection disponible et contrôles au check-in | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:303) | [Code vu] | Bonne logique visible; concurrence non testée. | Exécuter T5 sur validation. |
| RG16 | Un séjour par réservation | Fait | Contrainte UNIQUE | Schéma PostgreSQL | [Code vu] | Un seul séjour peut être lié à une réservation. | Test doublon. |
| RG17 | Check-out chambre sale/réservation terminée | Fait | Trigger séjour | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:339) | [Code vu] | Traitement visible au check-out. | Rejouer après solde nul. |
| RG18 | Pas de check-out avec solde impayé | Fait | Trigger vérification solde | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:339) | [Code vu] | Garde visible côté API et base. | Test T8. |
| RG19 | Consommation sur séjour en cours | Fait | Trigger consommation | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:583) | [Code vu] | Quantité positive et séjour en cours contrôlés. | T7. |
| RG20 | Prix unitaire figé | Fait | Colonne `prix_applique` | `consommer.prix_applique` | [Code vu] | Chaque ligne conserve son prix d'achat. | Test de modification tarif. |
| RG21 | Blanchisserie et facturation livraison | Fait | Statuts, express x1,5, workflows | [WorkflowController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/WorkflowController.java:329) | [Code vu] | Les étapes et la prise en compte sont implémentées. | T6. |
| RG22 | Demande de service avec statuts | Fait | CHECK/trigger et API | [WorkflowController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/WorkflowController.java:223) | [Code vu] | Demandes et transitions visibles. | Test négatif complet. |
| RG23 | Types de paiements valides | Partiel | Trigger paiement | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:666) | [Code vu] | Le paiement externe réel n'est pas intégré. | Définir une passerelle ou confirmer l'encaissement manuel. |
| RG24 | Aucun paiement sur annulation | Fait | Trigger SQL | Base PostgreSQL | [Code vu] | Garde visible dans les triggers/migrations. | Rejouer T4/T9. |
| RG25 | Taxe séjour | Fait | Vue/note et fonction facture | Base PostgreSQL | [Code vu] | Formule présente dans les vues/fonctions. | Vérification indépendante des montants. |
| RG26 | TTC, paiements nets, reste dû | Fait | Vue de note/facture | Base PostgreSQL | [Code vu] | Reste dû calculé côté SQL. | Test remboursement. |
| RG27 | Facture unique, séjour terminé | Partiel | UNIQUE séjour et génération checkout | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:339) | [Code vu] | Garde visible; montants figés et scénario négatif incomplets. | Test T8/duplicata. |
| RG28 | Fidélité sur séjours terminés | Partiel | Vue fidélité et API stats | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:782) | [Code vu] | Calcul exposé; seuils et annulation restent à valider. | Test des seuils. |
| RG29 | E-mail unique et mot de passe sécurisé | Partiel | UNIQUE et bcrypt | [AuthController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/AuthController.java:42) | [Code vu] | Mot de passe haché et e-mail unique. | Harmoniser la règle de 8 caractères/chiffre. |
| RG30 | OTP 6 chiffres/10 min/5 essais/3 demandes | Partiel | Table code OTP et code Auth | [AuthController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/AuthController.java:42) | [Code vu] | Implémentation visible; SMTP/limites non testés en exécution. | Test OTP sur validation. |
| RG31 | Employé bloqué ne se connecte pas | Partiel | Statut compte vérifié au login | [AuthController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/AuthController.java:99) | [Code vu] | Garde visible, pas de scénario récent bloqué. | Test employé bloqué. |
| RG32 | Permissions par rôle/journal | Partiel | `role_permission`, journal, audit SQL | [WorkflowController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/WorkflowController.java:423) | [Code vu] | Tables/API présentes; protection uniforme à vérifier. | Audit route par route. |
| RG33 | Profil client/suppression logique | Partiel | Champs profil et statut compte | [PublicController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/PublicController.java:19) | [Code vu] | Implémentation visible; liste complète des champs à confirmer. | Test profil/suppression. |
| RG34 | Planning shifts sans doublon | Partiel | Table/trigger/API planning | [WorkflowController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/WorkflowController.java:114) | [Code vu] | Planning visible; ON DELETE CASCADE non choisi pour préserver l'historique. | Valider la politique finale. |

## 3. Tableau de conformité — fonctions F01-F15

| Réf. | Énoncé court | Statut | Application | Fichier:ligne | Preuve | Reste à faire |
|---|---|---|---|---|---|---|
| F01 | Recherche chambres disponibles | Fait | `/api/disponibilites`, fonction SQL | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:141) | [Code vu] [Test historique 8083 : HTTP 200] | Rejouer après redémarrage. |
| F02 | Créer réservation | Fait | POST réservation + INSERT SQL | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:164) | [Code vu] | Écriture isolée non exécutée dans cet audit. |
| F03 | Modifier réservation | Partiel | PUT réservation | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:217) | [Code vu] | Recalcul disponibilité/catégorie complet à tester. |
| F04 | Annuler réservation | Partiel | POST annulation et audit | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:245) | [Code vu] | Politique 48 h sur validation. |
| F05 | Acompte 30 % | Fait | POST paiement, confirmation automatique | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:666) | [Code vu] | T4. |
| F06 | Check-in | Fait | POST check-in/séjour | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:303) | [Code vu] | T5. |
| F07 | Consommations | Fait | POST consommation | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:583) | [Code vu] | T6/T7. |
| F08 | Blanchisserie | Fait | API orders/laundry | [WorkflowController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/WorkflowController.java:329) | [Code vu] | T6. |
| F09 | Note de séjour | Fait | Vue et endpoints séjour/facture/paiement | Base + contrôleur | [Code vu] | Vérifier montants sur validation. |
| F10 | Check-out/facture | Fait | POST checkout/facture | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:339) | [Code vu] | T8. |
| F11 | Tableau de bord | Partiel | API occupation/mouvements/services/fidélité | [HotelController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/HotelController.java:707) | [Code vu] | ADR/RevPAR/CA service à confirmer. |
| F12 | CRUD référentiels | Partiel | AdminController allowlist | [AdminController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/AdminController.java:12) | [Code vu] | DELETE générique, employés et certains référentiels incomplets. |
| F13 | Comptes/OTP/connexion | Partiel | AuthController/Sessions | [AuthController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/AuthController.java:24) | [Code vu] | OTP SMTP, blocage employé, reset complet à tester. |
| F14 | Espace client | Partiel | Réservations, séjours, factures, avis, préférences | [espace-api.js](C:/Users/USER/Downloads/MAISON_AUREL/application/public/js/espace-api.js:205) | [Code vu] | Parcours bout en bout multi-clients à tester. |
| F15 | Planning personnel | Partiel | planning_shift, API shifts, staff | [WorkflowController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/WorkflowController.java:114) | [Code vu] | Policy cascade et doublons à valider. |

## 4. Scénarios T1-T10

| Réf. | Résultat attendu | État | Résultat obtenu |
|---|---|---|---|
| T1 | Chambres disponibles du 10 au 13 pour 2, complètes masquées | Fait | Test historique sur 8083 : HTTP 200, 14 lignes et paramètres arrivée/départ/personnes. |
| T2 | Refus si catégorie complète | Non vérifié | Backend 8083 arrêté à cet audit; aucune écriture faite. |
| T3 | Refus capacité 5 pour catégorie 2 | Non vérifié | Backend 8083 arrêté; aucun test négatif rejoué. |
| T4 | Acompte 30 %, doublon refusé | Non vérifié | Aucun test d'écriture. |
| T5 | Chambre sale/autre catégorie refusée | Non vérifié | Aucun test d'écriture. |
| T6 | Dîner, massage, blanchisserie; express majoré | Non vérifié | Aucun backend de validation actif. |
| T7 | Consommation séjour terminé refusée | Non vérifié | Aucun backend de validation actif. |
| T8 | Checkout impayé refusé puis facture | Non vérifié | Aucun backend de validation actif à la date de l'audit. |
| T9 | Annulation 3 jours remboursée, 12 h conservée | Non vérifié | Aucun test de paiement isolé. |
| T10 | Dashboard occupation/ADR/RevPAR | Non vérifié | Le backend de validation était arrêté. |

## 5. Exigences non fonctionnelles

| Exigence | Statut | Preuve | Reste à faire |
|---|---|---|---|
| Intégrité PK/FK/CHECK/UNIQUE/NOT NULL | Partiel | Inventaire actuel : 29 tables, contraintes et clés présentes | Inventaire complet par colonne + validation des 32 objectifs attendus |
| Cohérence métier côté SGBD | Partiel | Triggers présents et fonctions SQL | Tests négatifs/concurrence |
| Sécurité | Partiel | bcrypt, JWT/session, codes OTP, role_permission | Test SMTP/OTP, permissions route par route |
| Traçabilité | Partiel | `journal_audit` et triggers | Journal des connexions et couverture des actions sensibles |
| Ergonomie mobile et erreurs françaises | Partiel | Frontend responsive et messages français | Tests Playwright complets |
| Portabilité SQL | Manquant | PostgreSQL-only : PL/pgSQL, btree_gist, daterange | Aucun livrable Flask/SQLite demandé officiellement |
| Reproductibilité depuis scripts | Partiel | [maison_aurel.sql](C:/Users/USER/Downloads/MAISON_AUREL/database/maison_aurel.sql:1) | Exécuter depuis une base vierge et fournir données base/activité |

## 6. Base PostgreSQL

### Inventaire vérifié

Commande en lecture seule exécutée :

```sql
BEGIN READ ONLY;
SELECT count(*) FROM pg_tables WHERE schemaname='public';
SELECT count(*) FROM information_schema.views WHERE table_schema='public';
SELECT count(*) FROM pg_trigger WHERE NOT tgisinternal;
ROLLBACK;
```

Résultat : **29 tables, 7 vues, 22 triggers non internes**.

Les inventaires précédents de `maison_aurel` et de la copie de staging avaient obtenu les mêmes nombres.

### Tables

```text
avis, categorie_chambre, chambre, client, client_option, code_otp,
comprendre, compte, consommer, employe, employe_compte, equipement,
equiper, facture, forfait, fusion_archive_reservation_validation,
hotel, journal_audit, offre, paiement, planning_shift, reclamation,
reservation, role, role_permission, saison, sejour, service, tarifer
```

### Vues

```text
v_ca_service, v_etat_chambres, v_fidelite_client, v_mouvements_jour,
v_note_sejour, v_remboursements_en_attente, v_taux_occupation_mensuel
```

### Triggers

```text
t_audit_chambre, t_verifier_etat_chambre, t_audit_client_statut,
t_audit_client_option, t_audit_consommer, t_consommation,
t_verifier_transition_consommation, t_audit_paiement,
t_confirmer_apres_acompte, t_valider_paiement, t_audit_planning_shift,
t_verifier_planning_shift, t_audit_reclamation, t_audit_reservation,
t_remboursement_annulation_hotel, t_reservation,
t_verifier_annulation_reservation, t_audit_role_permission, t_sejour,
t_verifier_solde_checkout, t_audit_tarifer, t_verifier_chevauchement_tarif
```

### Écarts avec le modèle attendu

- Le cahier annoncé 32 tables; le schéma actuel a 29 tables.
- Le cahier annoncé 9 triggers; PostgreSQL actif contient 22 triggers non internes.
- Le cahier annoncé 5 vues; PostgreSQL actif contient 7 vues.
- `database/04_complements.sql` est absent.
- `db/01_schema.sql`, `db/02_donnees_base.sql` et `db/03_donnees_activite.sql` sont absents.
- Le script principal utilise `SERIAL`, `DATE`, `BOOLEAN`, `btree_gist`, `PL/pgSQL` et aucune syntaxe SQLite `PRAGMA`.
- Tables attendues mais distinctes ou absentes : `parametre`, `departement`, `permission`, `niveau_fidelite`, `type_preference`, `prestation`, `commande_blanchisserie`, `ligne_blanchisserie`, `demande_service`, `remarque`, `message_contact`.
- Correspondances alternatives : `saison`+`tarifer`, `equiper`, `consommer`, `client_option`, `code_otp`, `role_permission`.

## 7. Backend Spring Boot

Toutes les routes Spring observées sont sous 5 contrôleurs : 72 méthodes HTTP.

### Routes

- Auth `/api/auth` : POST inscription, vérifier, renvoyer-code, mot-de-passe-oublie, verifier-reset, reinitialiser, connexion.
- Public `/api` : GET/PUT `/moi`, POST `/contact`.
- Hôtel `/api` : configuration, catégories, services, forfaits, offres, offres-éligibles, disponibilités, réservations, séjours, avis, réclamations, consommations, factures, paiements, statistiques.
- Workflow `/api` : options client/favoris, shifts, chambres, demandes de service, blanchisserie, permissions, employés, audit.
- Admin `/api/admin` : CRUD allowlist, tarifs, statut compte.

### Correspondance des fonctions

| Fonction | Route(s) |
|---|---|
| F01 | GET `/api/disponibilites` |
| F02 | POST `/api/reservations` |
| F03 | PUT `/api/reservations/{id}` |
| F04 | POST `/api/reservations/{id}/annuler` |
| F05 | POST `/api/paiements` |
| F06 | POST `/api/checkin/{reservation}` |
| F07 | POST `/api/consommations` |
| F08 | GET/POST/PUT `/api/laundry/orders` |
| F09 | GET `/api/sejours`, `/api/consommations/{sejour}`, `/api/factures`, `/api/paiements` |
| F10 | POST `/api/checkout/{sejour}` |
| F11 | `/api/stats/occupation`, `/mouvements`, `/chambres`, `/services`, `/fidelite` |
| F12 | `/api/admin/{name}`, `/api/admin/tarifs` |
| F13 | `/api/auth/*` |
| F14 | `/api/moi`, `/api/client/*`, `/api/reservations`, `/api/sejours`, `/api/factures`, `/api/avis`, `/api/reclamations` |
| F15 | `/api/shifts` |

Routes attendues du cahier qui n'ont pas été trouvées sous Flask/Spring : aucune route Flask existe; `/api/mes-reservations`, `/api/pro/dashboard`, `/api/pro/chambres-disponibles`, `/api/pro/sejours/{id}/consommations`, `/api/pro/sejours/{id}/note`, `/api/pro/factures/{id}` ne sont pas nommées ainsi dans Spring. Les capacités sont réparties sur d'autres URLs Spring.

## 8. Frontend

### Pages présentes

37 écrans HTML sont présents : 404, account, aide, blanchisserie, booking, cgv, chambres-disponibles, confidentialite, contact, espace-pro, evenements, experiences, favoris, fidelite, forgot, guides, index, informations, login, mentions-legales, offres, parametres, preferences, releve, remarques, reservations, reset, restaurant, rooftop, room, rooms, sejour, services, signup, spa, staff, verify.

Les appels sont centralisés par [api.js](C:/Users/USER/Downloads/MAISON_AUREL/application/public/js/api.js:25) avec `fetch("/api" + path)`. Les modules principaux sont [app.js](C:/Users/USER/Downloads/MAISON_AUREL/application/public/js/app.js:1), [espace-api.js](C:/Users/USER/Downloads/MAISON_AUREL/application/public/js/espace-api.js:1), [staff.js](C:/Users/USER/Downloads/MAISON_AUREL/application/public/js/staff.js:1) et [clientmenu.js](C:/Users/USER/Downloads/MAISON_AUREL/application/public/js/clientmenu.js:1).

### Écrans sans backend confirmé

- Pages purement éditoriales : CGV, confidentialité, mentions légales, aide et guides. Elles ne constituent pas des workflows métier et n'ont pas besoin d'écriture; leur contenu doit être vérifié comme réel ou éditorial.
- L'adresse, le téléphone, les horaires et certains événements figurent encore en contenu statique dans `index.html`. Ils ne sont pas démontrés comme provenant de PostgreSQL.
- `/api/pro/session` n'existe pas; le front professionnel est redirigé vers `staff.html`.

## 9. Sécurité

- Hachage : Spring Security `BCrypt` visible dans `AuthController`.
- OTP : table `code_otp`, code à 6 chiffres, règle de validité visuelle dans le code; l'envoi SMTP n'a pas été exécuté dans cet audit.
- Employés : contrôle du statut compte dans le login.
- Sessions : classe `Sessions` côté serveur.
- Permissions : `role_permission` existe dans PostgreSQL; plusieurs contrôleurs demandent des permissions.
- Journal : `journal_audit` existe et des triggers sont définis.
- Risque connu : l'OTP est envoyé dans la transaction autour de l'inscription. Si SMTP échoue, il faut vérifier transactionnellement si le compte a été inséré puis annulé ou si le envoi est hors transaction.

## 10. Tests réels

### Vérifications exécutées

| Vérification | Résultat |
|---|---|
| Comptage PostgreSQL | Réussi en transaction lecture seule : 29 tables, 7 vues, 22 triggers |
| Port 5000 | HTTP 200, service actif, confirmé mais non attribué au dépôt Spring |
| Ports 8080/8083 | Aucun en écoute à la vérification du 19 décembre 2026 |
| Test disponibilité historique | Réussi : HTTP 200 sur 8083 avec arrivée/départ/personnes |
| Inscription/OTP | Non testé : backend de validation arrêté et base active interdite |
| Réservation | Non testé : aucune écriture envoyée |

### Commandes

```text
Test-Path docs/cahier_des_charges.pdf -> False
Test-Path db -> False
Test-Path app.py -> False
Test-Path requirements.txt -> False
Test-Path database/04_complements.sql -> False

Get-NetTCPConnection -State Listen -LocalPort 8080,8083,5000
8083 absent
8080 absent
5000 présent, PID 31672

psql -h localhost -U postgres -d maison_aurel
BEGIN READ ONLY;
29 tables
7 vues
22 triggers
ROLLBACK;
```

## 11. Risques et incohérences

1. Port 5000 : serveur Node ou processus Python hors dépôt; risque de serveurs différents.
2. Port 8080 : backend actif, ne doit pas être écrit ni modifier la base active.
3. Port 8083 : validation attendu mais arrêté.
4. Plusieurs bases : `maison_aurel` et copie de staging/données historiques.
5. Nombres divergents : 29 tables réelles contre 32 attendues.
6. Scripts divergents : `04_complements.sql` et dossiers `db/` absents.
7. Architecture divergente : Spring Boot au lieu de Flask/SQLite.
8. `/api/admin/...` existe dans Spring, mais `/api/pro/session` est mort dans le front professionnel.
9. Le PDF officiel n'est pas présent dans le dépôt.
10. Le schéma actuel contient des données réelles potentiellement démo; aucune suppression n'a été faite.

## 12. Livrables

| Livrable | Statut | Observation |
|---|---|---|
| Dossier Merise | Partiel | Éléments présents dans le dépôt et la matrice, dictionnaire/cartographie complets non produits |
| Base SQL reproductible | Partiel | Schéma principal présent, scripts complémentaires absents |
| Application CRUD/statistiques | Partiel | Backend/front en place, plusieurs workflows restent incomplets ou non testés |

## 13. Annexes

### Sorties brutes utiles

```text
maison_aurel : 29 tables, 7 vues, 22 triggers non internes
maison_aurel_merge_stage_20261219_014200 : 29 tables, 7 vues, 22 triggers non internes
Port 5000 : HTTP 200
Port 8083 : aucun processus en écoute
Port 8080 : aucun processus en écoute
Test disponibilité historique : HTTP 200, 14 lignes
```

Aucun secret, mot de passe ou clé n'est reproduit dans ce rapport.
