#!/bin/bash
# =================================================
# ${HOME}/NGGPS/nudge_scripts/aifs/submit_get_aifs.sh
#   --- https://github.com/matt-morin/nudge_scripts/tree/production/aifs
#   --- Adapted from Kun Gao by Matt Morin (UCAR/GFDL) 2026JUL21
#   --- <Description>
#
# USAGE:
#   ---
#
# INPUT VARS:
#   --- YMDH: model init date in  YYYYMMDDHH
#
# NOTES:
#   --- Kun's outdir: /gpfs/f5/gfdl_w/scratch/Kun.Gao/DATA_for_nudge/aifs
#
# TODO:
#   ---
#
# UPDATES:
#   [2026JUL28] Adapted from submit_get_aifs.csh; Converted to bash; Added my typical workflow input args.
# =================================================

# ----------------------------------------------------------- #
CMD="$0 $*"
IAM=($(pgrep -d " " -f -- "$CMD"))
[ ${#IAM[@]} -gt 2 ] \
  && { echo "NOTE: $CMD already running on `hostname` at `date`!"; ps uaxwf | grep -- "$CMD"; echo "Exiting..."; exit 0; }
# ----------------------------------------------------------- #

echo "-----------------------------------------------------------------------------------------------------------"
echo "----- STARTING submit_get_aifs.sh on $(hostname) at $(date)"
echo "-----------------------------------------------------------------------------------------------------------"

setx=${setx:-'set +x'}
PS4='+ [$(date +"%H:%M:%S")] submit_get_aifs.sh line ${LINENO}: '
${setx}

# ++++++++++++++ START OF MAIN USER SETTINGS +++++++++++++++ #
YMDH_start=$1                # start date (YYYYMMDDHH)
YMDH_end=${2:-${YMDH_start}} # end date (YYYYMMDDHH)
dCYC=${3:-6}                 # interval in hours
njob_max=${4:-20}            # max number of jobs queued at any one time
#
USRDEF_QOS=${USRDEF_QOS:-${SLURM_JOB_QOS:-'normal'}} # normal|urgent|debug
runmode=${runmode:-'realtime'}                       # retro|realtime
run_fcst=${run_fcst:-'YES'}                          # YES|NO
# ++++++++++++++  END  OF MAIN USER SETTINGS +++++++++++++++ #

# ++++++++++++++ START OF OTHER USER SETTINGS ++++++++++++++ #
basescript=${HOME}/NGGPS/nudge_scripts/aifs/run_get_aifs.sh
cd $(dirname ${basescript}) || exit 1
njobs=$(squeue -h -u ${USER} -o '%10i %90j %12r' -t RUNNING,PENDING | grep -v 'JobHeldUser' | grep -c 'get_aifs_')
# ++++++++++++++  END  OF OTHER USER SETTINGS ++++++++++++++ #

set +x
for var in YMDH_start YMDH_end dCYC njob_max USRDEF_QOS runmode run_fcst basescript njobs; do
  if [ -n "${!var:-}" ] ; then
    echo "${var} is set to ${!var}"
  else
    echo "ERROR: ${var} is not set! Exiting..."; set -x
    exit 1
  fi
done
${setx}

# --- loop over all dates
YMDH=${YMDH_start}
while [ ${YMDH} -le ${YMDH_end} ]; do

  if [ -z "${YMDH}" ]; then
    set +x; echo -e "\nERROR: YMDH not defined! Exiting...\n"; set -x
    exit 1
  else
    if ! date -d "${YMDH:0:8} ${YMDH:8:2}" >/dev/null 2>&1; then
      set +x; echo -e "\nERROR: YMDH (${YMDH}) isn't in the expected form. Exiting...\n"; set -x
      exit 1
    fi
  fi

  if [ ${njobs} -ge ${njob_max} ]; then
    echo "NOTE: njobs (${njobs}) >= njob_max (${njob_max}). Breaking out of loop..."
    break
  fi

  dst_dir=/gpfs/f5/gfdl_w/proj-shared/SHiELD_INPUT_DATA/AIFS/raw/${YMDH}

  if [ ! -d "${dst_dir}" ] && [ ! -L "${dst_dir}" ]; then
    JOB_NAME="get_aifs_${YMDH}"
    InQueueFlag=$(squeue -h -u ${USER} -o "%150j" | grep -wc "${JOB_NAME}")
    if [ ${InQueueFlag} -gt 0 ]; then
      echo "NOTE: ${JOB_NAME} already in queue! Moving on to next job..."
      YMDH=$(date -u -d "${YMDH:0:8} ${YMDH:8:2} + ${dCYC} hours" +%Y%m%d%H)
      continue
    fi
    export YMDH USRDEF_QOS runmode run_fcst njob_max
    echo "Processing ${YMDH}"
    set -x
    sbatch --job-name=${JOB_NAME} --export=ALL,YMDH,USRDEF_QOS,runmode,run_fcst ${basescript}
    { ${setx}; } 2>/dev/null
    ((njobs++))
  fi

  YMDH=$(date -u -d "${YMDH:0:8} ${YMDH:8:2} + ${dCYC} hours" +%Y%m%d%H)
  continue

done # End of YMDH loop

set +x
echo "-----------------------------------------------------------------------------------------------------------"
echo "----- ENDING   submit_get_aifs.sh on $(hostname) at $(date)"
echo "-----------------------------------------------------------------------------------------------------------"
