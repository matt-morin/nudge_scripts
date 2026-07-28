#!/bin/bash
#SBATCH --chdir=/autofs/ncrc-svm1_home2/Matthew.Morin/NGGPS/nudge_scripts/aifs
#SBATCH --output=./stdout/%x.out
#SBATCH --open-mode=append
#SBATCH --ntasks=1
#SBATCH --time=00:15:00
#SBATCH --clusters=c5
#SBATCH --account=gfdl_w
#SBATCH --mail-user=matthew.morin@noaa.gov
#SBATCH --mail-type=fail

# =================================================
# ${HOME}/NGGPS/nudge_scripts/aifs/run_process_aifs.sh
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
# OUTPUT:
#   ---
#
# NOTES:
#   --- Kun's outdir: /gpfs/f5/gfdl_w/scratch/Kun.Gao/DATA_for_nudge/aifs
#
# TODO:
#   ---
#
# UPDATES:
#   [2026JUL28] Adapted from run_process_aifs.csh; Converted to bash
# =================================================

echo "-----------------------------------------------------------------------------------------------------------"
echo "--- STARTING run_process_aifs.sh on $(hostname) at $(date)"
echo "-----------------------------------------------------------------------------------------------------------"

source ${MODULESHOME}/init/bash
module load cdo || exit 1

setx=${setx:-'set +x'}
PS4='+ [$(date +"%H:%M:%S")] run_process_aifs.sh line ${LINENO}: '
${setx}

# ++++++++++++++ START OF MAIN USER SETTINGS +++++++++++++++ #
# ++++++++++++++  END  OF MAIN USER SETTINGS +++++++++++++++ #

# ++++++++++++++ START OF OTHER USER SETTINGS ++++++++++++++ #
base=/gpfs/f5/gfdl_w/proj-shared/SHiELD_INPUT_DATA/AIFS
init_YMD=${YMDH:0:8}  # YYYYMMDD
init_CYC=${YMDH:8:2}  # HH
fcsthr_list=$(seq 0 6 240) # get forcast hour 0 to 240
src_dir=${base}/raw/${YMDH}
dst_dir="${base}/processed/${init_YMD}.${init_CYC}Z"
# ++++++++++++++  END  OF OTHER USER SETTINGS ++++++++++++++ #

set +x
for var in YMDH base init_YMD init_CYC src_dir dst_dir; do
  if [ -n "${!var:-}" ] ; then
    echo "${var} is set to ${!var}"
  else
    echo "ERROR: ${var} is not set! Exiting..."; set -x
    exit 1
  fi
done
${setx}

mkdir -p ${dst_dir}
cd ${dst_dir} || exit 1

for fcsthr in ${fcsthr_list}; do

  fcsthr_str="$(printf "%03d" ${fcsthr})"
  filename="${src_dir}/${YMDH}0000-${fcsthr}h-oper-fc.grib2"
  filename_nc="${YMDH}0000-${fcsthr_str}h-oper-fc.nc"

  if [ -f "${filename}" -a ! -f "${src_dir}/${filename_nc}" ]; then
    set -x
    cdo -f nc copy ${filename} tmp_${filename_nc}
    cdo -sellonlatbox,0,360,-90,90 -invertlat -invertlev tmp_${filename_nc} ${filename_nc}
    rm -f tmp_${filename_nc}
    { ${setx}; } 2>/dev/null
  fi

done # End of fcsthr loop

set +x
echo "-----------------------------------------------------------------------------------------------------------"
echo "--- ENDING run_process_aifs.sh on $(hostname) at $(date)"
echo "-----------------------------------------------------------------------------------------------------------"
