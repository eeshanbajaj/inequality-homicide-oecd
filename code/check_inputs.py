"""Reconstruct the OECD join and confirm the archived data, with no downloads."""
from pathlib import Path
import zipfile
import pandas as pd
import numpy as np
root=Path(__file__).resolve().parent.parent; data=root/'data'; p=pd.read_csv(data/'processed/panel_with_both_gdp_series_569.csv')
raw=pd.read_csv(data/'raw/oecd_idd_2026-09-16.csv')
raw=raw.loc[raw.MEASURE.isin(['INC_MRKT_GINI','INC_DISP_GINI']) & raw.TIME_PERIOD.between(2000,2019) & raw.AGE.eq('_T') & raw.METHODOLOGY.eq('METH2012') & raw.DEFINITION.eq('D_CUR') & raw.UNIT_MEASURE.eq('0_TO_1')]
assert not raw.duplicated(['REF_AREA','TIME_PERIOD','MEASURE']).any()
w=raw.pivot(index=['REF_AREA','TIME_PERIOD'],columns='MEASURE',values='OBS_VALUE').dropna().reset_index().rename(columns={'REF_AREA':'iso3c','TIME_PERIOD':'year','INC_MRKT_GINI':'gini_market','INC_DISP_GINI':'gini_disposable'});w[['gini_market','gini_disposable']]*=100
j=p.merge(w,on=['iso3c','year'],validate='one_to_one');j['redistribution_abs']=j.gini_market-j.gini_disposable;j['redistribution_rel']=100*j.redistribution_abs/j.gini_market
k=j[j.iso3c.map(j.iso3c.value_counts())>=5];assert (len(w),len(j),len(k),k.iso3c.nunique())==(447,359,351,30)
def check(a,b):
 a=a.sort_values(['iso3c','year']).reset_index(drop=True);b=b.sort_values(['iso3c','year']).reset_index(drop=True);assert a.shape==b.shape and set(a)==set(b)
 for c in a:
  if pd.api.types.is_numeric_dtype(a[c]): assert np.allclose(a[c],b[c],atol=1e-8,rtol=1e-10,equal_nan=True),c
  else: assert a[c].equals(b[c]),c
check(j,pd.read_csv(data/'processed/oecd_wb_matched_annual_359.csv'));check(k,pd.read_csv(data/'processed/oecd_wb_preferred_annual_351.csv'))
print('PASS: original OECD export reconstructs all 359 and 351 matched observations.')
with zipfile.ZipFile(data/'raw/API_SI.POV.GINI_DS2_en_csv_v2_4589.zip') as z:
 name=[n for n in z.namelist() if Path(n).name.startswith('API_') and n.endswith('.csv')];assert len(name)==1
 g=pd.read_csv(z.open(name[0]),skiprows=4)
g=g[g['Country Code'].isin(p.iso3c)].melt(id_vars='Country Code',value_vars=[str(y) for y in range(2000,2020)],var_name='year',value_name='raw_gini').rename(columns={'Country Code':'iso3c'});g.year=g.year.astype(int)
q=g.merge(p[['iso3c','year','gini']],on=['iso3c','year'],how='left');assert len(q)==740 and q.gini.notna().sum()==569 and q.raw_gini.isna().sum()==98;assert np.allclose(q.gini.dropna(),q.loc[q.gini.notna(),'raw_gini']);w=pd.read_csv(data/'frozen/09_WDI_new_data.csv');q=q.merge(w,on=['iso3c','year'],how='left');assert (q.gini.isna() & q.raw_gini.notna()).sum()==73;assert q.loc[q.gini.isna() & q.raw_gini.notna(),'homicide_current_vintage'].isna().all()
w['young_male_share']=(w.male15_19+w.male20_24)*w.male_share/100
for f,x in [('09_panel_with_young_male.csv',p),('09_OECD_with_young_male.csv',k)]:
 check(x.merge(w[['iso3c','year','young_male_share']],on=['iso3c','year'],how='left',validate='one_to_one'),pd.read_csv(root/'results/reference'/f))
print('PASS: original Gini coverage, 740 candidates, 569 included, 98 Gini missing, 73 other exclusions; frozen demographic merge matches.')
