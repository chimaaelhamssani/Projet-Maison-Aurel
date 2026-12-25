# Soutenance — MAISON AUREL, Sujet 3

## Fil conducteur (8 à 10 minutes)

### 1. Introduction — 1 minute

> Bonjour. Nous présentons MAISON AUREL, une application de gestion hôtelière réalisée pour le Sujet 3. Elle suit un séjour de bout en bout : disponibilité d'une catégorie, réservation, arrivée, prestations, paiement, départ et facture. Le dépôt utilise Java 21 et Spring Boot pour l'API, PostgreSQL pour les données, et une interface HTML/CSS/JavaScript servie par le backend.

Annoncez d'emblée les limites de démonstration : les paiements carte sont simulés et les tests sont effectués sur une base locale de validation.

### 2. Étude conceptuelle des données — 2 minutes

Présenter les concepts et leurs liens, sans refaire de MCD/MLD/MPD :

- **Catégorie** décrit le type commercial et sa capacité; **chambre** représente l'unité physique avec numéro, étage et état.
- **Saison** et l'association catégorie-saison portent le prix par nuit.
- **Client** possède des **réservations** de catégorie et de période. Une réservation devient un **séjour** au check-in; le séjour référence la chambre physique affectée.
- **Consommation** porte les données de l'association séjour-prestation : service, quantité, horodatage, prix figé et état du flux.
- **Paiement** conserve le type acompte/solde/remboursement et le montant; **facture** fige nuitées, services, TVA, taxe et total au check-out.

Insister sur les règles de cardinalité et d'intégrité qui comptent pour le fonctionnement : une chambre a une catégorie, une réservation a une période valide, un séjour correspond à une réservation, et une contrainte PostgreSQL exclut les plages actives qui se chevauchent sur la même chambre.

### 3. Étude des traitements — 2 minutes

Décrire le cycle :

1. La recherche filtre les catégories/chambres disponibles et calcule le prix selon les saisons.
2. La création et la modification vérifient les dates, la capacité et la disponibilité; l'annulation trace son statut.
3. Le check-in attribue une chambre et crée le séjour.
4. Les équipes enregistrent les services sur le séjour; la blanchisserie suit ses étapes et facture la commande à la livraison.
5. Le paiement d'acompte/solde est simulé en environnement de démonstration.
6. Le check-out contrôle le solde et déclenche la génération de facture.
7. Le tableau de bord présente l'occupation mensuelle et les indicateurs associés.

### 4. Présentation de l'interface — 3 minutes

Suivre le scénario court ci-dessous. Montrer d'abord la recherche de disponibilité, puis l'espace client, ensuite l'écran personnel et enfin le tableau de bord.

**Scénario de démonstration court**

1. Recherche « Chambre Supérieure » du 10 au 12 avril 2028, puis du 10 au 12 juillet 2028 : comparer le tarif saisonnier.
2. Créer une réservation; ouvrir son dossier, modifier les dates, puis annuler cette réservation de validation.
3. Expliquer le contrôle de chevauchement à partir du résultat SQL : la deuxième affectation de la même chambre aux mêmes dates est rejetée par la contrainte d'exclusion. L'affectation physique se fait au check-in, pas lors du choix initial de catégorie.
4. Dans l'espace personnel, montrer les consommations restaurant/spa et la demande de blanchisserie du séjour actif.
5. Passer en personnel : montrer check-in, avancement/livraison de la blanchisserie, puis check-out.
6. Montrer la facture PDF et les postes nuitées, services, TVA, taxe et Total TTC.
7. Terminer avec les tarifs saisonniers et le dashboard mensuel.

Les captures vérifiables sont dans [`e2e-screens/prof-20261224/`](e2e-screens/prof-20261224); la capture CRUD de référence temporaire est dans [`e2e-screens/prof-20261224-final/`](e2e-screens/prof-20261224-final); le détail des tests est dans [TESTS_PROF.md](TESTS_PROF.md).

### 5. Base, intégrité et conclusion — 1 à 2 minutes

> PostgreSQL fournit les contraintes de clé primaire, clés étrangères, vérifications et unicité, ainsi que les vues et déclencheurs métier. La base testée contient 43 tables, 11 vues et 39 déclencheurs. Les essais ont également vérifié une réservation modifiée/annulée, des consommations rattachées au séjour, une facture et les données de dashboard.

Conclure honnêtement :

- Le paiement est une simulation interne; aucun PSP bancaire réel n'est connecté.
- Le test de chevauchement a été réalisé au niveau PostgreSQL; le navigateur n'offre pas d'affectation physique lors de la réservation initiale.
- Le test CRUD a supprimé uniquement la référence temporaire unique créée par le test, après création et modification; aucune donnée préexistante n'a été supprimée.
- Le fichier `PROMPT_COPILOT_1000.md` est absent de la copie du projet, mais son contenu a été fourni et lu dans la conversation. La checklist complète n'a pas encore été exécutée point par point.

## Questions probables

**Pourquoi distinguer catégorie et chambre ?**

La catégorie décrit l'offre et son tarif; la chambre est une ressource physique affectée à l'arrivée. Plusieurs chambres peuvent donc satisfaire une réservation de même catégorie.

**Comment l'application évite-t-elle deux séjours sur la même chambre ?**

Une contrainte d'exclusion PostgreSQL compare la chambre et les plages de dates actives. Elle s'applique aussi aux écritures directes, pas seulement au formulaire.

**Le tarif est-il fixe toute l'année ?**

Non. Le prix est défini par catégorie et saison; les deux scénarios de recherche du rapport de test montrent des montants différents.

**Le paiement montré a-t-il débité une carte ?**

Non. L'interface et l'API précisent qu'il s'agit d'une simulation.

**Quelles sont les limites restantes ?**

Les comptes clients du fichier de démonstration sont filtrés à la création de réservation; le test de chevauchement est démontré côté SQL, et le paiement bancaire réel est hors périmètre.
