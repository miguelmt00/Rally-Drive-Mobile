import numpy as np, json, struct, math
from PIL import Image, ImageDraw
MATS={'paint':((1,1,1),.35,.3),'glass':((.05,.09,.14),.6,.08),'black':((.03,.03,.035),0,.7),
 'carbon':((.09,.09,.11),.6,.35),'lamp':((1,.96,.82),.3,.1),'red':((.6,.02,.02),.2,.4),'metal':((.6,.6,.63),.9,.3)}
BLUE,NAVY,WHITE,DARK,DIRT=(.03,.22,.78),(.02,.05,.2),(.92,.93,.95),(.02,.02,.03),(.32,.24,.15)
tris={m:[] for m in MATS}  # (posições, normais, cor)
def add(m,p,n=None,c=(1,1,1)):
    p=np.array(p,float)
    if n is None:
        v=np.cross(p[1]-p[0],p[2]-p[0]); L=np.linalg.norm(v)
        if L<1e-9: return
        n=[v/L]*3
    tris[m].append((p,np.array(n),c))
def prof(t,z): a=np.array(t); return float(np.interp(z,a[:,0],a[:,1]))
BELT=[(-1.95,.0),(-1.86,.14),(-1.4,.24),(-.8,.33),(1.7,.40),(1.93,.28)]
CAB=[(-.88,.33),(-.18,.73),(.25,.79),(1.15,.76),(1.65,.60),(1.9,.34)]
SUB=[2,2,4,2,2,6,4,4]; SEG=sum([[i]*k for i,k in enumerate(SUB)],[])
def section(z):
    d=abs(abs(z)-1.3); low=-.40
    if d<.46: low=max(low,-.41+math.sqrt(.46**2-d*d))
    b=max(prof(BELT,z),low+.14); h=max(prof(CAB,z)-b,0) if -.88<z<1.9 else 0
    w=.80-.16*min(max((abs(z)-1.6)/.35,0),1)**2+.19*max(0,1-(d/.62)**4)
    g=min(.74,w*.9)
    c=[(0,low),(w*.9,low),(w,low+.07),(w,b-.09),(w*.93,b),(g,b+.012),(g-.36*h,b+.012+.9*h),(g*.6-.1*h,b+h+.025),(0,b+h+.045)]
    half=[c[0]]
    for i,k in enumerate(SUB):
        for j in range(1,k+1): half.append(tuple(np.array(c[i])+(np.array(c[i+1])-c[i])*j/k))
    return [(x,y,z) for x,y in half]+[(-x,y,z) for x,y in half[-2:0:-1]], h
Z=np.linspace(-1.95,1.93,141); S=[section(z) for z in Z]; G=np.array([s[0] for s in S]); N=G.shape[1]; H=len(SEG)
NR=np.cross(np.roll(G,-1,1)-np.roll(G,1,1), np.gradient(G,axis=0))
NR/=np.linalg.norm(NR,axis=2,keepdims=True)+1e-12
def livery(x,y,z,seg):
    if seg<1 or y<-.33: return DARK
    if seg<6 and any(abs(z-q)<.01 for q in(-.55,.18,.86)) and y>-.3: return DARK
    col=BLUE
    t=(z+y*1.1)
    if -.95<t<-.6 or .55<t<.8 or 1.0<t<1.12: col=WHITE
    if -.6<=t<-.42 or .8<=t<1.0: col=NAVY
    if seg in(2,3,4) and -.42<z<.1 and -.2<y<.22: col=WHITE
    if seg>=6 and abs(x)<.2 and z<-.8: col=WHITE
    if y<-.2: col=tuple(np.array(col)*.45+np.array(DIRT)*.55)
    return col
