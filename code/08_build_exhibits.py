from pathlib import Path
import sys, zipfile, pandas as pd, numpy as np, matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import statsmodels.formula.api as smf
from scipy.stats import t
project=Path(__file__).resolve().parent.parent
source=project / ('results/reference' if '--reference' in sys.argv else 'results/generated')
root=project / ('results/reference_rebuild' if '--reference' in sys.argv else 'results/generated/exhibits')
for x in ['tables','figures','appendix']: (root/x).mkdir(parents=True,exist_ok=True)
D={f.name:pd.read_csv(f) for f in source.glob('*.csv')}
p=D['09_panel_with_young_male.csv']; a=D['09_OECD_with_young_male.csv']; c=D['10_country_averages.csv']; p7=D['07_panel_revision_results.csv']; p9=D['09_panel_demographic_models.csv']; r=D['10_redistribution_robustness.csv']; pr=D['11_panel_robustness_all_demographics.csv']; bridge=D['11_RCR_GDP_bridge.csv']; miss=D['09_missingness_country_year.csv']; coverage=D['09_country_coverage.csv']; bounds=D['10_RCR_bounds.csv']
d=p[p.iso3c.map(p.iso3c.value_counts())>1].copy()
assert (len(p),p.iso3c.nunique(),len(d),d.iso3c.nunique(),len(a),a.iso3c.nunique(),len(c),len(miss))==(569,37,568,36,351,30,30,740)
assert not p.duplicated(['iso3c','year']).any() and not a.duplicated(['iso3c','year']).any()
assert a.iso3c.value_counts().min()>=5 and a.redistribution_abs.min()>0
assert np.allclose(a.gini_market-a.gini_disposable,a.redistribution_abs)
assert np.allclose(p.log_homicide,np.log(p.homicide_rate+.01))
assert np.allclose(p.young_male_share,p.merge(D['09_WDI_new_data.csv'][['iso3c','year','young_male_share']],on=['iso3c','year'],suffixes=('','_wdi')).young_male_share_wdi)
cols=[x for x in c if x not in ['iso3c','paired_years']]; rec=a.groupby('iso3c')[cols].mean().loc[c.iso3c]; assert np.allclose(rec,c[cols])
assert np.array_equal(a.groupby('iso3c').size().loc[c.iso3c],c.paired_years)

def sel(df,model,term):
 s=df[(df.model==model)&(df.term==term)]; assert len(s)==1,(model,term,len(s)); return s.iloc[0]
def stars(p):return '***' if p<.01 else '**' if p<.05 else '*' if p<.1 else ''
def num(x,n=3): return f'{x:.{n}f}'
def cell(x):return f'{x.estimate:.4f}{stars(x.p)}'
def se(x):return f'({x.se:.4f})'
def esc(s):
 s=str(s);return s.replace('&',r'\&').replace('%',r'\%').replace('_',r'\_').replace('#',r'\#').replace('−','-')
def tex(name,caption,headers,rows,note,align=None, label=None, size=r'\small'):
 # Each row is already plain text; standalone float suitable for \input.
 align=align or 'l'+'r'*(len(headers)-1)
 lines=[r'\begin{table}[!htbp]',r'\centering',r'\caption{'+esc(caption)+'}',r'\label{'+(label or 'tab:'+name)+'}',size,r'\setlength{\tabcolsep}{4.5pt}',r'\begin{tabular}{'+align+'}',r'\toprule',' & '.join(esc(h) for h in headers)+r' \\',r'\midrule']
 for row in rows:
  if row is None:lines.append(r'\addlinespace[3pt]');continue
  assert len(row)==len(headers),(name,row)
  lines.append(' & '.join(esc(x) for x in row)+r' \\')
 lines += [r'\bottomrule',r'\end{tabular}',r'\par\smallskip',r'\begin{minipage}{0.98\linewidth}\footnotesize '+esc(note)+r'\end{minipage}',r'\end{table}']
 (root/'tables'/f'{name}.tex').write_text('\n'.join(lines)+'\n')
 pd.DataFrame([row for row in rows if row is not None],columns=headers).to_csv(root/'tables'/f'{name}.csv',index=False)
