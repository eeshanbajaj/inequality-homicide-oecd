# ECON 899: final-candidate redistribution robustness and RCR bounds.
# Primary demographic control: young males 15-24 (% of total population).
# Working age and both demographic controls are reported as alternatives.
# Reuses the exact demographic vintage saved by script 09; no new downloads.
a <- read.csv("results/generated/09_OECD_with_young_male.csv", stringsAsFactors=FALSE)
b <- read.csv("data/processed/oecd_wb_matched_annual_359.csv", stringsAsFactors=FALSE)
w <- read.csv("results/generated/09_WDI_new_data.csv", stringsAsFactors=FALSE)
vars <- c('log_homicide','homicide_rate','gini','gini_market','gini_disposable',
          'redistribution_abs','redistribution_rel','log_gdp_pc_ppp',
          'unemployment_rate','urbanization_rate','working_age_share','young_male_share')
stopifnot(nrow(a)==351, length(unique(a$iso3c))==30, nrow(b)==359,
          !anyDuplicated(a[c('iso3c','year')]), !anyDuplicated(b[c('iso3c','year')]),
          !anyDuplicated(w[c('iso3c','year')]), all(vars %in% names(a)))
b <- merge(b,w[c('iso3c','year','young_male_share')],by=c('iso3c','year'),all.x=TRUE)
stopifnot(all(is.finite(as.matrix(a[vars]))))
if(any(!is.finite(as.matrix(b[vars])))) stop('Broader sample has missing values; inspect before changing samples.')
stopifnot(max(abs(b$gini_market-b$gini_disposable-b$redistribution_abs))<1e-8)
agg <- function(x,k) {
  keep <- names(which(table(x$iso3c)>=k)); x <- x[x$iso3c %in% keep,]
  d <- aggregate(x[vars],list(iso3c=x$iso3c),mean)
  d$paired_years <- as.integer(table(x$iso3c)[d$iso3c]); d
}
d <- agg(a,5); d5 <- agg(b,5)
stopifnot(nrow(d)==30,sum(d$paired_years)==351, identical(d$iso3c,d5$iso3c),
          max(abs(as.matrix(d[vars])-as.matrix(d5[vars])))<1e-8,
          identical(d$paired_years,d5$paired_years))
base <- c('log_gdp_pc_ppp','unemployment_rate','urbanization_rate')
ctrl <- list(young_male=c(base,'young_male_share'), working_age=c(base,'working_age_share'),
             both=c(base,'working_age_share','young_male_share'))
