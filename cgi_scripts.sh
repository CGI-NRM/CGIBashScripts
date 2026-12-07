#!/usr/bin/env bash

# Load user settings:
if test -f "$HOME/.cgi_user_settings.sh"
then
  . "$HOME/.cgi_user_settings.sh"
else
  . "$HOME/CGIBashScripts/.cgi_user_settings.sh"
fi

# Logic:
if [ $hpc_cluster == "uppmax" ]
then
  jobtype="core"
  blast_module="module load bioinfo-tools blast"
  r_module="module load bioinfo-tools R"
  aws_module="module load bioinfo-tools awscli"
elif [ $hpc_cluster == "dardel" ]
then
  jobtype="main"
  blast_module="module load bioinfo-tools blast"
  r_module="module load bioinfo-tools R"
  aws_module="module load bioinfo-tools awscli"
  alias vim="vim-nox11" # stops .vimrc bug
elif [ $hpc_cluster == "arrhenius" ]
then
  jobtype="cpu"
  blast_module="module load hpc ; hpc_eessi_mode 2025.06 ; module load BLAST+"
  r_module="module load hpc ; hpc_eessi_mode 2025.06 ; module load R-bundle-Bioconductor"
  aws_module="module load buildtool-easybuild GCCcore awscli"
fi

# Aliases:
alias unnotate="bash ~/CGIBashScripts/subscripts/unnotate.sh" # access universal notes
alias lonotate="bash ~/CGIBashScripts/subscripts/unnotate.sh notes.txt" # create/access notes file at present location
alias todowork="bash ~/CGIBashScripts/subscripts/unnotate.sh ~/.todo_list.txt" # access work todo list
alias projinfoCompute="projinfo | grep -A 5 'Information for compute project:'" # print only available compute projects

# Functions:

## General:
cgi_help ()
{
  echo "# Information about CGIBashScripts functions #"
  echo ""
  echo "### General ###"
  echo "nrmupload : upload file to preset nrmcloud folder"
  echo "roller : loop a function"
  echo "pmocver : reverse-complement a string"
  echo "zdiff : run diff on two zipped files"
  echo "zhead : display the first 20 lines of a zipped file"
  echo ""
  echo "### HPC Specific ###"
  echo "slurm_cheat : display helpful slurm-function"
  echo "rjb : display running jobs"
  echo "outslurm : cat the most recent slurm out in current dir"
  echo "interact : start an interactive job"
}

nrmupload () # upload one file
{
  bash ~/cloudsend.sh/cloudsend.sh "$1" "$upload_link"
}

roller () # loop a function and redraw the output
{
  for i in {0..1200}
  do
    lines=$($1 | wc -l)
    $1 | head -n${lines} # print `$lines` lines
    sleep 2
    echo -e "\e[$((${lines}+1))A" # go `$lines + 1` up
  done
}

pmocver () # reverse complement a sequence
{
  if [ $1 == "-" ]
  then
    stdin=$(cat -)
    python3 ~/CGIBashScripts/subscripts/pmocver.py $stdin
  else
    python3 ~/CGIBashScripts/subscripts/pmocver.py $1
  fi
}

zdiff () # check diff between two zipped files
{
  diff <(zcat $1) <(zcat $2)
}

zhead () # print first 20 lines of a zipped file
{
  zcat $1 | head -n 20
}

fqsttr () # get some stats on any number of fastq files
{
  get_stats()
  {
    echo "- Sequence lengths:,"
    zcat $1 | awk 'NR % 4 == 2' | awk '{print length}' | Rscript -e 'summary(scan("stdin", quiet = TRUE))'
    count_seq=`zgrep "^@" ./$1 | wc -l`
    echo "- Sequence count:,"
    echo "    "$count_seq
  }
  counter=0
  for arg # for every argument
  do
    if [ $counter -gt 0 ]
    then
      echo ""
    fi
    echo $arg
    get_stats $arg | column -s ',' -t
    counter=$((counter + 1))
  done
}

## HPC:

### Dardel:

dardel_pending () { # helper function to format pending jobs for dardel_rjb
  while read pending
  do
    job_id=`echo $pending | awk '{print $1}'`
    position=`sprio -S '-Y' | grep --line-number " $job_id " | cut -d: -f1` # figure out place in queue
    position=$(( position - 1 )) # do not count header
    time_limit=`echo $pending | awk '{print $7}'`
    priority=`sprio -S '-Y' | grep " $job_id " | awk '{print $3}'`
    job_name=`echo $pending | awk '{print $3}'`
    echo $job_id" "$position" PENDING "$time_limit" "$priority" "$job_name
    # id pos status time priority name
  done < <(squeue --long --user $hpc_user | grep "PENDING") # for all pending jobs
}

