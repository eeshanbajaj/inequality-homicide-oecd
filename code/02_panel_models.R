# ECON 899: revised panel models and common-sample sensitivity checks.
# Uses the archived 569-row panel. Base R only.
# Cluster covariance: CR1 with G/(G-1)*(N-1)/(N-rank), all fitted
# parameters counted (including fixed effects); t inference with G-1 df.
p <- read.csv("data/processed/panel_with_both_gdp_series_569.csv")
stopifnot(nrow(p)==569,length(unique(p$iso3c))==37,!anyDuplicated(p[c('iso3c','year')]))
p <- p[order(p$iso3c,p$year),]
p$y <- log(p$homicide_rate+.01); p$lgdp <- log(p$gdp_pc_ppp)
ctrl <- c('lgdp','unemployment_rate','urbanization_rate','working_age_share')
stopifnot(all(complete.cases(p[c('iso3c','year','gini','y',ctrl)])))
non_single <- function(z) z[ave(rep(1,nrow(z)),z$iso3c,FUN=sum)>1,]
d <- non_single(p); stopifnot(nrow(d)==568)
results <- list(); contrasts <- list()
fit <- function(z, outcome, rhs, tag, terms, contrast=FALSE) {
  f <- lm(reformulate(rhs,outcome),data=z,na.action=na.fail)
  X <- model.matrix(f); b <- coef(f); stopifnot(!anyNA(b), nrow(X)==nrow(z))
  N <- nrow(X); K <- ncol(X); G <- length(unique(z$iso3c))
  U <- rowsum(X*resid(f),z$iso3c)
  # QR-based inverse of X'X, using the same column ordering as X.
  Q <- qr(X); inv <- matrix(0,K,K); inv[Q$pivot,Q$pivot] <- chol2inv(qr.R(Q))
  V <- (G/(G-1))*((N-1)/(N-K))*inv%*%crossprod(U)%*%inv
  dimnames(V) <- list(names(b),names(b)); se <- sqrt(diag(V)); crit <- qt(.975,G-1)
  results[[length(results)+1]] <<- data.frame(model=tag,term=terms,estimate=unname(b[terms]),se=unname(se[terms]),p=unname(2*pt(-abs(b[terms]/se[terms]),G-1)),lower=unname(b[terms]-crit*se[terms]),upper=unname(b[terms]+crit*se[terms]),n=N,countries=G,r2=summary(f)$r.squared)
  if (contrast) {
    delta <- b['gini_b']-b['gini_w']; s <- sqrt(V['gini_b','gini_b']+V['gini_w','gini_w']-2*V['gini_b','gini_w'])
    contrasts[[length(contrasts)+1]] <<- data.frame(model=tag,difference=unname(delta),se=s,p=unname(2*pt(-abs(delta/s),G-1)),lower=unname(delta-crit*s),upper=unname(delta+crit*s))
  }
  invisible(b)
}
for (controlled in c(FALSE,TRUE)) {
  z <- if(controlled) c('gini',ctrl) else 'gini'; suffix <- if(controlled) 'controls' else 'no controls'
  for(v in z) {
    d[[paste0(v,'_b')]] <- ave(d[[v]],d$iso3c,FUN=mean)
    d[[paste0(v,'_w')]] <- d[[v]]-d[[paste0(v,'_b')]]
  }
  years <- sort(unique(d$year))[-1]; year_b <- year_w <- character()
  for(yr in years) {
    nm <- paste0('yr',yr); a <- as.numeric(d$year==yr)
    d[[paste0(nm,'_b')]] <- ave(a,d$iso3c,FUN=mean)
    d[[paste0(nm,'_w')]] <- a-d[[paste0(nm,'_b')]]
    year_b <- c(year_b,paste0(nm,'_b')); year_w <- c(year_w,paste0(nm,'_w'))
  }
  both <- as.vector(rbind(paste0(z,'_b'),paste0(z,'_w')))
  # Select independent between-year exposure terms; the redundant terms
  # are exact linear combinations of the retained terms on this sample.
  base <- cbind(1,as.matrix(d[paste0(z,'_b')])); keep <- character()
  for(v in year_b) {
    a <- cbind(base,d[[v]])
    if(qr(a)$rank>qr(base)$rank) {keep <- c(keep,v);base <- a}
  }
  fit(p,'y',c(z,'factor(year)'),paste('pooled full',suffix),'gini')
  fit(d,'y',c(z,'factor(year)'),paste('pooled common',suffix),'gini')
  fe <- fit(d,'y',c(z,'factor(year)','factor(iso3c)'),paste('TWFE',suffix),'gini')
  fit(d,'y',c(both,'factor(year)'),paste('original WB common',suffix),c('gini_b','gini_w'))
  h1 <- fit(d,'y',c(both,'factor(year)',keep),paste('corrected WB',suffix),c('gini_b','gini_w'),TRUE)
  h2 <- fit(d,'y',c(both,year_w),paste('WB centered years',suffix),c('gini_b','gini_w'),TRUE)
  stopifnot(abs(fe['gini']-h1['gini_w'])<1e-9,abs(fe['gini']-h2['gini_w'])<1e-9)
}
for (lag in c(1,3)) {
  prev <- p[c('iso3c','year','gini')]; prev$year <- prev$year+lag; names(prev)[3] <- 'laggini'
  j <- merge(p,prev,by=c('iso3c','year')); jf <- non_single(j)
  for(kind in c('pooled','TWFE')) for(v in c('gini','laggini')) {
    dat <- if(kind=='pooled') j else jf
    eff <- if(kind=='pooled') 'factor(year)' else c('factor(year)','factor(iso3c)')
    fit(dat,'y',c(v,ctrl,eff),paste(kind,paste0('lag',lag),v),v)
  }
}
# Replicate original 3-year lag: requires all four consecutive years.
lagged <- function(v,k) c(rep(NA,min(k,length(v))),if(length(v)>k) head(v,-k) else numeric())
p$laggini <- ave(p$gini,p$iso3c,FUN=function(v) lagged(v,3))
p$lagyear <- ave(p$year,p$iso3c,FUN=function(v) lagged(v,3))
j <- non_single(p[!is.na(p$lagyear)&p$year-p$lagyear==3,]);stopifnot(nrow(j)==392)
for(v in c('gini','laggini')) fit(j,'y',c(v,ctrl,'factor(year)','factor(iso3c)'),paste('TWFE consecutive lag3',v),v)
for(tag in c('positive only','exclude Iceland','exclude COL MEX')) {
  dat <- switch(tag,'positive only'=d[d$homicide_rate>0,],'exclude Iceland'=d[d$iso3c!='ISL',],'exclude COL MEX'=d[!d$iso3c %in% c('COL','MEX'),])
  dat <- non_single(dat)
  for(kind in c('pooled','TWFE')) {
    eff <- if(kind=='pooled') 'factor(year)' else c('factor(year)','factor(iso3c)')
    fit(dat,'y',c('gini',ctrl,eff),paste(kind,tag,'original log'),'gini')
    if(tag=='positive only') {dat$ln_positive <- log(dat$homicide_rate);fit(dat,'ln_positive',c('gini',ctrl,eff),paste(kind,tag,'pure log'),'gini')}
  }
}
for(k in c(.001,.1)) {
  d$alt <- log(d$homicide_rate+k)
  for(kind in c('pooled','TWFE')) {
    eff <- if(kind=='pooled') 'factor(year)' else c('factor(year)','factor(iso3c)')
    fit(d,'alt',c('gini',ctrl,eff),paste(kind,'offset',k),'gini')
  }
}
for(kind in c('pooled','TWFE')) {
  eff <- if(kind=='pooled') 'factor(year)' else c('factor(year)','factor(iso3c)')
  fit(d,'homicide_rate',c('gini',ctrl,eff),paste(kind,'levels'),'gini')
}
out <- 'results/generated';dir.create(out,showWarnings=FALSE,recursive=TRUE)
res <- do.call(rbind,results); con <- do.call(rbind,contrasts)
write.csv(res,file.path(out,'07_panel_revision_results.csv'),row.names=FALSE)
write.csv(con,file.path(out,'07_within_between_contrasts.csv'),row.names=FALSE)
print(res,row.names=FALSE); print(con,row.names=FALSE)
