import sys, numpy as np, matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from glbio import load_mesh
import autorig
ids=sys.argv[2:]; out=sys.argv[1]
n=len(ids); cols=3; rows=(n+2)//3
fig,ax=plt.subplots(rows,cols,figsize=(15,5*rows)); ax=np.array(ax).reshape(-1)
for a,i in zip(ax,ids):
    P,*_=load_mesh('orig/%s.glb'%i)
    c=autorig.CFG.get(i) or autorig.auto_cfg(P)
    zm=P[:,2].max(); m=(P[:,2]>zm-0.5)&(P[:,0]>-0.0)
    a.scatter(P[m,2],P[m,1],s=1.5,c=P[m,0],cmap='viridis')
    a.plot([c['hinge'][0],c['tip'][0]],[c['hinge'][1],c['tip'][1]],'r-',lw=2)
    a.set_aspect('equal');a.set_title(i+' z[%.2f..%.2f] y[%.2f..%.2f]'%(P[:,2].min(),zm,P[:,1].min(),P[:,1].max()));a.grid(True)
plt.tight_layout();plt.savefig(out,dpi=55)
