# synced-folder cases for tests/template-sync/run.sh — sourced, uses its helpers. They run
# template-sync.sh synced-folder in an environment of PATH, a test HOME and the variables a
# case sets, so the OneDrive variables of the machine never take part. Stand-ins for
# uname and osascript keep its iCloud settings out as well. Folders in drive form are
# strings only; nothing below them has to exist.

# Stand-ins in DIR: uname names the system from SY_UNAME_S (Linux unless set). osascript
# notes its last argument, the folder it is asked about, in SY_LOG and answers true for
# the folder SY_CLOUD, else false; SY_OSA=fail answers true but fails, SY_OSA=odd answers
# something else.
sy_fakes() {  # DIR
  printf '%s\n' '#!/bin/sh' 'printf "%s\n" "${SY_UNAME_S:-Linux}"' > "$1/uname"
  cat > "$1/osascript" << 'EOF'
#!/bin/sh
for last in "$@"; do :; done
printf '%s\n' "$last" >> "$SY_LOG"
case ${SY_OSA:-} in
  fail) echo true; echo "osascript: failed" >&2; exit 1 ;;
  odd) echo yes; exit 0 ;;
esac
if [ "$last" = "${SY_CLOUD:-}" ]; then echo true; else echo false; fi
EOF
  chmod +x "$1/uname" "$1/osascript"
}

# sy_run HOME [VAR=value…] -- ARG… — synced-folder with ARG…, HOME and the variables;
# output in $TMP/sy/out, errors in $TMP/sy/err, the folders osascript was asked about in
# $TMP/sy/asked, status as the function's. The loop turns the -- into the command, so the
# variables stay in front of it for env.
sy_run() {
  sr_home=$1
  shift
  sr_count=$#
  while [ "$sr_count" -gt 0 ]; do
    if [ "$1" = -- ]; then
      set -- "$@" "$SH" "$SCRIPT" synced-folder
    else
      set -- "$@" "$1"
    fi
    shift
    sr_count=$((sr_count - 1))
  done
  : > "$TMP/sy/asked"
  env -i PATH="$TMP/sy/bin:$PATH" HOME="$sr_home" SY_LOG="$TMP/sy/asked" "$@" \
    > "$TMP/sy/out" 2> "$TMP/sy/err"
}

# sy_is LINE [VAR=value…] -- ARG… — synced-folder prints LINE (\t for a tab), HOME is
# $TMP/sy/plain.
sy_is() {
  si_want=$(printf '%b' "$1")
  shift
  sy_run "$TMP/sy/plain" "$@" || return 1
  [ "$(cat "$TMP/sy/out")" = "$si_want" ]
}

# sy_status STATUS [VAR=value…] -- ARG… — synced-folder ends with STATUS.
sy_status() {
  ss_want=$1
  shift
  sy_run "$TMP/sy/plain" "$@"
  [ $? -eq "$ss_want" ]
}

# sy_mac LINE [VAR=value…] -- ARG… — as sy_is, on macOS.
sy_mac() {
  sm_want=$1
  shift
  sy_is "$sm_want" SY_UNAME_S=Darwin "$@"
}

# sy_asked [DIR] — the last run asked osascript about DIR only; without DIR about nothing.
sy_asked() {
  [ "$(cat "$TMP/sy/asked")" = "${1:-}" ]
}