CUTS=[((0,1.1,1),t) for t in(-.95,-.6,-.42,.55,.8,1.0,1.12)]+[((0,0,1),t) for t in(-.56,-.54,-.42,.1,.17,.19,.85,.87)]+[((0,1,0),t) for t in(-.33,-.2,.22)]
def split(polys):
    for ax,t in CUTS:
        out=[]
        for P in polys:
            d=[np.dot(q,ax)-t for q,_ in P]
            if min(d)>=-1e-6 or max(d)<=1e-6: out.append(P); continue
            A,B=[],[]
            for i,a in enumerate(P):
                j=(i+1)%len(P); b=P[j]
                if d[i]>=0: A.append(a)
                if d[i]<=0: B.append(a)
                if d[i]*d[j]<0:
                    u=d[i]/(d[i]-d[j]); m=(a[0]+(b[0]-a[0])*u, a[1]+(b[1]-a[1])*u); A.append(m); B.append(m)
            out+=[A,B]
        polys=out
    return polys
for i in range(len(Z)-1):
    z=(Z[i]+Z[i+1])/2; h=(S[i][1]+S[i+1][1])/2
    for j in range(N):
        k=(j+1)%N; seg=SEG[j if j<H else N-1-j]
        ids=[(i,j),(i,k),(i+1,k),(i+1,j)]
        cen=G[[a for a,_ in ids],[b for _,b in ids]].mean(0)
        mat='paint'
        if h>.1 and seg==5 and not any(abs(z-q)<.05 for q in(-.3,.2,.92)) and z<1.5: mat='glass'
        if h>.04 and seg>=6 and (z<-.22 or z>1.22): mat='glass'
        for t in((0,1,2),(0,2,3)):
            p=[G[ids[a]] for a in t]; n=[NR[ids[a]] for a in t]
            if np.dot(np.cross(p[1]-p[0],p[2]-p[0]),sum(n))<0: p=[p[0],p[2],p[1]]; n=[n[0],n[2],n[1]]
            if mat!='paint': add(mat,p,n); continue
            for poly in split([list(zip(p,n))]):
                c3=sum(q for q,_ in poly)/len(poly); col=livery(*c3,seg)
                for m in range(1,len(poly)-1):
                    tri=[poly[0],poly[m],poly[m+1]]
                    add('paint',[q for q,_ in tri],[v for _,v in tri],col)
for e,out in((0,-1),(len(Z)-1,1)):
    c=G[e].mean(0)
    for j in range(N):
        p=[c,G[e][j],G[e][(j+1)%N]]
        if np.cross(p[1]-c,p[2]-c)[2]*out<0: p=[p[0],p[2],p[1]]
        add('paint',p,None,DARK if e==0 else BLUE)
def solid(m,a,b,c=(1,1,1)):  # dois contornos ligados
    a=np.array(a,float); b=np.array(b,float); mid=(a.mean(0)+b.mean(0))/2; n=len(a)
    F=[[a[i],a[(i+1)%n],b[(i+1)%n]] for i in range(n)]+[[a[i],b[(i+1)%n],b[i]] for i in range(n)]
    for r in(a,b): F+=[[r[0],r[i],r[i+1]] for i in range(1,n-1)]
    for p in F:
        if np.dot(np.cross(p[1]-p[0],p[2]-p[0]),sum(p)/3-mid)<0: p=[p[0],p[2],p[1]]
        add(m,p,None,c)
def box(m,s,p,c=(1,1,1),tilt=0):
    hx,hy,hz=np.array(s)/2
    q=lambda z:[(p[0]+x,p[1]+y+z*tilt,p[2]+z) for x,y in((-hx,-hy),(hx,-hy),(hx,hy),(-hx,hy))]
    solid(m,q(-hz),q(hz),c)
def cyl(m,r,x,y,z0,z1,n=16,axis=2):
    def ring(t):
        o=[]
        for i in range(n):
            u,v=r*math.cos(i*math.tau/n),r*math.sin(i*math.tau/n)
            o.append((x+u,y+v,t) if axis==2 else (t,y+u,x+v))
        return o
    solid(m,ring(z0),ring(z1))
for x in(-.45,-.15,.15,.45):
    cyl('black',.135,x,.15,-2.04,-1.9); cyl('metal',.115,x,.15,-2.055,-2.04); cyl('lamp',.095,x,.15,-2.065,-2.055)