fit <- function(x,rhs,terms,tag) {
  m <- lm(reformulate(rhs,'log_homicide'),data=x,na.action=na.fail)
  X <- model.matrix(m); beta <- coef(m); K <- ncol(X)
  stopifnot(!anyNA(beta),nrow(X)>K,all(hatvalues(m)<1-1e-10))
  Q <- qr(X); B <- matrix(0,K,K); B[Q$pivot,Q$pivot] <- chol2inv(qr.R(Q))
  V <- B%*%crossprod(X,X*(resid(m)/(1-hatvalues(m)))^2)%*%B
  dimnames(V) <- list(names(beta),names(beta)); s <- sqrt(diag(V)); df <- df.residual(m); crit <- qt(.975,df)
  data.frame(model=tag,term=terms,estimate=unname(beta[terms]),se=unname(s[terms]),
    p=unname(2*pt(-abs(beta[terms]/s[terms]),df)),lower=unname(beta[terms]-crit*s[terms]),
    upper=unname(beta[terms]+crit*s[terms]),n=nrow(x),matched_years=sum(x$paired_years),r2=summary(m)$r.squared)
}
out <- 'results/generated'; dir.create(out,showWarnings=FALSE,recursive=TRUE)
save_csv <- function(x,nm) write.csv(x,file.path(out,nm),row.names=FALSE)
save_csv(d,'10_country_averages.csv')
terms <- c('gini_market','redistribution_abs'); primary <- ctrl$young_male
r <- list()
add <- function(x,rhs,terms,tag) {r[[length(r)+1]] <<- fit(x,rhs,terms,tag)}
for(nm in c('no_controls',names(ctrl))) {
  cc <- if(nm=='no_controls') character() else ctrl[[nm]]
  for(v in list('gini_market','gini_disposable',terms,c('gini_market','gini_disposable'),'gini')) {
    add(d,c(v,cc),v,paste(nm,paste(v,collapse=' + ')))
  }
}
for(k in c(1,5,7)) add(agg(b,k),c(terms,primary),terms,paste('minimum matched years',k))
add(d,c('gini_market','redistribution_rel',primary),c('gini_market','redistribution_rel'),'relative redistribution')
add(d,c('gini_market','redistribution_abs',primary),terms,'absolute redistribution')
# Country-level high/low homicide outliers, determined from the observed outcome.
ord <- d$iso3c[order(d$homicide_rate)]
for(ids in list(head(ord,1),tail(ord,1),head(ord,2),tail(ord,2),c(head(ord,2),tail(ord,2)))) {
  add(d[!d$iso3c %in% ids,],c(terms,primary),terms,paste('exclude homicide extremes',paste(ids,collapse='+')))
}
for(id in d$iso3c) add(d[d$iso3c!=id,],c(terms,primary),terms,paste('leave out',id))
res <- do.call(rbind,r); save_csv(res,'10_redistribution_robustness.csv')
cat('\nREDISTRIBUTION MODEL AND ROBUSTNESS RESULTS\n'); print(res[!grepl('^leave out',res$model),],row.names=FALSE,digits=6)
loo <- res[grepl('^leave out',res$model),]; cat('\nLEAVE-ONE-OUT COEFFICIENT RANGES\n'); print(aggregate(estimate~term,loo,range))
cat('\nLEAVE-ONE-OUT P-VALUE RANGES\n'); print(aggregate(p~term,loo,range))
m <- lm(reformulate(c(terms,primary),'log_homicide'),data=d)
cd <- data.frame(iso3c=d$iso3c,cook_distance=unname(cooks.distance(m)));cd <- cd[order(-cd$cook_distance),];save_csv(cd,'10_cooks_distance.csv');cat('\nCOOK DISTANCE (4/n reference)\n'); print(cd,row.names=FALSE)
stopifnot(abs(unname(coef(m)['redistribution_abs'])+0.0540749)<1e-6)
# RCR: reuse the package and formula interface from original script 04.
# Report [0,1] and narrower ranges; no assumption that bounds exclude zero.
if (Sys.getenv('MA_SKIP_RCR') != '1' && requireNamespace('rcrbounds',quietly=TRUE)) {
  scenarios <- data.frame(lo=c(0,0,0,0,-1),hi=c(0,.25,.5,1,1))
  results <- list(); errors <- list()
  par <- function(f,nm) {z <- coef(f);if(nm %in% names(z)) unname(z[[nm]]) else NA_real_}
  for(nm in names(ctrl)) for(i in seq_len(nrow(scenarios))) {
    lo <- scenarios$lo[i]; hi <- scenarios$hi[i]
    ff <- as.formula(paste('log_homicide ~ redistribution_abs |',paste(c('gini_market',ctrl[[nm]]),collapse=' + ')))
    label <- paste(nm,'[',lo,',',hi,']');cat('\nRCR:',label,'\n')
    z <- tryCatch({
      f <- rcrbounds::rcr(ff,data=d,rc_range=c(lo,hi))
      ci <- as.numeric(confint(f,parm='effect',citype='Imbens-Manski')[1,])
      data.frame(demographic=nm,lambda_low=lo,lambda_high=hi,effect_low=par(f,'effectL'),effect_high=par(f,'effectH'),lambda_at_zero=par(f,'rc0'),lambda_at_infinity=par(f,'rcInf'),ci_low=ci[1],ci_high=ci[2])
    },error=function(e) {errors[[length(errors)+1]] <<- data.frame(scenario=label,error=conditionMessage(e)); message(conditionMessage(e));NULL})
    if(!is.null(z)) results[[length(results)+1]] <- z
  }
  if(length(results)) {bounds <- do.call(rbind,results);save_csv(bounds,'10_RCR_bounds.csv');cat('\nRCR BOUNDS AND IMBENS-MANSKI INTERVALS\n');print(bounds,row.names=FALSE,digits=6)}
  if(length(errors)) save_csv(do.call(rbind,errors),'10_RCR_errors.csv')
} else message('rcrbounds not installed in this R session; robustness outputs saved. Use the same package environment as script 04 and rerun for RCR.')
cat('\nSaved outputs to ',normalizePath(out),'\n',sep='')
