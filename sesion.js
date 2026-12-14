/* Sesión única de las herramientas de Grupo ECIPSA.
   Todas las páginas viven en https://mmmsa221.github.io/ (mismo origen), así que comparten la sesión.
   Uso en cada herramienta, en el <head>:
     <script src="https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2.45.4/dist/umd/supabase.js"></script>
     <script src="/sesion.js"></script>
     <script>ECI.exigir('cabida');</script>      // oculta la página hasta validar; sin sesión vuelve al hall
   Después: await ECI.listo  → { sesion, usuario }   ·   await ECI.token()  → token para llamar a Supabase
   Registro de uso: automático desde ECI.exigir (ver abajo y sql/040_actividad.sql). */
(function () {
  var SB_URL = 'https://xwprtfxtrwcyrzdiamvd.supabase.co';
  var SB_KEY = 'sb_publishable_HOL_2wM5kz2tPr7t8oTJWQ_X2pRapkh';
  var HALL = '/';
  var client = window.supabase.createClient(SB_URL, SB_KEY, {
    auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: true, storageKey: 'eci-sesion' }
  });

  function usuario(s) {
    if (!s) return null;
    var m = s.user.app_metadata || {};
    return { id: s.user.id, email: s.user.email, nombre: m.nombre || s.user.email, rol: m.rol || 'user', herramientas: m.herramientas || [] };
  }
  async function sesion() { var r = await client.auth.getSession(); return r.data.session; }
  // Pide al servidor una sesión nueva: trae los permisos vigentes (si se cambió el grupo, se ven sin volver a ingresar)
  async function fresca() {
    var s = await sesion(); if (!s) return null;
    try { var r = await client.auth.refreshSession(); if (r.data && r.data.session) return r.data.session; } catch (e) { }
    return s;
  }

  var resolver;
  var ECI = {
    SB_URL: SB_URL, SB_KEY: SB_KEY, client: client, usuario: usuario, sesion: sesion, fresca: fresca,
    listo: new Promise(function (ok) { resolver = ok; }),
    token: async function () { var s = await sesion(); return s ? s.access_token : null; },
    // Encabezados para la API REST de Supabase con el usuario logueado
    headers: async function () { var t = await ECI.token(); var h = { apikey: SB_KEY }; if (t) h.Authorization = 'Bearer ' + t; return h; },
    exigir: function (herramienta) {
      document.documentElement.style.visibility = 'hidden';
      sesion().then(function (s) {
        var u = usuario(s);
        if (!u) { location.replace(HALL + '?volver=' + encodeURIComponent(location.pathname + location.search + location.hash)); return; }
        if (herramienta && u.herramientas.indexOf(herramienta) < 0) {
          // Puede ser una sesión vieja: se renueva una vez antes de rechazar
          return fresca().then(function (s2) {
            var u2 = usuario(s2);
            if (!u2 || u2.herramientas.indexOf(herramienta) < 0) { location.replace(HALL + '?sin=' + encodeURIComponent(herramienta)); return; }
            document.documentElement.style.visibility = '';
            iniciarRegistro(herramienta, s2);
            resolver({ sesion: s2, usuario: u2 });
          });
        }
        document.documentElement.style.visibility = '';
        iniciarRegistro(herramienta, s);
        resolver({ sesion: s, usuario: u });
      }).catch(function () { location.replace(HALL); });
      return ECI.listo;
    },
    salir: async function () {
      cerrarSeccion(); registrar('salir');
      try { await Promise.race([enviar(), new Promise(function (ok) { setTimeout(ok, 1500); })]); } catch (e) { }
      try { await client.auth.signOut(); } catch (e) { } location.replace(HALL);
    },
    // Registro de uso: ECI.registrar('evento', { herramienta, seccion, detalle, ya:true })
    registrar: function (evento, datos) { registrar(evento, datos); if (datos && datos.ya) enviar(); },
    // Para herramientas sin pestañas detectables: ECI.seccion('Nombre')  ·  ECI.seccion(null) vuelve a lo automático
    seccion: function (nombre) { REG.manual = nombre ? String(nombre).slice(0, 120) : null; paso(true); }
  };

  /* ═══ Registro de uso (sql/040_actividad.sql) ═══
     Cada herramienta queda registrada sola al pasar por ECI.exigir: 'abrir' y luego 'seccion' con los
     segundos de uso activo (pestaña visible y con movimiento en los últimos 5 min) en cada pestaña.
     La sección se detecta sola: [role=tab][aria-selected=true], nav [aria-current], o el último <h2>
     que pasó por arriba de la pantalla. Si algo falla, la herramienta sigue funcionando igual. */
  var PASO = 5000, INACTIVO = 5 * 60 * 1000, ENVIO = 2 * 60 * 1000;
  var UA = String(navigator.userAgent || '').slice(0, 300);
  var REG = { herr: null, cola: [], token: null, sec: null, seg: 0, mov: Date.now(), manual: null };

  function pagina() { return (location.pathname + location.hash).slice(0, 300); }
  function registrar(evento, datos) {
    datos = datos || {};
    REG.cola.push({ herramienta: datos.herramienta || REG.herr || 'hall', evento: evento, seccion: datos.seccion || null,
      segundos: datos.segundos == null ? null : datos.segundos, pagina: pagina(), detalle: datos.detalle || null, ua: UA });
    if (REG.cola.length > 200) REG.cola.splice(0, REG.cola.length - 200);
  }
  function enviar() {
    if (!REG.cola.length || !REG.token) return Promise.resolve();
    var lote = REG.cola.splice(0, 50);
    try {
      return fetch(SB_URL + '/rest/v1/rpc/registrar_actividad', {
        method: 'POST', keepalive: true,
        headers: { apikey: SB_KEY, Authorization: 'Bearer ' + REG.token, 'Content-Type': 'application/json' },
        body: JSON.stringify({ p: lote })
      }).then(function () { if (REG.cola.length) return enviar(); }).catch(function () { });
    } catch (e) { return Promise.resolve(); }
  }
  function textoDe(el) {
    var d = el.dataset || {};
    if (d.seccion) return String(d.seccion).slice(0, 60);
    var c = el.cloneNode(true);   // el nombre visible, sin íconos ni contadores
    Array.prototype.forEach.call(c.querySelectorAll('svg,.cnt,.badge,[aria-hidden="true"]'), function (x) { x.remove(); });
    var t = c.textContent.replace(/\s+/g, ' ').replace(/\s*\d+$/, '').trim();
    return (t || d.tab || d.pais || '').slice(0, 60);
  }
  function seccionActual() {
    if (REG.manual) return REG.manual;
    var partes = [];
    Array.prototype.forEach.call(document.querySelectorAll('[role="tab"][aria-selected="true"], nav [aria-current="page"], nav [aria-current="true"]'), function (el) {
      var t = textoDe(el); if (t && partes.indexOf(t) < 0) partes.push(t);
    });
    if (partes.length) return partes.join(' · ').slice(0, 120);
    var hs = document.querySelectorAll('h2'), lim = window.innerHeight * 0.4, actual = null;
    for (var i = 0; i < hs.length; i++) {
      var r = hs[i].getBoundingClientRect();
      if (!r.height) continue;
      if (r.top <= lim) actual = hs[i]; else break;
    }
    return actual ? textoDe(actual) || 'Principal' : 'Principal';
  }
  function cerrarSeccion() {
    if (REG.herr && REG.sec && REG.seg >= 1) registrar('seccion', { seccion: REG.sec, segundos: Math.round(REG.seg) });
    REG.seg = 0;
  }
  function paso(soloSeccion) {
    if (!REG.herr) return;
    if (!soloSeccion && document.visibilityState === 'visible' && Date.now() - REG.mov < INACTIVO) REG.seg += PASO / 1000;
    var s; try { s = seccionActual(); } catch (e) { s = 'Principal'; }
    if (s !== REG.sec) { cerrarSeccion(); REG.sec = s; }
  }
  function iniciarRegistro(herramienta, s) {
    if (s) REG.token = s.access_token;
    if (!herramienta || REG.herr) return;
    REG.herr = herramienta;
    registrar('abrir'); enviar();
    setTimeout(function () { paso(true); }, 1500);
    setInterval(paso, PASO);
    setInterval(function () { cerrarSeccion(); enviar(); }, ENVIO);
  }
  ['pointerdown', 'keydown', 'wheel', 'scroll', 'touchstart'].forEach(function (ev) {
    window.addEventListener(ev, function () { REG.mov = Date.now(); }, { passive: true, capture: true });
  });
  var ultMover = 0;
  window.addEventListener('mousemove', function () { var t = Date.now(); if (t - ultMover > 10000) { ultMover = t; REG.mov = t; } }, { passive: true });
  document.addEventListener('visibilitychange', function () {
    if (document.visibilityState === 'hidden') { cerrarSeccion(); enviar(); } else { REG.mov = Date.now(); }
  });
  window.addEventListener('pagehide', function () { cerrarSeccion(); enviar(); });
  window.addEventListener('hashchange', function () { paso(true); });
  document.addEventListener('click', function () { setTimeout(function () { paso(true); }, 300); }, true);
  // Si la sesión se cierra en otra pestaña, esta también vuelve al hall
  client.auth.onAuthStateChange(function (ev, s) {
    if (s && s.access_token) { REG.token = s.access_token; if (REG.cola.length) setTimeout(enviar, 0); }
    if (ev === 'SIGNED_OUT' && location.pathname !== HALL) location.replace(HALL);
  });
  window.ECI = ECI;
})();