for s in(-1,1):
    solid('lamp',[(s*.57,.0,-1.98),(s*.7,.04,-1.96),(s*.71,.12,-1.94),(s*.58,.08,-1.97)],[(s*.57,.0,-1.88),(s*.7,.04,-1.86),(s*.71,.12,-1.84),(s*.58,.08,-1.87)])
    box('red',(.3,.12,.06),(s*.5,.19,1.94))
    box('black',(.2,.11,.13),(s*.93,.45,-.52)); box('black',(.16,.03,.06),(s*.82,.4,-.52))
    box('red',(.27,.34,.035),(s*.87,-.53,-.8)); box('red',(.27,.34,.035),(s*.87,-.53,1.8))
    box('carbon',(.08,.09,1.62),(s*.8,-.38,0))
    box('black',(.02,.035,.15),(s*.805,.22,.02)); box('black',(.02,.035,.15),(s*.805,.22,.7))
    box('black',(.22,.025,.34),(s*.34,.33,-1.08),tilt=.2)
    box('carbon',(.035,.18,.44),(s*.8,.86,1.66)); box('carbon',(.05,.27,.12),(s*.42,.69,1.6))
box('carbon',(1.6,.045,.42),(0,.87,1.66),tilt=-.14)
box('carbon',(1.66,.05,.34),(0,-.39,-1.88)); box('black',(1.05,.2,.08),(0,-.22,-1.95))
box('black',(.62,.11,.06),(0,-.01,-1.955))
for i in range(3): box('metal',(.6,.008,.02),(0,-.04+i*.035,-1.99))
box('black',(1.45,.2,.16),(0,-.27,1.92))
for x in(-.45,-.22,0,.22,.45): box('carbon',(.025,.14,.26),(x,-.36,1.93))
cyl('metal',.075,.56,-.29,1.82,2.05); cyl('black',.055,.56,-.29,2.05,2.056)
box('black',(.4,.09,.36),(0,.85,.12)); box('paint',(.44,.035,.4),(0,.91,.13),BLUE)

for s in(-1,1):
    for z0 in(-1.3,1.3):  # molduras pretas dos para-lamas
        A=np.linspace(0,math.pi,17)
        q=lambda a:[(s*x,-.41+r*math.sin(a),z0+r*math.cos(a)) for x,r in((.93,.455),(1.012,.455),(1.0,.53),(.93,.53))]
        for a,b in zip(A,A[1:]): solid('black',q(a),q(b))
    box('black',(.17,.14,.06),(s*.5,-.2,-1.99)); box('lamp',(.09,.05,.02),(s*.5,-.2,-2.03))
    box('black',(.035,.13,1.6),(s*.815,-.31,0))
def lin(c): return [v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in c]
def glb(path):
    buf=bytearray(); views=[]; acc=[]; prims=[]; mats=[]
    def put(a,t,mm=False):
        a=np.asarray(a,np.float32); views.append({'buffer':0,'byteOffset':len(buf),'byteLength':a.nbytes}); buf.extend(a.tobytes())
        o={'bufferView':len(views)-1,'componentType':5126,'count':len(a),'type':t}
        if mm: o['min']=a.min(0).tolist(); o['max']=a.max(0).tolist()
        acc.append(o); return len(acc)-1
    for name,(c,me,ro) in MATS.items():
        T=tris[name]
        if not T: continue
        at={'POSITION':put(np.concatenate([t[0] for t in T]),'VEC3',True),'NORMAL':put(np.concatenate([t[1] for t in T]),'VEC3')}
        if name=='paint': at['COLOR_0']=put([lin(t[2]) for t in T for _ in range(3)],'VEC3')
        m={'name':name,'pbrMetallicRoughness':{'baseColorFactor':lin(c)+[.45 if name=='glass' else 1],'metallicFactor':me,'roughnessFactor':ro}}
        if name=='glass': m['alphaMode']='BLEND'
        if name in('lamp','red'): m['emissiveFactor']=[v*.6 for v in lin(c)]
        prims.append({'attributes':at,'material':len(mats)}); mats.append(m)
    j=json.dumps({'asset':{'version':'2.0'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'mesh':0,'name':'Carroceria'}],
     'meshes':[{'primitives':prims}],'materials':mats,'accessors':acc,'bufferViews':views,'buffers':[{'byteLength':len(buf)}]}).encode()
    j+=b' '*(-len(j)%4)
    open(path,'wb').write(struct.pack('<III',0x46546C67,2,28+len(j)+len(buf))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(buf),0x004E4942)+buf)
