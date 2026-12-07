# ECON 899 revision: young male population and missing-data audit.
# Frozen WDI vintage; no API downloads. Original inputs are never overwritten.
# Run from repository root.

p <- read.csv("data/processed/panel_with_both_gdp_series_569.csv", stringsAsFactors=FALSE)
a <- read.csv("data/processed/oecd_wb_preferred_annual_351.csv", stringsAsFactors=FALSE)
z <- "data/raw/API_SI.POV.GINI_DS2_en_csv_v2_4589.zip"
stopifnot(nrow(p)==569, length(unique(p$iso3c))==37, nrow(a)==351,
          length(unique(a$iso3c))==30, !anyDuplicated(p[c('iso3c','year')]),
          !anyDuplicated(a[c('iso3c','year')]))
out <- 'results/generated'; dir.create(out,showWarnings=FALSE,recursive=TRUE)
save_csv <- function(x,nm) write.csv(x,file.path(out,nm),row.names=FALSE)
# Download new controls and diagnostic series. Do not replace original GDP or homicide.
ind <- c(male15_19='SP.POP.1519.MA.5Y',male20_24='SP.POP.2024.MA.5Y',
         male_share='SP.POP.TOTL.MA.ZS',pop_total='SP.POP.TOTL',
         gdp_ppp_current_vintage='NY.GDP.PCAP.PP.KD', homicide_current_vintage='VC.IHR.PSRC.P5')
