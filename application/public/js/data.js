export const SITE = { name: "MAISON AUREL" };
// Identifiants et images de secours. Les caractéristiques métier viennent de PostgreSQL.
export const ROOMS = [
 {id:"classique",name:"Chambre Classique",image:"images/room1.jpg"},
 {id:"superieure",name:"Chambre Supérieure",image:"images/room2.jpg"},
 {id:"deluxe",name:"Chambre Deluxe",image:"images/room3.jpg"},
 {id:"junior",name:"Suite Junior",image:"images/room-junior.jpg"},
 {id:"aurel",name:"Suite Aurel",image:"images/room-aurel.jpg"}
];

export const SERVICES = { restaurant: "Restaurant & bars", spa: "Spa & Bien-être", blanchisserie: "Blanchisserie", chambre: "Chambre & ménage", reception: "Réception", autre: "Autre" };
export const COUNTRIES = ["Maroc", "France", "Algérie", "Tunisie", "Belgique", "Suisse", "Espagne", "Italie", "Allemagne", "Royaume-Uni", "Portugal", "Pays-Bas", "Canada", "États-Unis", "Émirats arabes unis", "Arabie saoudite", "Autre pays"];

/* ===== V7 : page d'accueil (structure inspirée des grands sites hôteliers, contenus propres à la maison) ===== */
// Envies de la page d'accueil : chaque bouton filtre « Ces chambres pourraient vous plaire ».
export const CHIPS = [
  { id: "bienetre", label: "Bien-être" },
  { id: "luxe", label: "Luxe" },
  { id: "prix", label: "Petits prix" },
  { id: "famille", label: "Famille" }
];
// Les catégories issues de l'API sont associées aux filtres à partir de leur identifiant.
export const ROOM_TAGS = {
  classique: ["prix"], superieure: ["prix"], deluxe: ["bienetre", "famille"], junior: ["luxe", "famille"], aurel: ["luxe", "bienetre", "famille"]
};
// « Au-delà du séjour » : bandeau défilant. image = photo existante du site (mêmes noms que public/images).
export const BEYOND = [
  { title: "Restaurants & Bars", href: "restaurant.html", image: "images/chef.jpg" },
  { title: "Spa & Bien-être", href: "spa.html", image: "images/exp-renaissance.jpg" },
  { title: "Programme de fidélité", href: "signup.html", image: "images/salon-maison.jpg", note: "Points Reward, statuts Argent et Or" }
];
// « Guides et inspiration » : le quartier. Photos Unsplash : node scripts/fetch-images.mjs guides
export const GUIDES = [
  { id: "marais", title: "Le Marais : hôtels particuliers, musées et ruelles", text: "Des hôtels particuliers devenus musées, la plus ancienne place de Paris et le plus ancien marché couvert, le tout à pied.", image: "images/guide1.jpg", fallback: "images/salon-maison.jpg",
    spots: [
      "Place des Vosges : la plus ancienne place planifiée de Paris, voulue par Henri IV au début du XVIIe siècle. Arcades, tilleuls, et la Maison de Victor Hugo sur le côté.",
      "Musée Carnavalet – Histoire de Paris (23 rue de Sévigné) : deux hôtels particuliers consacrés à l'histoire de la ville, de la préhistoire au XXe siècle. Collections permanentes gratuites.",
      "Musée national Picasso-Paris (5 rue de Thorigny) : l'hôtel Salé abrite la plus grande collection publique d'œuvres de Picasso.",
      "Marché des Enfants Rouges (39 rue de Bretagne) : le plus ancien marché couvert de Paris, ouvert en 1615. Plats du monde à table, ou à emporter pour pique-niquer place des Vosges.",
      "Rue des Rosiers : le cœur du quartier juif, ses falafels, ses boulangeries et le musée d'Art et d'Histoire du Judaïsme à l'hôtel de Saint-Aignan.",
      "Musée Cognacq-Jay (8 rue Elzévir) : un cabinet de curiosités du XVIIIe siècle dans un hôtel particulier, à taille humaine.",
      "Hôtel de Soubise et Archives nationales : une cour d'honneur monumentale cachée derrière une porte cochère.",
      "Place du marché Sainte-Catherine : presque piétonne, bordée de terrasses, pour finir la journée comme dans un village."
    ] },
  { id: "montmartre", title: "Montmartre : les ruelles à ne pas manquer", text: "Vignes, ateliers d'artistes, escaliers et vue sur tout Paris : la butte se parcourt sans se presser.", image: "images/guide2.jpg", fallback: "images/evt1.jpg",
    spots: [
      "Basilique du Sacré-Cœur : l'entrée de la basilique est gratuite ; le dôme et la crypte sont payants. Le parvis offre l'un des plus beaux points de vue sur la ville.",
      "Funiculaire ou rue Foyatier : le funiculaire monte au parvis en quelques minutes, les plus courageux prennent les 222 marches.",
      "Place du Tertre : portraitistes et caricaturistes y installent leur chevalet chaque jour, comme au temps des peintres de la butte.",
      "Musée de Montmartre (12 rue Cortot) : l'ancienne maison-atelier où vécut Renoir raconte l'histoire du quartier. Les jardins Renoir donnent sur les vignes.",
      "Clos Montmartre (rue des Saules) : le vignoble de la butte, planté en 1933. La fête des Vendanges a lieu chaque année en octobre.",
      "Rue de l'Abreuvoir et la Maison Rose (2 rue de l'Abreuvoir) : l'une des rues les plus photographiées de Paris, pavée et fleurie.",
      "Place Dalida : une placette pavée, et la vue sur la rue de l'Abreuvoir avec le Sacré-Cœur en toile de fond.",
      "Dalí Paris (11 rue Poulbot) : un musée consacré au peintre catalan, à deux pas de la place du Tertre."
    ] },
  { id: "saint-germain", title: "Saint-Germain-des-Prés : les incontournables en 2 jours", text: "Librairies, cafés où se retrouvaient écrivains et artistes, église romane et jardins.", image: "images/guide3.jpg", fallback: "images/bar.jpg",
    spots: [
      "Église Saint-Germain-des-Prés : l'ancienne abbatiale, l'une des plus anciennes églises de Paris, avec son clocher roman.",
      "Café de Flore et Les Deux Magots : deux terrasses historiques face à face, fréquentées par les écrivains et les artistes de l'après-guerre.",
      "Place de Furstemberg : une petite place arborée et très calme, à quelques pas du boulevard.",
      "Musée national Eugène-Delacroix (6 rue de Furstemberg) : l'atelier du peintre et son jardin, dans un lieu discret.",
      "Jardin du Luxembourg : bassin, chaises vertes et allées ombragées, pour une pause entre deux rues.",
      "Rue de Buci et ses environs : primeurs, fromagers et cafés, pour déjeuner sur le pouce.",
      "Les galeries et librairies de la rue de Seine et de la rue Jacob : une promenade d'une heure, sans itinéraire."
    ] },
  { id: "quais", title: "Les quais de Seine : une journée au fil de l'eau", text: "Bouquinistes, ponts, îles et coucher de soleil : le meilleur de Paris se voit depuis les berges.", image: "images/guide4.jpg", fallback: "images/evt2.jpg",
    spots: [
      "Les bouquinistes : les boîtes vertes alignées sur les quais, livres anciens, gravures et cartes postales. Les berges de la Seine sont classées au patrimoine mondial de l'UNESCO.",
      "Pont Neuf : le plus ancien pont encore debout de Paris, achevé en 1607, malgré son nom.",
      "Square du Vert-Galant : la pointe de l'île de la Cité, au ras de l'eau, pour regarder passer les bateaux.",
      "Cathédrale Notre-Dame de Paris et Sainte-Chapelle : deux monuments gothiques à quelques minutes l'un de l'autre sur l'île de la Cité. Notre-Dame a rouvert ses portes en décembre 2024.",
      "Île Saint-Louis : ruelles calmes et glaciers, pour une pause sucrée.",
      "Pont des Arts : un pont piéton pour traverser vers le Louvre ou l'Institut de France.",
      "Musée d'Orsay (quai Anatole-France) : une ancienne gare pour les impressionnistes, face aux Tuileries.",
      "Pont Alexandre III : ses lampadaires dorés au coucher du soleil, avant de dîner."
    ] }
];
