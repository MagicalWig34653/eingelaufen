#!/bin/bash
# M9.6: fails if a binary inside the given bundle links a network or web framework or imports a network symbol.
# Usage: scripts/check_offline.sh <Eingelaufen.app>   (build it first, Release configuration)
set -eu
bundle="$1"
checked=0
bad=0
while IFS= read -r -d '' file; do
  [[ "$(file -b "$file")" == *Mach-O* ]] || continue
  checked=$((checked + 1))
  found="$( { otool -L "$file" | grep -E '/(Network|CFNetwork|WebKit|SafariServices|CloudKit|MultipeerConnectivity)\.framework/' || true
              nm -u "$file" | grep -E 'URLSession|URLRequest|NSURLConnection|WKWebView|SFSafari|^_nw_|^_CFSocket|^_CFStreamCreatePairWithSocket|^_(socket|connect|getaddrinfo)$' || true; } )"
  if [ -n "$found" ]; then
    bad=$((bad + 1))
    printf 'NETWORK %s\n%s\n' "${file#"$bundle"/}" "$found"
  else
    printf 'ok      %s\n' "${file#"$bundle"/}"
  fi
done < <(find "$bundle" -type f -print0)
echo "$checked binaries checked, $bad with network code"
[ "$checked" -gt 0 ] && [ "$bad" -eq 0 ]
