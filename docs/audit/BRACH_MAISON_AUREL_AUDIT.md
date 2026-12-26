# Audit Brach Paris → MAISON AUREL

## Périmètre inspecté

Pages de référence inspectées et analysées :

- `/brach-paris/` — accueil.
- `/brach-paris/hotel/` — univers, architecture, informations et FAQ.
- `/brach-paris/luxury-hotel-rooms-suites/` — présentation chambres/suites.
- `/brach-paris/luxury-hotel-rooms-suites/rooms/` — catalogue des chambres.
- `/brach-paris/luxury-hotel-rooms-suites/suites/` — catalogue des suites.
- `/brach-paris/restaurant-bars/` — restaurant, bar, pâtisserie, menus et informations.
- `/brach-paris/wellness/` — spa,  et soins.
- `/brach-paris/wellness/sports-club/` — cours, abonnements et équipements.
- `/brach-paris/wellness/treatment-suites/` — soins visage/corps et brochure.
- `/brach-paris/experiences/` — expériences réservables.
- `/new-in/` — agenda et événements.
- `/contact-us/` — formulaire de contact.

La référence est en anglais sur les URLs inspectées. Les textes ci-dessous sont donc inventoriés en anglais, sans reproduction longue dans MAISON AUREL.

## Structure observée

### Accueil

1. Header transparent, menu burger, logo centré, langue, connexion et réservation.
2. Hero vidéo/image plein écran avec titre et formulaire de réservation en bas.
3. Introduction éditoriale avec deux images asymétriques.
4. Présentation de l'hôtel et de son architecture.
5. Chambres & suites avec galerie horizontale.
6. Restaurant et expérience culinaire avec plusieurs images.
7. Spa & Bien-être, présenté comme une destination complète.
8. Expériences réservables.
9. Agenda d'événements.
10. Newsletter.
11. Footer avec adresse, contact, liens et réseaux.

### Hotel

- Hero photographique plein écran.
- Section « Universe » avec texte éditorial et image de grande taille.
- Section « A hotel concept signed by Philippe Starck ».
- Galerie d'images multiples.
- Informations & contact.
- FAQ en accordéons.

### Chambres & suites

- Hero éditorial.
- Deux blocs alternés : Rooms puis Suites.
- Chaque bloc associe une grande image, un texte, des informations, puis des CTAs « Discover » / « Book ».
- La page des chambres présente plusieurs catégories avec galerie, surface, capacité et réservation.
- La page des suites ajoute terrasse, vue, capacité, événements privés et visite virtuelle.

### Restaurant & bars

- Hero image.
- Introduction.
- Galerie de menus sous forme de cartes image.
- Sections Restaurant / Bar / Terrasse / Salon / Rooftop / Pâtisserie / Chef.
- Horaires, réservation recommandée et lien vers le moteur de réservation.
- Informations & contact puis FAQ.

### Spa & Bien-être

- Hero.
- Introduction du concept.
- Sections  et Treatment Suites.
- Images en galerie.
- Liens vers sous-pages détaillées.
- FAQ.

### Experiences

- Hero.
- Cartes éditoriales d'expériences.
- Image dominante, titre, texte, inclusions et bouton « Book ».
- Section cadeau / expérience à offrir.

### Events

- Liste verticale ou grille.
- Date calendaire visible.
- Titre, lieu, horaire, résumé et image.
- Filtres par jour, période, lieu et tags.

## Inventaire de texte de référence

Titres observés :

- `Brach Paris`
- `Rooms & Suites`
- `Restaurant & Bars`
- `Brach Spa & Bien-être`
- `Experiences`
- `New in`
- `Contact us`
- ``
- `Treatment Suites by Clarins`

Labels et CTAs observés :

- `Destination`, `Dates`, `Rooms`, `adults`, `children`, `Special Code`
- `About Brach Paris`
- `Discover rooms and suites`
- `Restaurant & Bars`
- `Discover`
- `Book an experience`
- `All events`
- `Book a table`
- `Booking`
- `Download the brochure`
- `Book a treatment`
- `Gift an Experience`

Les paragraphes marketing longs n'ont pas été copiés dans MAISON AUREL. Ils ont été remplacés par des textes français originaux, de longueur comparable, adaptés aux prestations réellement publiées.

## Images observées

- Hero : image ou vidéo plein écran, format paysage, recadrage central.
- Hotel : grande image horizontale puis galerie de photographies verticales et carrées.
- Chambres : galerie de plusieurs photos par catégorie, recadrage 4/3 ou 3/2.
- Restaurant : images de plats, bar, terrasse et menus, souvent en cartes 4/3.
- Spa : grandes images paysagères, galerie de fitness et de soins.
- Expériences : cartes avec image dominante et texte adjacent.
- Events : cartes image 16/9 ou 4/3.
- Footer : informations sans galerie photographique dominante.

