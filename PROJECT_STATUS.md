# PROJECT_STATUS.md

Events page removed from frontend (evenements.html deleted, links cleaned). Backend tables/API unchanged pending decision.

Tables/API/screens related to events:
- Table: evenement
- API: /api/evenements
- Screens: client events list, employee event management (if present)
No DB changes made.

## Blanchisserie - fenêtre de demande

### Réalisé
- Fenêtre centrée, largeur 800 px / 95 % mobile, hauteur maximale 90 vh, défilement vertical uniquement.
- Mise en une seule colonne, bouton Fermer en haut à droite, articles empilés.
- Payload frontend enrichi avec préférence de retour, instructions et traitement par article.
- Backend enrichi pour enregistrer préférence, instructions et traitement.
- Double clic désactivé pendant l’envoi; erreur affichée dans la fenêtre.
- Une demande doit afficher « Votre demande a bien été enregistrée » avec référence.
- Migration additive prévue pour référence, préférence et traitement.

### Cause / blocage constaté
- Sur le serveur actif `8083`, une requête POST de test vers `/api/laundry/orders` expire (timeout); même un jeton invalide ne retourne pas rapidement une réponse HTTP.
- `/api/services` répond HTTP 200, mais le processus actif n’a pas été redémarré avec les modifications compilées.
- Aucun résultat PostgreSQL staging/copie, aucun psql ou copie de base disponible dans cette session.

### Non testé
- Envoi navigateur réel avec authentification client.
- Enregistrement de deux articles dans PostgreSQL.
- Requête SELECT des lignes.
- Affichage dans les suivis client/employé jusqu’au statut Livrée.
- Modification des statuts par l’employé.

### Validation code
- `node --check application/public/js/app.js`: réussi.
- Maven backend `-DskipTests compile`: réussi après correction du type `Map`.