dardel_rjb () {   
  echo -e "\e[4mRunning:\e[0m\e[32m";   
  squeue --long --user $hpc_user | grep "RUNNING" | awk '{print} END {if(NR==0) print "No jobs currently running"}';   
  echo -e "\e[0m";   
  echo -e "\e[4mPending:\e[0m\e[33m";   
  dardel_pending # format and figure out pending jobs
  echo -e "\e[0m" 
}

### Uppmax:

uppmax_rjb ()
{
  echo -e "\e[4mRunning:\e[0m\e[32m";
  jobinfo -u $hpc_user | grep " R " | awk '{print $1 "\t\t" $6 "\t" $8 "\t" $11 "\t" $3} END {if(NR==0) print "No jobs currently running"}';
  echo -e "\e[0m";
  echo -e "\e[4mPending:\e[0m\e[33m";
  jobinfo -u $hpc_user | grep " PD " | awk '{print $1 "\t" $2 "\t" $7 "\t" $9 "\t\t" $10 "\t" $4} END {if(NR==0) print "No jobs currently pending"}';
  echo -e "\e[0m"
}

### Common:

slurm_cheat ()
{
  echo "sbatch <filename>"
  echo "scancel <jobid>"
  echo "squeue -u <username>"
  echo "scontrol show job <jobid>"
  echo "sstat --jobs=your_job-id --format=JobID,aveCPU,MaxRRS,NTasks"
  echo "sacct --user=<username>" --starttime=YYYY-MM-DD
  echo "sinfo"
  echo "sprio --user=<username>"
}

rjb () # print information about pending and running jobs
{
  if [ $hpc_cluster == "uppmax" ]
  then
    uppmax_rjb
  elif [ $hpc_cluster == "dardel" ]
  then
    dardel_rjb
  elif [ $hpc_cluster == "arrhenius" ]
  then
    dardel_rjb
  fi
}

