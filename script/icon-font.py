import struct,sys,glob,os
src=sys.argv[1:-1]; out=sys.argv[-1]     # dirs of <name>.png, one per strike size
names=sorted(os.path.basename(p)[:-4] for p in glob.glob(src[0]+'/*.png'))
n=len(names)+1; upm=1024; asc=1024; base=0xF0000
def pad(b): return b+b'\0'*(-len(b)%4)
# one empty outline box per glyph so CoreText has a bounding box
box=struct.pack('>hhhhh',2,0,0,upm,upm)+struct.pack('>HHH',1,3,0)+bytes([1,1,1,1])+struct.pack('>hhhh',0,0,upm,0)+struct.pack('>hhhh',0,upm,0,-upm)
# simpler: a triangle-free degenerate contour
pts=[(0,0),(0,0),(upm,upm),(upm,upm)]
fl=bytes([1]*4); xs=b'';ys=b'';px=py=0
for x,y in pts: xs+=struct.pack('>h',x-px); ys+=struct.pack('>h',y-py); px,py=x,y
box=struct.pack('>hhhhh',1,0,0,upm,upm)+struct.pack('>HH',3,0)+fl+xs+ys
box=pad(box)
glyf=box*n; loca=b''.join(struct.pack('>I',i*len(box)) for i in range(n+1))
head=struct.pack('>IIIIHHQQhhhhHHhhh',0x10000,0x10000,0,0x5F0F3CF5,3,upm,0,0,0,0,upm,upm,0,8,2,1,0)
hhea=struct.pack('>IhhhHhhhhhhhhhhhH',0x10000,asc,0,0,upm,0,0,upm,1,0,0,0,0,0,0,0,1)
hmtx=struct.pack('>Hh',upm,0)+b'\0\0'*(n-1)
maxp=struct.pack('>IHHHHHHHHHHHHHH',0x10000,n,4,1,0,0,1,0,0,0,0,0,0,0,0)
grp=struct.pack('>III',base,base+n-2,1)
sub=struct.pack('>HHIII',12,0,16+len(grp),0,1)+grp
cmap=struct.pack('>HH',0,1)+struct.pack('>HHI',3,10,12)+sub
fam='Bolt Icons'
recs=[(1,fam),(2,'Regular'),(3,fam),(4,fam),(6,'BoltIcons')]
st=b'';rr=b''
for i,s in recs:
    e=s.encode('utf-16-be'); rr+=struct.pack('>HHHHHH',3,1,0x409,i,len(e),len(st)); st+=e
name=struct.pack('>HHH',0,len(recs),6+len(rr))+rr+st
post=struct.pack('>IIhhIIIII',0x30000,0,0,0,1,0,0,0,0)
os2=struct.pack('>HhHHHhhhhhhhhhhh10sIIII4sHHHhhhHHII',4,upm,400,5,0,0,0,0,0,0,0,0,0,0,0,0,b'\0'*10,0,0,0,0,b'BOLT',64,0xFFFF,0xFFFF,asc,0,0,asc,0,0,0)+struct.pack('>hhHHH',upm,upm,0,32,0)
strikes=[]
for d in src:
    data=b'';off=[]
    for k in range(n):
        off.append(len(data))
        if k: data+=struct.pack('>hh4s',0,0,b'png ')+open(f'{d}/{names[k-1]}.png','rb').read()
    off.append(len(data))
    ppem=int(''.join(c for c in os.path.basename(d) if c.isdigit()))
    h=4+4*(n+1)
    strikes.append(struct.pack('>HH',ppem,72)+b''.join(struct.pack('>I',h+o) for o in off)+data)
sb=struct.pack('>HHI',1,1,len(strikes)); at=8+4*len(strikes)
for s in strikes: sb+=struct.pack('>I',at); at+=len(s)
sb+=b''.join(strikes)
T={b'OS/2':os2,b'cmap':cmap,b'glyf':glyf,b'head':head,b'hhea':hhea,b'hmtx':hmtx,b'loca':loca,b'maxp':maxp,b'name':name,b'post':post,b'sbix':sb}
def ck(b):
    b=pad(b); return sum(struct.unpack('>%dI'%(len(b)//4),b))&0xffffffff
nt=len(T); o=12+16*nt; dirb=b'';body=b''
for t in sorted(T): dirb+=t+struct.pack('>III',ck(T[t]),o+len(body),len(T[t])); body+=pad(T[t])
f=struct.pack('>IHHHH',0x10000,nt,128,3,nt*16-128)+dirb+body
open(out,'wb').write(f); print(len(names),len(f)); print({k:hex(base+names.index(k)) for k in ('typescript','vue','json','css','folder-src','git') if k in names})