run_synced_cases() {
  mkdir -p "$TMP/sy/plain" "$TMP/sy/box/Dropbox" "$TMP/sy/bin" "$TMP/sy/no-osa"
  sy_fakes "$TMP/sy/bin"
  sy_od='C:\Profiles\u\OneDrive'

  # OneDrive by its variables; the three forms of a drive path are the same folder.
  check "synced: a folder in OneDrive" \
    sy_is "synced\tonedrive\t$sy_od" OneDrive="$sy_od" -- 'C:/Profiles/u/OneDrive/Dokumente/p'
  check "synced: backslashes count as slashes" \
    sy_is "synced\tonedrive\t$sy_od" OneDrive="$sy_od" -- 'C:\Profiles\u\OneDrive\p'
  check "synced: the Git Bash form /c/ counts as C:/" \
    sy_is "synced\tonedrive\t$sy_od" OneDrive="$sy_od" -- /c/Profiles/u/OneDrive/p
  check "synced: a drive path in any case" \
    sy_is "synced\tonedrive\t$sy_od" OneDrive="$sy_od" -- c:/profiles/U/onedrive/P
  check "synced: OneDriveConsumer counts" \
    sy_is "synced\tonedrive\t$sy_od" OneDriveConsumer="$sy_od" -- C:/Profiles/u/OneDrive/p
  check "synced: OneDriveCommercial with blanks and a dash" \
    sy_is 'synced\tonedrive\tC:\\Profiles\\u\\OneDrive - Firma' \
    OneDrive="$sy_od" OneDriveCommercial='C:\Profiles\u\OneDrive - Firma' \
    -- 'C:/Profiles/u/OneDrive - Firma/p'
  check "synced: the sync folder itself" \
    sy_is "synced\tonedrive\t$sy_od" OneDrive="$sy_od" -- C:/Profiles/u/OneDrive
  check "synced: the sync folder with / at the end" \
    sy_is "synced\tonedrive\t$sy_od" OneDrive="$sy_od" -- C:/Profiles/u/OneDrive/

  # Outside: the home folder above it, a neighbour with the same start, no variables.
  check "synced: the home folder above OneDrive is local" \
    sy_is local OneDrive="$sy_od" -- C:/Profiles/u/Coding-Projects
  check "synced: a neighbour with the same start is local" \
    sy_is local OneDrive="$sy_od" -- C:/Profiles/u/OneDrive-Backup/p
  check "synced: without the variables nothing is OneDrive" \
    sy_is local -- C:/Profiles/u/OneDrive/p
  check "synced: an empty variable is no sync folder" \
    sy_is local OneDrive= -- /

  # Dropbox: the folder in HOME, only when it exists.
  check "synced: a folder in ~/Dropbox" \
    eval 'sy_run "$TMP/sy/box" -- "$TMP/sy/box/Dropbox/p" &&
      [ "$(cat "$TMP/sy/out")" = "$(printf "synced\tdropbox\t%s" "$TMP/sy/box/Dropbox")" ]'
  check "synced: a neighbour of ~/Dropbox is local" \
    eval 'sy_run "$TMP/sy/box" -- "$TMP/sy/box/Dropbox2/p" &&
      [ "$(cat "$TMP/sy/out")" = local ]'
  check "synced: without ~/Dropbox nothing is Dropbox" \
    sy_is local -- "$TMP/sy/plain/Dropbox/p"

  # macOS: iCloud Drive and CloudStorage by their path, without asking osascript.
  sy_home=$TMP/sy/plain
  sy_lib=$sy_home/Library
  check "synced: macOS, a folder in iCloud Drive" \
    sy_mac "synced\ticloud\t$sy_lib/Mobile Documents" \
    -- "$sy_lib/Mobile Documents/com~apple~CloudDocs/p"
  check "synced: macOS, iCloud Drive needs no osascript" sy_asked
  check "synced: macOS, a folder in CloudStorage" \
    sy_mac "synced\tcloudstorage\t$sy_lib/CloudStorage" -- "$sy_lib/CloudStorage/Drive - x/p"
  check "synced: macOS, CloudStorage needs no osascript" sy_asked
  check "synced: macOS, neighbours of both are local" \
    eval 'sy_mac local -- "$sy_lib/Mobile Documents 2/p" &&
      sy_mac local -- "$sy_lib/CloudStorage2/p"'

  # macOS: Desktop and Documents only when osascript says true for the folder itself; the
  # folders of the cases do not exist, like a new projects folder.
  for sy_name in Desktop Documents; do
    sy_dir=$sy_home/$sy_name
    check "synced: macOS, $sy_name in the cloud, a folder below that does not exist" \
      sy_mac "synced\tdesktop-documents\t$sy_dir" SY_CLOUD="$sy_dir" -- "$sy_dir/new/p"
    check "synced: macOS, osascript is asked about $sy_name itself" sy_asked "$sy_dir"
    check "synced: macOS, $sy_name itself, with / at the end" \
      sy_mac "synced\tdesktop-documents\t$sy_dir" SY_CLOUD="$sy_dir" -- "$sy_dir/"
    check "synced: macOS, $sy_name outside the cloud is local" sy_mac local -- "$sy_dir/p"
    check "synced: macOS, osascript was asked about the local $sy_name" sy_asked "$sy_dir"
    check "synced: macOS, a neighbour of $sy_name is local" \
      sy_mac local SY_CLOUD="$sy_dir" -- "$sy_dir-old/p"
    check "synced: macOS, nothing is asked about a neighbour of $sy_name" sy_asked
  done
  check "synced: macOS, the home folder above is local" \
    sy_mac local SY_CLOUD="$sy_home/Documents" -- "$sy_home/Coding-Projects"

  # Without the answer true Documents counts as local, and no error shows.
  sy_dir=$sy_home/Documents
  check "synced: macOS, a failing osascript means local, whatever it prints" \
    sy_mac local SY_OSA=fail SY_CLOUD="$sy_dir" -- "$sy_dir/p"
  refute "synced: macOS, a failing osascript shows no error" [ -s "$TMP/sy/err" ]
  check "synced: macOS, another answer than true means local" \
    sy_mac local SY_OSA=odd SY_CLOUD="$sy_dir" -- "$sy_dir/p"
  cp "$TMP/sy/bin/uname" "$TMP/sy/no-osa/uname"
  wrap_tool "$(command -v awk)" "$TMP/sy/no-osa/awk"
  wrap_tool "$(command -v "$SH")" "$TMP/sy/no-osa/$SH"
  check "synced: macOS, without osascript Documents is local" \
    sy_mac local PATH="$TMP/sy/no-osa" SY_CLOUD="$sy_dir" -- "$sy_dir/p"
  refute "synced: macOS, a missing osascript shows no error" [ -s "$TMP/sy/err" ]
  check "synced: macOS, without osascript iCloud Drive still counts" \
    sy_mac "synced\ticloud\t$sy_lib/Mobile Documents" PATH="$TMP/sy/no-osa" \
    -- "$sy_lib/Mobile Documents/p"

  # macOS ignores case, the line names the folder as the kit spells it.
  check "synced: macOS, Documents in another case" \
    sy_mac "synced\tdesktop-documents\t$sy_dir" SY_CLOUD="$sy_dir" -- "$sy_home/documents/P"
  check "synced: macOS, CloudStorage in another case" \
    sy_mac "synced\tcloudstorage\t$sy_lib/CloudStorage" -- "$sy_home/library/cloudstorage/p"
  check "synced: elsewhere the case of a path counts" \
    eval 'sy_run "$TMP/sy/box" -- "$TMP/sy/box/dropbox/p" &&
      [ "$(cat "$TMP/sy/out")" = local ]'

  # The folder reaches osascript as one argument, whatever characters it has.
  sy_odd="$TMP/sy/a 'b\" \$(c)"
  check "synced: macOS, quotes, blanks and \$( ) in the home folder stay data" \
    eval 'sy_run "$sy_odd" SY_UNAME_S=Darwin SY_CLOUD="$sy_odd/Documents" \
      -- "$sy_odd/Documents/p" && sy_asked "$sy_odd/Documents" &&
      [ "$(cat "$TMP/sy/out")" = "$(printf "synced\tdesktop-documents\t%s" "$sy_odd/Documents")" ]'

  # Elsewhere none of the folders counts, and osascript is never asked.
  for sy_system in Linux MINGW64_NT-10.0; do
    check "synced: $sy_system, the folders of macOS are local" \
      eval 'sy_is local SY_UNAME_S="$sy_system" -- "$sy_lib/Mobile Documents/p" &&
        sy_is local SY_UNAME_S="$sy_system" -- "$sy_lib/CloudStorage/p" &&
        sy_is local SY_UNAME_S="$sy_system" SY_CLOUD="$sy_dir" -- "$sy_dir/p"'
    check "synced: $sy_system, osascript is not asked" sy_asked
  done

  # --config: the projects folder of the personal config, read and never executed.
  printf '%s\n' 'CODING_KIT_PROJECTS_DIR="C:/Profiles/u/OneDrive/Projects"' > "$TMP/sy/in.env"
  printf '%s\n' 'CODING_KIT_PROJECTS_DIR="C:/Profiles/u/Code"' > "$TMP/sy/out.env"
  printf '%s\n' 'CODING_KIT_GITHUB_LOGIN="octo"' > "$TMP/sy/none.env"
  # The touch would leave a file in $TMP/sy if anything ran the value.
  printf '%s\n' 'CODING_KIT_PROJECTS_DIR="$HOME/Dropbox/p$(touch '"$TMP/sy/pwned"')"' \
    > "$TMP/sy/home.env"
  printf '%s\n' "CODING_KIT_PROJECTS_DIR='~/Dropbox'" > "$TMP/sy/tilde.env"
  check "synced: --config, the projects folder in OneDrive" \
    sy_is "synced\tonedrive\t$sy_od" OneDrive="$sy_od" -- --config "$TMP/sy/in.env"
  check "synced: --config, the projects folder outside" \
    sy_is local OneDrive="$sy_od" -- --config "$TMP/sy/out.env"
  check "synced: --config without the key gives none" \
    sy_is none OneDrive="$sy_od" -- --config "$TMP/sy/none.env"
  check "synced: --config, a missing file gives none" \
    sy_is none -- --config "$TMP/sy/no-such.env"
  check "synced: --config, \$HOME at the start counts as HOME" \
    eval 'sy_run "$TMP/sy/box" -- --config "$TMP/sy/home.env" &&
      [ "$(cat "$TMP/sy/out")" = "$(printf "synced\tdropbox\t%s" "$TMP/sy/box/Dropbox")" ]'
  refute "synced: --config runs nothing from the file" has sy/pwned
  check "synced: --config, ~ at the start counts as HOME" \
    eval 'sy_run "$TMP/sy/box" -- --config "$TMP/sy/tilde.env" &&
      [ "$(cat "$TMP/sy/out")" = "$(printf "synced\tdropbox\t%s" "$TMP/sy/box/Dropbox")" ]'

  printf '%s\n' 'CODING_KIT_PROJECTS_DIR="$HOME/Documents/Projects"' > "$TMP/sy/docs.env"
  check "synced: --config on macOS, the projects folder in Documents in the cloud" \
    sy_mac "synced\tdesktop-documents\t$sy_dir" SY_CLOUD="$sy_dir" \
    -- --config "$TMP/sy/docs.env"
  check "synced: --config on macOS, Documents outside the cloud" \
    sy_mac local -- --config "$TMP/sy/docs.env"

  # Refused: no path, an empty one, a tab, a path next to --config, --config elsewhere.
  check "synced: without a path it ends with 2" sy_status 2 --
  check "synced: an empty path ends with 2" sy_status 2 -- ''
  check "synced: a tab in the path ends with 1" sy_status 1 -- "$(printf 'C:/a\tb')"
  check "synced: --config with a path ends with 2" \
    sy_status 2 -- --config "$TMP/sy/in.env" C:/x
  check "synced: another command takes no --config" \
    eval '$SH "$SCRIPT" default-host --config "$TMP/sy/in.env" x > /dev/null 2>&1; [ $? -eq 2 ]'
}
