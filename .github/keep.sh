#!/bin/bash
# Puts out/ on a branch of its own, so logs and pictures of a test can be read. keep.sh name
git config user.name tests; git config user.email tests@localhost; git remote set-url origin "https://x-access-token:$GH_TOKEN@github.com/$GITHUB_REPOSITORY"
mkdir -p "$RUNNER_TEMP/keep" && cp -r out "$RUNNER_TEMP/keep/" && cd "$RUNNER_TEMP/keep" && git init -q . && git config user.name tests && git config user.email tests@localhost
git add -A && git commit -qm "Results of run $GITHUB_RUN_ID" && git push -qf "https://x-access-token:$GH_TOKEN@github.com/$GITHUB_REPOSITORY" HEAD:refs/heads/results-$1