# Table 1: units and observation level explicit. Mean log rather than log mean.
variables={'homicide_rate':'Homicides per 100,000','log_homicide':'Log homicide (+0.01)','gini':'World Bank Gini (0-100)','gdp_pc_ppp':'Real PPP GDP per capita (000s)','log_gdp_pc_ppp':'Log real PPP GDP per capita','unemployment_rate':'Unemployment (%)','urbanization_rate':'Urban population (%)','working_age_share':'Population aged 15-64 (%)','young_male_share':'Male population aged 15-24 (%)','gini_market':'OECD market Gini (0-100)','gini_disposable':'OECD disposable Gini (0-100)','redistribution_abs':'Redistribution (Gini points)','redistribution_rel':'Proportional redistribution (%)','paired_years':'Matched years per country'}
c2=c.merge(a.groupby('iso3c').gdp_pc_ppp.mean().rename('gdp_pc_ppp'),on='iso3c')
rows=[]; tidy=[]
for label,df in [('A. Panel (country-years)',p),('B. OECD (country means)',c2)]:
 rows.append([label,'','','','','']);
 for v,l in variables.items():
  if v not in df:continue
  x=df[v]/(1000 if v=='gdp_pc_ppp' else 1); vals=[len(x),x.mean(),x.std(),x.min(),x.max()]; rows.append([l,str(vals[0])]+[f'{n:.2f}' for n in vals[1:]]); tidy.append([label,v,*vals])
 rows.append(None)
tex('table1_summary','Descriptive statistics',['Variable','N','Mean','SD','Min','Max'],rows,'Panel A uses 569 observations across 37 countries. Panel B uses unweighted country means across 30 countries (351 matched years). Log homicide is the mean of annual log(homicide + 0.01), not the log of the mean homicide rate. GDP in constant international dollars; all Gini measures on 0-100 scale. Proportional redistribution is averaged from annual ratios.',label='tab:summary')
pd.DataFrame(tidy,columns=['sample','variable','n','mean','sd','min','max']).to_csv(root/'tables'/'table1_numeric.csv',index=False)
# Table 2: four control specifications, each row a separate estimator, not same regression.
head=['Estimator / term','No controls','Working age','Young males','Both']
rows=[]
for l,m0,term,m9 in [('Pooled OLS','pooled common no controls','gini','pooled'),('Two-way FE','TWFE no controls','gini','TWFE'),('Between-country','WB centered years no controls','gini_b','WB centered years'),('Within-country','WB centered years no controls','gini_w','WB centered years'),('Between minus within',None,'between_minus_within','WB centered years')]:
 if m0: x=sel(p7,m0,term)
 else:
  x=D['07_within_between_contrasts.csv'].query('model == "WB centered years no controls"').iloc[0].copy();x['estimate']=x.difference
 xs=[x]+[sel(p9,m9+' '+k,term) for k in ['original','young_male','both']];rows += [[l]+[cell(v) for v in xs],['']+[se(v) for v in xs],None]
rows += [['Economic controls','No','Yes','Yes','Yes'],['Working-age share','No','Yes','No','Yes'],['Young male share','No','No','Yes','Yes'],['Observations','568','568','568','568'],['Countries','36','36','36','36']]
tex('table2_panel','Inequality and homicide: pooled, fixed-effects and within-between estimates',head,rows,'Each estimator row represents a separate model; the last coefficient row is a linear contrast in the within-between model. Outcome: log(homicide rate + 0.01). Pooled and TWFE include year effects; TWFE also includes country effects. Within-between uses country means and deviations, including country-centred year indicators. Economic controls: log real PPP GDP per capita, unemployment and urbanization. Country-clustered CR1 standard errors (all fitted parameters counted) in parentheses; t inference with 35 degrees of freedom. * p<0.10, ** p<0.05, *** p<0.01.',label='tab:panel')
# Table3: nested models in row panels; R2 rows to establish distinction.
rows=[]; ks=['no_controls','working_age','young_male','both']
for name,terms in [('A. Market Gini only',['gini_market']),('B. Disposable Gini only',['gini_disposable']),('C. Market Gini and redistribution',['gini_market','redistribution_abs']),('D. Market and disposable Gini',['gini_market','gini_disposable'])]:
 rows.append([name,'','','',''])
 for term in terms:
  xs=[sel(r,k+' '+' + '.join(terms),term) for k in ks]
  rows.extend([[{'gini_market':'Market Gini','gini_disposable':'Disposable Gini','redistribution_abs':'Redistribution'}[term]]+[cell(x) for x in xs],['']+[se(x) for x in xs]])
 rows.append(['R-squared']+[num(x.r2) for x in xs]);rows.append(None)
