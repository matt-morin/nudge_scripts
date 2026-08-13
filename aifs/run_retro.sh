#!/bin/bash
# =================================================
# ${HOME}/NGGPS/nudge_scripts/aifs/run_retro.sh
#   --- Created by Matt Morin (UCAR/GFDL) 2019JUL24
#
# USAGE:
#   ---
#
# INPUT:
#   --- YMDHlist.log
#
# NOTES:
#   --- submit_get_aifs.sh input args.: YMDH_start=$1 YMDH_end=${2:-${YMDH_start}} dCYC=${3:-6} njob_max=${4:-20} <export USRDEF_QOS, runmode, and run_fcst if needed>
#
# TODO:
#   ---
#
# UPDATES:
#   [2026AUG13] Adapted from ~/NGGPS/SHiELD_preproc.v202311/UFS_UTILS/chgres_cube_scripts/
# =================================================

echo "-----------------------------------------------------------------------------------------------------------"
echo "----- STARTING run_retro.sh on $(hostname) at $(date)"
echo "-----------------------------------------------------------------------------------------------------------"

setx=${setx:-'set +x'}
PS4='+ [$(date +"%H:%M:%S")] run_retro.sh line ${LINENO}: '
${setx}

# ++++++++++++++ START OF MAIN USER SETTINGS +++++++++++++++ #
retro_cases='YMDHlist.log'
DriverScript='submit_get_aifs.sh'
USRDEF_QOS='normal'  # normal|urgent|debug
runmode='retro'      # retro|realtime
run_fcst='NO'        # YES|NO         #TODO: Run fcst later
njob_max=40
# ++++++++++++++  END  OF MAIN USER SETTINGS +++++++++++++++ #

# ++++++++++++++ START OF OTHER USER SETTINGS ++++++++++++++ #
njobs=$(squeue -h -u ${USER} -t RUNNING,PENDING | grep -c 'get_aifs_20........')
rundir=${HOME}/NGGPS/nudge_scripts/aifs
# ++++++++++++++  END  OF OTHER USER SETTINGS ++++++++++++++ #

set +x
for var in retro_cases DriverScript USRDEF_QOS runmode run_fcst njob_max rundir
do
  if [ -n "${!var:-}" ] ; then
    echo "${var} is set to ${!var}"
  else
    echo "ERROR: ${var} is not set! Exiting..."; set -x
    exit 1
  fi
done
${setx}

export USRDEF_QOS runmode run_fcst

cd ${rundir} || exit 1

if [ ${DriverScript} == 'submit_get_aifs.sh' ]; then
  for YMDH in $(cat ${retro_cases} | grep -v 'xxx'); do
    if [ ${njobs} -ge ${njob_max} ]; then
      set +x; echo "Not submitting additional jobs... njobs(${njobs})>=njob_max(${njob_max})"; ${setx}
      break
    fi
    set -x
    ./${DriverScript} "${YMDH}" '' '' "${njob_max}" || exit 1
    { ${setx}; } 2>/dev/null
    sed -i "s/${YMDH}/xxx${YMDH}/g" ${retro_cases}
    ((njobs=njobs+1))
  done
fi

set +x
echo "-----------------------------------------------------------------------------------------------------------"
echo "----- ENDING   run_retro.sh on $(hostname) at $(date)"
echo "-----------------------------------------------------------------------------------------------------------"
