# Fusion contrôlée — validation vers base active

## Portée et état

- Cible finale demandée : `maison_aurel` (base active).
- Source identifiée : `maison_aurel_validation_20261218_142200`.
- La fusion finale approuvée a été exécutée dans `maison_aurel` dans une transaction unique. Les effectifs après fusion sont 68 comptes, 32 clients, 27 employés, 36 liens employé-compte et 24 réservations opérationnelles.
- Le staging `maison_aurel_merge_stage_20261219_014200` reste disponible pour comparaison; la source validation y est exposée en lecture seule.
- Le schéma actif conserve les tables métier existantes et ajoute uniquement les structures approuvées `employe_compte` et `fusion_archive_reservation_validation`.
- Les comptes existants ont été précontrôlés dans la transaction avant import. Aucun compte actif n'a été remplacé; le compte de test supprimé reste désactivé avec son profil client marqué `supprime`.

## Sauvegardes vérifiées

Les sauvegardes personnalisées ont été relues par `pg_restore --list` :

- Première sauvegarde active : `C:\Users\USER\Downloads\MAISON_AUREL_backups\maison_aurel_premerge_20261219_013651.backup` — 153 695 octets, 295 entrées.
- Validation : `C:\Users\USER\Downloads\MAISON_AUREL_backups\maison_aurel_validation_20261218_142200_premerge_20261219_013651.backup` — 158 686 octets, 295 entrées.
- Sauvegarde fraîche avant fusion active : `C:\Users\USER\Downloads\MAISON_AUREL_backups\maison_aurel_premerge_final_20261219_123550.backup`; `pg_restore --list` et SHA-256 vérifiés (`847A6D19F20097F56BEDBB9C8BCBD69318F155E066248F5668D8253839A46782`).

## Inventaire comparé

| Table | Active avant fusion | Validation source | Actif après fusion |
|---|---:|---:|---:|
| compte | 28 | 47 | 68 |
| client | 19 | 20 | 32 |
| employe | 9 | 27 | 27 |
| employe_compte | — | — | 36 |
| reservation opérationnelle | 20 | 24 | 24 |
| séjour opérationnel | 17 | 20 | 20 |
| facture opérationnelle | 16 | 19 | 19 |
| paiement opérationnel | 34 | 41 | 41 |
| consommer | 21 | 25 | 25 |
| reclamation | 12 | 12 | 22 |
| client_option | 0 | 4 | 4 |
| planning_shift | 0 | 22 | 22 |
| journal_audit | 0 | 80 | 150 |
| code_otp | 8 | 8 | 8 |
| fusion_archive_reservation_validation | 0 | — | 12 |

Les deux bases ont aussi les mêmes effectifs pour les tables de référence (notamment catégories, chambres, services, offres, rôles, équipements, saisons et tarifs).

## Doublons et conflits identifiés

Les clés numériques ne peuvent pas servir seules à dédupliquer : 404 clés primaires se recouvrent, dont 368 lignes identiques et 36 lignes différentes. Les différences se trouvent dans `compte` (21 identifiants réutilisés pour des comptes différents), `client` (12 identifiants réutilisés pour des personnes différentes) et `chambre` (3 états courants divergents).

Correspondances naturelles vérifiées :

