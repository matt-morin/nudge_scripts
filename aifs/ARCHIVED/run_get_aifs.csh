#!/bin/tcsh
#SBATCH --chdir=/autofs/ncrc-svm1_home2/Matthew.Morin/NGGPS/nudge_scripts/aifs
#SBATCH --output=./stdout/%x.out
#SBATCH --open-mode=append
#SBATCH --ntasks=1
#SBATCH --time=00:30:00
#SBATCH --partition=dtn_f5_f6
#SBATCH --cluster=es
#SBATCH --account=gfdl_w
#SBATCH --mail-user=matthew.morin@noaa.gov
#SBATCH --mail-type=fail

# =================================================
# ${HOME}/NGGPS/nudge_scripts/aifs/run_get_aifs.csh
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
#   --- Full src file format:
#       https://storage.googleapis.com/ecmwf-open-data/20251021/00z/aifs-single/0p25/oper/20251021000000-126h-oper-fc.grib2
#       https://storage.googleapis.com/ecmwf-open-data/20240611/00z/aifs/0p25/oper/20240611000000-12h-oper-fc.grib2
#   --- Kun's outdir: /gpfs/f5/gfdl_w/scratch/Kun.Gao/DATA_for_nudge/aifs
#
# TODO:
#   --- Convert to bash
#
# UPDATES:
#   [2026JUL21] Added doc. header and other features of my typical workflow scripts; Downloading out to 10 days (was 5); Stdout. mods.; Cosmetic mods.
# =================================================

echo "==================== run_get_aifs.csh starting on `hostname` at `date` ===================="

set echo

set dst_base = /gpfs/f5/gfdl_w/proj-shared/SHiELD_INPUT_DATA/AIFS/raw

mkdir -p $dst_base/$date

set init_date = `echo $date | cut -c1-8`  # YYYYMMDD
set init_hh = `echo $date | cut -c9-10`   # HH
set init_year = `echo $date | cut -c1-4`  # YYYY

set hour_list = ( `seq 0 6 240` ) # get forcast hour 0 to 240

unset echo

foreach hour ($hour_list)

  set filename = ${date}'0000-'$hour'h-oper-fc.grib2'
  if ( ${init_year} <= 2024 ) then
    set src_file = 'https://storage.googleapis.com/ecmwf-open-data/'${init_date}'/'${init_hh}'z/aifs/0p25/oper/'${filename}
  else
    set src_file = 'https://storage.googleapis.com/ecmwf-open-data/'${init_date}'/'${init_hh}'z/aifs-single/0p25/oper/'${filename}
  endif
  set dst_file = $dst_base/$date/$filename

  if ( ! -f $dst_file ) then
    set echo
    wget --no-verbose $src_file -O $dst_file
    unset echo
  endif

end

echo "==================== run_get_aifs.csh finshed on `hostname` at `date` ===================="
