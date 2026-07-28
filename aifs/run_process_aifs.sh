#!/bin/tcsh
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
# ${HOME}/NGGPS/nudge_scripts/aifs/run_process_aifs.csh
#   --- https://github.com/matt-morin/nudge_scripts/tree/production/aifs
#   --- Adapted from Kun Gao by Matt Morin (UCAR/GFDL) 2026JUL21
#   --- <Description>
#
# USAGE:
#   ---
#
# INPUT VARS:
#   --- date: model init date in  YYYYMMDDHH
#
# OUTPUT:
#   ---
#
# NOTES:
#   --- Kun's outdir: /gpfs/f5/gfdl_w/scratch/Kun.Gao/DATA_for_nudge/aifs
#
# TODO:
#   --- Convert to bash
#
# UPDATES:
#   [2026JUL22] Switched from dtn partition to c5 cluster; Added doc. header and other features of my typical workflow scripts; Downloading out to 10 days (was 5); Stdout. mods.; Cosmetic mods.
# =================================================

echo "==================== run_process_aifs.csh starting on `hostname` at `date` ===================="

module load cdo || exit 1

set echo

# input: date in YYYYMMDDHH
set init_date = `echo $date | cut -c1-8`  # YYYYMMDD
set init_hh = `echo $date | cut -c9-10`   # HH

set base = /gpfs/f5/gfdl_w/proj-shared/SHiELD_INPUT_DATA/AIFS
set src_dir = "${base}/raw/${date}"
set dst_dir = "${base}/processed/${init_date}.${init_hh}Z"

mkdir -p $dst_dir
cd $dst_dir || exit 1

set hour_list = ( `seq 0 6 240` )

unset echo

foreach hour ($hour_list)

  set hour_str = `printf "%03d" $hour`

  set filename = ${src_dir}/${date}'0000-'$hour'h-oper-fc.grib2'
  set filename_nc = ${date}'0000-'$hour_str'h-oper-fc.nc'

  if ( -f ${filename} && ! -f ${src_dir}/${filename_nc} ) then
    set echo
    cdo -f nc copy $filename tmp_$filename_nc
    cdo -sellonlatbox,0,360,-90,90 -invertlat -invertlev  tmp_$filename_nc $filename_nc
    rm -f tmp_$filename_nc
    unset echo
  endif

end

echo "==================== run_process_aifs.csh finshed on `hostname` at `date` ===================="