- **Comptes :** 7 adresses e-mail communes; profil et hash du mot de passe identiques. Il reste 21 e-mails propres à la base active et 40 propres à la validation. Le total attendu par e-mail est donc 68.
- **Clients :** 7 profils communs par e-mail, identiques; 12 profils actifs et 13 profils de validation sont distincts. Total attendu : 32.
- **Employés :** 9 profils d'employé correspondent exactement, mais leurs e-mails et hashes de mot de passe diffèrent entre les bases; 18 profils validation sont supplémentaires. La relation multi-comptes a été approuvée et ajoutée au staging; les 9 comptes secondaires ont été reliés sans dupliquer les profils employés. Les 27 employés ont chacun un compte principal.
- **Catégories, services, offres :** 10, 15 et 10 lignes respectivement, identiques entre bases.
- **Chambres :** 24 chambres correspondent; 3 avaient un `etat` différent. Le choix approuvé a été conservé : chambres 103–105 restent `prete` dans le staging; les changements validation restent dans l'audit source.
- **Réservations :** 8 doublons exacts ont été dédupliqués; 4 réservations source uniques sont opérationnelles. Les 12 paires avec un client différent ont été archivées avec tout leur graphe, sans créer de séjours opérationnels impossibles.
- **Séjours :** 5 doublons exacts; 3 nouveaux séjours opérationnels importés après les contrôles de check-in/check-out.
- **Factures :** 4 doublons exacts; 3 nouvelles factures opérationnelles importées.
- **Paiements :** 10 doublons exacts; 7 nouveaux paiements opérationnels importés. Les paiements des 12 conflits sont conservés dans l'archive.
- **Consommations :** 9 doublons exacts; 4 nouvelles consommations importées.
- **Avis :** 3 avis non conflictuels dédupliqués; 10 avis des réservations conflictuelles archivés.
- **Réclamations :** 2 doublons exacts; 10 réclamations source uniques importées.
- **OTP :** les 8 lignes sont identiques entre bases; aucune n'est encore valide et 6 sont déjà utilisées. Garder les lignes de la cible évite de dupliquer des codes expirés.
- **Données validation uniquement :** 4 options client, 22 shifts et 80 entrées d'audit ont été importés avec leurs références remappées. Les 70 autres entrées d'audit du staging proviennent des triggers métier pendant l'import contrôlé.
- **Comptes :** les 68 e-mails sont uniques et vérifiés. 67 comptes sont `actif`; `api-delete-test@invalid.test` reste `desactive` et son profil client `supprime`, état de suppression conservé. Aucun mot de passe n'a été réinitialisé.

Les 12 versions conflictuelles sont conservées dans `fusion_archive_reservation_validation`, en JSONB avec la réservation, le profil client, séjours, factures, paiements, consommations et avis associés. Elles ne sont pas incluses dans les vues et tables opérationnelles.

### Conflit de capacité historique — résolu dans le staging

La comparaison des séjours sur chambres physiques révèle 12 paires supplémentaires qui ne sont pas des doublons de client : elles portent sur la même chambre et les mêmes dates, mais les adresses e-mail des clients liés diffèrent entre les bases. Elles sont toutes au statut historique `terminee` (dates de février à septembre 2026). Les lignes de réservation utilisent les mêmes anciens identifiants numériques, ce qui explique pourquoi une fusion par ID serait incorrecte.

Ces 12 paires ne peuvent pas devenir 24 réservations opérationnelles cohérentes dans la même chambre. La décision reçue est de conserver la réservation active comme canonique et d'archiver la version validation et son historique. Les 12 archives ont été vérifiées : 12 séjours, 12 factures, 24 paiements, 12 consommations et 10 avis. Aucune de ces versions validation n'est comptée comme réservation ou séjour opérationnel.

## Stratégie proposée

1. Restaurer les sauvegardes dans le staging et comparer le schéma; terminé.
2. Construire les correspondances métier et remapper les clés étrangères; terminé et exécuté transactionnellement.
3. Relier les 9 comptes employés secondaires aux profils existants; terminé sur staging.
4. Archiver les 12 conflits et leurs dépendances; terminé et vérifié.
5. Vérifier les comptes, états des chambres, factures, paiements, contraintes, séquences et clés étrangères; terminé pour les contrôles documentés ci-dessus.
6. Tester depuis le formulaire frontend les 9 rôles employés, un compte employé secondaire et un compte client; tous ont atteint le bon espace. Le compte client a conservé son accès après actualisation et a été redirigé hors de l'espace employé.
7. Après fusion active, le formulaire frontend a été retesté pour les neuf rôles employés et les douze comptes clients de démonstration; tous ont atteint leur espace attendu. Un client est resté connecté après actualisation.
8. Les mots de passe des autres comptes n'ont pas tous été retestés individuellement; un hash seul ne permet pas de retrouver un mot de passe inconnu.

## Approbations et limites

1. Relation multi-comptes employé : approuvée, fusionnée et vérifiée.
2. États des chambres 103–105 : conserver `prete`, approuvé et vérifié dans le staging et l'active après fusion.
3. La fusion finale dans `maison_aurel` a été explicitement autorisée, sauvegardée, testée sur une restauration isolée puis exécutée.

## Préparation et tests du staging

La sauvegarde active a été restaurée sans écraser de base existante dans `maison_aurel_merge_stage_20261219_014200`, puis la source validation y a été exposée via `postgres_fdw` en lecture seule. La fusion a été réalisée par `database/merge_validation_stage.sql`; l'archive de conflit a été créée par `database/migration_archive_validation_conflicts.sql`. Les deux scripts refusent toute base autre que le staging nommé ci-dessus.

