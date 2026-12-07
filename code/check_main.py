"""Independent numerical check of all Table 2/3 entries against archived R audit."""
from pathlib import Path
import numpy as np
import pandas as pd
import statsmodels.formula.api as smf
from scipy.stats import t
root=Path(__file__).resolve().parent.parent
ref=root/'results/reference'; out=root/'results/reference_rebuild'; out.mkdir(exist_ok=True)
p=pd.read_csv(ref/'09_panel_with_young_male.csv'); a=pd.read_csv(ref/'09_OECD_with_young_male.csv')
d=p[p.iso3c.map(p.iso3c.value_counts())>1].copy()
assert (len(p),p.iso3c.nunique(),len(d),d.iso3c.nunique(),len(a),a.iso3c.nunique())==(569,37,568,36,351,30)
base=['log_gdp_pc_ppp','unemployment_rate','urbanization_rate']; controls={'no_controls':[], 'working_age':base+['working_age_share'], 'young_male':base+['young_male_share'], 'both':base+['working_age_share','young_male_share']}
rows=[]
def fit(frame, rhs, clustered):
 m=smf.ols('log_homicide ~ '+' + '.join(rhs),frame).fit(cov_type='cluster',cov_kwds={'groups':frame.iso3c,'use_correction':True,'df_correction':True},use_t=True) if clustered else smf.ols('log_homicide ~ '+' + '.join(rhs),frame).fit(cov_type='HC3',use_t=True)
 return m
def add(tab,ctrl,tag,m,terms):
 for v in terms: rows.append([tab,ctrl,tag,v,m.params[v],m.bse[v],m.pvalues[v]])
for k,cc in controls.items():
 for tag,eff in [('pooled',['C(year)']),('TWFE',['C(year)','C(iso3c)'])]:
  m=fit(d,['gini']+cc+eff,True);add('Table 2',k,tag,m,['gini'])
 w=d.copy(); terms=[]
 for v in ['gini']+cc:
  w[v+'_b']=w.groupby('iso3c')[v].transform('mean');w[v+'_w']=w[v]-w[v+'_b'];terms.extend([v+'_b',v+'_w'])
 for y in sorted(w.year.unique())[1:]:
  v='yr'+str(y);w[v]=(w.year==y).astype(float);w[v]-=w.groupby('iso3c')[v].transform('mean');terms.append(v)
 m=fit(w,terms,True);add('Table 2',k,'WB centered years',m,['gini_b','gini_w'])
 b=m.params['gini_b']-m.params['gini_w']; V=m.cov_params(); s=np.sqrt(V.loc['gini_b','gini_b']+V.loc['gini_w','gini_w']-2*V.loc['gini_b','gini_w']);rows.append(['Table 2',k,'WB centered years','between_minus_within',b,s,2*t.sf(abs(b/s),35)])
 z=a.groupby('iso3c',as_index=False)[['log_homicide','gini_market','gini_disposable','redistribution_abs']+cc].mean()
 for terms in [['gini_market'],['gini_disposable'],['gini_market','redistribution_abs'],['gini_market','gini_disposable']]:
  m=fit(z,terms+cc,False);add('Table 3',k,k+' '+' + '.join(terms),m,terms)
keys=['table','controls','model','term']; cols=['estimate','se','p']; got=pd.DataFrame(rows,columns=keys+cols);expected=pd.read_csv(ref/'MA_main_regression_audit.csv');j=got.merge(expected,on=keys,suffixes=('','_expected'),validate='one_to_one');assert len(j)==len(expected)==len(got)==44
for c in cols:j[c+'_absolute_difference']=(j[c]-j[c+'_expected']).abs()
maxdiff=j[[c+'_absolute_difference' for c in cols]].to_numpy().max();j.to_csv(out/'main_regression_check.csv',index=False);assert maxdiff<1e-7,maxdiff
print(f'PASS: {len(j)} Table 2/3 entries; maximum absolute difference {maxdiff:.3g}')
