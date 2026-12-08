"""Draw the actual mocked widget tree for source-layout review, NOT native proof."""
import html
from pathlib import Path
def write(L,W,path,texture_dir=None):
    frames=list(L.globals().Frames.values());cache={};parent=L.globals().UIParent
    def ident(f):return f['order']
    def box(f):
        i=ident(f)
        if i in cache:return cache[i]
        if i==ident(parent):return (0,0,1600,1000)
        p=f['parent'];px,py,pw,ph=box(p) if p else (0,0,1600,1000)
        w,h=f['w']or 100,f['h']or 20
        if f['kind']=='Font':
            if not f['w']:w=f.GetStringWidth(f)
            if not f['h']:h=f.GetStringHeight(f)
        anchors=f['anchors'];coords=[]
        factors={'TOPLEFT':(0,0),'TOP':(.5,0),'TOPRIGHT':(1,0),'LEFT':(0,.5),'CENTER':(.5,.5),'RIGHT':(1,.5),'BOTTOMLEFT':(0,1),'BOTTOM':(.5,1),'BOTTOMRIGHT':(1,1)}
        for _,a in anchors.items():
            r=a['relative'];rx,ry,rw,rh=box(r) if r else (px,py,pw,ph)
            ox,oy=factors.get(a['relativePoint'],(0,0));fx,fy=factors.get(a['point'],(0,0))
            coords.append((fx,fy,rx+rw*ox+(a['x']or 0),ry+rh*oy-(a['y']or 0)))
        if len(coords)>1:
            for aa in coords:
                for bb in coords:
                    if aa[0]!=bb[0]:w=(bb[2]-aa[2])/(bb[0]-aa[0])
                    if aa[1]!=bb[1]:h=(bb[3]-aa[3])/(bb[1]-aa[1])
        x,y=px,py
        if coords:x,y=coords[0][2]-coords[0][0]*w,coords[0][3]-coords[0][1]*h
        cache[i]=(x,y,w,h);return cache[i]
    def visible(f):
        cur=f;belongs=False
        while cur:
            if cur['visible'] is False:return False
            if ident(cur) in [ident(W.HUD),ident(W.Planner)]:belongs=True
            cur=cur['parent']
        return belongs
    def rgb(c):
        return '#'+''.join(f'{round(c[i]*255):02x}' for i in (1,2,3))
    def region_key(f):
        kind=f['kind']
        region=kind in ('Font','Texture','Line')
        host=f['parent'] if region else f
        level=host.GetFrameLevel(host)
        layer={'BACKGROUND':1,'BORDER':2,'ARTWORK':3,'OVERLAY':4,'HIGHLIGHT':5}.get(f['layer'],0)
        return (level,ident(host),layer,ident(f))
    def opacity(f):
        alpha=1
        while f:
            if f['alpha'] is not None:alpha*=f['alpha']
            f=f['parent']
        return alpha
    nodes=[]
    for f in sorted(frames,key=region_key):
        if not visible(f) or f['layer']=='HIGHLIGHT':continue
        x,y,w,h=box(f)
        if w<=0 or h<=0:continue
        css=f'left:{x}px;top:{y}px;width:{w}px;height:{h}px;opacity:{opacity(f)};'
        bg,border,value=f['background'],f['border'],f['value']
        if bg:
            css+=f'background-color:{rgb(bg)}{round((bg[4] if bg[4] is not None else 1)*255):02x};'
        if border:
            alpha=border[4] if border[4] is not None else 1
            css+=f'border:1px solid {rgb(border)}{round(alpha*255):02x};'
        content=''
        fill=f['fill']
        if fill and f['kind']=='Texture':
            css+=f'background-color:{rgb(fill)}{round(fill[4]*255):02x};'
            content=' '
        backdrop=f['backdrop']
        if backdrop and texture_dir and backdrop['bgFile']:
            asset=Path(texture_dir)/(backdrop['bgFile'].split(chr(92))[-1]+'.png')
            if asset.is_file():
                css+=f'background:transparent url(&quot;{asset.resolve().as_uri()}&quot;) center / 100% 100% no-repeat;'
        texture=f['textureValue'] or f['normalAsset']
        if texture_dir and texture and f['kind'] in ('Texture','Button'):
            name=str(texture).replace(chr(92),'/').rsplit('/',1)[-1]
            image=Path(texture_dir)/(name+'.png')
            if image.is_file():
                uv=f['uv'];l,r,t,b=[uv[i] for i in (1,2,3,4)] if uv else [0,1,0,1]
                iw,ih=w/(r-l),h/(b-t)
                css+=f'background-image:url(&quot;{image.resolve().as_uri()}&quot;);background-size:{iw}px {ih}px;background-position:{-l*iw}px {-t*ih}px;background-repeat:no-repeat;'
                content=' '
        if f['kind']=='Line' and f['start']:
            px,py,*_=box(f['parent']);a=f['start'];b=f['finish']
            x1,y1,x2,y2=px+a[1],py-a[2],px+b[1],py-b[2]
            nodes.append(f'<svg style="position:absolute;left:0;top:0;width:1600px;height:1000px"><line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="#b62516" stroke-width="2.7"/></svg>')
            continue
        if f['kind']=='CheckButton':
            content='&#10003;' if f['checked'] else ' '
            name='Checked' if f['checked'] else 'Unchecked'
            asset=Path(texture_dir)/(name+'.png') if texture_dir else None
            if asset and asset.is_file():
                css+=f'background-image:url(&quot;{asset.resolve().as_uri()}&quot;);background-size:100% 100%;'
                content=' '
            else:
                css+=f'width:20px;height:20px;left:{x+4}px;top:{y+4}px;border:1px solid #76582c;color:white;background:'+('#355028;' if f['checked'] else '#e4cd9a;')+'text-align:center;'
        if f['kind']=='Slider' and f['maximum']:
            css+='background:#dbc597;border:1px solid #9b7f4a;'
            travel=h-28;pos=travel*(f['progressValue'] or 0)/max(1,f['maximum'])
            content=f'<div style="background:#977440;left:2px;top:{pos}px;width:8px;height:26px"></div>'
        if value is not None and f['kind'] in ('Font','EditBox'):
            color=f['textColor'];size=f['fontSize']or 12
            css+=f'font-size:{size}px;color:{rgb(color)if color else "#302012"};text-align:{(f["justifyH"]or "left").lower()};'
            if f['justifyV']=='MIDDLE':css+=f'line-height:{h:g}px;'
            content=html.escape(str(value)).replace(chr(10),'<br>')
        if bg or content:nodes.append('<div style="'+css+'">'+content+'</div>')
    page='<!doctype html><meta charset="utf-8"><title>Writ Compass layout proof</title><style>*{box-sizing:border-box}body{margin:0;background:#28251e;font-family:Georgia,serif}div{position:absolute;overflow:hidden;line-height:1.16}header{font:16px Arial;color:#f6eace;padding:20px}</style><header>Writ Compass | Offline layout preview</header>'+''.join(nodes)
    path.parent.mkdir(parents=True,exist_ok=True);path.write_text(page,encoding='utf-8')
