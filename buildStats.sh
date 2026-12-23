#!/bin/bash

# Load the database connection variables (DBNAME, HOST, PORT, USER, PASSWORD)
# from the .env file rather than hardcoding them here.
# Without a .env file (as in GitHub Actions) the variables must already be in the environment.
if [ -f .env ]; then
    set -a
    source .env
    set +a
elif [ -z "${DBNAME:-}" ]; then
    echo "No .env file found. Copy .env-template to .env and set your values." >&2
    exit 1
fi

# Refresh the CloudWatch-derived data. These need AWS creds in the environment (us-east-2).
#   run_cloudwatchquery_partial.sh -> log_run_all.json (App Runner metrics: daily totals, full history)
#   run_cloudwatchquery.sh         -> log_run.json, log_run_calls.json (App Runner JSON logs: rich, since 2026-07-16)
bash run_cloudwatchquery_partial.sh || exit 1
bash run_cloudwatchquery.sh || exit 1

# Strip any password values from the downloaded log data before R reads it.
Rscript redact_logs.R || exit 1

# In GitHub Actions the database is reached through Session Manager. The tunnel is opened here,
# after the slow log queries, because Session Manager closes idle sessions.
if [ -n "${JUMP_INSTANCE_ID:-}" ]; then
    aws ssm start-session --target "$JUMP_INSTANCE_ID" \
        --document-name AWS-StartPortForwardingSessionToRemoteHost \
        --parameters "host=$RDS_HOST,portNumber=5432,localPortNumber=$PORT" > /tmp/ssm.log 2>&1 &
    for i in $(seq 1 30); do
        (echo > "/dev/tcp/localhost/$PORT") 2>/dev/null && break
        sleep 2
    done
    (echo > "/dev/tcp/localhost/$PORT") 2>/dev/null || { echo "Tunnel did not open" >&2; cat /tmp/ssm.log >&2; exit 1; }
fi

# Keep a dated copy of this run. StateoftheDB.Rmd / .html stay as the most recent version.
archive_report() {
    local stamp
    stamp=$(date +%Y%m%d)
    mkdir -p olderReports
    cp StateoftheDB.Rmd "olderReports/${stamp}_StateoftheDB.Rmd"
    cp StateoftheDB.html "olderReports/${stamp}_StateoftheDB.html"
}

if [ "$1" == "local" ]; then
    echo "Running against the local DB ($USER@$HOST:$PORT/$DBNAME)."
    Rscript -e "rmarkdown::render('StateoftheDB.Rmd')" || exit 1
    archive_report
else
    echo "Running against the remote ($USER@$HOST:$PORT/$DBNAME)."
    Rscript -e "rmarkdown::render('StateoftheDB.Rmd')" || exit 1
    archive_report
    git add --all
    git commit -m "Running the build"
    git push
fi
echo Done.
