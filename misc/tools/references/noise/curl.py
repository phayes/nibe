"""Compute reference velocities and sample speeds for periodic curl noise.

Run python3 misc/tools/references/noise/curl.py misc/tools/references/noise
from the repository root. The first four lines give the expected velocities
for the shader tests. The last two give the root mean square speed and the
largest speed observed in each sample.
"""

import sys, math, random; sys.path.insert(0, sys.argv[1])
# Load n2p, n3p and the 12 cube-edge directions without running the examples.
exec(open(sys.argv[1]+'/periodic.py').read().split("G=lambda")[0])
from gnoise import pcg3d
SALT=0xc0291ed5
def curl2(p,period,seed):
    # Rotate the noise gradient 90 degrees clockwise to follow a contour.
    cell=tuple(math.floor(x) for x in p); f=tuple(x-c for x,c in zip(p,cell))
    _,g,_=n2p(cell,f,seed,period)
    return (g[1],-g[0])
def curl3(p,period,seed):
    # J[c][k] measures how component c of the vector potential changes
    # along axis k. Subtract pairs of these derivatives to get the curl.
    cell=tuple(math.floor(x) for x in p); f=tuple(x-c for x,c in zip(p,cell))
    J=[n3p(cell,f,s,period)[1] for s in pcg3d((seed,0,SALT))]
    return (J[2][1]-J[1][2], J[0][2]-J[2][0], J[1][0]-J[0][1])
if __name__=='__main__':
    G=lambda x:'%.9g'%x
    for p,per,s in [((-3.25,-0.875),(5,3),1234),((4.3125,2.6875),(5,3),7)]:
        print('2d',p,per,s,*map(G,curl2(p,per,s)))
    for p,per,s in [((2.25,-2.375,5.875),(3,4,6),9),((-6.5,0.125,3.375),(7,1,9),42)]:
        print('3d',p,per,s,*map(G,curl3(p,per,s)))
    # Sample 20,000 positions per tile (64 cells along each axis) with a fixed seed.
    # The largest observed speed can vary with the sample.
    random.seed(1)
    for name,fn,n in (('2d',curl2,2),('3d',curl3,3)):
        v=[math.hypot(*fn([random.uniform(0,64) for _ in range(n)],(64,)*n,5)) for _ in range(20000)]
        print(name,'rms',G(math.sqrt(sum(x*x for x in v)/len(v))),'max',G(max(v)))
