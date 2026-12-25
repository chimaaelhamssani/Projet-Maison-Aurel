const { test, expect } = require("@playwright/test");

const roles = {
  client: ["demo.client@maison-aurel.test", "Client2026!"],
  reservation: ["demo.reservation@maison-aurel.test", "Resa2026!"],
  reception: ["demo.reception@maison-aurel.test", "Reception2026!"],
  housekeeping: ["demo.housekeeping@maison-aurel.test", "Menage2026!"],
  laundry: ["demo.blanchisserie@maison-aurel.test", "Linge2026!"],
  fnb: ["demo.services@maison-aurel.test", "Service2026!"],
  finance: ["demo.finance@maison-aurel.test", "Finance2026!"],
  dg: ["demo.direction@maison-aurel.test", "Direction2026!"],
  operations: ["demo.operations@maison-aurel.test", "Operations2026!"],
  admin: ["demo.admin@maison-aurel.test", "Admin2026!"]
};

const matrix = {
  client: {
    "/api/reservations": 200, "/api/sejours": 200, "/api/factures": 200,
    "/api/paiements": 200, "/api/reclamations": 200, "/api/avis": 200,
    "/api/client/options": 200, "/api/stats/fidelite": 200,
    "/api/stats/occupation": 403, "/api/admin/hotels": 403
  },
  reservation: {
    "/api/reservations": 200, "/api/sejours": 200, "/api/factures": 403,
    "/api/paiements": 403, "/api/reclamations": 403, "/api/rooms": 403,
    "/api/stats/occupation": 403
  },
  reception: {
    "/api/reservations": 200, "/api/sejours": 200, "/api/factures": 200,
    "/api/paiements": 200, "/api/reclamations": 200, "/api/rooms": 200,
    "/api/stats/occupation": 403, "/api/admin/hotels": 403
  },
  housekeeping: {
    "/api/reservations": 403, "/api/sejours": 200, "/api/reclamations": 200,
    "/api/rooms": 200, "/api/service-requests": 200, "/api/laundry/orders": 403,
    "/api/stats/occupation": 403
  },
  laundry: {
    "/api/reservations": 403, "/api/sejours": 200, "/api/reclamations": 200,
    "/api/laundry/orders": 200, "/api/service-requests": 200,
    "/api/factures": 403, "/api/paiements": 403,
    "/api/rooms": 403, "/api/stats/occupation": 403
  },
  fnb: {
    "/api/reservations": 403, "/api/sejours": 200, "/api/reclamations": 200,
    "/api/service-requests": 200, "/api/laundry/orders": 403,
    "/api/factures": 403, "/api/paiements": 403,
    "/api/rooms": 403, "/api/stats/occupation": 403
  },
  finance: {
    "/api/reservations": 200, "/api/sejours": 200, "/api/factures": 200,
    "/api/paiements": 200, "/api/stats/occupation": 200,
    "/api/stats/fidelite": 200, "/api/reclamations": 403,
    "/api/rooms": 403, "/api/admin/hotels": 403
  },
  dg: {
    "/api/reservations": 200, "/api/sejours": 200, "/api/factures": 200,
    "/api/paiements": 200, "/api/reclamations": 200,
    "/api/stats/occupation": 200, "/api/stats/fidelite": 200,
    "/api/rooms": 403, "/api/laundry/orders": 403, "/api/admin/hotels": 403
  },
  operations: {
    "/api/reservations": 200, "/api/sejours": 200, "/api/reclamations": 200,
    "/api/stats/occupation": 200, "/api/rooms": 200, "/api/shifts": 200,
    "/api/factures": 403, "/api/paiements": 403,
    "/api/laundry/orders": 403, "/api/admin/hotels": 403
  },
  admin: {
    "/api/reservations": 200, "/api/sejours": 200, "/api/factures": 200,
    "/api/paiements": 200, "/api/reclamations": 200,
    "/api/stats/occupation": 200, "/api/stats/fidelite": 200,
    "/api/admin/hotels": 200, "/api/admin/role-permissions": 200,
    "/api/admin/audit": 200, "/api/admin/employes": 200, "/api/avis": 403
  }
};

test("real role permissions are enforced by the live API", async ({ request }) => {
  test.setTimeout(120_000);
  for (const [role, [email, password]] of Object.entries(roles)) {
    const login = await request.post("/api/auth/connexion", {
      data: { email, mot_de_passe: password }
    });
    expect(login.status(), role + " login").toBe(200);
    const token = (await login.json()).token;
    for (const [route, expected] of Object.entries(matrix[role])) {
      const response = await request.get(route, {
        headers: { Authorization: `Bearer ${token}` }
      });
      expect(response.status(), `${role} ${route}`).toBe(expected);
    }
  }
});
