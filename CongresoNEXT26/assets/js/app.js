(function () {
  const E = window.ESTUDIANTE, DIAS = window.DIAS, ACT = window.ACTIVIDADES;
  const $ = (s, r = document) => r.querySelector(s);
  const esc = (s) => String(s || "").replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));

  // ---- Identidad ----
  const ini = E.nombre.split(" ").filter(Boolean).map((w) => w[0]).slice(0, 2).join("");
  $("#avatar").textContent = ini;
  $("#nombre").textContent = E.nombre;
  $("#datos").textContent = `Matrícula ${E.matricula} · ${E.carrera}`;
  $("#uni").textContent = E.universidad;
  $("#fechas").textContent = E.fechas;
  $("#reto-general").innerHTML = `<strong>Mi reto personal después del congreso:</strong> ${esc(E.retoGeneral)}`;

  // ---- Estadísticas ----
  const asist = ACT.filter((a) => a.asistio);
  $("#s-act").textContent = asist.length;
  $("#s-dias").textContent = new Set(asist.map((a) => a.dia)).size;
  $("#s-nas").textContent = DIAS.filter((d) => !ACT.some((a) => a.dia === d.id && a.asistio)).length;

  // ---- Filtros ----
  let filtro = "todos";
  const fbar = $("#filters");
  const opciones = [{ id: "todos", t: "Todo el congreso" }]
    .concat(DIAS.map((d) => ({ id: d.id, t: d.nombre })))
    .concat([{ id: "taller", t: "Taller" }]);
  fbar.innerHTML = opciones.map((o) => `<button class="chip${o.id === "todos" ? " on" : ""}" data-f="${o.id}">${o.t}</button>`).join("") +
    `<button class="chip sep" id="toggleAll">Abrir / cerrar todo</button>`;

  // ---- Timeline ----
  function render() {
    const tl = $("#timeline");
    let html = "";
    DIAS.forEach((d) => {
      let items = ACT.filter((a) => a.dia === d.id);
      if (filtro === "taller") items = items.filter((a) => a.tipo === "taller");
      else if (filtro !== "todos" && filtro !== d.id) items = [];
      if (!items.length) return;
      html += `<div class="day" id="${d.id}"><h3>${d.nombre} ${d.fecha}</h3><small>${d.modalidad}</small></div>`;
      items.forEach((a) => {
        const idx = ACT.indexOf(a);
        const cls = a.asistio ? (a.tipo === "taller" ? "taller" : "") : "no";
        const tipoTxt = a.tipo === "taller" ? "Taller" : "Conferencia magistral";
        const estado = a.asistio ? `<span class="tag ok">Asistí</span>` : `<span class="tag no">No asistió</span>`;
        const thumb = a.foto ? `<img class="thumb" loading="lazy" src="assets/img/${a.foto}" alt="Evidencia: ${esc(a.titulo)}">` : "";
        let body;
        if (a.asistio) {
          body = `${a.foto ? `<img class="big" loading="lazy" src="assets/img/${a.foto}" alt="Evidencia: ${esc(a.titulo)}" data-zoom>` : ""}
            <div class="cols">
              <div class="box full"><h5>Conclusiones</h5><p>${esc(a.conclusion)}</p></div>
              <div class="box"><h5>Puntos de interés</h5><ul>${a.puntos.map((p) => `<li>${esc(p)}</li>`).join("")}</ul></div>
              <div class="box reto"><h5>Reto personal</h5><p>${esc(a.reto)}</p></div>
            </div>`;
        } else {
          body = `<p class="noasistio"><strong>No asistió.</strong> El martes 24 de noviembre no me tocó asistir al congreso, por lo que no cuento con conclusiones, puntos de interés ni reto personal de las ponencias de ese día.</p>`;
        }
        html += `<article class="item ${cls}" data-i="${idx}"><div class="card">
          <div class="card-head" role="button" tabindex="0" aria-expanded="false">
            ${thumb}
            <div class="txt">
              <div class="top"><span>${esc(d.nombre)} ${esc(d.fecha.split(" ")[0])} · ${esc(a.hora)}</span><span class="tag ${a.tipo}">${tipoTxt}</span>${estado}</div>
              <h4>${esc(a.titulo)}</h4>
              <div class="who2">${esc(a.ponente)} · ${esc(a.lugar)}</div>
            </div>
            <span class="arrow">⌄</span>
          </div>
          <div class="body">${body}</div></div></article>`;
      });
    });
    tl.innerHTML = html || `<p class="section-sub">No hay actividades con este filtro.</p>`;
  }

  document.addEventListener("click", (e) => {
    const chip = e.target.closest(".chip[data-f]");
    if (chip) {
      filtro = chip.dataset.f;
      document.querySelectorAll(".chip[data-f]").forEach((c) => c.classList.toggle("on", c === chip));
      render();
      return;
    }
    if (e.target.id === "toggleAll") {
      const items = document.querySelectorAll(".item");
      const abrir = [...items].some((i) => !i.classList.contains("open"));
      items.forEach((i) => i.classList.toggle("open", abrir));
      return;
    }
    const z = e.target.closest("[data-zoom]");
    if (z) { $("#lb img").src = z.src; $("#lb").classList.add("on"); return; }
    if (e.target.closest("#lb")) { $("#lb").classList.remove("on"); return; }
    const head = e.target.closest(".card-head");
    if (head) {
      const it = head.closest(".item");
      it.classList.toggle("open");
      head.setAttribute("aria-expanded", it.classList.contains("open"));
    }
  });
  document.addEventListener("keydown", (e) => {
    if (e.key === "Escape") $("#lb").classList.remove("on");
    if ((e.key === "Enter" || e.key === " ") && e.target.classList.contains("card-head")) { e.preventDefault(); e.target.click(); }
  });

  render();
})();
