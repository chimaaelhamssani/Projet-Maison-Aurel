# Données de démonstration de la page d'accueil

Les coordonnées ci-dessous décrivent un hôtel fictif et ne doivent pas être
utilisées pour contacter un établissement réel :

- Hôtel : MAISON AUREL
- Adresse : 12 rue des Lumières, 75004 Paris
- Téléphone : +33 1 99 00 00 00
- E-mail : contact@maison-aurel.example
- Arrivée : à partir de 15 h
- Départ : avant 12 h
- Accueil : 24 h/24
- Réseaux sociaux : comptes de démonstration `maison_aurel_demo` / `maison.aurel.demo`

Le domaine `.example` est réservé aux exemples. L'adresse postale, le numéro de
téléphone et les profils sociaux sont fictifs. L'API `/api/configuration` lit
ces valeurs dans PostgreSQL; elles ne constituent pas des coordonnées
officielles.

La migration idempotente `db/09_homepage_content.sql` publie six événements
fictifs datés de 2027 et six réponses FAQ. Les questions et réponses sont
stockées dans PostgreSQL; les heures d'arrivée/de départ, le taux d'acompte et
le délai d'annulation sont substitués à partir de la configuration de l'hôtel.
Les images d'événements utilisent des URL Unsplash publiques sans clé API.

Le formulaire newsletter enregistre la demande et le consentement dans
`reclamation.consentement`. Aucun courriel automatique ni abonnement à un
service tiers n'est déclenché.
