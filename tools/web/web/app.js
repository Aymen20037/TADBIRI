// TADBIRI License Manager — interface web (premier incrément).
// JavaScript sans framework : routage par ancre (#/dashboard, ...),
// appels fetch vers l'API JSON du serveur local. Le jeton complet d'une
// licence n'est gardé qu'en mémoire vive, le temps de télécharger le
// fichier .tdbl ; il n'est jamais affiché ni conservé.
(function () {
  'use strict';

  var toastEl = document.getElementById('toast');
  var issuedToken = null;
  var issuedFileName = 'licence.tdbl';
  var transferredToken = null;
  var transferredFileName = 'licence.tdbl';

  function toast(message, isError) {
    toastEl.textContent = message;
    toastEl.classList.toggle('error', !!isError);
    toastEl.hidden = false;
    window.setTimeout(function () { toastEl.hidden = true; }, 5000);
  }

  function esc(value) {
    return String(value == null ? '' : value)
      .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;').replace(/'/g, '&#39;');
  }

  async function api(path, options) {
    var res = await fetch(path, Object.assign({ headers: { 'Content-Type': 'application/json' } }, options || {}));
    var data = null;
    try { data = await res.json(); } catch (e) { data = null; }
    if (!res.ok) {
      var message = (data && data.error) || ('Erreur HTTP ' + res.status);
      throw new Error(message);
    }
    return data;
  }

  function formData(form) {
    var data = {};
    new FormData(form).forEach(function (value, key) { data[key] = value.trim(); });
    return data;
  }

  // -------------------------------------------------------------------------
  // Authentification
  // -------------------------------------------------------------------------

  async function refreshMe() {
    var me = await api('/api/me');
    var loggedIn = !!(me && me.username);
    document.getElementById('nav').hidden = !loggedIn;
    document.getElementById('userbox').hidden = !loggedIn;
    if (loggedIn) document.getElementById('username').textContent = me.username;
    return loggedIn;
  }

  async function showPage(page) {
    var loggedIn = await refreshMe();
    document.querySelectorAll('.page').forEach(function (el) { el.hidden = true; });
    if (!loggedIn) {
      document.getElementById('page-login').hidden = false;
      // Si la base n'a pas encore d'administrateur, proposer sa création.
      try {
        var res = await fetch('/api/me');
        // L'API ne révèle pas l'existence d'un admin : on propose la
        // création ; le serveur refusera (409) si un admin existe déjà.
        document.getElementById('setupBox').hidden = false;
      } catch (e) { /* formulaire de connexion reste utilisable */ }
      return;
    }
    var target = document.getElementById('page-' + page) || document.getElementById('page-dashboard');
    target.hidden = false;
    document.querySelectorAll('#nav a').forEach(function (a) {
      a.classList.toggle('active', a.dataset.page === page);
    });
    if (page === 'dashboard') loadDashboard();
    if (page === 'customers') loadCustomers();
    if (page === 'orders') loadOrders();
    if (page === 'licenses') { loadLicenses(); loadTransfers(); }
    if (page === 'pricing') loadPricing();
    if (page === 'tools') loadTools();
  }

  function currentPage() {
    var hash = window.location.hash || '#/dashboard';
    var page = hash.replace(/^#\//, '').split('/')[0];
    return ['dashboard', 'customers', 'orders', 'licenses', 'pricing', 'tools'].indexOf(page) >= 0 ? page : 'dashboard';
  }

  function downloadBlob(blob, fileName) {
    var url = URL.createObjectURL(blob);
    var a = document.createElement('a');
    a.href = url;
    a.download = fileName;
    document.body.appendChild(a);
    a.click();
    a.remove();
    URL.revokeObjectURL(url);
  }

  async function downloadFile(path, fileName) {
    var res = await fetch(path);
    if (!res.ok) {
      var message = 'Erreur HTTP ' + res.status;
      try {
        var data = await res.json();
        if (data && data.error) message = data.error;
      } catch (e) { /* garder le message generique */ }
      throw new Error(message);
    }
    var blob = await res.blob();
    downloadBlob(blob, fileName);
  }

  // -------------------------------------------------------------------------
  // Tableau de bord
  // -------------------------------------------------------------------------

  async function loadDashboard() {
    try {
      var s = await api('/api/dashboard');
      var cards = [
        ['Clients', s.customers], ['Commandes', s.orders],
        ['Licences émises', s.licenses],
        ['Chiffre d\'affaires (payé)', s.revenuePaid],
        ['Commandes payées', s.ordersPaid],
        ['Commandes en attente', s.ordersPending],
        ['Licences actives', s.licensesActive],
        ['Licences transférées', s.licensesTransferred],
        ['Assistances en cours', s.supportOngoing],
        ['Assistances terminées', s.supportEnded],
      ];
      document.getElementById('statsCards').innerHTML = cards.map(function (c) {
        return '<div class="stat"><div class="label">' + esc(c[0]) + '</div><div class="value">' + esc(c[1]) + '</div></div>';
      }).join('');
      document.getElementById('ordersPaid').textContent = s.ordersPaid;
      document.getElementById('ordersPending').textContent = s.ordersPending;
      document.getElementById('revenue').textContent = s.revenuePaid;
      document.getElementById('licensesActive').textContent = s.licensesActive;
      document.getElementById('licensesTransferred').textContent = s.licensesTransferred;
      document.getElementById('supportOngoing').textContent = s.supportOngoing;
      document.getElementById('supportEnded').textContent = s.supportEnded;
    } catch (e) { toast(e.message, true); }
  }

  // -------------------------------------------------------------------------
  // Clients
  // -------------------------------------------------------------------------

  async function loadCustomers() {
    try {
      var data = await api('/api/customers');
      var rows = data.customers || [];
      var tbody = document.querySelector('#customersTable tbody');
      tbody.innerHTML = rows.map(function (c) {
        return '<tr><td>' + esc(c.name) + '</td><td>' + esc(c.businessName) + '</td><td>' +
          esc(c.city) + '</td><td>' + esc(c.phone) + '</td><td>' + esc(c.createdAt) +
          '</td><td><button class="btn btn-sm" type="button" data-new-order="' + esc(c.id) +
          '" data-name="' + esc(c.name) + '">+ Commande</button></td></tr>';
      }).join('');
      document.getElementById('customersEmpty').hidden = rows.length > 0;
      tbody.querySelectorAll('[data-new-order]').forEach(function (btn) {
        btn.addEventListener('click', function () {
          window.location.hash = '#/orders';
          var select = document.getElementById('orderCustomerSelect');
          if (select) select.value = btn.dataset.newOrder;
        });
      });
    } catch (e) { toast(e.message, true); }
  }

  // -------------------------------------------------------------------------
  // Commandes
  // -------------------------------------------------------------------------

  async function loadOrders() {
    try {
      var customers = await api('/api/customers');
      var select = document.getElementById('orderCustomerSelect');
      select.innerHTML = (customers.customers || []).map(function (c) {
        return '<option value="' + esc(c.id) + '">' + esc(c.name) + ' — ' + esc(c.businessName) + '</option>';
      }).join('');
      var data = await api('/api/orders');
      var rows = data.orders || [];
      var tbody = document.querySelector('#ordersTable tbody');
      tbody.innerHTML = rows.map(function (o) {
        var pay = o.paymentStatus === 'paid'
          ? '<span class="badge">Payée</span>'
          : '<button class="btn btn-sm" type="button" data-pay="' + esc(o.id) + '">Marquer payée</button>';
        return '<tr><td>' + esc(o.orderNumber) + '</td><td>' + esc(o.customerName || '') +
          '<br><span class="muted">' + esc(o.businessName || '') + '</span></td><td>' +
          esc(o.pricePaid) + ' ' + esc(o.currency) + '</td><td>' + pay +
          (o.paymentMethod ? '<br><span class="muted">' + esc(o.paymentMethod) + '</span>' : '') +
          '</td><td>' + esc(o.updatesStart) + ' → ' + esc(o.updatesEnd) +
          '</td><td>' + esc(o.supportStart) + ' → ' + esc(o.supportEnd) + '</td><td>' +
          '<button class="btn btn-sm" type="button" data-issue="' + esc(o.orderNumber) + '">+ Licence</button></td></tr>';
      }).join('');
      document.getElementById('ordersEmpty').hidden = rows.length > 0;
      tbody.querySelectorAll('[data-pay]').forEach(function (btn) {
        btn.addEventListener('click', async function () {
          try {
            await api('/api/orders/' + encodeURIComponent(btn.dataset.pay) + '/pay', { method: 'POST', body: JSON.stringify({}) });
            toast('Commande marquée payée.');
            loadOrders();
          } catch (e) { toast(e.message, true); }
        });
      });
      tbody.querySelectorAll('[data-issue]').forEach(function (btn) {
        btn.addEventListener('click', function () {
          window.location.hash = '#/licenses';
          var sel = document.getElementById('issueOrderSelect');
          if (sel) sel.value = btn.dataset.issue;
          var input = document.querySelector('#issueForm input[name="installationId"]');
          if (input) input.focus();
        });
      });
    } catch (e) { toast(e.message, true); }
  }

  // -------------------------------------------------------------------------
  // Licences
  // -------------------------------------------------------------------------

  async function loadLicenses() {
    try {
      var orders = await api('/api/orders');
      var select = document.getElementById('issueOrderSelect');
      select.innerHTML = (orders.orders || []).map(function (o) {
        return '<option value="' + esc(o.orderNumber) + '">' + esc(o.orderNumber) + ' — ' + esc(o.customerName || '') + ' (' + esc(o.pricePaid) + ')</option>';
      }).join('');
      var data = await api('/api/licenses');
      var rows = data.licenses || [];
      var transferSelect = document.getElementById('transferLicenseSelect');
      transferSelect.innerHTML = rows.filter(function (l) { return l.status === 'active'; }).map(function (l) {
        return '<option value="' + esc(l.id) + '">' + esc(l.id) + ' — ' + esc(l.customerName || '') + ' (' + esc(l.installationId || '') + ')</option>';
      }).join('');
      var tbody = document.querySelector('#licensesTable tbody');
      tbody.innerHTML = rows.map(function (l) {
        var badge = l.status === 'active' ? '<span class="badge">Active</span>' : '<span class="badge transferred">Transférée</span>';
        return '<tr><td><button class="btn btn-sm" type="button" data-detail="' + esc(l.id) + '">' + esc(l.id) + '</button><br><span class="muted">' + esc(l.tokenMasked) + '</span></td><td>' +
          esc(l.orderNumber || '') + '</td><td>' + esc(l.customerName || '') + '</td><td>' +
          esc(l.installationId || '') + '</td><td>' + esc(l.licenseType) + ' (v' + esc(l.schemaVersion) + ')</td><td>' +
          esc(l.updatesUntil || '') + '</td><td>' + badge + '</td></tr>';
      }).join('');
      document.getElementById('licensesEmpty').hidden = rows.length > 0;
      tbody.querySelectorAll('[data-detail]').forEach(function (btn) {
        btn.addEventListener('click', function () { loadLicenseDetail(btn.dataset.detail); });
      });
    } catch (e) { toast(e.message, true); }
  }

  async function loadTransfers() {
    try {
      var data = await api('/api/transfers');
      var rows = data.transfers || [];
      var tbody = document.querySelector('#transfersTable tbody');
      tbody.innerHTML = rows.map(function (t) {
        return '<tr><td>' + esc(t.transferredAt) + '</td><td>' + esc(t.licenseId) +
          '</td><td>' + esc(t.oldInstallationId) + '</td><td>' + esc(t.newInstallationId) +
          '</td><td>' + esc(t.reason || '') + '</td></tr>';
      }).join('');
      document.getElementById('transfersEmpty').hidden = rows.length > 0;
    } catch (e) { toast(e.message, true); }
  }

  async function loadLicenseDetail(licenseId) {
    try {
      var data = await api('/api/licenses/' + encodeURIComponent(licenseId));
      var detail = document.getElementById('licenseDetail');
      document.getElementById('detailLicenseId').textContent = data.license.id;
      document.getElementById('detailDevices').textContent = (data.devices || []).map(function (d) {
        return d.installationId + ' (' + d.status + ')';
      }).join(', ') || '—';
      document.getElementById('detailEvents').innerHTML = (data.events || []).map(function (e) {
        return '<li>' + esc(e.createdAt) + ' — ' + esc(e.eventType) + ' : ' + esc(e.detail) + '</li>';
      }).join('') || '<li>Aucun événement.</li>';
      detail.hidden = false;
    } catch (e) { toast(e.message, true); }
  }

  // -------------------------------------------------------------------------
  // Outils : export, sauvegarde, restauration, versions
  // -------------------------------------------------------------------------

  async function loadTools() {
    loadReleases();
  }

  async function loadReleases() {
    try {
      var data = await api('/api/releases');
      var rows = data.releases || [];
      var tbody = document.querySelector('#releasesTable tbody');
      tbody.innerHTML = rows.map(function (r) {
        return '<tr><td>' + esc(r.version) + '</td><td>' + esc(r.buildNumber) +
          '</td><td>' + esc(r.type) + '</td><td>' + esc(r.createdAt) +
          '</td><td>' + esc(r.apkPath || '') + '</td></tr>';
      }).join('');
      document.getElementById('releasesEmpty').hidden = rows.length > 0;
    } catch (e) { toast(e.message, true); }
  }

  // -------------------------------------------------------------------------
  // Prix
  // -------------------------------------------------------------------------

  async function loadPricing() {
    try {
      var data = await api('/api/price');
      var current = data.current;
      document.getElementById('currentPrice').textContent = current.price + ' ' + current.currency;
      document.getElementById('currentPriceFrom').textContent = 'À compter du ' + current.effectiveFrom + (current.createdBy ? ' · par ' + current.createdBy : '');
      var tbody = document.querySelector('#pricingTable tbody');
      tbody.innerHTML = (data.history || []).map(function (p) {
        return '<tr><td>' + esc(p.price) + '</td><td>' + esc(p.currency) + '</td><td>' +
          esc(p.effectiveFrom) + '</td><td>' + esc(p.createdBy || '') + '</td></tr>';
      }).join('');
    } catch (e) { toast(e.message, true); }
  }

  // -------------------------------------------------------------------------
  // Formulaires
  // -------------------------------------------------------------------------

  document.getElementById('loginForm').addEventListener('submit', async function (ev) {
    ev.preventDefault();
    var err = document.getElementById('loginError');
    err.hidden = true;
    try {
      await api('/api/login', { method: 'POST', body: JSON.stringify(formData(ev.target)) });
      window.location.hash = '#/dashboard';
      showPage('dashboard');
    } catch (e) { err.textContent = e.message; err.hidden = false; }
  });

  document.getElementById('setupForm').addEventListener('submit', async function (ev) {
    ev.preventDefault();
    var err = document.getElementById('setupError');
    err.hidden = true;
    try {
      await api('/api/setup', { method: 'POST', body: JSON.stringify(formData(ev.target)) });
      toast('Administrateur créé. Vous êtes connecté.');
      window.location.hash = '#/dashboard';
      showPage('dashboard');
    } catch (e) { err.textContent = e.message; err.hidden = false; }
  });

  document.getElementById('logoutBtn').addEventListener('click', async function () {
    try { await api('/api/logout', { method: 'POST', body: '{}' }); } catch (e) { /* ignorer */ }
    window.location.hash = '#/dashboard';
    showPage('dashboard');
  });

  document.getElementById('customerForm').addEventListener('submit', async function (ev) {
    ev.preventDefault();
    try {
      await api('/api/customers', { method: 'POST', body: JSON.stringify(formData(ev.target)) });
      ev.target.reset();
      toast('Client ajouté.');
      loadCustomers();
    } catch (e) { toast(e.message, true); }
  });

  document.getElementById('orderForm').addEventListener('submit', async function (ev) {
    ev.preventDefault();
    try {
      var created = await api('/api/orders', { method: 'POST', body: JSON.stringify(formData(ev.target)) });
      ev.target.reset();
      toast('Commande créée : ' + created.orderNumber + ' — ' + created.pricePaid + ' ' + created.currency + '.');
      loadOrders();
    } catch (e) { toast(e.message, true); }
  });

  document.getElementById('issueForm').addEventListener('submit', async function (ev) {
    ev.preventDefault();
    try {
      var issued = await api('/api/licenses/issue', { method: 'POST', body: JSON.stringify(formData(ev.target)) });
      issuedToken = issued.token;
      issuedFileName = issued.fileName || 'licence.tdbl';
      document.getElementById('issuedId').textContent = issued.licenseId;
      document.getElementById('issuedUpdates').textContent = issued.updatesUntil;
      document.getElementById('issuedBox').hidden = false;
      toast('Licence émise. Téléchargez le fichier .tdbl maintenant : le jeton complet n\'est pas stocké.');
      loadLicenses();
    } catch (e) { toast(e.message, true); }
  });

  document.getElementById('downloadTdbl').addEventListener('click', function () {
    if (!issuedToken) { toast('Aucune licence à télécharger.', true); return; }
    var blob = new Blob([issuedToken + '\n'], { type: 'text/plain' });
    downloadBlob(blob, issuedFileName);
  });

  document.getElementById('transferForm').addEventListener('submit', async function (ev) {
    ev.preventDefault();
    try {
      var transferred = await api('/api/licenses/transfer', { method: 'POST', body: JSON.stringify(formData(ev.target)) });
      transferredToken = transferred.token;
      transferredFileName = transferred.fileName || 'licence.tdbl';
      document.getElementById('transferredId').textContent = transferred.licenseId;
      document.getElementById('transferredDevice').textContent = transferred.newInstallationId;
      document.getElementById('transferredUpdates').textContent = transferred.updatesUntil;
      document.getElementById('transferredBox').hidden = false;
      toast('Licence transférée. Téléchargez le nouveau fichier .tdbl maintenant : le jeton complet n\'est pas stocké.');
      loadLicenses();
      loadTransfers();
    } catch (e) { toast(e.message, true); }
  });

  document.getElementById('downloadTransferTdbl').addEventListener('click', function () {
    if (!transferredToken) { toast('Aucune licence transférée à télécharger.', true); return; }
    var blob = new Blob([transferredToken + '\n'], { type: 'text/plain' });
    downloadBlob(blob, transferredFileName);
  });

  document.querySelectorAll('[data-export]').forEach(function (btn) {
    btn.addEventListener('click', async function () {
      try {
        await downloadFile('/api/export/' + btn.dataset.export, 'export-' + btn.dataset.export + '.csv');
        toast('Export téléchargé.');
      } catch (e) { toast(e.message, true); }
    });
  });

  document.getElementById('backupBtn').addEventListener('click', async function () {
    try {
      await downloadFile('/api/backup', 'sauvegarde-tadbiri-admin.db');
      toast('Sauvegarde téléchargée. Conservez-la hors du PC.');
    } catch (e) { toast(e.message, true); }
  });

  document.getElementById('restoreForm').addEventListener('submit', async function (ev) {
    ev.preventDefault();
    var out = document.getElementById('restoreResult');
    out.textContent = 'Restauration en cours…';
    out.className = 'muted';
    try {
      var res = await fetch('/api/restore', { method: 'POST', body: new FormData(ev.target) });
      var data = null;
      try { data = await res.json(); } catch (e) { data = null; }
      if (!res.ok) throw new Error((data && data.error) || ('Erreur HTTP ' + res.status));
      out.textContent = (data && data.message) || 'Base restaurée.';
      out.className = 'ok';
      toast('Base restaurée. Vous allez être déconnecté : reconnectez-vous.');
      window.setTimeout(function () { window.location.hash = '#/dashboard'; showPage('dashboard'); }, 2000);
    } catch (e) { out.textContent = e.message; out.className = 'error'; }
  });

  document.getElementById('releaseForm').addEventListener('submit', async function (ev) {
    ev.preventDefault();
    try {
      var data = formData(ev.target);
      data.buildNumber = parseInt(data.buildNumber, 10);
      await api('/api/releases', { method: 'POST', body: JSON.stringify(data) });
      ev.target.reset();
      toast('Version enregistrée.');
      loadReleases();
    } catch (e) { toast(e.message, true); }
  });

  document.getElementById('verifyForm').addEventListener('submit', async function (ev) {
    ev.preventDefault();
    var out = document.getElementById('verifyResult');
    try {
      var result = await api('/api/licenses/verify', { method: 'POST', body: JSON.stringify(formData(ev.target)) });
      if (result.valid) {
        out.textContent = 'VALIDE — licence ' + result.licenseId + ' (' + result.product + ', ' + result.country + '), mises à jour jusqu\'au ' + result.updatesUntil + '.';
        out.className = 'ok';
      } else {
        out.textContent = 'INVALIDE — ' + (result.message || result.reason || 'licence invalide');
        out.className = 'error';
      }
    } catch (e) { out.textContent = e.message; out.className = 'error'; }
  });

  document.getElementById('priceForm').addEventListener('submit', async function (ev) {
    ev.preventDefault();
    try {
      await api('/api/price', { method: 'POST', body: JSON.stringify(formData(ev.target)) });
      ev.target.reset();
      toast('Prix modifié. Les commandes déjà enregistrées gardent leur prix.');
      loadPricing();
    } catch (e) { toast(e.message, true); }
  });

  window.addEventListener('hashchange', function () { showPage(currentPage()); });
  showPage(currentPage());
})();
