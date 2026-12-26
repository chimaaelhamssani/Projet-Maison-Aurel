# Paiement client simulé — validation

## Nature du flux

Le paiement client ajouté au Lot K est une simulation interne. Il n'appelle aucun acquéreur bancaire, ne débite aucun compte et ne constitue pas une preuve d'encaissement. L'interface affiche « Simulation » et interdit explicitement l'emploi d'une carte réelle. Ne pas utiliser ce flux pour une transaction réelle ou pour certifier un paiement en production.

Le flux n'accepte que des réservations appartenant au client authentifié. Le serveur calcule l'acompte à partir de `reservation.montant_prevu × hotel.taux_acompte`, ou le solde à partir de `v_note_sejour.reste_a_payer`. Un champ de montant fourni par le client est refusé. La route de paiement employé `POST /api/paiements` conserve ses permissions actuelles.

## Données de carte et résultat

Le formulaire et la passerelle valident le format, Luhn, l'expiration et le cryptogramme. Ces valeurs sont utilisées uniquement pendant la requête et ne sont ni journalisées par l'application, ni enregistrées en base. PostgreSQL conserve seulement la marque, les quatre derniers chiffres, `statut_transaction` (`simulee_reussie`) et la référence générée `SIM-*`. L'insertion déclenche la confirmation de réservation et la journalisation d'audit.

La passerelle n'accepte que le numéro de test explicitement affiché comme accepté; le numéro de test de refus produit HTTP 402 et n'ajoute aucune ligne `paiement`. Tout autre numéro, même Luhn-valide, est refusé pour éviter de simuler l'acceptation d'une carte réelle.

La passerelle est sélectionnée par `PAYMENT_GATEWAY` (valeur par défaut : `simulated`). Aucun connecteur Stripe ni secret de paiement n'est actuellement présent. Une future intégration devra lire ses clés exclusivement depuis des variables d'environnement; sélectionner un fournisseur non implémenté ne doit pas retomber silencieusement sur la simulation.

## Preuves exécutées

- Base de validation neuve : `maison_aurel_payment_sim_validation_20261220_025958_c616a013`; reconstruction `db/01` à `db/07`, `ON_ERROR_STOP=1`, réussie. Réexécutions de `db/07` et `db/03` réussies.
- Build Maven : `mvn package`, 29 tests, 0 échec, 0 erreur, 0 ignoré.
- HTTP : inscription/vérification OTP local/connexion = 200; simulation acceptée = 200; carte refusée = 402; numéro Luhn valide mais non autorisé = 400; montant falsifié = 400; réservation d'un autre client = 403; appel client à l'ancienne route du personnel = 403.
- SQL : montant 108,00 calculé côté serveur sur 360,00 et un taux de 30 %; paiement sauvegardé avec statut simulé, référence, marque/suffixe autorisés et audit; réservation confirmée. Les réservations des scénarios refusés restent en attente avec zéro paiement. `information_schema` ne contient aucune colonne de numéro complet, CVV ou expiration.
- Playwright : paiement accepté depuis l'espace client et refus de carte dans le formulaire, 2 réussis, 0 échec, 0 ignoré. Captures : `screens/client-payment-simulation-success.png` et `screens/client-payment-simulation-declined.png`.
- Isolation : tests effectués uniquement sur la base de validation et le port 8083; aucune écriture sur `maison_aurel` ou le port 8080. Après essai, le JAR sert encore 8083 en mode OTP SMTP (non configuré ici); aucun courrier OTP n'est prétendu livré.

Ces tests prouvent le comportement de la simulation et sa persistance PostgreSQL, pas un encaissement réel ni l'intégration d'un prestataire de paiement.
