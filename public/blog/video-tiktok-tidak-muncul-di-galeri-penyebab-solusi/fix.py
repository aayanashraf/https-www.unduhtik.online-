import json, re, difflib
from pathlib import Path

def read(p): return Path(p).read_text(encoding="utf-8")
def write(p, t): Path(p).write_text(t, encoding="utf-8")

# 1) 404 redirect
old = "/en/blog/download-tiktok-video-without-watermark/"
new = "/en/blog/how-to-download-tiktok-videos-without-quality-loss/"
if Path("vercel.json").exists():
    cfg = json.loads(read("vercel.json"))
    r = cfg.setdefault("redirects", [])
    if not any(x.get("source") == old for x in r):
        r.append({"source": old, "destination": new, "statusCode": 301})
        write("vercel.json", json.dumps(cfg, indent=2))
else:
    t = read("_redirects") if Path("_redirects").exists() else ""
    if old not in t:
        write("_redirects", f"{old} {new} 301\n{t}")
print("Redirect done")

# 2) Internal links (homepage)
links = {
 "/blog/cara-download-video-tiktok-di-laptop-tanpa-aplikasi/": "Cara download video TikTok di laptop tanpa aplikasi",
 "/blog/cara-download-video-tiktok-iphone-tanpa-watermark/": "Cara download video TikTok di iPhone tanpa watermark",
 "/blog/link-tiktok-tidak-valid-atau-tidak-ditemukan-penyebab-solusi/": "Link TikTok tidak valid? Penyebab dan solusinya",
 "/blog/tiktok-down/": "TikTok down? Cara mengeceknya",
}
html = read("index.html")
if "panduan-terkait" not in html:
    items = "".join(f'<li><a href="{u}">{a}</a></li>\n' for u, a in links.items())
    block = f'<section id="panduan-terkait">\n<h2>Panduan Terkait</h2>\n<ul>\n{items}</ul>\n</section>\n'
    mark = "<footer" if "<footer" in html else "</body>"
    write("index.html", html.replace(mark, block + mark, 1))
print("Links done")

# 3) Duplicate check (sirf report, kuch delete nahi hota)
def text(url):
    u = url.strip("/")
    f = Path(u) if u.endswith(".html") else Path(u) / "index.html"
    if not f.exists(): f = Path(u + ".html")
    if not f.exists(): return None
    t = re.sub(r"(?s)<(script|style|nav|header|footer).*?</\1>|<[^>]+>", " ", read(f))
    return t.lower().split()

pairs = [
 ("/video-tiktok-tidak-bisa-diunduh.html", "/blog/video-tiktok-tidak-bisa-diunduh-penyebab-dan-solusi/"),
 ("/download-mp3-tiktok.html", "/blog-download-mp3-tiktok.html"),
 ("/cara-download-tiktok-iphone.html", "/blog/cara-download-video-tiktok-iphone-tanpa-watermark/"),
]
for a, b in pairs:
    x, y = text(a), text(b)
    if x is None or y is None:
        print("File nahi mili:", a, b)
    else:
        s = difflib.SequenceMatcher(None, x, y, autojunk=False).ratio()
        print(f"{s:.0%} milta julta: {a}  <->  {b}")