"""Render input and output transfers from the two unstalled RTL traces."""
from pathlib import Path

art=['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1140 440" font-family="DejaVu Sans,sans-serif" fill="#ecf5fb">',
     '<rect width="1140" height="440" rx="16" fill="#102436"/>']
def label(x,y,t,size=14,color='#ecf5fb'):
    art.append(f'<text x="{x}" y="{y}" font-size="{size}" fill="{color}">{t}</text>')
label(28,39,'AES-128    /    Block transfers at 100 MHz',23)
label(28,70,'Rising edge')
for t in range(35):
    x=180+26*t
    art.append(f'<path d="M{x} 82V372" stroke="#355065"/>')
    label(x+4,70,t,13)
for bank,name in enumerate(('iterative','pipelined')):
    rows=[list(map(int,r.split())) for r in Path(f'build/{name}.dat').read_text().splitlines()]
    assert [r[0] for r in rows]==list(range(35))
    y=104+150*bank
    label(28,y,name.upper(),16,'#82cfff')
    for lane,title,color in [(1,'Accepted','#63ddc5'),(2,'Delivered','#ffc477')]:
        count=0
        line=y+14+48*(lane-1)
        label(28,line+20,title)
        for t,row in enumerate(rows):
            x=180+26*t
            if row[lane]:
                art.append(f'<rect x="{x}" y="{line}" width="24" height="28" rx="4" fill="{color}"/>')
                label(x+(8 if count<10 else 4),line+19,count,13,'#102436')
                count+=1
label(28,411,'Labels are block indices. Both first transfers occur at edge 11. Subsequent outputs arrive every 10 edges or every edge.',15)
Path('reports/transfers.svg').write_text('\n'.join(art+['</svg>'])+'\n')