Les assets Brach n'ont pas été téléchargés ni intégrés. MAISON AUREL utilise uniquement ses assets locaux et les crédits existants.

## Interactions observées

- Header fixe/transparent qui devient opaque au scroll.
- Menu burger plein écran avec sous-menus accordéons.
- Formulaire de réservation global avec destination, dates, chambre, voyageurs et code.
- CTAs en texte souligné ou bouton rectangulaire.
- Accordéons FAQ.
- Galeries cliquables et liens vers sous-pages.
- Liens PDF pour les cartes.
- Newsletter avec consentement.
- Scroll fluide et transitions d'image discrètes.
- Responsive : deux colonnes sur desktop, empilement sur mobile, navigation réduite.

## Application MAISON AUREL

### Architecture

- Frontend statique HTML/CSS/JavaScript dans `application/public`.
- Backend Spring Boot / PostgreSQL dans `backend`.
- API relative `/api/*`, proxy local ou serveur Spring direct.
- Authentification par jeton en stockage local.
- Pages client et employé alimentées par les mêmes API.
- PostgreSQL reste la source de vérité des catégories, tarifs, services, offres, réservations, avis, factures et disponibilité.

### Principes d'implémentation

- Palette ivoire, blanc cassé, champagne doux et vert sauge appliquée à toutes les pages publiques.
- Fonds ivoire/blanc pour les sections éditoriales et les formulaires.
- Vert sauge pour les boutons principaux, les liens actifs et les panneaux de service.
- Gris perle pour les séparations, avec anthracite doux pour les textes.
- Aucun grand fond noir, aucun accent beige-marron dominant ou rouge.
- Photographies locales conservées, avec recadrage et contraste adaptés; aucun traitement monochrome forcé.
- Aucun service, tarif ou équipement inventé.
- Les informations dynamiques restent chargées depuis `/api`.
- Les images sont locales et déjà intégrées au projet.
- Les anciens liens et pages sont conservés.
- Les APIs existantes ne sont pas remplacées.
- Le formulaire restaurant utilise les nouvelles routes `/api/restaurant/reservations`, compatibles avec la table PostgreSQL existante.

### Pages publiques transformées

- `index.html` — nouveau récit éditorial, hero et CTA.
- `rooms.html` — textes de présentation, navigation et sections.
- `room.html` — fiche dynamique enrichie via `js/app.js`.
- `restaurant.html` — textes originaux, images locales distinctes, CTA de réservation.
- `spa.html` — textes adaptés aux services réellement publiés.
- `experiences.html` — nouvelle hiérarchie éditoriale.
- `evenements.html` — textes et images adaptés.
- `contact.html` — nouvelle image et texte de service.
- `guides.html` — nouveaux textes et images locales.
- `blanchisserie-maison.html` — textes adaptés au parcours réel.
- `offres.html` — hero et contenu de page.

### Images intégrées

- Hero : `images/v4/hero-attached-eiffel.png`.
- Hôtel : `images/v4/hero-luxury-paris-salon.jpg`.
- Restaurant : `images/v4/home-restaurant.jpg`, `images/v3/rest-kitchen.jpg`, `images/v3/rest-cocktail.jpg`, `images/v3/rest-pastry.jpg`.
- Spa : `images/v4/home-spa-treatment.jpg`, `images/v3/spa-hammam.jpg`, `images/spa-care-face.jpg`, `images/spa-care-massage.jpg`, `images/spa-gym.jpg`.
- Expériences : `images/v3/guide-quais.jpg`, `images/v3/guide-marais.jpg`, `images/v3/rest-veg.jpg`, `images/v3/exp-breakfast.jpg`.
- Événements : `images/v3/guide-quais.jpg` et images existantes des sections.
- Guides : `images/v3/guide-marais.jpg`, `images/v3/guide-quais.jpg`, `images/v3/guide-montmartre.jpg`, `images/v3/guide-saintgermain.jpg`.

### Tests exécutés

- `node --check` sur les scripts JavaScript modifiés.
- Compilation Maven du backend.
- Endpoint `/api/restaurant/reservations/slots` testé avec HTTP 200.
- Création puis annulation d'une réservation restaurant avec le compte démo client.
- Suite Playwright `all-pages.spec.cjs` : chargement, mobile, images et erreurs JavaScript.
- Test Playwright des liens internes.
- Parcours navigateur du formulaire restaurant jusqu'à l'étape compte.
- Capture de la page de référence Brach Paris.
- Vérification visuelle ivoire/sauge de l'accueil MAISON AUREL sur desktop et mobile.
- Vérification du message d'indisponibilité de chambre et du bouton « Voir toutes les chambres disponibles ».

### Résultat connu

- Une suite Playwright initiale avait échoué sur une page de test qui ne connaissait pas `booking-spa.html`; la liste de pages du test a été complétée.
- Les tests internes ont ensuite été relancés avec succès.
- Le test de chargement de toutes les pages a été relancé avec un délai adapté; il est passé.
