#!/bin/bash
#SBATCH --chdir=/autofs/ncrc-svm1_home2/Matthew.Morin/NGGPS/nudge_scripts/aifs
#SBATCH --output=./stdout/%x.out
#SBATCH --open-mode=append
#SBATCH --cluster=es
#SBATCH --partition=eslogin_c5
#SBATCH --ntasks=1
#SBATCH --time=00:30:00
#SBATCH --account=gfdl_w
#SBATCH --mail-user=matthew.morin@noaa.gov
#SBATCH --mail-type=fail

# =================================================
# ${HOME}/NGGPS/nudge_scripts/aifs/run_get_aifs.sh
#   --- https://github.com/matt-morin/nudge_scripts/tree/production/aifs
#   --- Adapted from Kun Gao by Matt Morin (UCAR/GFDL) 2026JUL21
#   --- <Description>
#
# USAGE:
#   ---
#
# INPUT VARS:
#   --- YMDH: model init date in YYYYMMDDHH
#
# OUTPUT:
#   ---
#
# NOTES:
#   --- Full src file format:
#       https://storage.googleapis.com/ecmwf-open-data/20251021/00z/aifs-single/0p25/oper/20251021000000-126h-oper-fc.grib2
#       https://storage.googleapis.com/ecmwf-open-data/20240611/00z/aifs/0p25/oper/20240611000000-12h-oper-fc.grib2
#   --- Kun's outdir: /gpfs/f5/gfdl_w/scratch/Kun.Gao/DATA_for_nudge/aifs
#
# TODO:
#   ---
#
# UPDATES:
#   [2026JUL28] Adapted from run_get_aifs.csh; Converted to bash; Added do_process (for new launch of submit_process_aifs.sh) and error checking; Added my typical workflow input args.
#   [2026AUG21] Switched partition from dtn_f5_f6 to eslogin_c5 (downloads still work)
# =================================================

echo "-----------------------------------------------------------------------------------------------------------"
echo "----- STARTING run_get_aifs.sh on $(hostname) at $(date)"
echo "-----------------------------------------------------------------------------------------------------------"

setx=${setx:-'set +x'}
PS4='+ [$(date +"%H:%M:%S")] run_get_aifs.sh line ${LINENO}: '
${setx}

# ++++++++++++++ START OF MAIN USER SETTINGS +++++++++++++++ #
#YMDH=2026072700                                     # YYYYMMDDHH; Exported here by submit_get_aifs.sh
USRDEF_QOS=${USRDEF_QOS:-${SLURM_JOB_QOS:-'normal'}} # normal|urgent|debug
runmode=${runmode:-'realtime'}                       # retro|realtime
run_fcst=${run_fcst:-'YES'}                          # YES|NO
do_process=${do_process:-'YES'}                      # YES|NO
# ++++++++++++++  END  OF MAIN USER SETTINGS +++++++++++++++ #

# ++++++++++++++ START OF OTHER USER SETTINGS ++++++++++++++ #
dst_base=/gpfs/f5/gfdl_w/proj-shared/SHiELD_INPUT_DATA/AIFS/raw
errors=0   # For wget error tracking
# ++++++++++++++  END  OF OTHER USER SETTINGS ++++++++++++++ #

set +x
for var in YMDH USRDEF_QOS runmode run_fcst do_process dst_base; do
  if [ -n "${!var:-}" ] ; then
    echo "${var} is set to ${!var}"
  else
    echo "ERROR: ${var} is not set! Exiting..."; set -x
    exit 1
  fi
done
${setx}

mkdir -p ${dst_base}/${YMDH} || exit 1

init_YMD=${YMDH:0:8}  # YYYYMMDD
init_CYC=${YMDH:8:2}  # HH
init_YEAR=${YMDH:0:4} # YYYY
fcsthr_list=$(seq 0 6 240) # get forcast hour 0 to 240

for fcsthr in ${fcsthr_list}; do

  filename="${YMDH}0000-${fcsthr}h-oper-fc.grib2"
  dst_file=${dst_base}/${YMDH}/${filename}

  if [ ${init_YEAR} -le 2024 ]; then
    src_file='https://storage.googleapis.com/ecmwf-open-data/'${init_YMD}'/'${init_CYC}'z/aifs/0p25/oper/'${filename}
  else
    src_file='https://storage.googleapis.com/ecmwf-open-data/'${init_YMD}'/'${init_CYC}'z/aifs-single/0p25/oper/'${filename}
  fi

  if [[ ! -f "${dst_file}" ]]; then
    set -x
    wget --no-verbose $src_file -O ${dst_file} || ((errors++))
    { ${setx}; } 2>/dev/null
  fi

done # End of fcsthr loop

# Check if any errors occurred during the loop
if [ ${errors} -gt 0 ]; then
  echo "WARNING: fcsthr loop completed with ${errors} error(s)!"
fi

if [ "${do_process}" == 'YES' ]; then
  # Check for seemingly successful retrieval of at least the 0-5 day grib2 data
  cd ${dst_base}/${YMDH}/
  if seq -f "${YMDH}0000-%gh-oper-fc.grib2" 0 6 120 | xargs -I {} test -s "{}"; then
    echo "0-5 day data retrieval completed successfully. Launching submit_process_aifs.sh..."
    export USRDEF_QOS runmode run_fcst
    runscript=${HOME}/NGGPS/nudge_scripts/aifs/submit_process_aifs.sh
    set -x
    ${runscript} ${YMDH}
    { ${setx}; } 2>/dev/null
  else
    echo "ERROR: Some 0-5 day grib2 files are missing or zero-sized! Will *not* be launching submit_process_aifs.sh!"
  fi
fi

set +x
echo "-----------------------------------------------------------------------------------------------------------"
echo "----- ENDING   run_get_aifs.sh on $(hostname) at $(date)"
echo "-----------------------------------------------------------------------------------------------------------"