Les trois différences d'état exactes sont :

| Chambre | Catégorie | Étage | État actif | État validation |
|---:|---|---:|---|---|
| 103 | Chambre Classique | 1 | `prete` | `sale` |
| 104 | Chambre Classique | 1 | `prete` | `sale` |
| 105 | Chambre Classique | 1 | `prete` | `sale` |

Décision appliquée : garder `prete` comme état courant dans le staging et préserver les traces `sale` dans l'historique de validation. Les 6 entrées d'audit de validation concernées enregistrent des passages à `occupee`, puis à `sale`, pour ces chambres.

Le schéma multi-compte employé a d'abord été créé et appliqué au staging; il est aussi présent dans l'active après la fusion finale. Ses 27 liens principaux et 9 liens secondaires sont vérifiés. Le backend a été adapté pour résoudre un employé via cette relation; `mvn test` a réussi avec 7 tests, 0 échec. Le backend temporaire de vérification a tourné sur le port 8083, explicitement connecté au staging; le frontend de test a tourné sur le port 8084.

Les contrôles après fusion staging ont confirmé : 0 clé étrangère non validée, 0 solde restant pour les 19 séjours terminés, aucune adresse e-mail en double, séquences alignées et 67 comptes actifs/vérifiés. Le login frontend sur staging a été vérifié pour chacun des neuf rôles employés, pour un compte secondaire lié au même profil et pour un compte client. Les modifications de données persistent au rechargement; l'accès client à `staff.html` est refusé.

## Fusion active finale et vérifications

- La sauvegarde fraîche a été restaurée dans `maison_aurel_merge_dryrun_20261219`; `database/merge_staging_to_active.sql` y a réussi intégralement avant d'être exécuté sur la cible autorisée.
- Le script actif limite l'exécution à `maison_aurel`, vérifie dans la transaction que toutes les lignes actives préexistantes correspondent exactement au staging, contrôle les totaux attendus, applique les règles de réservation/paiement/check-in/check-out, puis valide la transaction seulement si tous les contrôles métier passent.
- La fusion active a ajouté 40 comptes, 13 profils clients et 18 profils employés, les 36 relations employé-compte, 4 réservations, 3 séjours, 3 factures, 7 paiements, 4 consommations, 10 réclamations, 4 options client, 22 shifts, 12 archives de conflit et 80 événements d'audit source.
- Vérifications post-commit : 68 comptes (67 `actif` et vérifiés, 1 désactivé conservé), 32 clients, 27 employés, 36 liens principaux/secondaires, 24 réservations, 20 séjours, 19 factures, 41 paiements, 25 consommations, 22 réclamations, 4 options, 22 shifts, 12 archives et 80 événements source d'audit.
- Parcours des réservations importées : trois nouvelles réservations ont traversé acompte → confirmation → check-in → consommations → check-out; les trois séjours sont `terminee` et soldés. La quatrième réservation, future, est confirmée après acompte.
- Intégrité : aucune adresse e-mail en double, 43 clés étrangères validées (0 non validée), aucun chevauchement de chambre parmi les réservations actives, aucun solde restant pour un séjour terminé; séquences réalignées. Les chambres 103, 104 et 105 sont `prete`. L'extension FDW, son serveur et son schéma temporaire ont été retirés de la base active avant commit.
- Frontend actif (`http://localhost:8080/login.html`) : connexion formulaire réussie pour les neuf comptes de rôle (`admin`, `dg`, `operations`, `reception`, `reservation`, `housekeeping`, `laundry`, `fnb`, `finance`) vers `staff.html`, avec libellé de rôle attendu. Les douze comptes clients `demo.client01` à `demo.client12` ont atteint `account.html`; un client reste authentifié après actualisation et est redirigé hors de `staff.html`. La liste frontend a chargé les nouvelles réservations.
- Limite de portée : 21 comptes sont réellement testés depuis le formulaire sur la base active (9 comptes employés de rôle et 12 comptes clients de démonstration). Les 47 autres comptes n'ont pas été testés individuellement; aucun mot de passe inconnu n'a été déduit, réinitialisé ou présenté comme valide. Les comptes employés testés partagent le mot de passe de démonstration défini par le schéma; les douze comptes clients utilisent le mot de passe de démonstration du script de seed.