outslurm () # print latest or specified slurm output file in a directory
{
  var1=$1
  if [ ${#var1} == 0 ]; then var1=1; fi
  ls | grep "slurm" | tail -$var1 | head -1 | xargs cat | sed '$q'
}

interact () # start an interactive job
{
  interactive -A $hpc_project -t 0:15:00
}

mkblast () # create a job script for blastng a fasta file
{
  if test -f "$1"
  then
    fasta_file=$1
    out_file=${1/".fa"/""}".out"
    cur_dir=`pwd`
    job_name=${1/".fa"/""}"_blast"
    slurm_script=${1/".fa"/""}"_blast_script.sh"
    slurm_script=${slurm_script/"y_"/""}
    echo "#! /bin/bash -l" > $slurm_script
    echo "#SBATCH -A $hpc_project" >> $slurm_script
    echo "#SBATCH -p $jobtype" >> $slurm_script
    echo "#SBATCH -n 20" >> $slurm_script
    echo "#SBATCH -t 6:00:00" >> $slurm_script
    echo "#SBATCH -J $job_name" >> $slurm_script
    echo "" >> $slurm_script
    echo "# go to this directory:" >> $slurm_script
    echo "cd $cur_dir" >> $slurm_script
    echo "" >> $slurm_script
    echo "# load software modules:" >> $slurm_script
    echo "$blast_module" >> $slurm_script
    echo "" >> $slurm_script
    echo "# blast sequences:" >> $slurm_script
    echo "blastn -query ./$fasta_file -db nt -out ./$out_file -outfmt \"6 qseqid sseqid pident length mismatch gapopen qstart qend sstart send evalue bitscore staxids sscinames scomnames qcovs\" -max_target_seqs 5 -num_threads 20" >> $slurm_script
  else
    echo "file $1 does not exist."
  fi
}

mkdownload () # create a job script for running dada2
{
  # download aws download script:
  cp ~/CGIBashScripts/subscripts/awsdownload_script.sh .
  touch input.txt # create empty input file
  cur_dir=`pwd`
  slurm_script="download_job.sh"
  echo "#! /bin/bash -l" > $slurm_script
  echo "#SBATCH -A $hpc_project" >> $slurm_script
  echo "#SBATCH -p $jobtype" >> $slurm_script
  echo "#SBATCH -n 1" >> $slurm_script
  echo "#SBATCH -t 10:00:00" >> $slurm_script
  echo "#SBATCH -J aws_download" >> $slurm_script
  echo "" >> $slurm_script
  echo "# go to this directory:" >> $slurm_script
  echo "cd $cur_dir" >> $slurm_script
  echo "" >> $slurm_script
  echo "# load software modules:" >> $slurm_script
  echo "$aws_module" >> $slurm_script
  echo "" >> $slurm_script
  echo "# start aws download (make sure to edit input.txt first):" >> $slurm_script
  echo "bash ./awsdownload_script.sh" >> $slurm_script
}

mkupload () # create a job script for uploading data
{
  if [ -d "$1" ]
  then
    folder_input=$1
    folder_output=${1/\//""}".tar"
    cur_dir=`pwd`
    slurm_script="upload_job.sh"
    echo "#! /bin/bash -l" > $slurm_script
    echo "#SBATCH -A $hpc_project" >> $slurm_script
    echo "#SBATCH -p $jobtype" >> $slurm_script
    echo "#SBATCH -n 1" >> $slurm_script
    echo "#SBATCH -t 10:00:00" >> $slurm_script
    echo "#SBATCH -J nrm_upload" >> $slurm_script
    echo "" >> $slurm_script
    echo "# go to this directory:" >> $slurm_script
    echo "cd $cur_dir" >> $slurm_script
    echo "" >> $slurm_script
    echo "# tar folder:" >> $slurm_script
    echo "#echo \"Tar-ing folder.\"" >> $slurm_script
    echo "#tar -cvf $folder_output ./$folder_input" >> $slurm_script
    echo "#echo \"- done\"" >> $slurm_script
    echo "" >> $slurm_script
    echo "# upload tar file:" >> $slurm_script
    echo "echo \"Uploading folder.\"" >> $slurm_script
    echo "bash ~/cloudsend.sh/cloudsend.sh \"$folder_input\" \"$upload_link\"" >> $slurm_script
    echo "echo \"- done\"" >> $slurm_script
  else
    echo "directory $1 does not exist."
  fi
}

mkdada2 () # create a job script for running dada2
{
  cp ~/CGIBashScripts/subscripts/dada2_script.r . # copy the dada2 script to this location
  mkdir -p Filtered_data # create directory to put trimmed fastq data in, if it does not exist
  cur_dir=`pwd`
  slurm_script="dada2_job.sh"
  echo "#! /bin/bash -l" > $slurm_script
  echo "#SBATCH -A $hpc_project" >> $slurm_script
  echo "#SBATCH -p $jobtype" >> $slurm_script
  echo "#SBATCH -n 16" >> $slurm_script
#  echo "#SBATCH -C mem256GB " >> $slurm_script # this makes it a fat node, does not work on dardel - fix?
  echo "#SBATCH -t 1-10:00:00" >> $slurm_script
  echo "#SBATCH -J dada2_hpc" >> $slurm_script
  echo "" >> $slurm_script
  echo "# go to this directory:" >> $slurm_script
  echo "cd $cur_dir" >> $slurm_script
  echo "" >> $slurm_script
  echo "# load software modules:" >> $slurm_script
  echo "$r_module" >> $slurm_script
  echo "" >> $slurm_script
  echo "# run dada2 script:" >> $slurm_script
  echo "Rscript ./dada2_script.r" >> $slurm_script
}

mktar () # create a job script for tar-ing a folder
{
  if test -d "$1"
  then
    folder_input=$1
    folder_output=${1/\//""}".tar"
    cur_dir=`pwd`
    slurm_script="tar_script.sh"
    echo "#! /bin/bash -l" > $slurm_script
    echo "#SBATCH -A $hpc_project" >> $slurm_script
    echo "#SBATCH -p $jobtype" >> $slurm_script
    echo "#SBATCH -n 1" >> $slurm_script
    echo "#SBATCH -t 6:00:00" >> $slurm_script
    echo "#SBATCH -J tar_folder" >> $slurm_script
    echo "" >> $slurm_script
    echo "# go to this directory:" >> $slurm_script
    echo "cd $cur_dir" >> $slurm_script
    echo "" >> $slurm_script
    echo "# load software modules:" >> $slurm_script
    echo "#module load bioinfo-tools" >> $slurm_script
    echo "" >> $slurm_script
    echo "# tar folder:" >> $slurm_script
    echo "tar -cvf $folder_output ./$folder_input" >> $slurm_script
  else
    echo "folder $1 does not exist."
  fi
}

lcratch () # list scratch discs of all running projects
{
  readarray -t scr_list < <(jobinfo -u $hpc_user | grep " R " | awk '{print $11 " ls -lah /scratch/" $1}')
  declare -p scr_list > /dev/null
  if [ 1 -gt ${#scr_list} ] ; then echo "You have no running jobs." ; fi
  for i in "${scr_list[@]}"
  do
    echo "${i##* }:"
    ssh $i
    echo ""
  done
}

awsout () # check status of aws downloading job
{
  outslurm | grep remaining | tail -1
}
