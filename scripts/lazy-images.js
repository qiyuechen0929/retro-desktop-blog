/* Auto-add loading="lazy" and decoding="async" to all rendered blog post images */
hexo.extend.filter.register('after_render:html', function (str) {
  if (!str || typeof str !== 'string') return str;
  return str.replace(/<img\b([^>]*?)>/gi, function (match, attrs) {
    let out = attrs;
    if (!/\bloading\s*=/i.test(out)) out += ' loading="lazy"';
    if (!/\bdecoding\s*=/i.test(out)) out += ' decoding="async"';
    return '<img' + out + '>';
  });
});