rows += [['Economic controls','No','Yes','Yes','Yes'],['Working-age share','No','Yes','No','Yes'],['Young male share','No','No','Yes','Yes'],['Countries','30','30','30','30']]
tex('table3_redistribution','Market inequality, disposable inequality and redistribution',['Model / term','No controls','Working age','Young males','Both'],rows,'Separate unweighted cross-sectional OLS models by panel and column. Outcome: mean annual log(homicide rate + 0.01). All models use the same 30 countries and 351 matched country-years. HC3 standard errors in parentheses; t inference with residual degrees of freedom. Economic controls as in Table 2. Panel D tests the restriction that the two coefficients in Panel C sum to zero (market coefficient in Panel D). * p<0.10, ** p<0.05, *** p<0.01.',label='tab:redistribution')
# Figure 1 & 2 with labels, source values saved. Use simple grayscale-friendly research aesthetic.
plt.rcParams.update({'font.family':'DejaVu Sans','font.size':10,'axes.spines.top':False,'axes.spines.right':False,'figure.dpi':150})
f1=p.groupby('iso3c',as_index=False).agg(gini=('gini','mean'),homicide_rate=('homicide_rate','mean'),log_homicide=('log_homicide','mean'),years=('year','size'))
f1.to_csv(root/'figures'/'figure1_data.csv',index=False)
fig,ax=plt.subplots(figsize=(8,5));ax.scatter(f1.gini,f1.homicide_rate,s=28,c='black',zorder=3)
fit=smf.ols('homicide_rate ~ gini',f1).fit(); xx=np.linspace(f1.gini.min(),f1.gini.max(),100); pred=fit.get_prediction(pd.DataFrame({'gini':xx})).summary_frame()
ax.plot(xx,pred['mean'],c='#2455c3');ax.fill_between(xx,pred['mean_ci_lower'],pred['mean_ci_upper'],color='gray',alpha=.3)
for _,v in f1.iterrows():ax.annotate(v.iso3c,(v.gini,v.homicide_rate),xytext=(3,4),textcoords='offset points',fontsize=7)
ax.set(xlabel='Average Gini coefficient',ylabel='Average homicide rate per 100,000 people',title='Income inequality and homicide rates across OECD countries, 2000–2019');ax.grid(alpha=.15);fig.tight_layout()
for ext in ['png','svg']:fig.savefig(root/'figures'/f'figure1_inequality_homicide.{ext}',dpi=300,bbox_inches='tight')
plt.close(fig)
f2=c[['iso3c','gini_market','gini_disposable','redistribution_abs','paired_years']]; f2.to_csv(root/'figures'/'figure2_data.csv',index=False)
fig,ax=plt.subplots(figsize=(6.2,5));ax.scatter(f2.gini_market,f2.gini_disposable,c='#34566e',s=30,alpha=.85);lo=22;hi=56;ax.plot([lo,hi],[lo,hi],ls='--',lw=1.1,c='#666666',label='Equal market and disposable Gini');ax.set(xlim=(lo,hi),ylim=(lo,hi),xlabel='Mean market-income Gini (0–100)',ylabel='Mean disposable-income Gini (0–100)');ax.set_aspect('equal');
for _,v in f2[f2.iso3c.isin(['CRI','CHL','USA','TUR','IRL','KOR','SVK','ISL'])].iterrows():ax.annotate(v.iso3c,(v.gini_market,v.gini_disposable),xytext=(4,3),textcoords='offset points',fontsize=8)
ax.grid(alpha=.15);ax.legend(loc='upper left',frameon=False,fontsize=8);fig.tight_layout()
for ext in ['png','svg']:fig.savefig(root/'figures'/f'figure2_market_disposable.{ext}',dpi=300,bbox_inches='tight')
plt.close(fig)
for name,cap,note,file,label in [('figure1','Cross-country inequality and homicide','Each point is an unweighted country average of matched World Bank observations, 2000-2019 (37 countries; 569 country-years). Solid line is an unadjusted linear fit; shaded band is its 95 percent confidence interval.','figure1_inequality_homicide.png','fig:inequality'),('figure2','Market-income versus disposable-income inequality','Each point is a country mean computed from identical matched years (30 countries; 351 country-years). Dashed line denotes equal Gini values. The vertical distance below the line represents absolute redistribution. Selected countries labelled.','figure2_market_disposable.png','fig:marketdisposable')]:
 (root/'figures'/f'{name}.tex').write_text(r'\begin{figure}[!htbp]'+'\n'+r'\centering'+'\n'+r'\includegraphics[width=0.83\linewidth]{figures/'+file+'}\n'+r'\caption{'+cap+'}\n'+r'\label{'+label+'}\n'+r'\begin{minipage}{0.95\linewidth}\footnotesize '+note+r'\end{minipage}'+'\n'+r'\end{figure}'+'\n')
