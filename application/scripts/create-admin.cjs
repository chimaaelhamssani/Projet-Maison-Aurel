// Crée (ou promeut) le PREMIER administrateur système. Usage : node scripts/create-admin.cjs email@exemple.com "Nom Prénom"
// Ne lit que serviceAccountKey.json (jamais affiché). L'admin n'a PAS de droits financiers (voir roles.json).
const path = require("path"), admin = require("firebase-admin"), CFG = require("../public/js/pro/roles.json");
admin.initializeApp({ credential: admin.credential.cert(require(path.join(__dirname, "..", "serviceAccountKey.json"))) });
(async () => {
  const [email, name = "Administrateur"] = process.argv.slice(2);
  if (!email) { console.log('Usage : node scripts/create-admin.cjs email "Nom"'); process.exit(1); }
  let u; try { u = await admin.auth().getUserByEmail(email); } catch { u = await admin.auth().createUser({ email, displayName: name, emailVerified: true, password: require("crypto").randomBytes(18).toString("base64url") }); console.log("Compte créé : utilisez « Mot de passe oublié » sur login.html pour choisir le mot de passe."); }
  await admin.auth().setCustomUserClaims(u.uid, { role: "admin", dept: CFG.roles.admin.dept, perms: CFG.roles.admin.perms });
  await admin.firestore().doc("employees/" + u.uid).set({ uid: u.uid, email, name, role: "admin", dept: CFG.roles.admin.dept, status: "actif", createdAt: admin.firestore.FieldValue.serverTimestamp() }, { merge: true });
  console.log("OK : " + email + " est administrateur système. Ouvrez http://localhost:5000/espace-pro après connexion.");
  process.exit(0);
})().catch(e => { console.error("ÉCHEC :", e.message); process.exit(1); });
