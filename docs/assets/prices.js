// Cardamom price page: says whether the newest auction is today's, and draws
// the price history from window.PRICES ([day, average], oldest first).
(function () {
  'use strict';
  var today = new Date(Date.now() + 330 * 60000).toISOString().slice(0, 10); // India
  var card = document.getElementById('latest');
  if (card.getAttribute('data-day') === today) {
    document.getElementById('when').textContent = card.getAttribute('data-today');
  } else {
    document.getElementById('old-price').hidden = false;
  }

  var box = document.getElementById('chart'), all = window.PRICES, days = 91;
  var ms = function (d) { return Date.parse(d) / 864e5; };
  var date = function (d) { return +d.slice(8) + ' ' + window.MONTHS[+d.slice(5, 7) - 1] + ' ' + d.slice(0, 4); };
  var inr = function (n) { return '₹' + n.toLocaleString('en-IN'); };

  function draw() {
    var end = ms(all[all.length - 1][0]);
    var rows = all.filter(function (r) { return ms(r[0]) > end - days; });
    var W = Math.max(box.clientWidth, 280), H = 300, L = 62, R = 14, T = 14, B = 34;
    var v = rows.map(function (r) { return r[1]; });
    var lo = Math.min.apply(null, v), hi = Math.max.apply(null, v);
    var step = [20, 50, 100, 200, 500, 1000, 2000].find(function (s) { return (hi - lo) / s <= 5; }) || 5000;
    lo = Math.floor(lo / step) * step; hi = Math.max(Math.ceil(hi / step) * step, lo + step);
    var x0 = ms(rows[0][0]), span = Math.max(end - x0, 1);
    var X = function (d) { return L + (ms(d) - x0) / span * (W - L - R); };
    var Y = function (n) { return T + (hi - n) / (hi - lo) * (H - T - B); };
    var s = '';
    for (var g = lo; g <= hi; g += step) {
      s += '<line class="grid" x1="' + L + '" x2="' + (W - R) + '" y1="' + Y(g) + '" y2="' + Y(g) + '"/>' +
        '<text x="' + (L - 8) + '" y="' + (Y(g) + 4) + '" text-anchor="end">' + inr(g) + '</text>';
    }
    var n = W < 520 ? 2 : 4;
    for (var i = 0; i <= n; i++) {
      var d = new Date((x0 + span * i / n) * 864e5).toISOString().slice(0, 10);
      s += '<text x="' + X(d) + '" y="' + (H - 10) + '" text-anchor="' + (i === 0 ? 'start' : i === n ? 'end' : 'middle') + '">' +
        (days > 100 ? date(d).replace(/^\d+ /, '') : date(d).replace(/ \d{4}$/, '')) + '</text>';
    }
    s += '<path class="line" d="M' + rows.map(function (r) { return X(r[0]).toFixed(1) + ' ' + Y(r[1]).toFixed(1); }).join('L') + '"/>' +
      '<g class="cursor" hidden><line y1="' + T + '" y2="' + (H - B) + '"/><circle r="5"/></g>';
    box.innerHTML = '<svg viewBox="0 0 ' + W + ' ' + H + '" width="' + W + '" height="' + H + '" role="img" aria-label="' +
      date(rows[0][0]) + ' – ' + date(rows[rows.length - 1][0]) + '">' + s + '</svg><div class="tip" hidden></div>';
    var svg = box.firstChild, cur = svg.querySelector('.cursor'), tip = box.lastChild;
    svg.onpointermove = svg.onpointerdown = function (e) {
      var px = e.clientX - svg.getBoundingClientRect().left;
      var r = rows.reduce(function (a, b) { return Math.abs(X(b[0]) - px) < Math.abs(X(a[0]) - px) ? b : a; });
      var x = X(r[0]);
      cur.removeAttribute('hidden');
      cur.firstChild.setAttribute('x1', x); cur.firstChild.setAttribute('x2', x);
      cur.lastChild.setAttribute('cx', x); cur.lastChild.setAttribute('cy', Y(r[1]));
      tip.hidden = false;
      tip.textContent = date(r[0]) + ': ' + inr(r[1]);
      tip.style.left = Math.min(Math.max(x - tip.offsetWidth / 2, 0), W - tip.offsetWidth) + 'px';
    };
    svg.onpointerleave = function () { cur.setAttribute('hidden', ''); tip.hidden = true; };
  }

  document.querySelectorAll('#ranges button').forEach(function (b) {
    b.onclick = function () {
      days = +b.getAttribute('data-days');
      document.querySelectorAll('#ranges button').forEach(function (o) { o.classList.toggle('on', o === b); });
      draw();
    };
  });
  window.addEventListener('resize', draw);
  draw();
})();
