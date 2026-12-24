// Ela-Care website: shared top bar and footer, language switch (Malayalam /
// English), mobile menu and role tabs.
(function () {
  'use strict';
  var saved = null;
  try { saved = localStorage.getItem('elacare.lang'); } catch (e) {}
  var lang = saved === 'en' || saved === 'ml' ? saved : 'en';
  document.documentElement.lang = lang;

  function t(ml, en) { return '<span class="ml">' + ml + '</span><span class="en">' + en + '</span>'; }
  var page = document.body.getAttribute('data-page') || '';
  function link(href, id, ml, en) {
    return '<a href="' + href + '"' + (page === id ? ' class="on"' : '') + '>' + t(ml, en) + '</a>';
  }

  var top = document.getElementById('top');
  if (top) {
    top.className = 'top';
    top.innerHTML =
      '<div class="wrap">' +
      '<a class="brand" href="index.html"><img src="assets/logo-192.png" alt="">' +
      '<span>' + t('ഏല-കെയർ', 'Ela-Care') + '<small>' + t('ഏലം കർഷകരുടെ ആപ്പ്', 'Cardamom farm manager') + '</small></span></a>' +
      '<nav class="nav" id="nav">' +
      link('index.html', 'home', 'ഹോം', 'Home') +
      link('features.html', 'features', 'എന്ത് ഗുണം?', 'What it does') +
      link('roles.html', 'roles', 'ആർക്കൊക്കെ', 'Who it is for') +
      link('crop-doctor.html', 'doctor', 'ക്രോപ്പ് ഡോക്ടർ', 'Crop Doctor') +
      link('history.html', 'history', 'ഏലം ഹിസ്റ്ററി', 'Crop history') +
      link('help.html', 'help', 'സഹായം', 'Help & videos') +
      link('index.html#plans', 'plans', 'പ്ലാനുകൾ', 'Plans') +
      '</nav>' +
      '<button class="lang" id="langBtn" title="Language">' + t('English', 'മലയാളം') + '</button>' +
      '<button class="menu-btn" aria-label="Menu" id="menuBtn">☰</button></div>';
    document.getElementById('menuBtn').onclick = function () {
      document.getElementById('nav').classList.toggle('open');
    };
    document.getElementById('langBtn').onclick = function () {
      lang = lang === 'ml' ? 'en' : 'ml';
      document.documentElement.lang = lang;
      try { localStorage.setItem('elacare.lang', lang); } catch (e) {}
      document.dispatchEvent(new Event('langchange'));
    };
  }

  var foot = document.getElementById('foot');
  if (foot) {
    foot.innerHTML =
      '<div class="wrap"><div class="cols">' +
      '<div><h4>' + t('ഏല-കെയർ', 'Ela-Care') + '</h4><p class="small">' +
      t('ഇടുക്കിയിലെ ഏലം, കുരുമുളക് കർഷകർക്കും വ്യാപാരികൾക്കും കടകൾക്കും ഡ്രയറുകൾക്കും തൊഴിലാളികൾക്കും വേണ്ടി ഒരു ആപ്പ്.',
        'One app for cardamom and pepper planters, dealers, agri stores, dryers and workers of the High Range.') +
      '</p><p class="small">Future Pharma Group of Concerns India Private Limited (FPGCI Pvt Ltd)<br>' +
      'CIN U46497KL2026PTC100992</p></div>' +
      '<div><h4>' + t('പേജുകൾ', 'Pages') + '</h4><ul>' +
      '<li><a href="features.html">' + t('എനിക്ക് എന്ത് ഗുണം?', 'What it does for me') + '</a></li>' +
      '<li><a href="roles.html">' + t('ആർക്കൊക്കെ ഉപയോഗിക്കാം', 'Who it is for') + '</a></li>' +
      '<li><a href="crop-doctor.html">' + t('ക്രോപ്പ് ഡോക്ടർ', 'Crop Doctor') + '</a></li>' +
      '<li><a href="history.html">' + t('ഏലം ഹിസ്റ്ററി, എന്റെ അഡ്വൈസർ', 'Cardamom history, My advisor') + '</a></li>' +
      '<li><a href="help.html">' + t('സഹായം, വീഡിയോ', 'Help & videos') + '</a></li>' +
      '<li><a href="index.html#plans">' + t('പ്ലാനുകൾ', 'Plans') + '</a></li></ul></div>' +
      '<div><h4>' + t('നിയമം, സ്വകാര്യത', 'Legal') + '</h4><ul>' +
      '<li><a href="privacy.html">' + t('സ്വകാര്യതാ നയം', 'Privacy policy') + '</a></li>' +
      '<li><a href="terms.html">' + t('ഉപയോഗ നിബന്ധനകൾ', 'Terms of use') + '</a></li>' +
      '<li><a href="delete-account.html">' + t('അക്കൗണ്ട് ഡിലീറ്റ് ചെയ്യാൻ', 'Delete your account') + '</a></li>' +
      '<li><a href="mailto:fpgcipvtltd@gmail.com">fpgcipvtltd@gmail.com</a></li></ul></div>' +
      '</div><div class="legal">© 2026 FPGCI Pvt Ltd · ' +
      t('ആപ്പിലെ മരുന്ന് ഉപദേശം ഒരു സഹായം മാത്രമാണ്; ലേബലും കൃഷി ഓഫീസറുടെ ഉപദേശവും നോക്കി മാത്രം തളിക്കുക.',
        'Spray advice in the app is a guide only; always follow the product label and your agriculture officer.') +
      '</div></div>';
  }

  // Role tabs (roles.html): buttons with data-role show the matching .role.
  var tabs = document.querySelectorAll('.tabs [data-role]');
  function showRole(id) {
    var found = false;
    tabs.forEach(function (b) {
      var on = b.getAttribute('data-role') === id;
      found = found || on;
      b.classList.toggle('on', on);
    });
    if (!found) return false;
    document.querySelectorAll('.role').forEach(function (r) { r.classList.toggle('on', r.id === id); });
    return true;
  }
  if (tabs.length) {
    tabs.forEach(function (b) {
      b.onclick = function () {
        var id = b.getAttribute('data-role');
        showRole(id);
        history.replaceState(null, '', '#' + id);
      };
    });
    if (!showRole(location.hash.slice(1))) showRole(tabs[0].getAttribute('data-role'));
    window.addEventListener('hashchange', function () { showRole(location.hash.slice(1)); });
  }

  window.ElaCare = { lang: function () { return lang; }, t: t };
})();
