"""Bundle the rehearsal as a single HTML file. Usage: python pack.py path/to/output.html"""
import base64
from pathlib import Path
import sys

def bundle():
    here = Path(__file__).resolve().parent
    html = (here/'index.html').read_text(encoding='utf-8')
    css = (here/'chapter.css').read_text(encoding='utf-8')
    html = html.replace('<link rel="stylesheet" href="chapter.css">',f'<style>{css}</style>')
    for name in ['case.js','story.js','chapter.js']:
        source=(here/name).read_text(encoding='utf-8')
        assert '</script' not in source.lower()
        html=html.replace(f'<script src="{name}"></script>',f'<script>{source}</script>')
    for img in (here/'art').glob('*.png'):
        data=base64.b64encode(img.read_bytes()).decode('ascii')
        html=html.replace('src="art/'+img.name+'"','src="data:image/png;base64,'+data+'"')
    assert 'src="art/' not in html and '<script src=' not in html
    return html

if __name__=='__main__':
    path=Path(sys.argv[1])
    if path.suffix.lower()!='.html' or path.resolve()==Path(__file__).with_name('index.html').resolve():
        raise SystemExit('Choose a new .html path, separate from index.html.')
    path.write_text(bundle(),encoding='utf-8')
