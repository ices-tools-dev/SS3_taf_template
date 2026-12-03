# model.R: RUN SS3 model fit, retrospective and jitter

# Before: boot/data/... (reference to all the ss3 input model files, minimum 4, maximum...?)
# After: model/run/... (reference to all the ss3 model outputs)

# Load packages ----------------------------------------------------------

library(icesTAF)
library(r4ss)

mkdir("model")

# Prepare model folder ----------------------------------------------------

path <- "model/ss3"
model <- "sardine"

clean(path)
mkdir(path)

# Get model executable ----------------------------------------------------

software <- dir("boot/software/ss3")

if(os.linux()) {
  exe.original <- grepv("ss.*\\.exe$", software, invert=TRUE)
} else if(os.windows()) {
  exe.original <- grepv("ss.*\\.exe$", software)
} else {
  stop("this workflow requires Linux or Windows to run")
}

if(length(exe.original) != 1)
  stop("unclear what ss3 executable to use")

exe <- if(os.windows()) "ss3.exe" else "ss3"

from <- file.path("boot/software/ss3", exe.original)
to <- file.path("model/ss3", exe)
cp(from, to)

# Get input files --------------------------------------------------------

cp("boot/data/ss3", "model")

# Run SS3 ------------------------------------------------------------------

r4ss::run(dir = path, show_in_console=TRUE, skipfinished=FALSE)

# Fit bias ramp  NOTE: Run only if required for your model ------------------

out <- r4ss::SS_output(dir = path, forecast=FALSE)

SS_fitbiasramp(out, newctl=file.path(path, paste0(model, "_new.ctl")),
  oldctl=file.path(path, paste0(model, ".ctl")), plot=FALSE)

# Modify starter to use new control
starter <- r4ss::SS_readstarter(file=file.path(path, "starter.ss"),verbose = TRUE)

starter$ctlfile <- paste0(model,"_new.ctl")

r4ss::SS_writestarter(starter, dir = path, overwrite = TRUE)

# Rerun
r4ss::run(dir = path, show_in_console=TRUE, skipfinished=FALSE)

# Run jitter ------------------------------------------------------------

mkdir(file.path(path, "jitter"))

copy_SS_inputs(path, file.path(path, "jitter"))
cp(file.path("model/ss3", exe), file.path(path, "jitter"))

jitters <- jitter(dir=file.path(path, "jitter"), Njitter=50,
  jitter_fraction=0.10, extras='-nohess', verbose=TRUE)

# Run retrospective ------------------------------------------------------

retro(path, show_in_console=TRUE, overwrite=FALSE, skipfinished=FALSE)

# NOTE: Waiting for https://github.com/r4ss/r4ss/pull/1063
retros <- file.path(path, "retrospectives", paste("retro",0:-5,sep=""))

retroSummary <- SSsummarize(SSgetoutput(dirvec=retros))

# Save --------------------------------------------------------------------

save(out, retroSummary, jitters, file="model/model.rda")

# Session info ------------------------------------------------------------

sessionInfo()

# End of script -----------------------------------------------------------

rm(list=ls())