# Appendix A1 coverage by year and country raw output.
ct=pd.crosstab(miss.year,miss.status); rows=[[str(y),str(v['Included']),str(v['Missing original Gini']),str(v['Original Gini available; other exclusion'])] for y,v in ct.iterrows()]; rows.append(['Total','569','98','73'])
tex('a1_coverage','Original panel coverage by year',['Year','Included','Gini missing','Other exclusion'],rows,'Candidate universe: 37 countries x 20 years. All 73 other exclusions lack homicide in the 2026-11-29 WDI download; this is diagnostic, not proof of original exclusion reasons. Included count is before removing the Belgium singleton.')
# Source comparison updated to consistent controls. Compute Python independent and compare existing R rows on common cross section.
sc=[]
for dem,dc in [('working_age',['working_age_share']),('young_male',['young_male_share']),('both',['working_age_share','young_male_share'])]:
 ctrl=['log_gdp_pc_ppp','unemployment_rate','urbanization_rate']+dc
 for name,df,g in [('Full WB',d,'gini'),('Common WB',a,'gini'),('Common OECD disposable',a,'gini_disposable'),('Common OECD market',a,'gini_market')]:
  for kind in ['country means','pooled','TWFE']:
   x=df.groupby('iso3c',as_index=False)[['log_homicide',g]+ctrl].mean() if kind=='country means' else df
   f='log_homicide ~ '+ ' + '.join([g]+ctrl+([] if kind=='country means' else ['C(year)']+(['C(iso3c)'] if kind=='TWFE' else [])))
   model=smf.ols(f,x).fit(cov_type='HC3',use_t=True) if kind=='country means' else smf.ols(f,x).fit(cov_type='cluster',cov_kwds={'groups':x.iso3c,'use_correction':True,'df_correction':True},use_t=True)
   ci=model.conf_int().loc[g];sc.append(dict(demographic=dem,sample=name,model=kind,term=g,estimate=model.params[g],se=model.bse[g],p=model.pvalues[g],lower=ci.iloc[0],upper=ci.iloc[1],n=len(x),countries=x.iso3c.nunique(),r2=model.rsquared))
sc=pd.DataFrame(sc);sc.to_csv(root/'appendix'/'a2_source_comparison_python.csv',index=False)
for dem,tag in [('working_age','working_age'),('young_male','young_male'),('both','both')]:
 for sample,term in [('Common WB','gini'),('Common OECD disposable','gini_disposable'),('Common OECD market','gini_market')]:
  x=sc.query('demographic==@dem and sample==@sample and model=="country means"').iloc[0]; y=sel(r,tag+' '+term,term); assert np.allclose([x.estimate,x.se,x.p],[y.estimate,y.se,y.p],rtol=1e-7)
