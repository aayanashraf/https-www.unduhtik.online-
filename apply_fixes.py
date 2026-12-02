import re, pathlib
p = pathlib.Path('public/index.html')
s = p.read_text(encoding='utf-8')
m = re.search(r'<a\b[^>]*href="([^"]*)blog/video-tiktok-tidak-muncul-di-galeri-penyebab-solusi/"[^>]*>.*?</a>', s, re.S)
if not m:
    print('HOMEPAGE: anchor nahi mila, kuch change nahi kiya')
else:
    base, open_tag = m.group(1), re.match(r'<a\b[^>]*>', m.group(0)).group(0)
    items = [
        ('blog-download-mp3-tiktok.html', 'Cara Ubah Video TikTok Jadi Lagu MP3 Suara Jernih'),
        ('blog/download-video-tiktok-tanpa-kehilangan-kualitas/', 'Cara Download Video TikTok Tanpa Kehilangan Kualitas'),
        ('blog/link-tiktok-tidak-valid-atau-tidak-ditemukan-penyebab-solusi/', 'Link TikTok Tidak Valid atau Tidak Ditemukan? 6 Cara Memperbaikinya'),
    ]
    add = ''
    for path, text in items:
        if path in s:
            continue
        tag = re.sub(r'href="[^"]*"', 'href="%s%s"' % (base, path), open_tag)
        add += '\n' + tag + text + '</a>'
    if add:
        s = s.replace(m.group(0), m.group(0) + add, 1)
        p.write_text(s, encoding='utf-8')
        print('HOMEPAGE: links add ho gaye')
    else:
        print('HOMEPAGE: pehle se maujood')
snippet = ("<script>if(location.hostname==='unduhtik.up.railway.app')"
           "{location.replace('https://www.unduhtik.online'+location.pathname+location.search)}</script>\n")
n = 0
for f in pathlib.Path('public').rglob('*.html'):
    t = f.read_text(encoding='utf-8')
    if 'unduhtik.up.railway.app' in t or '</head>' not in t:
        continue
    f.write_text(t.replace('</head>', snippet + '</head>', 1), encoding='utf-8')
    n += 1
print('REDIRECT: %d pages mein add hua' % n)
