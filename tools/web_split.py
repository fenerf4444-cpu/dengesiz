"""Web çıktısını Cloudflare Pages'e uygun hale getirir (dosya başına 25 MB sınırı).

index.wasm ve index.pck gzip'lenir, 20 MB'lık parçalara bölünür; index.html'e eklenen küçük bir
betik parçaları indirip tarayıcıda açar (DecompressionStream) ve motora tek dosya gibi verir.
Parça adları içerik özetini taşır: değişmeyen dosya yeniden indirilmez.

Kullanım: python3 tools/web_split.py build/web build/cloudflare
"""
import gzip, hashlib, json, os, shutil, sys

PART = 20 * 1024 * 1024
LIMIT = 25 * 1024 * 1024
MIME = {"index.wasm": "application/wasm", "index.pck": "application/octet-stream"}
SKIP = set(MIME) | {"_headers", "netlify.toml", "dengesiz.apk", "VERSION", ".nojekyll", ".git"}

LOADER = """<script>
(function () {
	var FILES = %s;
	var orig = window.fetch.bind(window);
	window.fetch = function (input, init) {
		var url = typeof input === 'string' ? input : (input && input.url) || String(input);
		var f = FILES[url.split('?')[0].split('/').pop()];
		if (!f) return orig(input, init);
		if (typeof DecompressionStream === 'undefined') {
			return Promise.reject(new Error('Tarayıcınız çok eski. Lütfen tarayıcınızı güncelleyip yeniden deneyin.'));
		}
		function get(name) {
			return orig(name).then(function (r) {
				if (!r.ok) throw new Error(name + ' indirilemedi (' + r.status + ')');
				return r;
			});
		}
		var parts = f.parts.map(get);          // hepsi aynı anda iner
		parts.forEach(function (p) { p.catch(function () {}); });
		var i = 0, reader = null;
		var joined = new ReadableStream({
			pull: function (c) {
				function step() {
					if (!reader) {
						if (i >= parts.length) { c.close(); return; }
						return parts[i++].then(function (r) { reader = r.body.getReader(); return step(); });
					}
					return reader.read().then(function (x) {
						if (x.done) { reader = null; return step(); }
						c.enqueue(x.value);
					});
				}
				return step();
			}
		});
		return parts[0].then(function () {
			return new Response(joined.pipeThrough(new DecompressionStream('gzip')), { status: 200, headers: { 'Content-Type': f.type } });
		});
	};
})();
</script>
"""


def main(src, dst):
    if os.path.exists(os.path.join(dst, ".git")):
        sys.exit("hedef bir git deposu olmamalı")
    os.makedirs(dst, exist_ok=True)
    for n in os.listdir(src):
        if n not in SKIP and os.path.isfile(os.path.join(src, n)):
            shutil.copy(os.path.join(src, n), dst)
    files = {}
    for name, mime in MIME.items():
        data = gzip.compress(open(os.path.join(src, name), "rb").read(), 9, mtime=0)
        tag = hashlib.sha256(data).hexdigest()[:12]
        parts = []
        for k in range(0, len(data), PART):
            pn = "%s.%s.%d.bin" % (name.replace("index.", "game-"), tag, k // PART)
            open(os.path.join(dst, pn), "wb").write(data[k:k + PART])
            parts.append(pn)
        files[name] = {"type": mime, "parts": parts}
    p = os.path.join(dst, "index.html")
    html = open(p, encoding="utf-8").read()
    mark = '<script src="index.js"></script>'
    assert html.count(mark) == 1, "index.html beklenen biçimde değil"
    open(p, "w", encoding="utf-8").write(html.replace(mark, LOADER % json.dumps(files) + mark))
    open(os.path.join(dst, "_headers"), "w").write(
        "/*\n  Cross-Origin-Opener-Policy: same-origin\n  Cross-Origin-Embedder-Policy: require-corp\n"
        "  X-Content-Type-Options: nosniff\n\n/*.bin\n  Cache-Control: public, max-age=31536000, immutable\n")
    for n in sorted(os.listdir(dst)):
        size = os.path.getsize(os.path.join(dst, n))
        assert size < LIMIT, n + " 25 MB sınırını aşıyor"
        print("%10d %s" % (size, n))


main(sys.argv[1], sys.argv[2])
