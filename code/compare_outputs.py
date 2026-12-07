"""Compare fresh R results to frozen reference; numeric tolerance, including infinities."""
from pathlib import Path
import sys
import numpy as np
import pandas as pd
root=Path(__file__).resolve().parent.parent
ref=root/'results/reference';gen=root/'results/generated'
keys={'07_panel_revision_results.csv':['model','term'],'07_within_between_contrasts.csv':['model'],'09_panel_with_young_male.csv':['iso3c','year'],'09_OECD_with_young_male.csv':['iso3c','year'],'09_WDI_new_data.csv':['iso3c','year'],'09_missingness_country_year.csv':['iso3c','year'],'09_country_coverage.csv':['iso3c'],'09_panel_demographic_models.csv':['model','term'],'09_redistribution_demographic_models.csv':['model','term'],'10_country_averages.csv':['iso3c'],'10_redistribution_robustness.csv':['model','term'],'10_cooks_distance.csv':['iso3c'],'11_panel_robustness_all_demographics.csv':['demographic','sample','model','outcome','term'],'10_RCR_bounds.csv':['demographic','lambda_low','lambda_high'],'11_RCR_GDP_bridge.csv':['gdp','demographic','lambda_high']}
rows=[]
for name,k in keys.items():
 if '--skip-rcr' in sys.argv and 'RCR' in name:continue
 a=pd.read_csv(ref/name).sort_values(k).reset_index(drop=True);b=pd.read_csv(gen/name).sort_values(k).reset_index(drop=True);assert a.shape==b.shape and set(a)==set(b),name
 max_diff=0
 for c in a:
  if pd.api.types.is_numeric_dtype(a[c]) and pd.api.types.is_numeric_dtype(b[c]):
   # use relative tolerance for large-valued source series; strict absolute tolerance for regression coefficients
   x=a[c].to_numpy(dtype=float);y=b[c].to_numpy(dtype=float);assert np.allclose(x,y,atol=1e-7,rtol=1e-9,equal_nan=True),(name,c)
   finite=np.isfinite(x)&np.isfinite(y);max_diff=max(max_diff,float(np.max(abs(x[finite]-y[finite]),initial=0)))
  else:assert a[c].fillna('<NA>').astype(str).equals(b[c].fillna('<NA>').astype(str)),(name,c)
 rows.append((name,len(a),max_diff));print('PASS',name,len(a))
pd.DataFrame(rows,columns=['file','rows','max_absolute_difference']).to_csv(gen/'comparison_report.csv',index=False)
assert (ref/'09_WDI_download_date.txt').read_text().strip()==(gen/'09_WDI_download_date.txt').read_text().strip()
