const { test, expect } = require("@playwright/test");

function dateOffset(days) {
  const date = new Date();
  date.setUTCHours(12, 0, 0, 0);
  date.setUTCDate(date.getUTCDate() + days);
  return date.toISOString().slice(0, 10);
}

async function login(request, email, password) {
  const response = await request.post("/api/auth/connexion", {
    data: { email, mot_de_passe: password }
  });
  expect(response.status()).toBe(200);
  return (await response.json()).token;
}

test("prepare an active validation stay for the live client navigation tests", async ({ request }) => {
  test.setTimeout(120_000);
  const clientToken = await login(request,
    "demo.client@maison-aurel.test", "Client2026!");
  const adminToken = await login(request,
    "demo.admin@maison-aurel.test", "Admin2026!");

  const complaintsResponse = await request.get("/api/reclamations", {
    headers: { Authorization: `Bearer ${clientToken}` }
  });
  expect(complaintsResponse.status()).toBe(200);
  const complaints = await complaintsResponse.json();
  if (!complaints.some(item => item.message === "demande d'information sur le séjour")) {
    const complaint = await request.post("/api/reclamations", {
      headers: { Authorization: `Bearer ${clientToken}` },
      data: {
        type_concerne: "reception",
        message: "demande d'information sur le séjour"
      }
    });
    expect(complaint.status()).toBe(200);
  }

  const staysResponse = await request.get("/api/sejours", {
    headers: { Authorization: `Bearer ${clientToken}` }
  });
  expect(staysResponse.status()).toBe(200);
  let stays = await staysResponse.json();

  if (!stays.some(item => item.date_checkout != null)) {
    const categoriesResponse = await request.get("/api/categories");
    expect(categoriesResponse.status()).toBe(200);
    const categories = await categoriesResponse.json();
    let stay;
    for (let offset = 30; offset <= 180 && !stay; offset += 2) {
      const arrivee = dateOffset(offset);
      const depart = dateOffset(offset + 2);
      const availability = await request.get(
        `/api/disponibilites?arrivee=${arrivee}&depart=${depart}&personnes=1`);
      expect(availability.status()).toBe(200);
      const room = (await availability.json())[0];
      if (room) {
        const category = categories.find(item => item.libelle === room.categorie);
        if (category) stay = { arrivee, depart, category: category.id_categorie, room: room.num_chambre };
      }
    }
    expect(stay, "données pour préparer un séjour terminé").toBeTruthy();
    const booking = await request.post("/api/reservations", {
      headers: { Authorization: `Bearer ${clientToken}` },
      data: {
        id_categorie: stay.category,
        date_arrivee: stay.arrivee,
        date_depart: stay.depart,
        nb_adultes: 1,
        nb_enfants: 0,
        nb_chambres: 1
      }
    });
    expect(booking.status()).toBe(200);
    const reservation = (await booking.json()).num_reservation;
    const deposit = await request.post("/api/client/paiements", {
      headers: { Authorization: `Bearer ${clientToken}` },
      data: {
        num_reservation: reservation,
        type_paiement: "acompte",
        numero_carte: "4242 4242 4242 4242",
        expiration: "2099-12",
        cvv: "123"
      }
    });
    expect(deposit.status()).toBe(200);
    const checkin = await request.post(`/api/checkin/${reservation}`, {
      headers: { Authorization: `Bearer ${adminToken}` },
      data: { num_chambre: stay.room }
    });
    expect(checkin.status()).toBe(200);
    const activeSejour = await checkin.json();
    const balance = await request.post("/api/client/paiements", {
      headers: { Authorization: `Bearer ${clientToken}` },
      data: {
        num_reservation: reservation,
        type_paiement: "solde",
        numero_carte: "4242 4242 4242 4242",
        expiration: "2099-12",
        cvv: "123"
      }
    });
    expect(balance.status()).toBe(200);
    const checkout = await request.post(`/api/checkout/${activeSejour.num_sejour}`, {
      headers: { Authorization: `Bearer ${adminToken}` }
    });
    expect(checkout.status()).toBe(200);
    const refreshed = await request.get("/api/sejours", {
      headers: { Authorization: `Bearer ${clientToken}` }
    });
    expect(refreshed.status()).toBe(200);
    stays = await refreshed.json();
  }

  const reviewsResponse = await request.get("/api/avis", {
    headers: { Authorization: `Bearer ${clientToken}` }
  });
  expect(reviewsResponse.status()).toBe(200);
  const reviews = await reviewsResponse.json();
  if (!reviews.some(item => item.commentaire === "Séjour de validation")) {
    const completed = stays.find(item => item.date_checkout != null
      && !reviews.some(review => review.num_sejour === item.num_sejour));
    if (!completed) {
      throw new Error("Aucun séjour terminé disponible pour créer l'avis de validation");
    }
    const review = await request.post("/api/avis", {
      headers: { Authorization: `Bearer ${clientToken}` },
      data: {
        num_sejour: completed.num_sejour,
        note: 5,
        commentaire: "Séjour de validation"
      }
    });
    expect(review.status()).toBe(200);
  }

  if (stays.some(item => item.date_checkout == null)) return;

  const categoriesResponse = await request.get("/api/categories");
  expect(categoriesResponse.status()).toBe(200);
  const categories = await categoriesResponse.json();

  let stay;
  for (let offset = 30; offset <= 180 && !stay; offset += 2) {
    const arrivee = dateOffset(offset);
    const depart = dateOffset(offset + 2);
    const availability = await request.get(
      `/api/disponibilites?arrivee=${arrivee}&depart=${depart}&personnes=1`);
    expect(availability.status()).toBe(200);
    const room = (await availability.json())[0];
    if (room) {
      const category = categories.find(item => item.libelle === room.categorie);
      if (category) stay = { arrivee, depart, category: category.id_categorie, room: room.num_chambre };
    }
  }
  expect(stay, "available validation dates").toBeTruthy();

  const booking = await request.post("/api/reservations", {
    headers: { Authorization: `Bearer ${clientToken}` },
    data: {
      id_categorie: stay.category,
      date_arrivee: stay.arrivee,
      date_depart: stay.depart,
      nb_adultes: 1,
      nb_enfants: 0,
      nb_chambres: 1
    }
  });
  expect(booking.status()).toBe(200);
  const reservation = (await booking.json()).num_reservation;

  const payment = await request.post("/api/client/paiements", {
    headers: { Authorization: `Bearer ${clientToken}` },
    data: {
      num_reservation: reservation,
      type_paiement: "acompte",
      numero_carte: "4242 4242 4242 4242",
      expiration: "2099-12",
      cvv: "123"
    }
  });
  expect(payment.status()).toBe(200);

  const rooms = await request.get(
    `/api/disponibilites?arrivee=${stay.arrivee}&depart=${stay.depart}&personnes=1&reservation=${reservation}`,
    { headers: { Authorization: `Bearer ${adminToken}` } });
  expect(rooms.status()).toBe(200);
  const available = await rooms.json();
  expect(available.length).toBeGreaterThan(0);

  const checkin = await request.post(`/api/checkin/${reservation}`, {
    headers: { Authorization: `Bearer ${adminToken}` },
    data: { num_chambre: available[0].num_chambre }
  });
  expect(checkin.status()).toBe(200);
  expect((await checkin.json()).num_reservation).toBe(reservation);
});