w <- read.csv("data/frozen/09_WDI_new_data.csv")
w <- w[w$iso3c %in% p$iso3c,c('iso3c','year',names(ind))]
stopifnot(!anyDuplicated(w[c('iso3c','year')]))
w$young_male_share <- (w$male15_19+w$male20_24)*w$male_share/100
stopifnot(all(w$young_male_share[!is.na(w$young_male_share)]>0 & w$young_male_share[!is.na(w$young_male_share)]<100))
save_csv(w,'09_WDI_new_data.csv'); file.copy("data/frozen/09_WDI_download_date.txt",file.path(out,"09_WDI_download_date.txt"),overwrite=TRUE)
# Missing-data audit on all 37 x 20 candidate country-years.
f <- unzip(z,list=TRUE)$Name; f <- f[grepl('^API_.*\\.csv$',basename(f))];stopifnot(length(f)==1)
# Extract into a temporary directory to avoid double-closing an R connection.
raw_dir <- tempfile('wb_gini_'); dir.create(raw_dir)
raw_path <- unzip(z, files=f, exdir=raw_dir)
g <- read.csv(raw_path[1], skip=4, check.names=FALSE)
unlink(raw_dir, recursive=TRUE)
stopifnot(all(as.character(2000:2019) %in% names(g)))
g <- g[g[['Country Code']] %in% p$iso3c,]
stopifnot(!anyDuplicated(g[['Country Code']]))
gl <- do.call(rbind,lapply(2000:2019,function(y) data.frame(iso3c=g[['Country Code']],year=y,raw_gini=g[[as.character(y)]])))
grid <- expand.grid(iso3c=sort(unique(p$iso3c)),year=2000:2019,stringsAsFactors=FALSE)
orig <- p[c('iso3c','year','gini','homicide_rate')];orig$included <- TRUE
q <- Reduce(function(x,y) merge(x,y,by=c('iso3c','year'),all.x=TRUE),list(grid,orig,gl,w))
q$included <- !is.na(q$included)
stopifnot(nrow(q)==740,sum(q$included)==569,all(!is.na(q$raw_gini[q$included])),max(abs(q$raw_gini[q$included]-q$gini[q$included]))<1e-8)
q$status <- ifelse(q$included,'Included',ifelse(is.na(q$raw_gini),'Missing original Gini','Original Gini available; other exclusion'))
q$homicide_available_now <- !is.na(q$homicide_current_vintage)
q$homicide_difference <- q$homicide_current_vintage-q$homicide_rate
cat('\nMissing-data audit (original Gini availability):\n');print(table(q$status))
cat('\nHomicide availability in current WDI vintage (diagnostic only):\n');print(table(q$status,q$homicide_available_now))
cat('\nCoverage by year:\n');print(with(q,table(year,status)))
coverage <- do.call(rbind,lapply(split(q,q$iso3c),function(x) data.frame(iso3c=x$iso3c[1],included=sum(x$included),missing_gini=sum(is.na(x$raw_gini)),other_exclusion=sum(!x$included & !is.na(x$raw_gini)),mean_pop=mean(x$pop_total,na.rm=TRUE),mean_ppp=mean(x$gdp_ppp_current_vintage,na.rm=TRUE))))
coverage <- coverage[order(coverage$included),]; print(coverage,row.names=FALSE)
cat('\nCountry coverage correlations (descriptive, current WDI vintage):\n');print(c(population=cor(coverage$included,log(coverage$mean_pop),use='complete.obs'),income=cor(coverage$included,log(coverage$mean_ppp),use='complete.obs')))
cat('\nIncluded vs omitted country-years (current WDI):\n'); print(aggregate(q[c('pop_total','gdp_ppp_current_vintage')],list(included=q$included),function(x) median(x,na.rm=TRUE)))
save_csv(q,'09_missingness_country_year.csv');save_csv(coverage,'09_country_coverage.csv')
# Merge the new control only; retain original outcomes and GDP.
p <- merge(p,w[c('iso3c','year','young_male_share')],by=c('iso3c','year'),all.x=TRUE)
a <- merge(a,w[c('iso3c','year','young_male_share')],by=c('iso3c','year'),all.x=TRUE)
cat('\nYoung male coverage: panel=',sum(is.finite(p$young_male_share)),'/569; OECD=',sum(is.finite(a$young_male_share)),'/351\n',sep='')
save_csv(p,'09_panel_with_young_male.csv');save_csv(a,'09_OECD_with_young_male.csv')
non_single <- function(x) x[ave(rep(1,nrow(x)),x$iso3c,FUN=sum)>1,]
p0 <- non_single(p); pc <- non_single(p0[is.finite(p0$young_male_share),]);
stopifnot(nrow(pc)>0)
# HC3 and CR1 covariance, matching scripts 07 and 08, with t inference.
fit <- function(d,rhs,terms,tag,cluster=FALSE,contrast=FALSE) {
  m <- lm(reformulate(rhs,'log_homicide'),data=d,na.action=na.fail)
  X <- model.matrix(m); b <- coef(m); stopifnot(!anyNA(b), nrow(X)==nrow(d)); N <- nrow(X); K <- ncol(X)
  Q <- qr(X); B <- matrix(0,K,K); B[Q$pivot,Q$pivot] <- chol2inv(qr.R(Q))
  if(cluster) {G <- length(unique(d$iso3c)); U <- rowsum(X*resid(m),d$iso3c); V <- G/(G-1)*(N-1)/(N-K)*B%*%crossprod(U)%*%B; df <- G-1}
  else {V <- B%*%crossprod(X,X*(resid(m)/(1-hatvalues(m)))^2)%*%B; df <- df.residual(m)}
  dimnames(V) <- list(names(b),names(b)); s <- sqrt(diag(V)); crit <- qt(.975,df)
  if(contrast) { delta <- b['gini_b']-b['gini_w']; ds <- sqrt(V['gini_b','gini_b']+V['gini_w','gini_w']-2*V['gini_b','gini_w']); b <- c(b,between_minus_within=unname(delta)); s <- c(s,between_minus_within=ds);terms <- c(terms,'between_minus_within') }
  data.frame(model=tag,term=terms,estimate=unname(b[terms]),se=unname(s[terms]),p=unname(2*pt(-abs(b[terms]/s[terms]),df)),lower=unname(b[terms]-crit*s[terms]),upper=unname(b[terms]+crit*s[terms]),n=N,countries=length(unique(d$iso3c)),r2=summary(m)$r.squared)
}
base <- c('log_gdp_pc_ppp','unemployment_rate','urbanization_rate')
controls <- list(original=c(base,'working_age_share'),young_male=c(base,'young_male_share'),both=c(base,'working_age_share','young_male_share'))
pr <- list()
for(nm in c('original_full',names(controls))) {
 d <- if(nm=='original_full') p0 else pc
 ctrl <- if(nm=='original_full') controls$original else controls[[nm]]
 for(kind in c('pooled','TWFE')) {
  eff <- if(kind=='pooled') 'factor(year)' else c('factor(year)','factor(iso3c)')
  pr[[length(pr)+1]] <- fit(d,c('gini',ctrl,eff),c('gini',intersect('young_male_share',ctrl)),paste(kind,nm),TRUE)
 }
 v <- c('gini',ctrl); for(k in v) {d[[paste0(k,'_b')]] <- ave(d[[k]],d$iso3c,FUN=mean); d[[paste0(k,'_w')]] <- d[[k]]-d[[paste0(k,'_b')]]}
 yw <- character();for(yr in sort(unique(d$year))[-1]) {nm_y <- paste0('yr',yr,'_w'); yy <- as.numeric(d$year==yr);d[[nm_y]] <- yy-ave(yy,d$iso3c,FUN=mean);yw <- c(yw,nm_y)}
 pr[[length(pr)+1]] <- fit(d,c(as.vector(rbind(paste0(v,'_b'),paste0(v,'_w'))),yw),c('gini_b','gini_w'),paste('WB centered years',nm),TRUE,TRUE)
}
# Restrict to identical years for all OECD variables, then recompute all means.
ac <- a[is.finite(a$young_male_share),]; keep <- names(which(table(ac$iso3c)>=5));ac <- ac[ac$iso3c %in% keep,]
cat('\nOECD common sample after five-year rule: ',nrow(ac),' years, ',length(unique(ac$iso3c)),' countries\n',sep='')
rr <- list()
for(nm in c('original_full',names(controls))) {
 x <- if(nm=='original_full') a else ac; ctrl <- if(nm=='original_full') controls$original else controls[[nm]]
 for(v in list('gini_market','gini_disposable',c('gini_market','redistribution_abs'),c('gini_market','gini_disposable'),'gini')) {
  cols <- unique(c('log_homicide',v,ctrl));d <- aggregate(x[cols],list(iso3c=x$iso3c),mean)
  rr[[length(rr)+1]] <- fit(d,c(v,ctrl),c(v,intersect('young_male_share',ctrl)),paste(nm,paste(v,collapse=' + ')),FALSE)
 }
}
pr <- do.call(rbind,pr);rr <- do.call(rbind,rr);save_csv(pr,'09_panel_demographic_models.csv');save_csv(rr,'09_redistribution_demographic_models.csv')
cat('\nPANEL DEMOGRAPHIC MODELS\n');print(pr,row.names=FALSE,digits=6)
cat('\nREDISTRIBUTION DEMOGRAPHIC MODELS\n');print(rr,row.names=FALSE,digits=6)
cat('\nSaved all outputs to ',normalizePath(out),'\n',sep='')
