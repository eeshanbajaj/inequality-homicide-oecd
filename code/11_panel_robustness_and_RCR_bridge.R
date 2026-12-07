# ECON 899: panel robustness under all demographic choices and RCR GDP bridge.
# Uses outputs of script 09.
# No new downloads. Does not overwrite prior outputs.
p <- read.csv("results/generated/09_panel_with_young_male.csv", stringsAsFactors=FALSE)
a <- read.csv("results/generated/09_OECD_with_young_male.csv", stringsAsFactors=FALSE)
base <- c("log_gdp_pc_ppp","unemployment_rate","urbanization_rate")
dem <- list(working_age="working_age_share", young_male="young_male_share",
            both=c("working_age_share","young_male_share"))
required <- c("gini","homicide_rate","log_homicide",base,unlist(dem))
stopifnot(nrow(p)==569, length(unique(p$iso3c))==37,
          nrow(a)==351, length(unique(a$iso3c))==30,
          !anyDuplicated(p[c("iso3c","year")]),!anyDuplicated(a[c("iso3c","year")]),
          all(required %in% names(p)), all(required %in% names(a)),
          all(is.finite(as.matrix(p[unique(required)]))),
          all(is.finite(as.matrix(a[unique(c(required,"gini_market","redistribution_abs","log_gdp_per_capita"))]))))
p <- p[order(p$iso3c,p$year),]
stopifnot(max(abs(p$log_homicide-log(p$homicide_rate+.01)))<1e-8)
non_single <- function(z) z[ave(rep(1,nrow(z)),z$iso3c,FUN=sum)>1,]
d <- non_single(p)
stopifnot(nrow(d)==568)
out <- "results/generated";dir.create(out,showWarnings=FALSE,recursive=TRUE)
save_csv <- function(x,nm) write.csv(x,file.path(out,nm),row.names=FALSE)
res <- list()
fit <- function(z,y,rhs,term,control,sample,model) {
  m <- lm(reformulate(rhs,y),data=z,na.action=na.fail)
  X <- model.matrix(m); b <- coef(m); N <- nrow(X); K <- ncol(X)
  G <- length(unique(z$iso3c))
  stopifnot(!anyNA(b),N>K,G>1)
  Q <- qr(X); B <- matrix(0,K,K); B[Q$pivot,Q$pivot] <- chol2inv(qr.R(Q))
  U <- rowsum(X*resid(m),z$iso3c)
  V <- G/(G-1)*(N-1)/(N-K)*B%*%crossprod(U)%*%B
  se <- sqrt(diag(V)); names(se) <- names(b)
  crit <- qt(.975,G-1)
  res[[length(res)+1]] <<- data.frame(demographic=control,sample=sample,
    model=model,outcome=y,term=term,estimate=unname(b[term]),se=unname(se[term]),
    p=unname(2*pt(-abs(b[term]/se[term]),G-1)),
    lower=unname(b[term]-crit*se[term]),upper=unname(b[term]+crit*se[term]),
    n=N,countries=G,r2=summary(m)$r.squared)
}
run <- function(z,y,term,cc,nm,tag) {
  for(kind in c("pooled","TWFE")) {
    fe <- if(kind=="pooled") "factor(year)" else c("factor(year)","factor(iso3c)")
    fit(z,y,c(term,cc,fe),term,nm,tag,kind)
  }
}
for(nm in names(dem)) {
  cc <- c(base,dem[[nm]])
  run(d,"log_homicide","gini",cc,nm,"baseline common")
  # Exact calendar-year lags; use the same non-singleton sample in both models.
  # Earlier Script 07 retained one additional singleton for pooled lag models.
  for(k in c(1,3)) {
    prev <- p[c("iso3c","year","gini")]
    prev$year <- prev$year+k;names(prev)[3] <- "laggini"
    j <- non_single(merge(p,prev,by=c("iso3c","year")))
    # Baseline and lagged regressors compared on the identical restricted sample.
    for(v in c("gini","laggini")) run(j,"log_homicide",v,cc,nm,paste("calendar lag",k))
  }
  pos <- non_single(d[d$homicide_rate>0,])
  pos$ln_positive <- log(pos$homicide_rate)
  run(pos,"log_homicide","gini",cc,nm,"positive only original log")
  run(pos,"ln_positive","gini",cc,nm,"positive only pure log")
  for(ids in list("ISL",c("COL","MEX"))) {
    j <- non_single(d[!d$iso3c %in% ids,])
    run(j,"log_homicide","gini",cc,nm,paste("exclude",paste(ids,collapse="+")))
  }
  for(k in c(.001,.1)) {
    j <- d;j$alt <- log(j$homicide_rate+k)
    run(j,"alt","gini",cc,nm,paste("offset",k))
  }
  run(d,"homicide_rate","gini",cc,nm,"levels")
}
r <- do.call(rbind,res); save_csv(r,"11_panel_robustness_all_demographics.csv")
cat("\nPANEL ROBUSTNESS: common samples\n");print(r,row.names=FALSE,digits=6)

