"""Web yükleme ekranındaki büyük PNG yerine aynı görselin küçük JPG'sini kullanır (hızlı görünsün).

Kullanım: python3 tools/web_splash.py build/web
"""
import os, shutil, sys

out = sys.argv[1]
page = os.path.join(out, "index.html")
html = open(page, encoding="utf-8").read()
assert html.count('src="index.png"') == 1, "index.html beklenen biçimde değil"
shutil.copy(os.path.join(os.path.dirname(os.path.abspath(__file__)), "splash.jpg"), os.path.join(out, "splash.jpg"))
open(page, "w", encoding="utf-8").write(html.replace('src="index.png"', 'src="splash.jpg"'))
