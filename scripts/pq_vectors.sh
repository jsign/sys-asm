#!/bin/bash
# Copies the test vectors of leanXMSS and of the EIP-8483 proof of possession
# from a checkout of leanxmss-evm-verifier.
#
#     ./scripts/pq_vectors.sh <path to leanxmss-evm-verifier>
#
# test/vectors/leanxmss/ becomes a copy of the vectors/ directory of that
# repository: every file of its SHA256SUMS at the path it has there, and the
# list itself. The README.md of the copy says what the files are. The script
# checks the sums on the copy, and writes the commit of the checkout to
# test/vectors/COMMIT.
set -euo pipefail

if [ $# -ne 1 ]; then
  echo "Usage: $0 <path to leanxmss-evm-verifier>"
  exit 1
fi

vectors=vectors
src=$(cd "$1" && pwd)/$vectors
root=$(cd "$(dirname "$0")/.." && pwd)
dest="$root/test/vectors/leanxmss"

# The list is looked for before the copy is removed, so a path that isn't a
# checkout with vectors leaves the copy as it is.
if [ ! -f "$src/SHA256SUMS" ]; then
  echo "no $vectors/SHA256SUMS in $1"
  exit 1
fi

# The copy is replaced, so a file that was removed there doesn't stay here. A
# file that the list doesn't have isn't copied, and a line of the list with no
# file stops the script.
rm -rf "$dest"
mkdir -p "$dest"
while read -r _ path; do
  mkdir -p "$dest/$(dirname "$path")"
  cp "$src/$path" "$dest/$path"
done < "$src/SHA256SUMS"
cp "$src/SHA256SUMS" "$dest/SHA256SUMS"

(cd "$dest" && shasum -a 256 -c SHA256SUMS > /dev/null)

# Only the vectors are copied, so the commit is theirs unless one of them has
# a change that isn't committed.
commit=$(git -C "$1" rev-parse HEAD)
if [ -n "$(git -C "$1" status --porcelain -- "$vectors")" ]; then
  commit="$commit-dirty"
fi
echo "$commit" > "$root/test/vectors/COMMIT"
echo "copied $(wc -l < "$dest/SHA256SUMS" | tr -d ' ') files of vectors at $commit"
