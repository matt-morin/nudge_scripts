#!/bin/tcsh

# =================================================
# ${HOME}/NGGPS/nudge_scripts/aifs/submit_process_aifs.csh
#   --- https://github.com/matt-morin/nudge_scripts/tree/production/aifs
#   --- Adapted from Kun Gao by Matt Morin (UCAR/GFDL) 2026JUL21
#   --- <Description>
#
# USAGE:
#   ---
#
# DEPENDENCIES:
#   --- ../utils/gen_date_list.csh
#
# INPUT VARS:
#   --- date: model init date in  YYYYMMDDHH
#
# NOTES:
#   --- Kun's outdir: /gpfs/f5/gfdl_w/scratch/Kun.Gao/DATA_for_nudge/aifs
#
# TODO:
#   --- Convert to bash
#
# UPDATES:
#   [2026JUL22] Added doc. header and other features of my typical workflow scripts; Stdout. mods.; Cosmetic mods.
# =================================================

echo "==================== submit_process_aifs.csh starting on `hostname` at `date` ===================="

set echo

# --- user settings
set date_str = 2024062900   # start date (YYYYMMDDHH)
set date_end = 2024110100   # end date (YYYYMMDDHH)
set int_hour = 06           # interval in hours
set njob_max = 160          # max number of jobs queued at any one time
set basescript = ${HOME}/NGGPS/nudge_scripts/aifs/run_process_aifs.csh
cd `dirname ${basescript}` || exit 1
set date_list = (`../utils/gen_date_list.csh $date_str $date_end $int_hour`)
set njobs = `squeue -h -u ${USER} -o '%10i %90j %12r' -t RUNNING,PENDING | grep -v 'JobHeldUser' | grep -c 'process_aifs_'`

unset echo
echo "date_list=${date_list}"

# --- loops over all dates
foreach date ($date_list)

  if ( ${njobs} >= ${njob_max} ) then
    echo "NOTE: njobs (${njobs}) >= njob_max (${njob_max}). Breaking out of loop..."
    break
  endif

  set init_date = `echo $date | cut -c1-8`  # YYYYMMDD
  set init_hh = `echo $date | cut -c9-10`   # HH
  set src_dir = "/gpfs/f5/gfdl_w/proj-shared/SHiELD_INPUT_DATA/AIFS/raw/${date}"
  set dst_dir = "/gpfs/f5/gfdl_w/proj-shared/SHiELD_INPUT_DATA/AIFS/processed/${init_date}.${init_hh}Z"

  if ( -d $src_dir && ! -d $dst_dir ) then
    set JOB_NAME = "process_aifs_${date}"
    set InQueueFlag = `squeue -h -u ${USER} -o "%150j" | grep -wc "${JOB_NAME}"`
    if ( ${InQueueFlag} > 0 ) then
      echo "NOTE: ${JOB_NAME} already in queue! Moving on to next job..."
      continue
    endif
    echo 'Processing' $date
    set echo
    sbatch --job-name=${JOB_NAME} --export=date=${date},ALL $basescript
    #sleep 10
    unset echo
    @ njobs ++
  endif

end

echo "==================== submit_process_aifs.csh finshed on `hostname` at `date` ===================="
