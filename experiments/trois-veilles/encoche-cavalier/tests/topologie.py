"""Contrôle du champ source : connexité, arêtes de bord, décompte."""
import json,sys
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
raw=np.load(sys.argv[1])
v=raw['vertices'];f=raw['faces']
flat=f[:,[0,1,1,2,2,0]].reshape(-1,2)
edges,count=np.unique(np.sort(flat,axis=1),axis=0,return_counts=True)
mat=coo_matrix((np.ones(len(edges)), (edges[:,0],edges[:,1])),shape=(len(v),len(v))).tocsr()
n,labels=connected_components(mat,directed=False)
parts=np.bincount(labels).tolist()
report={'sommets':len(v),'triangles':len(f),'composantes':sorted(parts,reverse=True),'aretes_ouvertes':int(np.count_nonzero(count==1)),'aretes_non_manifold':int(np.count_nonzero(count>2))}
print(json.dumps(report,ensure_ascii=False))
assert n==1 and not report['aretes_ouvertes'] and not report['aretes_non_manifold'],report
