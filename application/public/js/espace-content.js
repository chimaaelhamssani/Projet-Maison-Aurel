// Contenus de l'espace client MAISON AUREL (navigation, textes des pages, aide, avantages).
// Chaque entrée du menu correspond à une vraie page HTML. Modifiez les textes ici, sans toucher à espace.js.

// Panneau -> fichier de la page. Utilisé par le menu latéral, le menu de l'en-tête et tous les liens internes.
export const PAGE_OF = {
  apercu: "account.html", sejours: "reservations.html", favoris: "favoris.html", fidelite: "fidelite.html", releve: "releve.html",
  chambres: "chambres-disponibles.html", offres: "fidelite.html", guides: "client-guides.html", preferences: "favoris.html",
  remarques: "remarques.html", infos: "informations.html", parametres: "informations.html", aide: "aide.html",
  sejour: "sejour.html", blanchisserie: "blanchisserie.html", services: "blanchisserie.html", spa: "spa.html",
  notifications: "notifications.html"
};

// Onze espaces client; les sous-fonctions sont regroupées dans leur espace métier.
export const NAV = [
  ["apercu", "Aperçu"], ["sejours", "Vos réservations"], ["favoris", "Favoris et préférences"], ["fidelite", "Votre compte de fidélité"],
  ["releve", "Factures et relevé"], ["chambres", "Chambres disponibles"], ["sejour", "Séjour en cours"],
  ["services", "Services, blanchisserie et consommations"], ["spa", "Spa & Bien-être"], ["remarques", "Réclamations et remarques"],
  ["notifications", "Notifications"], ["infos", "Profil et informations"], ["aide", "Aide et contact"]
];

// Bandeau de chaque page : photo (public/images/espace/, téléchargée depuis Unsplash par scripts/fetch-images.mjs) + titre + phrase d'accroche.
export const META = {
  apercu:      { image: "images/salon-maison.jpg",        lead: "Votre séjour, vos points et les idées de la maison, au même endroit." },
  sejours:     { image: "images/espace/hero-reservations.jpg",  title: "Vos réservations", lead: "Séjours en cours, à venir, passés ou annulés : ouvrez un dossier pour voir la facture, modifier ou annuler." },
  favoris:     { image: "images/espace/hero-favoris.jpg",       title: "Favoris et préférences", lead: "Retrouvez vos chambres favorites et vos préférences enregistrées dans votre compte." },
  fidelite:    { image: "images/espace/hero-fidelite.jpg",      title: "Fidélité et offres", lead: "Suivez vos points Reward et découvrez les offres actives de la maison." },
  offre:       { image: "images/espace/hero-offres.jpg",        title: "Réserver avec une offre", lead: "Choisissez vos dates et une chambre disponible; les conditions seront revérifiées à la réservation." },
  releve:      { image: "images/espace/hero-releve.jpg",        title: "Factures et paiements", lead: "Consultez vos factures, paiements, montants dus et points acquis." },
  chambres:    { image: "images/espace/hero-chambres.jpg",      title: "Chambres disponibles", lead: "Indiquez vos dates : nous comptons les chambres physiques encore libres dans chaque catégorie." },
  offres:      { image: "images/espace/hero-offres.jpg",        title: "Offres et promotions", lead: "Indiquez le code à la réservation, ou touchez le symbole ◇ : le code est repris dans votre réservation." },
  guides:      { image: "images/espace/hero-guides.jpg",        title: "Guides et inspiration", lead: "Quatre quartiers de Paris racontés par la maison, avec les adresses à ne pas manquer." },
  preferences: { image: "images/espace/hero-preferences.jpg",   title: "Mes préférences", lead: "Préférences enregistrées dans votre compte MAISON AUREL." },
  remarques:   { image: "images/espace/hero-remarques.jpg",     title: "Réclamations et remarques", lead: "Adressez votre message au service concerné et suivez son traitement." },
  notifications:{ image:"images/espace/hero-aide.jpg", title:"Notifications", lead:"Retrouvez les actualités de vos réservations, paiements, demandes et services." },
  infos:       { image: "images/espace/hero-informations.jpg",  title: "Profil et informations", lead: "Mettez à jour vos coordonnées personnelles en toute sécurité." },
  parametres:  { image: "images/espace/hero-parametres.jpg",    title: "Paramètres du compte", lead: "Mot de passe, copie de vos données, déconnexion et suppression du compte." },
  aide:        { image: "images/espace/hero-aide.jpg",         title: "Aide et contact", lead: "Consultez les réponses aux questions fréquentes ou contactez la réception." },
  sejour:      { image: "images/hero-stay.jpg", title: "Séjour en cours · Ma note", lead: "Retrouvez les nuitées, les consommations et le solde de votre séjour." },
  blanchisserie:{ image: "images/laundry.jpg", title: "Blanchisserie", lead: "Confiez vos vêtements à la maison et suivez chaque étape de leur traitement." },
  services:    { image: "images/espace/hero-aide.jpg",           title: "Services et consommations", lead: "Consultez les prestations disponibles et suivez les consommations rattachées à votre séjour." }
};

// Rubriques de la page « Aide et support » : photo, texte, et page de l'espace qui répond au besoin.
export const HELP_TOPICS = [
  { image: "images/espace/help-reservation.jpg", title: "Mes réservations", text: "Retrouver, modifier ou annuler un séjour.", panel: "sejours" },
  { image: "images/espace/help-paiement.jpg", title: "Factures et paiements", text: "Consulter les acomptes, soldes et factures.", panel: "releve" },
  { image: "images/espace/help-sejour.jpg", title: "Mon séjour", text: "Retrouver les informations de votre séjour en cours.", panel: "sejour" },
  { image: "images/espace/hero-aide.jpg", title: "Services et consommations", text: "Suivre les prestations rattachées à votre séjour.", panel: "services" },
  { image: "images/espace/hero-remarques.jpg", title: "Réclamations et remarques", text: "Écrire à l'équipe et suivre la réponse.", panel: "remarques" },
  { image: "images/espace/help-compte.jpg", title: "Mon compte", text: "Gérer vos coordonnées et la sécurité de votre compte.", panel: "infos" }
];

