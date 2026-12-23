"""Original score and sound effects for the videos: python3 score.py <base>, reads <base>.txt and writes <base>.wav"""
import array,math,random,sys,wave
R=44100;random.seed(4);L=open(sys.argv[1]+'.txt').read().split('\n');end=float(L[0].split()[0]);N=int(end*R);mix=array.array('d',bytes(8*N))
def add(t,s,v):
    o=int(t*R)
    for i in range(max(0,min(len(s),N-o))):mix[o+i]+=s[i]*v
def pluck(m,d=.6,damp=.994,c={}):
    if(m,d)in c:return c[m,d]
    n=int(R/(440*2**((m-69)/12)));b=[random.uniform(-1,1)for _ in range(n)];b=[(b[i]+b[i-1])/2 for i in range(n)];o=[]
    for i in range(int(d*R)):x=b[i%n];b[i%n]=damp*.5*(x+b[(i+1)%n]);o.append(x*(1-i/(d*R)))
    c[m,d]=o;return o
def tone(f0,f1,d):return[math.sin(2*math.pi*(f0+(f1-f0)*i/(2*d*R))*i/R)*(1-i/(d*R))**2 for i in range(int(d*R))]
hat=[random.uniform(-1,1)*math.exp(-i/500)for i in range(2500)];kick=[math.sin(2*math.pi*(48*i/R+3*(1-math.exp(-i/900))))*math.exp(-i/4500)for i in range(12000)]
bass=[45,45,41,40];tune=[[0,3,None,7,6,None,3,None],[None,8,7,None,3,2,0,None],[0,None,5,8,None,7,5,None],[4,None,7,None,8,7,None,4]]
for bar in range(int(end/2)+1):
    t=bar*2;k=bar%4
    for b in range(4):add(t+b*.5,pluck(bass[k]+(7 if b%2 else 0),.45),.55);add(t+b*.5+.25,hat,.07 if bar else 0)
    if bar:
        add(t,kick,.5);add(t+1,kick,.4)
        for i,n in enumerate(tune[k]):
            if n is not None:add(t+i*.25,pluck(69+n,.5),.3);bar>=3 and add(t+i*.25,pluck(57+n,.4),.18)
FX={'Pop':tone(420,900,.12),'Tink':tone(300,150,.2),'Basso':tone(180,60,.6),'Glass':[a+b for a,b in zip(tone(880,880,.8),tone(1320,1320,.8))]}
for l in L[1:]:
    if l:a,b=l.split();add(float(a),FX[b],.3)
pk=max(map(abs,mix));out=array.array('h',(int(x/pk*.85*32767*min(1,(N-i)/(R*1.5)))for i,x in enumerate(mix)))
w=wave.open(sys.argv[1]+'.wav','wb');w.setparams((1,2,R,N,'NONE',''));w.writeframes(out.tobytes());w.close()
