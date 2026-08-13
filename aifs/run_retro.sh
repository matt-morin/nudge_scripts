#!/bin/bash
# =================================================
# ${HOME}/NGGPS/SHiELD_preproc.v202311/UFS_UTILS/chgres_cube_scripts/run_retro.sh
#   --- Created by Matt Morin (UCAR/GFDL) 2019JUL24
#   --- <Description>
#
# USAGE:
#   ---
#
# INPUT:
#   ---
#
# OUTPUT:
#   ---
#
# NOTES:
#   --- "-n" checks if a string has a non-zero length. It evaluates to true if the string is not empty (-z does the opposite)
#
# TODO:
#   ---
#
# UPDATES:
#   [2021SEP11] Copied from fv3_gfs_preproc.v201910; Adapted for 2021 T-SHiELD
#   [2021OCT12] Copied from Jet
#   [2021OCT19] ksh--->bash; Added njobs check
#   [2025MAR13] Improved script
# =================================================

echo "==================== Starting run_retro.sh on $(hostname) at $(date) ===================="

setx=${setx:-'set +x'}
PS4='+ [$(date +"%H:%M:%S")] run_retro.sh line ${LINENO}: '
${setx}

retro_cases='YMDHlist.log'
GRIDlist='C1536' #'C768 C1536 C768n5r10_hwt C768r10n5_atl_large' # C768 C1536 C768n5r10_hwt C768r10n5_atl_large C768r10n4_atl_new
DriverScript='chgres_cube_driver.sh'
#DriverScript='submit_vi_T-SHiELD.csh'
run_fcst='YES' # YES|NO
njob_max=40
rundir=${HOME}/NGGPS/SHiELD_preproc.v202311/UFS_UTILS/chgres_cube_scripts

cd ${rundir} || exit 1

if [ ${DriverScript} == 'chgres_cube_driver.sh' ]; then
  for YMDH in $(cat ${retro_cases} | grep -v 'xxx'); do
    for GRID in ${GRIDlist}; do
      njobs=$(squeue -h -u ${USER} -t RUNNING,PENDING | wc -l)
      if [ ${njobs} -ge ${njob_max} ]; then
        set +x; echo -e "\nNot submitting additional jobs... njobs(${njobs})>=njob_max(${njob_max})\n"; ${setx}
        exit 0
      fi
      ./${DriverScript} -y ${YMDH} -n ${njob_max} -G ${GRID} -F ${run_fcst} || exit 1
    done # End of GRID loop
    sed -i "s/${YMDH}/xxx${YMDH}/g" ${retro_cases}
  done
fi

if [ ${DriverScript} == 'submit_vi_T-SHiELD.csh' ]; then
  for YMDH in $(cat ${retro_cases} | grep -v 'xxx'); do
    # Comment out this if check if needed
    if [[ -z "$(find ${HOME}/NGGPS/VI/VI_scripts/scripts_for_rt_gaea/tc_vitals/observed_all/tcvitals_${YMDH}.txt -size +0 2>/dev/null)" || \
          -z "$(find "${HOME}/NGGPS/VI/VI_scripts/scripts_for_rt_gaea/tc_vitals/processed/${YMDH}"/???/tcvitals.vi -size +0 2>/dev/null)" || \
          -z "$(find "${HOME}/NGGPS/VI/VI_scripts/scripts_for_rt_gaea/tc_vitals/processed/${YMDH}"/???/???.${YMDH}.trak.atcfunix.all -size +0 2>/dev/null)" ]]; then
      ./${DriverScript} ${YMDH} || exit 1
    fi
    sed -i "s/${YMDH}/xxx${YMDH}/g" ${retro_cases}
  done
fi

set +x; echo "==================== Ending run_retro.sh on $(hostname) at $(date) ===================="
