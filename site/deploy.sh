#!/bin/sh
# site/deploy.sh [run] [guide run]: takes the trailer and browser game from a green Party run on GitHub, and the let's play from a Guide run, builds the site and puts it live.
set -e
cd "$(dirname "$0")/.."
RUN=${1:-$(gh run list -w Party -s success -L 1 --json databaseId -q '.[0].databaseId')}
GUIDE=${2:-$(gh run list -w Guide -s success -L 1 --json databaseId -q '.[0].databaseId')}
T=$(mktemp -d)
gh run download "$RUN" -n trailer -D "$T/trailer"
gh run download "$RUN" -n windows-linux-web -D "$T/game"
gh run download "$GUIDE" -n guide -D "$T/guide"
sh site/build.sh "$T/trailer/ringtails-trailer.mp4" "$T/game/web" "$T/guide/guide.mp4"
cd site && env -u CLOUDFLARE_API_TOKEN npx -y wrangler deploy