def render(path):
    F=[(t[0],t[2] if m=='paint' else MATS[m][0],np.mean(t[1],0),MATS[m][2]) for m in MATS for t in tris[m]]
    def quad(pts,col):
        for tri in((0,1,2),(0,2,3)): F.append((np.array([pts[i] for i in tri]),col,None,.4))
    for sx in(-1,1):
        for z in(-1.3,1.3):
            P=lambda dx,r,a:(sx*(.85+dx),-.41+r*math.cos(a),z+r*math.sin(a))
            for a,b in zip(np.linspace(0,math.tau,33),np.linspace(0,math.tau,33)[1:]):
                quad([P(.125,.34,a),P(.125,.34,b),P(-.125,.34,b),P(-.125,.34,a)],(.05,.05,.05))
                quad([P(.125,.34,a),P(.125,.34,b),P(.13,.24,b),P(.13,.24,a)],(.07,.07,.07))
                quad([P(.132,.24,a),P(.132,.24,b),P(.132,.21,b),P(.132,.21,a)],(.9,.9,.88))
                quad([P(.10,.21,a),P(.10,.21,b),P(.10,0,b),P(.10,0,a)],(.16,.16,.17))
            for i in range(12):
                a=i*math.tau/12
                quad([P(.14,.05,a-.45),P(.14,.22,a-.07),P(.14,.22,a+.07),P(.14,.05,a+.45)],(.9,.9,.88))
    for s in(-1,1):  # número 23 (no jogo é um Label3D)
        for ch,z0 in zip('23',(-.27,-.09)):
            z0=z0 if s<0 else -z0-.32
            for g in {'2':'abged','3':'abgcd'}[ch]:
                y0,y1,u0,u1={'a':(.12,.15,0,.13),'b':(0,.15,.1,.13),'g':(-.015,.015,0,.13),'c':(-.15,0,.1,.13),'d':(-.15,-.12,0,.13),'e':(-.15,0,0,.03)}[g]
                Z=lambda u:z0+(u if s<0 else .13-u)
                quad([(s*.812,y,Z(u)) for y,u in((y0,u0),(y0,u1),(y1,u1),(y1,u0))],(.02,.02,.03))
    W,Hh,K=600,330,3; img=Image.new('RGB',(W*2*K,Hh*2*K),(150,150,155)); d=ImageDraw.Draw(img)
    for v,(yaw,pit) in enumerate(((90,3),(35,16),(0,5),(145,16))):
        a,e=math.radians(yaw),math.radians(pit)
        fwd=np.array([-math.sin(a)*math.cos(e),math.sin(e),-math.cos(a)*math.cos(e)])
        right=np.cross([0,1,0],fwd); right/=np.linalg.norm(right); up=np.cross(fwd,right)
        L=np.array([.3,.8,-.5]); L/=np.linalg.norm(L); half=L+fwd; half/=np.linalg.norm(half)
        for p,c,n,ro in sorted(F,key=lambda f:f[0].mean(0)@fwd):
            if n is None: n=np.cross(p[1]-p[0],p[2]-p[0]); n=n*np.sign(n@fwd+1e-9)
            n=n/(np.linalg.norm(n)+1e-12)
            lum=.5+.55*max(n@L,0)+.15*max(n[1],0); spec=(1-ro)*.55*max(n@half,0)**25
            d.polygon([(((v%2)*W+W/2+q@right*140)*K,((v//2)*Hh+Hh/2+25-q@up*140)*K) for q in p],fill=tuple(int(min(1,k*lum+spec)*255) for k in c))
    img.resize((W*2,Hh*2),Image.LANCZOS).save(path)
glb('models/hatch.glb'); render('/tmp/previa.png'); print(sum(map(len,tris.values())),'triângulos')
