// Menu client de l'en-tête (toutes les pages) : bouton « Connexion » ou prénom + panneau latéral.
// Session et données viennent maintenant du backend Spring Boot (PostgreSQL).
import { api, me, logout, session, esc, homeOf } from "./api.js";

const fr = n => Number(n || 0).toLocaleString("fr-FR");
const userIcon = `<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.4" aria-hidden="true"><circle cx="12" cy="12" r="9.5"/><circle cx="12" cy="9.5" r="3.2"/><path d="M5.8 18.6c1.4-2.6 3.6-3.8 6.2-3.8s4.8 1.2 6.2 3.8"/></svg>`;
const MAIN_LINKS = [["Vos favoris", "favoris.html"], ["Vos réservations", "reservations.html"], ["Votre compte de fidélité", "fidelite.html"], ["Votre relevé de points", "releve.html"], ["Vos informations", "informations.html"]];

export async function initClientMenu(host) {
  let user;
  try { user = session.get()?.token ? await me() : null; }
  catch (error) {
    console.error("[menu client]", error);
    host.innerHTML = `<span class="status on err" role="alert">Session indisponible : ${esc(error.message)}</span>`;
    return;
  }
  if (!user) { host.innerHTML = `<a class="acc-btn" href="login.html">${userIcon}<span>Connexion</span></a>`; return; }
  const shown = ([user.prenom, user.nom].filter(Boolean).join(" ") || user.email).trim(), first = shown.split(/\s+/)[0];
  if (user.role !== "client") { host.innerHTML = `<a class="acc-btn" href="staff.html">${userIcon}<span>${esc(first)}</span></a>`; return; }

  host.innerHTML = `<button class="acc-btn" type="button" aria-haspopup="dialog" aria-expanded="false" aria-controls="acc-panel">${userIcon}<i class="acc-dot" aria-hidden="true"></i><span>${esc(first)}</span></button>`;
  document.body.insertAdjacentHTML("beforeend", `<div class="acc-ov" hidden></div>
<aside class="acc-panel" id="acc-panel" role="dialog" aria-modal="true" aria-label="Mon espace client" hidden tabindex="-1">
  <button class="acc-x" type="button" aria-label="Fermer">✕</button>
  <h2 class="acc-name">${esc(shown)}</h2>
  <div class="acc-tier"><span class="acc-crest" aria-hidden="true">A</span><p><small>Statut</small><b id="acc-tier">…</b></p></div>
  <dl class="acc-pts"><div><dt>Points Reward :</dt><dd id="acc-reward">…</dd></div><div><dt>Séjours facturés :</dt><dd id="acc-status">…</dd></div><div><dt>Total dépensé :</dt><dd id="acc-nights">…</dd></div></dl>
  <nav class="acc-links" aria-label="Mon espace">${MAIN_LINKS.map(([t, h]) => `<a href="${h}">${t}</a>`).join("")}</nav>
  <hr>
  <nav class="acc-links acc-sub"><a href="aide.html">Aide et support</a><button type="button" id="acc-out">Se déconnecter</button></nav>
</aside>`);

  const btn = host.querySelector(".acc-btn"), panel = document.getElementById("acc-panel"), ov = document.querySelector(".acc-ov");
  let loaded = false;
  const fill = async () => {
    if (loaded) return; loaded = true;
    try {
      const [l] = await api("/stats/fidelite");
      document.getElementById("acc-tier").textContent = String(l?.niveau || "Classique").toUpperCase();
      document.getElementById("acc-reward").textContent = fr(l?.points);
      document.getElementById("acc-status").textContent = fr(l?.sejours_factures);
      document.getElementById("acc-nights").textContent = fr(l?.total_depense) + " €";
    } catch (e) { console.warn("[menu client]", e.message); }
  };
  const open = o => {
    panel.hidden = ov.hidden = !o; btn.setAttribute("aria-expanded", o);
    document.documentElement.style.overflow = o ? "hidden" : "";
    requestAnimationFrame(() => { panel.classList.toggle("open", o); ov.classList.toggle("open", o); });
    if (o) { panel.focus(); fill(); }
  };
  btn.onclick = () => open(panel.hidden);
  panel.querySelector(".acc-x").onclick = () => open(false);
  ov.onclick = () => open(false);
  document.addEventListener("keydown", e => { if (e.key === "Escape" && !panel.hidden) open(false); });
  panel.addEventListener("click", e => { if (e.target.closest("a")) open(false); });
  document.getElementById("acc-out").onclick = () => { logout(); location.href = "index.html"; };
}