rows=[]
for sample in ['Full WB','Common WB','Common OECD disposable','Common OECD market']:
 xs=[sc.query('demographic=="young_male" and sample==@sample and model==@k').iloc[0] for k in ['country means','pooled','TWFE']];rows.extend([[sample]+[cell(x) for x in xs]+[str(xs[0].countries),str(xs[1].n)],['']+[se(x) for x in xs]+['','']])
tex('a2_source','Data source and sample comparisons',['Source / sample','Country means','Pooled','TWFE','Countries','Years'],rows,'Young male specification, PPP GDP. Full WB uses main 568-row sample; common models use the 351 matched OECD rows. Country means HC3; panel CR1 clustered by country. Independent Python estimation; common cross-section agrees with R Script 10. Independent R comparison is provided by script 12. * p<0.10, ** p<0.05, *** p<0.01.')
# A3 panel robustness
x=pr[pr.demographic=='young_male']; rows=[]
for (sample,outcome,term),group in x.groupby(['sample','outcome','term'],sort=False):
 z1=group[group.model=='pooled'].iloc[0];z2=group[group.model=='TWFE'].iloc[0]; lab=sample+(' (lagged)' if term=='laggini' else ' (current)' if 'lag' in sample else ''); rows.extend([[lab,cell(z1),cell(z2),str(z1.n),str(z1.countries)],['',se(z1),se(z2),'','']])
tex('a3_panel_robustness','Panel robustness: young male demographic control',['Specification','Pooled','TWFE','N','Countries'],rows,'Models within each comparison share the same non-singleton sample (including pooled lag regressions). Exact calendar-year lags from the observed original panel. Levels coefficients differ in units. Clustered CR1 SEs in parentheses. All three demographic variants are included in the source CSV. * p<0.10, ** p<0.05, *** p<0.01.')
# A4 redistribution robustness
rows=[]
for model in r.model.unique():
 if not (model.startswith('minimum') or model.startswith('exclude') or model in ['relative redistribution','absolute redistribution']):continue
 g=r[r.model==model]; x=g[g.term=='gini_market'].iloc[0]; y=g[g.term.str.startswith('redistribution')].iloc[0];rows.extend([[model,cell(x),cell(y),str(y.n),str(y.matched_years)],['',se(x),se(y),'','']])
