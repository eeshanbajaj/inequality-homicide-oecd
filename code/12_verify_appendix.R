# Script 12: independent base-R verification of Appendix A2, A8, A9.
# Run from repository root after script 09.
# No additional packages, no API downloads, no changes to original datasets.
main <- function() {
  pkg <- "results"
  stopifnot(file.exists(file.path(pkg,"generated/09_panel_with_young_male.csv")),
            file.exists(file.path(pkg,"generated/09_OECD_with_young_male.csv")),
            file.exists(file.path(pkg,"reference/appendix/a2_source_comparison_python.csv")))
  out <- file.path(pkg, "generated", "appendix_R_verification")
  dir.create(out, showWarnings=FALSE)
  p_full <- read.csv(file.path(pkg,"generated/09_panel_with_young_male.csv"))
  a_full <- read.csv(file.path(pkg,"generated/09_OECD_with_young_male.csv"))
  stopifnot(nrow(p_full)==569, length(unique(p_full$iso3c))==37,
            nrow(a_full)==351, length(unique(a_full$iso3c))==30,
            !anyDuplicated(p_full[c("iso3c","year")]),
            !anyDuplicated(a_full[c("iso3c","year")]),
            min(table(a_full$iso3c))>=5,
            sum(p_full$iso3c=="BEL")==1)
  cat("Sample checks passed.\n")
  # A2: same HC3 / CR1 corrections as original Python output.
p <- p_full
a <- a_full
p <- p[ave(rep(1,nrow(p)),p$iso3c,FUN=sum)>1,]
expect <- read.csv(file.path(pkg, 'reference/appendix/a2_source_comparison_python.csv'))
base <- c('log_gdp_pc_ppp','unemployment_rate','urbanization_rate')
dem <- list(working_age='working_age_share',young_male='young_male_share',both=c('working_age_share','young_male_share'))
res <- list()
for(i in seq_len(nrow(expect))) {
 e <- expect[i,]; d <- if(e$sample=='Full WB') p else a
 ctrl <- c(base,dem[[e$demographic]]); g <- e$term
 if(e$model=='country means') d <- aggregate(d[c('log_homicide',g,ctrl)],list(iso3c=d$iso3c),mean)
 rhs <- c(g,ctrl,if(e$model!='country means') 'factor(year)',if(e$model=='TWFE') 'factor(iso3c)')
 m <- lm(reformulate(rhs,'log_homicide'),data=d,na.action=na.fail); X <- model.matrix(m); N <- nrow(X); K <- ncol(X); G <- length(unique(d$iso3c))
 Q <- qr(X); B <- matrix(0,K,K); B[Q$pivot,Q$pivot] <- chol2inv(qr.R(Q)); stopifnot(!anyNA(coef(m)))
 if(e$model=='country means') { V <- B%*%crossprod(X,X*(resid(m)/(1-hatvalues(m)))^2)%*%B; df <- N-K } else { U <- rowsum(X*resid(m),d$iso3c); V <- G/(G-1)*(N-1)/(N-K)*B%*%crossprod(U)%*%B; df <- G-1 }
 b <- unname(coef(m)[g]); s <- sqrt(diag(V))[match(g,colnames(X))]; pv <- 2*pt(-abs(b/s),df); crit <- qt(.975,df)
 res[[i]] <- data.frame(demographic=e$demographic,sample=e$sample,model=e$model,term=g,estimate=b,se=s,p=pv,lower=b-crit*s,upper=b+crit*s,n=N,countries=G,r2=summary(m)$r.squared)
}

  r <- do.call(rbind,res)
  keys <- c("demographic","sample","model","term")
  stopifnot(all(vapply(keys,function(k) identical(as.character(r[[k]]),as.character(expect[[k]])),logical(1))))
  cols <- c("estimate","se","p","lower","upper","n","countries","r2")
  delta <- abs(as.matrix(r[cols])-as.matrix(expect[cols]))
  pass2 <- all(is.finite(delta)) && max(delta)<1e-7
  write.csv(r,file.path(out,"A2_R_results.csv"),row.names=FALSE)
  write.csv(cbind(r[keys],as.data.frame(delta)),file.path(out,"A2_absolute_differences.csv"),row.names=FALSE)
  cat("\nA2: maximum absolute discrepancy =",max(delta),"; PASS =",pass2,"\n")
  print(r[r$demographic=="young_male",c(keys,"estimate","se","p","n","countries")],row.names=FALSE)

  # A8: compare against values actually printed in the integrated appendix.
  exp8 <- read.csv(text="panel,variable,n,mean,sd,min,max
A,homicide_rate,37.0,3.4,6.91,0.32,40.25
A,log_homicide,37.0,0.47,1.0,-1.12,3.63
A,gini,37.0,34.05,6.85,25.41,53.91
A,gdp_pc_ppp,37.0,46.79,21.56,14.24,128.1
A,log_gdp_pc_ppp,37.0,10.65,0.46,9.55,11.76
A,unemployment_rate,37.0,7.76,3.18,3.37,16.56
A,urbanization_rate,37.0,75.88,10.43,51.59,93.37
A,working_age_share,37.0,66.56,2.24,61.4,72.76
A,young_male_share,37.0,6.68,1.1,4.88,9.3
B,homicide_rate,351.0,1.84,2.19,0.0,12.27
B,log_homicide,351.0,0.24,0.8,-4.61,2.51
B,gini,351.0,32.09,5.21,23.2,49.2
B,gdp_pc_ppp,351.0,49.34,19.38,18.67,133.66
B,log_gdp_pc_ppp,351.0,10.74,0.38,9.83,11.8
B,unemployment_rate,351.0,8.15,4.48,2.02,27.69
B,urbanization_rate,351.0,73.37,10.86,49.76,93.98
B,working_age_share,351.0,67.03,2.23,62.06,73.28
B,young_male_share,351.0,6.34,0.91,4.71,9.28
B,gini_market,351.0,47.26,4.69,36.76,57.99
B,gini_disposable,351.0,30.88,5.39,22.0,49.36
B,redistribution_abs,351.0,16.38,5.2,2.3,27.92
B,redistribution_rel,351.0,34.54,9.94,5.45,51.78")
  common <- unique(exp8$variable[exp8$panel=="A"])
  stopifnot(all(complete.cases(p_full[common])),all(complete.cases(a_full[unique(exp8$variable)])))
  ca <- aggregate(p_full[common],list(iso3c=p_full$iso3c),mean)
  got8 <- exp8[c("panel","variable")]
  stat8 <- t(vapply(seq_len(nrow(exp8)),function(i) {
    d <- if(exp8$panel[i]=="A") ca else a_full
    v <- d[[exp8$variable[i]]]
    if(exp8$variable[i]=="gdp_pc_ppp") v <- v/1000
    c(n=length(v),mean=mean(v),sd=sd(v),min=min(v),max=max(v))
  },c(n=0,mean=0,sd=0,min=0,max=0)))
  got8 <- cbind(got8,as.data.frame(stat8))
  dif8 <- abs(as.matrix(got8[c("n","mean","sd","min","max")])-as.matrix(exp8[c("n","mean","sd","min","max")]))
  pass8 <- all(dif8[,1]==0) && all(dif8[,-1]<=0.00500001)
  write.csv(got8,file.path(out,"A8_R_results.csv"),row.names=FALSE)
  write.csv(cbind(got8[c("panel","variable")],as.data.frame(dif8)),file.path(out,"A8_absolute_differences.csv"),row.names=FALSE)
  cat("\nA8: all printed statistics agree within rounding tolerance =",pass8,"\n")
  print(got8,row.names=FALSE,digits=6)

  # A9: original country-average homicide regression, conventional OLS SEs.
  fit9 <- function(d) {
    m <- lm(homicide_rate~gini,data=d,na.action=na.fail)
    z <- summary(m)$coefficients["gini",]
    c(estimate=unname(z[1]),se=unname(z[2]),p=unname(z[4]),n=nobs(m),r2=summary(m)$r.squared)
  }
  got9 <- rbind(full=fit9(ca),exclude_COL_MEX=fit9(subset(ca,!iso3c %in% c("COL","MEX"))))
  exp9 <- rbind(c(.7206,.1192,37,.511),c(.2419,.0492,35,.423))
  dif9 <- abs(got9[,c("estimate","se","n","r2")]-exp9)
  pass9 <- all(dif9[,1:2]<=.000050001) && all(dif9[,3]==0) && all(dif9[,4]<=.000500001) && all(got9[,"p"]<.01)
  write.csv(got9,file.path(out,"A9_R_results.csv"))
  cat("\nA9: printed coefficients, SEs, N, R-squared and stars agree =",pass9,"\n")
  print(got9)
  cat("\nVerification files saved to:",normalizePath(out),"\n")
  if(all(pass2,pass8,pass9)) cat("\nPASS: Appendix A2, A8 and A9 verified in R.\n") else stop("At least one verification failed; inspect the results and differences before editing the manuscript.")
}
main()