# Isolate the GDP change in the RCR results, holding sample and demographic
# specification fixed; also compare standard HC3 and RCR package intervals.
v <- unique(c("log_homicide","gini_market","redistribution_abs",
              "log_gdp_per_capita",base,unlist(dem)))
z <- aggregate(a[v],list(iso3c=a$iso3c),mean)
stopifnot(nrow(z)==30)
if(Sys.getenv("MA_SKIP_RCR") != "1" && requireNamespace("rcrbounds",quietly=TRUE)) {
  rb <- list(); errors <- list()
  get_par <- function(f,nm) {b <- coef(f);if(nm %in% names(b)) unname(b[[nm]]) else NA_real_}
  for(gdp in c("log_gdp_per_capita","log_gdp_pc_ppp")) for(nm in names(dem)) {
    cc <- c(gdp,"unemployment_rate","urbanization_rate",dem[[nm]])
    ols <- lm(reformulate(c("redistribution_abs","gini_market",cc),"log_homicide"),data=z)
    X <- model.matrix(ols);Q <- qr(X);K <- ncol(X); B <- matrix(0,K,K)
    B[Q$pivot,Q$pivot] <- chol2inv(qr.R(Q))
    V <- B%*%crossprod(X,X*(resid(ols)/(1-hatvalues(ols)))^2)%*%B
    i <- match("redistribution_abs",names(coef(ols)))
    bb <- unname(coef(ols)[i]); ss <- sqrt(V[i,i]); cr <- qt(.975,df.residual(ols))
    if(gdp=="log_gdp_per_capita" && nm=="working_age") stopifnot(abs(bb+.0863998643)<1e-7)
    f <- as.formula(paste("log_homicide ~ redistribution_abs |",
                          paste(c("gini_market",cc),collapse=" + ")))
    for(hi in c(0,.25,.5,1)) {
      tag <- paste(gdp,nm,hi)
      tmp <- tryCatch({
        m <- rcrbounds::rcr(f,data=z,rc_range=c(0,hi))
        ci <- as.numeric(confint(m,parm="effect",citype="Imbens-Manski")[1,])
        data.frame(gdp=gdp,demographic=nm,lambda_high=hi,
                   ols=bb,hc3_se=ss,hc3_lower=bb-cr*ss,hc3_upper=bb+cr*ss,
                   effect_low=get_par(m,"effectL"),effect_high=get_par(m,"effectH"),
                   lambda_at_infinity=get_par(m,"rcInf"),lambda_at_zero=get_par(m,"rc0"),
                   ci_low=ci[1],ci_high=ci[2])
      },error=function(e) {errors[[length(errors)+1]] <<- data.frame(scenario=tag,error=conditionMessage(e));NULL})
      if(!is.null(tmp)) rb[[length(rb)+1]] <- tmp
    }
  }
  if(length(rb)) {
    b <- do.call(rbind,rb);save_csv(b,"11_RCR_GDP_bridge.csv")
    cat("\nRCR GDP BRIDGE: identical 30-country sample\n");print(b,row.names=FALSE,digits=6)
  }
  if(length(errors)) {e <- do.call(rbind,errors);save_csv(e,"11_RCR_errors.csv");print(e,row.names=FALSE)}
} else message("rcrbounds not installed; panel results saved.")
cat("\nSaved outputs to ",normalizePath(out),"\n",sep="")