tex('a4_redistribution_robustness','Redistribution robustness: young male demographic control',['Specification','Market Gini','Redistribution','Countries','Years'],rows,'Country-level regressions, young male share and PPP GDP, HC3 SEs. Absolute and proportional redistribution have different units. Outlier exclusions refer to country mean homicide rates in the 30-country sample. * p<0.10, ** p<0.05, *** p<0.01.',size=r'\footnotesize')
# A5 RCR bridge full [0,1], and narrower PPP bounds
fmt=lambda v:'-inf' if v==-np.inf else '+inf' if v==np.inf else f'{v:.3f}'
interval=lambda lo,hi:'['+fmt(lo)+', '+fmt(hi)+']'
rows=[]
for _,x in bridge[bridge.lambda_high==1].iterrows():rows.append(['USD' if x.gdp=='log_gdp_per_capita' else 'PPP',x.demographic.replace('_',' '),interval(x.effect_low,x.effect_high),interval(x.ci_low,x.ci_high),num(x.lambda_at_infinity)])
tex('a5_rcr_bridge','Relative correlation restrictions: GDP and demographic bridge',['GDP','Demography','Bounds [0,1]','IM interval','Infinity threshold'],rows,'Identical 30-country sample. Original constant USD/working-age benchmark yields finite negative bounds; all other combinations are unbounded under [0,1]. Package-reported Imbens-Manski intervals are distinct from HC3 OLS intervals. Infinity thresholds are estimated, not fixed constants.',size=r'\footnotesize')
rows=[]
for _,x in bounds.iterrows():rows.append([x.demographic.replace('_',' '),f'[{x.lambda_low:g}, {x.lambda_high:g}]',interval(x.effect_low,x.effect_high),interval(x.ci_low,x.ci_high)])
tex('a6_rcr_ranges','Relative correlation restrictions: PPP-adjusted GDP',['Demography','Lambda range','Estimated bounds','IM interval'],rows,'Package-reported intervals from Script 10. Narrow restrictions are sensitivity checks and do not replace the full [0,1] range.')
loo=r[r.model.str.startswith('leave out')].groupby('term').agg(coef_min=('estimate','min'),coef_max=('estimate','max'),p_min=('p','min'),p_max=('p','max'));loo.to_csv(root/'appendix'/'a7_leave_one_out_ranges.csv');
rows=[[term, num(v.coef_min,4),num(v.coef_max,4),num(v.p_min,4),num(v.p_max,4)] for term,v in loo.iterrows()];tex('a7_influence','Leave-one-country-out coefficient ranges',['Term','Min coef.','Max coef.','Min p','Max p'],rows,'30 leave-one-out fits, young male control and PPP GDP. Maximum Cook distance is 0.1301 (USA), below the heuristic 4/30 = 0.1333; this does not establish absence of influence. Full country-level results are supplied in the CSVs.')
coverage.to_csv(root/'appendix'/'a1_country_coverage.csv',index=False)
# Descriptive checks for discussion; not new model results.
vals={'within_gini_sd':np.sqrt(((d.gini-d.groupby('iso3c').gini.transform('mean'))**2).sum()/(len(d)-d.iso3c.nunique())), 'between_country_mean_gini_sd':f1.gini.std(), 'figure1_r_log':f1.gini.corr(f1.log_homicide),'figure1_r_levels':f1.gini.corr(f1.homicide_rate),'matched_wb_disposable_r':a.gini.corr(a.gini_disposable),'matched_wb_market_r':a.gini.corr(a.gini_market),'redistribution_min_annual':a.redistribution_abs.min(),'redistribution_max_annual':a.redistribution_abs.max(),'redistribution_min_country':c.redistribution_abs.min(),'redistribution_max_country':c.redistribution_abs.max()}
pd.Series(vals,name='value').to_csv(root/'appendix'/'descriptive_checks.csv')
# audit duplicate saved baseline outputs
for k in ['working_age','young_male','both']:
 for m in ['pooled','TWFE']:
  x=pr.query('demographic==@k and sample=="baseline common" and model==@m').iloc[0]; y=sel(p9,m+' '+('original' if k=='working_age' else k),'gini');assert np.allclose([x.estimate,x.se,x.p],[y.estimate,y.se,y.p])
print('Verified dataset counts, merge, country means, baseline result agreement, and nine common cross-section Python/R comparisons.');print(pd.Series(vals))

# A8 and A9: supplementary summaries and levels regression.
rows=[]
for label, frame in [('A. Main country averages', p.groupby('iso3c').mean(numeric_only=True)), ('B. Redistribution country-years',a)]:
 rows.append([label,'','','','',''])
 for k in list(variables)[:9] + (list(variables)[9:13] if label.startswith('B') else []):
  v=frame[k] / (1000 if k=='gdp_pc_ppp' else 1);rows.append([variables[k],str(v.count()),num(v.mean(),2),num(v.std(),2),num(v.min(),2),num(v.max(),2)])
tex('a8_summary','Supplementary summary statistics by unit of analysis',['Variable','N','Mean','SD','Min','Max'],rows,'Country averages are equally weighted in Panel A; country-years are equally weighted in Panel B.')
fits=[smf.ols('homicide_rate ~ gini',z).fit() for z in [f1,f1[~f1.iso3c.isin(['COL','MEX'])]]]
rows=[['Average Gini coefficient']+[f'{m.params.gini:.4f}'+stars(m.pvalues.gini) for m in fits],['']+[f'({m.bse.gini:.4f})' for m in fits],['Countries']+[str(int(m.nobs)) for m in fits],['R-squared']+[num(m.rsquared) for m in fits]]
tex('a9_cross_country','Cross-country inequality and homicide: outlier sensitivity',['Variable','Full sample','Excluding Colombia and Mexico'],rows,'Country-level means in levels, conventional OLS standard errors.')
