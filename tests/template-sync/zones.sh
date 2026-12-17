# Zones cases (section zones of seed files, fragments in the standards slot) for
# tests/template-sync/run.sh — sourced after sync.sh, uses its fixture helpers.

# Field check on a zones line: the line for KIND/BLOCK in $TMP/NAME.tsv exists once and
# has STATE (and STAT, when given).
zone_is() {  # NAME KIND BLOCK STATE [STAT]
  awk -F'\t' -v k="$2" -v n="$3" -v s="$4" -v d="${5:-}" '
    $2 == k && $3 == n { found++; ok = ($4 == s) && (d == "" || $5 == d) }
    END { exit !(found == 1 && ok) }' "$TMP/$1.tsv"
}

no_zone() {  # NAME BLOCK
  ! cut -f3 "$TMP/$1.tsv" | grep -qxF -- "$2"
}

# Every line of $TMP/NAME.tsv has STATE.
all_zones() {  # NAME STATE
  [ -s "$TMP/$1.tsv" ] && ! cut -f4 "$TMP/$1.tsv" | grep -vqxF -- "$2"
}

# OUT holds nothing but the block files below .zones/.
only_block_files() {  # OUT
  [ -z "$(cd "$TMP/$1" && find . -type f ! -path './.zones/*')" ]
}

run_zones_cases() {
  S='<!-- module:coding-standards -->'
  E='<!-- /module:coding-standards -->'
  FMOD="<!-- fragment:mod -->\nM1\n<!-- /fragment:mod -->"
  FLANG="<!-- fragment:lang -->\nL1\n<!-- /fragment:lang -->"
  FEXTRA="<!-- fragment:extra -->\nX1\n<!-- /fragment:extra -->"
  FMINE="<!-- fragment:mine -->\nY\n<!-- /fragment:mine -->"
  FOV_P="<!-- fragment:ov -->\n<!-- override: kept -->\nO0\n<!-- /fragment:ov -->"

  # --- a slot without fragments: only the text of the template gives way (F-073) -----
  FNEW="<!-- fragment:new -->\nN1\n<!-- /fragment:new -->"
  for z_f in EMPTY OWN MIXED REAL; do put "zslot.seeds/$z_f.md" "x\n$S\n$FNEW\n$E\ny\n"; done
  put zslot/EMPTY.md "x\n$S\n\n$E\ny\n"
  put zslot/OWN.md "x\n$S\n_Our own rule, in italics._\n$E\ny\n"
  put zslot/MIXED.md "x\n$S\n_No stack module instantiated._\n\nOur rule_\n$E\ny\n"
  # What the core template has in its slot today.
  put zslot/REAL.md "x\n"
  sed -n '/^<!-- module:coding-standards -->$/,/^<!-- \/module:coding-standards -->$/p' \
    "$TEMPLATE/core/CODING-STANDARDS.md" >> "$TMP/zslot/REAL.md"
  printf 'y\n' >> "$TMP/zslot/REAL.md"
  check "zones: slots without fragments run" ts zones "$TMP/zslot" "$TMP/zslot.seeds" "$TMP/zslot-out"
  check "zones: an empty slot gets the fragment alone" file_is zslot-out/EMPTY.md "x\n$S\n$FNEW\n$E\ny\n"
  check "zones: the placeholder text of the core template gives way" \
    file_is zslot-out/REAL.md "x\n$S\n$FNEW\n$E\ny\n"
  check "zones: text of the project in the slot stays, behind the new fragment" \
    file_is zslot-out/OWN.md "x\n$S\n$FNEW\n\n_Our own rule, in italics._\n$E\ny\n"
  check "zones: so does text behind the placeholder" \
    file_is zslot-out/MIXED.md "x\n$S\n$FNEW\n\n_No stack module instantiated._\n\nOur rule_\n$E\ny\n"

  # --- one project, every state ---------------------------------------------------
  put zp.seeds/DOC.md 'head\n<!-- section:alpha -->\nA1\n<!-- /section:alpha -->\n<!-- section:beta -->\nB1\n<!-- /section:beta -->\n<!-- section:gamma -->\nG1\n<!-- /section:gamma -->\n<!-- section:delta -->\nD1\n<!-- /section:delta -->\n<!-- section:eps -->\nE1\n<!-- /section:eps -->\n'
  put zp/DOC.md 'head\r\n<!-- section:alpha -->\r\nA1\r\n<!-- /section:alpha -->\r\n<!-- section:beta -->\nB0\n<!-- /section:beta -->\n<!-- section:gamma -->\n  <!-- override: ours -->\nG0\n<!-- /section:gamma -->\n<!-- section:eps -->\nE0 <!-- override: not a marker -->\n<!-- /section:eps -->\n<!-- section:extra -->\nX\n<!-- /section:extra -->\nprose about <!-- section:zeta -->\n<!-- section:eta --> in prose\ntail\n'
  put zp.seeds/STD.md "intro\n$S\n$FMOD\n\n$FLANG\n\n<!-- fragment:ov -->\nO2\n<!-- /fragment:ov -->\n\n$FEXTRA\n$E\ntail\n"
  put zp/STD.md "intro\n$S\n<!-- fragment:mod -->\nM0\n<!-- /fragment:mod -->\n\n$FOV_P\n\n$FMINE\nsee <!-- fragment:zfrag -->\n$E\ntail\nproject text\n"
  put zp.seeds/PH.md "x\n$S\n<!-- fragment:pa -->\nA\n<!-- /fragment:pa -->\n\n<!-- fragment:pb -->\nB\n<!-- /fragment:pb -->\n$E\n"
  put zp/PH.md "x\n$S\n_No stack module instantiated — docs-only. When one is added\n(\`/choose-stack\`), its rules come here._\n$E\n"
  put zp.seeds/START.md "$S\n<!-- fragment:first -->\nF\n<!-- /fragment:first -->\n\n<!-- fragment:second -->\nS2\n<!-- /fragment:second -->\n$E\n"
  put zp/START.md "$S\n<!-- fragment:second -->\nS2\n<!-- /fragment:second -->\n$E\n"
  put zp.seeds/NOSLOT.md "$S\n<!-- fragment:ns -->\nN\n<!-- /fragment:ns -->\n$E\n"
  put zp/NOSLOT.md 'written by hand\n'
  put zp.seeds/PLAIN.md '<!-- section:solo -->\nS1\n<!-- /section:solo -->\n'
  put zp/PLAIN.md 'written by hand\n'
  put zp.seeds/GONE.md '<!-- section:gone -->\nG\n<!-- /section:gone -->\n'
  put zp.seeds/BROKEN.md '<!-- section:brk -->\nB\n<!-- /section:brk -->\n'
  put zp/BROKEN.md '<!-- section:brk -->\nB\n'
  put zp.seeds/SKIP.md '<!-- section:sk -->\nnew\n<!-- /section:sk -->\n'
  put zp/SKIP.md '<!-- section:sk -->\nold\n<!-- /section:sk -->\n'
  put zp.seeds/none.md 'no markers\n'
  registry zp '| `SKIP.md` | skip | written by hand | 2026-10-26 |'
  check "zones runs" eval 'ts zones "$TMP/zp" "$TMP/zp.seeds" "$TMP/zo" > "$TMP/z.tsv" 2> "$TMP/z.err"'
  check "zones: same content (CRLF) is identical" zone_is z section alpha identical -
  check "zones: different content differs" zone_is z section beta differs "+1 -1"
  check "zones: override line protects the zone" zone_is z section gamma override -
  check "zones: override text inside a line does not protect" zone_is z section eps differs
  check "zones: missing zone without a base is unconfirmed" zone_is z section delta unconfirmed "+1 -0"
  check "zones: zone only in the project is local" zone_is z section extra local
  check "zones: marker with text before it is prose" no_zone z zeta
  check "zones: marker with text behind it is prose" no_zone z eta
  check "zones: file without zone markers is unmarked" zone_is z section solo unmarked
  check "zones: project without the file and its base: new file" zone_is z section gone new-file "+1 -0"
  check "zones: unclosed zone is broken" zone_is z section brk broken
  check "zones: skip row" zone_is z section sk skipped
  check "zones: fragment differs" zone_is z fragment mod differs "+1 -1"
  check "zones: fragment only in the render is new" zone_is z fragment lang new "+1 -0"
  check "zones: override fragment without base: no count" zone_is z fragment ov override -
  check "zones: fragment only in the project is local" zone_is z fragment mine local
  check "zones: fragment marker with text before it is prose" no_zone z zfrag
  check "zones: file without slot is unmarked" zone_is z fragment ns unmarked
  check "zones: lines in file order" test "$(cut -f3 "$TMP/z.tsv" | tr '\n' ' ')" = \
    "brk alpha beta gamma delta eps extra gone ns pa pb solo sk first second mod lang ov extra mine "
  check "zones: section result replaces the differing zones only" file_is zo/DOC.md \
    'head\n<!-- section:alpha -->\nA1\n<!-- /section:alpha -->\n<!-- section:beta -->\nB1\n<!-- /section:beta -->\n<!-- section:gamma -->\n  <!-- override: ours -->\nG0\n<!-- /section:gamma -->\n<!-- section:eps -->\nE1\n<!-- /section:eps -->\n<!-- section:extra -->\nX\n<!-- /section:extra -->\nprose about <!-- section:zeta -->\n<!-- section:eta --> in prose\ntail\n'
  check "zones: new fragments behind their predecessor, override and local kept" file_is zo/STD.md \
    "intro\n$S\n$FMOD\n\n$FLANG\n\n$FOV_P\n\n$FEXTRA\n\n$FMINE\nsee <!-- fragment:zfrag -->\n$E\ntail\nproject text\n"
  check "zones: new fragments replace the placeholder text" file_is zo/PH.md \
    "x\n$S\n<!-- fragment:pa -->\nA\n<!-- /fragment:pa -->\n\n<!-- fragment:pb -->\nB\n<!-- /fragment:pb -->\n$E\n"
  check "zones: new fragment without predecessor goes to the slot start" file_is zo/START.md \
    "$S\n<!-- fragment:first -->\nF\n<!-- /fragment:first -->\n\n<!-- fragment:second -->\nS2\n<!-- /fragment:second -->\n$E\n"
  check "zones: a new file comes whole from the render" file_is zo/GONE.md \
    '<!-- section:gone -->\nG\n<!-- /section:gone -->\n'
  refute "zones: skipped file not written" test -e "$TMP/zo/SKIP.md"
  refute "zones: file without applied blocks not written" test -e "$TMP/zo/PLAIN.md"
  refute "zones: file without markers not listed" grep -q '^none.md' "$TMP/z.tsv"
  check "zones: block files for the diff" file_is zo/.zones/section/beta.project 'B0\n'
  check "zones: block file of the template" file_is zo/.zones/section/beta.template 'B1\n'
  check "zones: block file of a new fragment" file_is zo/.zones/fragment/lang.template 'L1\n'
  check "zones: block file of a local fragment" file_is zo/.zones/fragment/mine.project 'Y\n'
  check "zones: template block of an unconfirmed zone" file_is zo/.zones/section/delta.template 'D1\n'
  refute "zones: no base file without a base" test -e "$TMP/zo/.zones/fragment/ov.base"
  refute "zones: into a non-empty dir refused" ts zones "$TMP/zp" "$TMP/zp.seeds" "$TMP/zo"

  # --- the base: snapshot stand-in, --base ----------------------------------------
  put zp.snap/STD.md.base "intro\n$S\n<!-- fragment:ov -->\nO1\n<!-- /fragment:ov -->\n$E\n"
  put zp.snap/GONE.md.seed '<!-- section:gone -->\nG\n<!-- /section:gone -->\n'
  check "zones --snapshot runs" \
    eval 'ts zones --snapshot "$TMP/zp.snap" "$TMP/zp" "$TMP/zp.seeds" "$TMP/zs" > "$TMP/zs.tsv"'
  check "zones: override fragment counts the template change since the base" \
    zone_is zs fragment ov override "+1 -1"
  check "zones: base block file" file_is zs/.zones/fragment/ov.base 'O1\n'
  check "zones: a missing file with a seed base was deleted" zone_is zs section gone no-file
  refute "zones: a deleted file is not written again" test -e "$TMP/zs/GONE.md"
  put zp.base/STD.md "intro\n$S\n<!-- fragment:ov -->\nO2\n<!-- /fragment:ov -->\n$E\n"
  check "zones --base runs" eval 'ts zones --base "$TMP/zp.base" "$TMP/zp" "$TMP/zp.seeds" "$TMP/zb" > "$TMP/zb.tsv"'
  check "zones: template unchanged since the base: no count" zone_is zb fragment ov override -

  # --- selection by name ------------------------------------------------------------
  check "zones with names runs" \
    eval 'ts zones "$TMP/zp" "$TMP/zp.seeds" "$TMP/zn" beta lang > "$TMP/zn.tsv"'
  check "zones: only the named zone applied" file_is zn/DOC.md \
    'head\n<!-- section:alpha -->\nA1\n<!-- /section:alpha -->\n<!-- section:beta -->\nB1\n<!-- /section:beta -->\n<!-- section:gamma -->\n  <!-- override: ours -->\nG0\n<!-- /section:gamma -->\n<!-- section:eps -->\nE0 <!-- override: not a marker -->\n<!-- /section:eps -->\n<!-- section:extra -->\nX\n<!-- /section:extra -->\nprose about <!-- section:zeta -->\n<!-- section:eta --> in prose\ntail\n'
  check "zones: only the named fragment inserted" file_is zn/STD.md \
    "intro\n$S\n<!-- fragment:mod -->\nM0\n<!-- /fragment:mod -->\n\n$FLANG\n\n$FOV_P\n\n$FMINE\nsee <!-- fragment:zfrag -->\n$E\ntail\nproject text\n"
  refute "zones: file without a named block not written" test -e "$TMP/zn/PH.md"
  refute "zones: a new file without its name not written" test -e "$TMP/zn/GONE.md"
  check "zones: a named new file is written" \
    eval 'ts zones "$TMP/zp" "$TMP/zp.seeds" "$TMP/zn7" gone > /dev/null'
  check "zones: the named new file comes from the render" file_is zn7/GONE.md \
    '<!-- section:gone -->\nG\n<!-- /section:gone -->\n'
  refute "zones: naming a new file applies nothing else" test -e "$TMP/zn7/DOC.md"
  # A fragment lives in a managed file, which merge creates: no new file here.
  put zf.seeds/FRAG.md "$S\n<!-- fragment:fx -->\nX\n<!-- /fragment:fx -->\n$E\n"
  mkdir -p "$TMP/zf"
  check "zones: project without the managed file runs" \
    eval 'ts zones "$TMP/zf" "$TMP/zf.seeds" "$TMP/zfo" > "$TMP/zf.tsv"'
  check "zones: fragment of a missing file is no-file" zone_is zf fragment fx no-file
  refute "zones: a missing managed file is not written" test -e "$TMP/zfo/FRAG.md"
  check "zones: the report lists every block" zone_is zn section eps differs
  check "zones: an inserted predecessor anchors the next new fragment" \
    eval 'ts zones "$TMP/zp" "$TMP/zp.seeds" "$TMP/zn2" extra > /dev/null'
  check "zones: named fragment behind its present predecessor" file_is zn2/STD.md \
    "intro\n$S\n<!-- fragment:mod -->\nM0\n<!-- /fragment:mod -->\n\n$FOV_P\n\n$FEXTRA\n\n$FMINE\nsee <!-- fragment:zfrag -->\n$E\ntail\nproject text\n"
  refute "zones: names in one argument refused" ts zones "$TMP/zp" "$TMP/zp.seeds" "$TMP/zn3" "beta lang"
  refute "zones: a protected block cannot be applied" ts zones "$TMP/zp" "$TMP/zp.seeds" "$TMP/zn4" gamma
  refute "zones: unknown name refused" ts zones "$TMP/zp" "$TMP/zp.seeds" "$TMP/zn5" nope
  check "zones: a named unconfirmed zone is applied" \
    eval 'ts zones "$TMP/zp" "$TMP/zp.seeds" "$TMP/zn6" delta > /dev/null'
  check "zones: unconfirmed zone behind its predecessor" file_is zn6/DOC.md \
    'head\n<!-- section:alpha -->\nA1\n<!-- /section:alpha -->\n<!-- section:beta -->\nB0\n<!-- /section:beta -->\n<!-- section:gamma -->\n  <!-- override: ours -->\nG0\n<!-- /section:gamma -->\n\n<!-- section:delta -->\nD1\n<!-- /section:delta -->\n<!-- section:eps -->\nE0 <!-- override: not a marker -->\n<!-- /section:eps -->\n<!-- section:extra -->\nX\n<!-- /section:extra -->\nprose about <!-- section:zeta -->\n<!-- section:eta --> in prose\ntail\n'

  # --- seed bases: new, opted-out and removed zones -----------------------------------
  put zq.seeds/DOC.md 'head\n<!-- section:a -->\nA\n<!-- /section:a -->\n\n<!-- section:b -->\nB\n<!-- /section:b -->\n\n<!-- section:c -->\nC\n<!-- /section:c -->\n\n<!-- section:d -->\nD\n<!-- /section:d -->\n\n<!-- section:n2 -->\nN2\n<!-- /section:n2 -->\n\n<!-- section:ov -->\nOV2\n<!-- /section:ov -->\ntail\n'
  put zq/DOC.md 'head\n<!-- section:a -->\nA\n<!-- /section:a -->\nmine\n<!-- section:c -->\nC\n<!-- /section:c -->\n\n<!-- section:old -->\nO\n<!-- /section:old -->\n\n<!-- section:ov -->\n<!-- override: ours -->\nOV0\n<!-- /section:ov -->\n<!-- section:kept -->\n<!-- override: still ours -->\nK\n<!-- /section:kept -->\nend\n'
  put zq/.claude/template-base/DOC.md.seed '<!-- section:a -->\nA\n<!-- /section:a -->\n<!-- section:c -->\nC\n<!-- /section:c -->\n<!-- section:d -->\nD\n<!-- /section:d -->\n<!-- section:old -->\nO\n<!-- /section:old -->\n<!-- section:ov -->\nOV1\n<!-- /section:ov -->\n<!-- section:kept -->\nK0\n<!-- /section:kept -->\n'
  put zq.seeds/FIRST.md '<!-- section:f1 -->\nF1\n<!-- /section:f1 -->\n\n<!-- section:f2 -->\nF2\n<!-- /section:f2 -->\n'
  put zq/FIRST.md 'title\n<!-- section:f2 -->\nF2\n<!-- /section:f2 -->\n'
  put zq/.claude/template-base/FIRST.md.seed '<!-- section:f2 -->\nF2\n<!-- /section:f2 -->\n'
  put zq.seeds/LONE.md '<!-- section:l1 -->\nL1\n<!-- /section:l1 -->\n<!-- section:l2 -->\nL2\n<!-- /section:l2 -->\n'
  put zq/LONE.md 'text\n<!-- section:mine2 -->\nM\n<!-- /section:mine2 -->\n'
  put zq/.claude/template-base/LONE.md.seed 'no zones yet\n'
  check "zones with seed bases runs" \
    eval 'ts zones "$TMP/zq" "$TMP/zq.seeds" "$TMP/zqo" > "$TMP/zq.tsv" 2> "$TMP/zq.err"'
  check "seed base: zone in both stays identical" zone_is zq section a identical -
  check "seed base: zone missing in project and base is new" zone_is zq section b new "+1 -0"
  check "seed base: zone missing in the project only is an opt-out" zone_is zq section d opted-out -
  check "seed base: a renamed zone arrives as new" zone_is zq section n2 new "+1 -0"
  check "seed base: the old name is removed" zone_is zq section old removed "+0 -1"
  check "seed base: removed zone with an override stays local" zone_is zq section kept local -
  check "seed base: override zone counts the template change since the base" \
    zone_is zq section ov override "+1 -1"
  check "seed base: base block file of a zone" file_is zqo/.zones/section/ov.base 'OV1\n'
  check "seed base: project block of a removed zone" file_is zqo/.zones/section/old.project 'O\n'
  check "seed base: new zones behind their predecessors, removed zone gone" file_is zqo/DOC.md \
    'head\n<!-- section:a -->\nA\n<!-- /section:a -->\n\n<!-- section:b -->\nB\n<!-- /section:b -->\nmine\n<!-- section:c -->\nC\n<!-- /section:c -->\n\n<!-- section:n2 -->\nN2\n<!-- /section:n2 -->\n\n<!-- section:ov -->\n<!-- override: ours -->\nOV0\n<!-- /section:ov -->\n<!-- section:kept -->\n<!-- override: still ours -->\nK\n<!-- /section:kept -->\nend\n'
  check "seed base: new zone without predecessor before its successor" file_is zqo/FIRST.md \
    'title\n\n<!-- section:f1 -->\nF1\n<!-- /section:f1 -->\n\n<!-- section:f2 -->\nF2\n<!-- /section:f2 -->\n'
  check "seed base: new zones without neighbours at the end, in render order" file_is zqo/LONE.md \
    'text\n<!-- section:mine2 -->\nM\n<!-- /section:mine2 -->\n\n<!-- section:l1 -->\nL1\n<!-- /section:l1 -->\n\n<!-- section:l2 -->\nL2\n<!-- /section:l2 -->\n'
  check "seed base: opted-out zone taken back by name" \
    eval 'ts zones "$TMP/zq" "$TMP/zq.seeds" "$TMP/zqd" d > "$TMP/zqd.tsv"'
  check "seed base: named opt-out goes behind its predecessor, nothing else applied" file_is zqd/DOC.md \
    'head\n<!-- section:a -->\nA\n<!-- /section:a -->\nmine\n<!-- section:c -->\nC\n<!-- /section:c -->\n\n<!-- section:d -->\nD\n<!-- /section:d -->\n\n<!-- section:old -->\nO\n<!-- /section:old -->\n\n<!-- section:ov -->\n<!-- override: ours -->\nOV0\n<!-- /section:ov -->\n<!-- section:kept -->\n<!-- override: still ours -->\nK\n<!-- /section:kept -->\nend\n'
  check "seed base: a removed zone only by name" \
    eval 'ts zones "$TMP/zq" "$TMP/zq.seeds" "$TMP/zqr" old > /dev/null'
  check "seed base: only the named zone removed" file_is zqr/DOC.md \
    'head\n<!-- section:a -->\nA\n<!-- /section:a -->\nmine\n<!-- section:c -->\nC\n<!-- /section:c -->\n\n<!-- section:ov -->\n<!-- override: ours -->\nOV0\n<!-- /section:ov -->\n<!-- section:kept -->\n<!-- override: still ours -->\nK\n<!-- /section:kept -->\nend\n'
  refute "seed base: a local zone cannot be applied" ts zones "$TMP/zq" "$TMP/zq.seeds" "$TMP/zqk" kept
  check "seed base: --base names files without suffix, seed bases unused" \
    eval 'ts zones --base "$TMP/zp.base" "$TMP/zq" "$TMP/zq.seeds" "$TMP/zqb" > "$TMP/zqb.tsv"'
  check "seed base: without its base the missing zone is unconfirmed" zone_is zqb section d unconfirmed

  # --- text without markers ------------------------------------------------------------
  put zw.seeds/A.md '<!-- section:s1 -->\nS1\n<!-- /section:s1 -->\n<!-- section:s2 -->\nT1\nT2\n<!-- /section:s2 -->\n'
  put zw/A.md '<!-- section:s1 -->\nS1\n<!-- /section:s1 -->\nmine\nT1\nT2\nend\n'
  put zw.seeds/NOM.md '<!-- section:s3 -->\nN3\n<!-- /section:s3 -->\n'
  put zw/NOM.md 'intro\nN3\noutro\n'
  put zw.seeds/OPT.md '<!-- section:s5 -->\nF5\n<!-- /section:s5 -->\n<!-- section:s4 -->\nO4\n<!-- /section:s4 -->\n'
  put zw/OPT.md '<!-- section:s5 -->\nF5\n<!-- /section:s5 -->\nO4\n'
  put zw/.claude/template-base/OPT.md.seed '<!-- section:s5 -->\nF5\n<!-- /section:s5 -->\n<!-- section:s4 -->\nO4\n<!-- /section:s4 -->\n'
  put zw.seeds/ALL.md '<!-- section:s6 -->\nA6\n<!-- /section:s6 -->\n'
  put zw/ALL.md 'x\nA6\n'
  put zw/.claude/template-base/ALL.md.seed '<!-- section:s6 -->\nA6\n<!-- /section:s6 -->\n'
  put zw.seeds/CHG.md '<!-- section:sx -->\nX\n<!-- /section:sx -->\n<!-- section:s7 -->\nC7\nC8\n<!-- /section:s7 -->\n'
  put zw/CHG.md '<!-- section:sx -->\nX\n<!-- /section:sx -->\nC7\nC9\n'
  put zw.seeds/EMP.md '<!-- section:sy -->\nY\n<!-- /section:sy -->\n<!-- section:s8 -->\n\n<!-- /section:s8 -->\n'
  put zw/EMP.md '<!-- section:sy -->\nY\n<!-- /section:sy -->\n\n\n'
  put zw.seeds/TWO.md '<!-- section:sz -->\nZ\n<!-- /section:sz -->\n<!-- section:s9 -->\nSAME\n<!-- /section:s9 -->\n<!-- section:s10 -->\nSAME\n<!-- /section:s10 -->\n'
  put zw/TWO.md '<!-- section:sz -->\nZ\n<!-- /section:sz -->\nSAME\n'
  put zw.seeds/IN.md '<!-- section:s11 -->\nIN\n<!-- /section:s11 -->\n'
  put zw/IN.md '<!-- section:loc -->\nIN\n<!-- /section:loc -->\n'
  put zw.seeds/CH.md '<!-- section:s14 -->\nZ\n<!-- /section:s14 -->\n<!-- section:s12 -->\nW12\n<!-- /section:s12 -->\n<!-- section:s13 -->\nW13\n<!-- /section:s13 -->\n'
  put zw/CH.md '<!-- section:s14 -->\nZ\n<!-- /section:s14 -->\nW12\ntail\n'
  put zw/.claude/template-base/CH.md.seed '<!-- section:s14 -->\nZ\n<!-- /section:s14 -->\n'
  check "zones with unmarked text runs" \
    eval 'ts zones "$TMP/zw" "$TMP/zw.seeds" "$TMP/zwo" > "$TMP/zw.tsv" 2> "$TMP/zw.err"'
  check "bare: zone text without markers, no base" zone_is zw section s2 bare -
  check "bare: file without any marker" zone_is zw section s3 bare -
  check "bare: an opt-out with its text stays opted-out" zone_is zw section s4 opted-out -
  check "bare: all markers gone, the base has the zone: opted-out" zone_is zw section s6 opted-out -
  check "bare: changed text is not bare" zone_is zw section s7 unconfirmed
  check "bare: a zone without text is never searched" zone_is zw section s8 unconfirmed
  check "bare: the first of two zones with the same text takes it" zone_is zw section s9 bare -
  check "bare: text taken once, the second zone is not bare" zone_is zw section s10 unconfirmed
  check "bare: text inside another zone is not taken" zone_is zw section s11 unconfirmed
  check "bare: a zone the base lacks with its text standing" zone_is zw section s12 bare -
  check "bare: template block file" file_is zwo/.zones/section/s2.template 'T1\nT2\n'
  refute "bare: not applied without a name" test -e "$TMP/zwo/A.md"
  check "bare zones applied by name" \
    eval 'ts zones "$TMP/zw" "$TMP/zw.seeds" "$TMP/zwn" s2 s3 s4 s6 s12 s13 > /dev/null'
  check "bare: markers around the text" file_is zwn/A.md \
    '<!-- section:s1 -->\nS1\n<!-- /section:s1 -->\nmine\n<!-- section:s2 -->\nT1\nT2\n<!-- /section:s2 -->\nend\n'
  check "bare: markers around the text of a file without markers" file_is zwn/NOM.md \
    'intro\n<!-- section:s3 -->\nN3\n<!-- /section:s3 -->\noutro\n'
  check "bare: an opt-out taken back gets markers only" file_is zwn/OPT.md \
    '<!-- section:s5 -->\nF5\n<!-- /section:s5 -->\n<!-- section:s4 -->\nO4\n<!-- /section:s4 -->\n'
  check "bare: markers in a file without any" file_is zwn/ALL.md \
    'x\n<!-- section:s6 -->\nA6\n<!-- /section:s6 -->\n'
  check "bare: a new zone goes behind a wrapped predecessor" file_is zwn/CH.md \
    '<!-- section:s14 -->\nZ\n<!-- /section:s14 -->\n<!-- section:s12 -->\nW12\n<!-- /section:s12 -->\n\n<!-- section:s13 -->\nW13\n<!-- /section:s13 -->\ntail\n'

  # --- snapshot --seeds ----------------------------------------------------------------
  mkdir -p "$TMP/zq2" "$TMP/zq.none"
  check "snapshot --seeds runs" \
    eval 'ts snapshot --seeds "$TMP/zq2" "$TMP/zq.seeds" DOC.md > "$TMP/zq2.tsv"'
  check "snapshot --seeds: line" row_is zq2 DOC.md set
  check "snapshot --seeds: base is the rendered seed file" \
    cmp -s "$TMP/zq2/.claude/template-base/DOC.md.seed" "$TMP/zq.seeds/DOC.md"
  refute "snapshot --seeds: no managed base written" test -e "$TMP/zq2/.claude/template-base/DOC.md.base"
  check "status ignores seed bases" eval '[ -z "$(ts status "$TMP/zq")" ]'
  check "merge ignores seed bases" eval '[ -z "$(ts merge "$TMP/zq" "$TMP/zq.none" "$TMP/zqm")" ]'
  put zq2/.claude/template-base/STD.md.base 'managed\n'
  put zq.seeds/STD.md 'managed\n'
  refute "snapshot --seeds: a target with a managed base is refused" \
    ts snapshot --seeds "$TMP/zq2" "$TMP/zq.seeds" STD.md
  refute "snapshot --seeds: nothing written for a refused target" \
    test -e "$TMP/zq2/.claude/template-base/STD.md.seed"
  check "snapshot --seeds: a target no longer rendered loses its seed base" \
    eval 'ts snapshot --seeds "$TMP/zq2" "$TMP/zq.none" DOC.md > "$TMP/zq3.tsv"'
  check "snapshot --seeds: removed line" row_is zq3 DOC.md removed
  refute "snapshot --seeds: seed base gone" test -e "$TMP/zq2/.claude/template-base/DOC.md.seed"
  refute "--seeds is no option of zones" ts zones --seeds "$TMP/zq" "$TMP/zq.seeds" "$TMP/zqx"

  # --- deferred zones: snapshot --defer-zone (F-075a) ---------------------------------
  zd_today=$(date +%Y-%m-%d)
  zd_tab=$(printf '\t')
  zd_base=$TMP/zd/.claude/template-base
  put zd.seeds/DOC.md 'head\n<!-- section:a -->\nA\n<!-- /section:a -->\n<!-- section:b -->\nB\n<!-- /section:b -->\n<!-- section:c -->\nC\n<!-- /section:c -->\n'
  put zd/DOC.md 'head\n<!-- section:a -->\nA\n<!-- /section:a -->\nmine\nC\nend\n'
  put zd.seeds/NOM.md '<!-- section:n1 -->\nN1\n<!-- /section:n1 -->\n'
  put zd/NOM.md 'written by hand\n'
  put zd.seeds/WRAP.md '<!-- section:w1 -->\nW1\n<!-- /section:w1 -->\n'
  put zd/WRAP.md 'intro\nW1\n'
  check "deferred: zones before the deferral runs" \
    eval 'ts zones "$TMP/zd" "$TMP/zd.seeds" "$TMP/zd0" > "$TMP/zd0.tsv"'
  check "deferred: without a base the missing zone is unconfirmed" zone_is zd0 section b unconfirmed
  check "snapshot --defer-zone runs" \
    eval 'ts snapshot --seeds --defer-zone b "later b" --defer-zone c "later c" \
      --defer-zone n1 "later n1" --defer-zone w1 "later w1" \
      "$TMP/zd" "$TMP/zd.seeds" DOC.md NOM.md WRAP.md > "$TMP/zd1.tsv"'
  check "snapshot --defer-zone: line per zone" \
    grep -qxF "DOC.md${zd_tab}deferred-zone${zd_tab}b${zd_tab}$zd_today" "$TMP/zd1.tsv"
  check "snapshot --defer-zone: the base line stays" grep -qxF "DOC.md${zd_tab}set" "$TMP/zd1.tsv"
  check "snapshot --defer-zone: the base stays the render" \
    cmp -s "$zd_base/DOC.md.seed" "$TMP/zd.seeds/DOC.md"
  check "snapshot --defer-zone: an entry per zone, in the order given" \
    file_is zd/.claude/template-base/DOC.md.deferred-zones \
    "## $zd_today — later b\nsection:b\n## $zd_today — later c\nsection:c\n"
  check "snapshot --defer-zone: each target its own zones" \
    file_is zd/.claude/template-base/NOM.md.deferred-zones "## $zd_today — later n1\nsection:n1\n"
  check "zones with deferred zones runs" \
    eval 'ts zones "$TMP/zd" "$TMP/zd.seeds" "$TMP/zd2" > "$TMP/zd2.tsv"'
  check "deferred: a missing zone with an entry is deferred" zone_is zd2 section b deferred "+1 -0"
  check "deferred: before opted-out, its text standing" zone_is zd2 section c deferred
  check "deferred: before opted-out, in a file without markers" zone_is zd2 section n1 deferred
  check "deferred: the zone in the file stays identical" zone_is zd2 section a identical -
  check "deferred: the entry for the skill" file_is zd2/.zones/section/b.deferred \
    "## $zd_today — later b\nsection:b\n"
  check "deferred: nothing applied without a name" only_block_files zd2
  check "deferred zones applied by name" \
    eval 'ts zones "$TMP/zd" "$TMP/zd.seeds" "$TMP/zd3" b c w1 > /dev/null'
  check "deferred: inserted behind its predecessor, its standing text wrapped" file_is zd3/DOC.md \
    'head\n<!-- section:a -->\nA\n<!-- /section:a -->\n\n<!-- section:b -->\nB\n<!-- /section:b -->\nmine\n<!-- section:c -->\nC\n<!-- /section:c -->\nend\n'
  check "deferred: a file without markers gets markers around the standing text" \
    file_is zd3/WRAP.md 'intro\n<!-- section:w1 -->\nW1\n<!-- /section:w1 -->\n'
  refute "deferred: a file without markers and without the text waits for the markers" \
    eval 'ts zones "$TMP/zd" "$TMP/zd.seeds" "$TMP/zd4" n1 2> "$TMP/zd4.err"'
  check "deferred: the refusal asks for the markers" grep -q 'set the markers first' "$TMP/zd4.err"
  put zd.base/DOC.md 'head\n<!-- section:a -->\nA\n<!-- /section:a -->\n<!-- section:b -->\nB\n<!-- /section:b -->\n<!-- section:c -->\nC\n<!-- /section:c -->\n'
  check "deferred: zones --base runs" \
    eval 'ts zones --base "$TMP/zd.base" "$TMP/zd" "$TMP/zd.seeds" "$TMP/zd5" > "$TMP/zd5.tsv"'
  check "deferred: a --base reads no entries" zone_is zd5 section b opted-out

  # Deferred again: the date of the earlier entry stays, the reason is the new one; a
  # zone not deferred again loses its entry.
  sed "s/^## $zd_today/## 2026-01-02/" "$zd_base/DOC.md.deferred-zones" > "$TMP/zd.dz" \
    && mv "$TMP/zd.dz" "$zd_base/DOC.md.deferred-zones"
  check "snapshot: deferred again runs" \
    eval 'ts snapshot --seeds --defer-zone b "new reason" "$TMP/zd" "$TMP/zd.seeds" DOC.md > "$TMP/zd6.tsv"'
  check "snapshot: deferred again keeps the date" \
    grep -qxF "DOC.md${zd_tab}deferred-zone${zd_tab}b${zd_tab}2026-01-02" "$TMP/zd6.tsv"
  check "snapshot: deferred again, the new reason, the other entry gone" \
    file_is zd/.claude/template-base/DOC.md.deferred-zones '## 2026-01-02 — new reason\nsection:b\n'

  # Stale entries: a zone that stands in the file again, one the render no longer has.
  printf '## 2026-01-03 — back\nsection:a\n## 2026-01-04 — dropped\nsection:zz\n## 2026-01-02 — new reason\nsection:b\n' \
    > "$zd_base/DOC.md.deferred-zones"
  check "deferred: zones with stale entries runs" \
    eval 'ts zones "$TMP/zd" "$TMP/zd.seeds" "$TMP/zd7" > "$TMP/zd7.tsv"'
  check "deferred: a zone in the file ignores its entry" zone_is zd7 section a identical -
  check "deferred: an entry the render lacks gives no line" no_zone zd7 zz
  check "deferred: the valid entry still counts" zone_is zd7 section b deferred

  # An entry also wins over new (the base lacks the zone) and unconfirmed (no base).
  put zdn/DOC.md 'head\n<!-- section:a -->\nA\n<!-- /section:a -->\n'
  put zdn/.claude/template-base/DOC.md.seed '<!-- section:a -->\nA\n<!-- /section:a -->\n'
  put zdn/.claude/template-base/DOC.md.deferred-zones '## 2026-01-02 — later\nsection:b\n'
  put zdu/DOC.md 'head\n<!-- section:a -->\nA\n<!-- /section:a -->\n'
  put zdu/.claude/template-base/DOC.md.deferred-zones '## 2026-01-02 — later\nsection:b\n'
  check "deferred: zones on a base without the zone runs" \
    eval 'ts zones "$TMP/zdn" "$TMP/zd.seeds" "$TMP/zdno" > "$TMP/zdn.tsv"'
  check "deferred: before new" zone_is zdn section b deferred
  check "deferred: zones without a seed base runs" \
    eval 'ts zones "$TMP/zdu" "$TMP/zd.seeds" "$TMP/zduo" > "$TMP/zdu.tsv"'
  check "deferred: before unconfirmed" zone_is zdu section b deferred

  # Bases without the zones: without an entry c is bare and n1 unmarked, with one deferred.
  put zdb/DOC.md 'head\n<!-- section:a -->\nA\n<!-- /section:a -->\nmine\nC\nend\n'
  put zdb/.claude/template-base/DOC.md.seed '<!-- section:a -->\nA\n<!-- /section:a -->\n'
  put zdb/NOM.md 'written by hand\n'
  put zdb/.claude/template-base/NOM.md.seed 'no zones yet\n'
  check "deferred: zones on bases without the zones runs" \
    eval 'ts zones "$TMP/zdb" "$TMP/zd.seeds" "$TMP/zdbo" > "$TMP/zdb.tsv"'
  check "deferred: without an entry the standing text is bare" zone_is zdb section c bare
  check "deferred: without an entry the file without markers is unmarked" \
    zone_is zdb section n1 unmarked
  put zdb/.claude/template-base/DOC.md.deferred-zones '## 2026-01-02 — later\nsection:c\n'
  put zdb/.claude/template-base/NOM.md.deferred-zones '## 2026-01-02 — later\nsection:n1\n'
  check "deferred: zones on bases without the zones, with entries, runs" \
    eval 'ts zones "$TMP/zdb" "$TMP/zd.seeds" "$TMP/zdbo2" > "$TMP/zdb2.tsv"'
  check "deferred: before bare" zone_is zdb2 section c deferred
  check "deferred: before unmarked" zone_is zdb2 section n1 deferred

  # Refused before anything is written.
  zd_sum=$(cat "$zd_base"/* | cksum)
  refute "snapshot --defer-zone: a zone the project holds" \
    ts snapshot --seeds --defer-zone a r "$TMP/zd" "$TMP/zd.seeds" DOC.md
  refute "snapshot --defer-zone: a zone no target renders" \
    ts snapshot --seeds --defer-zone zz r "$TMP/zd" "$TMP/zd.seeds" DOC.md
  refute "snapshot --defer-zone: a zone of a target not named" \
    ts snapshot --seeds --defer-zone n1 r "$TMP/zd" "$TMP/zd.seeds" DOC.md
  refute "snapshot --defer-zone: an empty reason" \
    ts snapshot --seeds --defer-zone b '' "$TMP/zd" "$TMP/zd.seeds" DOC.md
  refute "snapshot --defer-zone: a blank reason" \
    ts snapshot --seeds --defer-zone b '  ' "$TMP/zd" "$TMP/zd.seeds" DOC.md
  refute "snapshot --defer-zone: a reason with a tab" \
    ts snapshot --seeds --defer-zone b "$(printf 'a\tb')" "$TMP/zd" "$TMP/zd.seeds" DOC.md
  refute "snapshot --defer-zone: a reason with a line break" \
    ts snapshot --seeds --defer-zone b "$(printf 'a\nb')" "$TMP/zd" "$TMP/zd.seeds" DOC.md
  refute "snapshot --defer-zone: a zone named twice" \
    ts snapshot --seeds --defer-zone b r --defer-zone b s "$TMP/zd" "$TMP/zd.seeds" DOC.md
  refute "snapshot --defer-zone: an invalid name" \
    ts snapshot --seeds --defer-zone B r "$TMP/zd" "$TMP/zd.seeds" DOC.md
  refute "snapshot --defer-zone: a missing reason" \
    ts snapshot --seeds --defer-zone b
  check "snapshot --defer-zone: nothing written when refused" \
    eval '[ "$(cat "$zd_base"/* | cksum)" = "$zd_sum" ]'
  refute "--defer-zone is no option of zones" \
    ts zones --defer-zone b r "$TMP/zd" "$TMP/zd.seeds" "$TMP/zd8"

  # Without the option the entries go, and the zone counts as opted out.
  check "snapshot without --defer-zone runs" \
    eval 'ts snapshot --seeds "$TMP/zd" "$TMP/zd.seeds" DOC.md > /dev/null'
  refute "snapshot without --defer-zone: the entries are gone" \
    test -e "$zd_base/DOC.md.deferred-zones"
  check "deferred: zones after the entries are gone runs" \
    eval 'ts zones "$TMP/zd" "$TMP/zd.seeds" "$TMP/zd9" > "$TMP/zd9.tsv"'
  check "deferred: without its entry the zone is opted out" zone_is zd9 section b opted-out

  # --- placement: the nearest neighbour, headings and --at (F-075b) -------------------
  ZH1='<!-- section:hz1 -->\nH1Z\n<!-- /section:hz1 -->'
  ZH2='<!-- section:hz2 -->\nH2Z\n<!-- /section:hz2 -->'
  ZH3='<!-- section:hz3 -->\nH3Z\n<!-- /section:hz3 -->'
  put zh.seeds/DOC.md "# Title\n$ZH1\n\n## Overview\ntext\n\n## Status\n$ZH2\n$ZH3\n"
  # Lines: 1 title, 3 Overview, 6 Status, 8–10 the zone hz2, 11 mine.
  put zh/DOC.md "# Title\n\n## Overview\nown\n\n## Status\nstate\n$ZH2\nmine\n"
  put zh/.claude/template-base/DOC.md.seed "$ZH2\n"
  check "placement: zones runs" eval 'ts zones "$TMP/zh" "$TMP/zh.seeds" "$TMP/zh1" > "$TMP/zh1.tsv"'
  check "placement: before the heading that follows, behind the zone that precedes" \
    file_is zh1/DOC.md "# Title\n\n$ZH1\n\n## Overview\nown\n\n## Status\nstate\n$ZH2\n\n$ZH3\nmine\n"
  # Several new zones: a heading the file has between two of them keeps them apart. A zone
  # of the project's own gives the file its markers.
  ZMINE='<!-- section:mine -->\nM\n<!-- /section:mine -->'
  put zh2/DOC.md "# Title\n$ZMINE\n\n## Overview\nown\n\n## Status\nstate\n"
  put zh2/.claude/template-base/DOC.md.seed 'x\n'
  check "placement: several new zones run" \
    eval 'ts zones "$TMP/zh2" "$TMP/zh.seeds" "$TMP/zh2o" > /dev/null'
  check "placement: a heading between keeps a zone from following its predecessor" \
    file_is zh2o/DOC.md "# Title\n$ZMINE\n\n$ZH1\n\n## Overview\nown\n\n## Status\nstate\n\n$ZH2\n\n$ZH3\n"
  # Translated headings: the rule finds none and falls back to the next zone.
  put zh3/DOC.md "# Titel\n\n## Überblick\nown\n\n## Stand\n$ZH2\n"
  put zh3/.claude/template-base/DOC.md.seed "$ZH2\n"
  check "placement: translated headings run" \
    eval 'ts zones "$TMP/zh3" "$TMP/zh.seeds" "$TMP/zh3o" > /dev/null'
  check "placement: without a heading of the render before the next zone" \
    file_is zh3o/DOC.md "# Titel\n\n## Überblick\nown\n\n## Stand\n\n$ZH1\n\n$ZH2\n\n$ZH3\n"
  # A heading inside a zone or in fenced code is no anchor.
  put zh4/DOC.md "# T\n<!-- section:loc -->\n## Overview\n<!-- /section:loc -->\n\`\`\`\n## Status\n\`\`\`\n$ZH3\n"
  put zh4/.claude/template-base/DOC.md.seed "$ZH3\n"
  check "placement: headings in a zone and in code run" \
    eval 'ts zones "$TMP/zh4" "$TMP/zh.seeds" "$TMP/zh4o" > /dev/null'
  check "placement: headings in a zone or in fenced code do not count" \
    file_is zh4o/DOC.md "# T\n<!-- section:loc -->\n## Overview\n<!-- /section:loc -->\n\`\`\`\n## Status\n\`\`\`\n\n$ZH1\n\n$ZH2\n\n$ZH3\n"

  # --at: a new zone, two zones before the same line (in render order), a zone that moves.
  check "--at: two zones before one line run" \
    eval 'ts zones --at hz3 11 --at hz1 11 "$TMP/zh" "$TMP/zh.seeds" "$TMP/zh7" > /dev/null'
  check "--at: zones before the line given, in render order" \
    file_is zh7/DOC.md "# Title\n\n## Overview\nown\n\n## Status\nstate\n$ZH2\n\n$ZH1\n\n$ZH3\n\nmine\n"
  check "--at: a moving zone runs" \
    eval 'ts zones --at hz2 3 "$TMP/zh" "$TMP/zh.seeds" "$TMP/zh8" hz1 > "$TMP/zh8.tsv"'
  check "--at: the zone moves, nothing else changes but the named zone" \
    file_is zh8/DOC.md "# Title\n\n$ZH1\n\n$ZH2\n\n## Overview\nown\n\n## Status\nstate\nmine\n"
  cp -R "$TMP/zh" "$TMP/zh9"
  put zh9/DOC.md "# Title\n\n## Overview\nown\n\n## Status\nstate\n<!-- section:hz2 -->\nOLD\n<!-- /section:hz2 -->\nmine\n"
  check "--at: a differing zone that moves runs" \
    eval 'ts zones --at hz2 12 "$TMP/zh9" "$TMP/zh.seeds" "$TMP/zh9o" > /dev/null'
  check "--at: it moves with the template content, its successor follows it" \
    file_is zh9o/DOC.md "# Title\n\n$ZH1\n\n## Overview\nown\n\n## Status\nstate\nmine\n\n$ZH2\n\n$ZH3\n"
  put zh10/DOC.md '# Title\n\n## Overview\n<!-- section:own -->\nOWN\n<!-- /section:own -->\n'
  cp "$TMP/zh.seeds/DOC.md" "$TMP/zh10.base"
  mkdir -p "$TMP/zh10/.claude/template-base" && mv "$TMP/zh10.base" "$TMP/zh10/.claude/template-base/DOC.md.seed"
  check "--at: a zone of the project's own runs" \
    eval 'ts zones --at own 1 "$TMP/zh10" "$TMP/zh.seeds" "$TMP/zh10o" > /dev/null'
  check "--at: a zone of the project's own moves" \
    file_is zh10o/DOC.md '<!-- section:own -->\nOWN\n<!-- /section:own -->\n\n# Title\n\n## Overview\n'
  put zh11/DOC.md '# Title\nH1Z\n\n## Overview\n'
  put zh11/.claude/template-base/DOC.md.seed 'x\n'
  check "--at: a bare zone runs" \
    eval 'ts zones --at hz1 1 "$TMP/zh11" "$TMP/zh.seeds" "$TMP/zh11o" hz1 > /dev/null'
  check "--at: a bare zone moves with its text" \
    file_is zh11o/DOC.md "$ZH1\n\n# Title\n\n## Overview\n"

  # Refused, and nothing written.
  zh_refused() {  # DESCRIPTION OUT ARGS… — zones refuses and OUT does not exist
    zr_desc=$1 zr_out=$2
    shift 2
    refute "$zr_desc" ts zones "$@" "$TMP/zh" "$TMP/zh.seeds" "$TMP/$zr_out"
    refute "$zr_desc: nothing written" test -e "$TMP/$zr_out"
  }
  zh_refused "--at: a line inside a zone" zhr1 --at hz1 9
  zh_refused "--at: a line behind the end" zhr2 --at hz1 13
  zh_refused "--at: line 0" zhr3 --at hz1 0
  zh_refused "--at: a zone placed twice" zhr4 --at hz1 3 --at hz1 4
  zh_refused "--at: a name without a zone" zhr5 --at nope 3
  zh_refused "--at: a missing zone this run does not apply" zhr6 --at hz1 3 hz3
  zh_refused "zones: an unknown name" zhr7 nope
  refute "--at: the reasons are told apart" \
    eval 'ts zones --at nope 3 "$TMP/zh" "$TMP/zh.seeds" "$TMP/zhr8" 2>&1 | grep -q "name it"'
  check "--at: an unapplied zone is to be named" \
    eval 'ts zones --at hz1 3 "$TMP/zh" "$TMP/zh.seeds" "$TMP/zhr9" hz3 2>&1 | grep -q "name it, too"'
  cp -R "$TMP/zh" "$TMP/zh12"
  printf '<!-- module:coding-standards -->\nslot text\n<!-- /module:coding-standards -->\n' >> "$TMP/zh12/DOC.md"
  refute "--at: a line inside the slot" \
    ts zones --at hz1 13 "$TMP/zh12" "$TMP/zh.seeds" "$TMP/zhr10"
  check "--at: before the slot is fine" \
    eval 'ts zones --at hz1 12 "$TMP/zh12" "$TMP/zh.seeds" "$TMP/zhr11" > /dev/null'
  cp -R "$TMP/zh" "$TMP/zh13"
  printf '<!-- section:brk -->\n' >> "$TMP/zh13/DOC.md"
  refute "--at: a file with broken markers" \
    ts zones --at hz1 3 "$TMP/zh13" "$TMP/zh.seeds" "$TMP/zhr12"
  refute "--at: a fragment" ts zones --at mod 1 "$TMP/zp" "$TMP/zp.seeds" "$TMP/zhr13"
  refute "--at: a file the project lacks" ts zones --at gone 1 "$TMP/zp" "$TMP/zp.seeds" "$TMP/zhr14"
  refute "--at is no option of snapshot" ts snapshot --seeds --at hz1 3 "$TMP/zh" "$TMP/zh.seeds" DOC.md
  refute "--at: a zone this run removes" ts zones --at old 1 "$TMP/zq" "$TMP/zq.seeds" "$TMP/zhr15"
  refute "--at: a zone this run removes, nothing written" test -e "$TMP/zhr15"
  refute "--at: a file with a skip row" ts zones --at sk 1 "$TMP/zp" "$TMP/zp.seeds" "$TMP/zhr16"
  refute "--at: a line inside text that gets its markers in place" \
    ts zones --at s1 6 "$TMP/zw" "$TMP/zw.seeds" "$TMP/zhr17" s2
  check "--at: before text that gets its markers in place is fine" \
    eval 'ts zones --at s1 5 "$TMP/zw" "$TMP/zw.seeds" "$TMP/zhr18" s2 > /dev/null'
  check "--at: a zone before wrapped text keeps the markers apart" file_is zhr18/A.md \
    'mine\n\n<!-- section:s1 -->\nS1\n<!-- /section:s1 -->\n\n<!-- section:s2 -->\nT1\nT2\n<!-- /section:s2 -->\nend\n'
  # A zone placed before the slot whose placeholder gives way to new fragments.
  put zhs.seeds/X.md "<!-- section:sa -->\nSA\n<!-- /section:sa -->\n$S\n<!-- fragment:fa -->\nFA\n<!-- /fragment:fa -->\n$E\n"
  put zhs/X.md "<!-- section:own2 -->\nO\n<!-- /section:own2 -->\ntext\n$S\n_No stack module instantiated._\n$E\n"
  check "--at: before a slot whose placeholder gives way runs" \
    eval 'ts zones --at own2 5 "$TMP/zhs" "$TMP/zhs.seeds" "$TMP/zhso" > /dev/null'
  check "--at: the zone stands before the slot, the fragment replaces the placeholder" \
    file_is zhso/X.md "text\n\n<!-- section:own2 -->\nO\n<!-- /section:own2 -->\n\n$S\n<!-- fragment:fa -->\nFA\n<!-- /fragment:fa -->\n$E\n"
  # The zone a new one would go before moves: the new one goes along.
  check "--at: a moving successor runs" \
    eval 'ts zones --at hz2 1 "$TMP/zh3" "$TMP/zh.seeds" "$TMP/zh3m" > /dev/null'
  check "--at: new zones follow the zones they anchor on" \
    file_is zh3m/DOC.md "$ZH1\n\n$ZH2\n\n$ZH3\n\n# Titel\n\n## Überblick\nown\n\n## Stand\n"

  # --- broken markers in the render ---------------------------------------------------
  put zx.seeds/A.md '<!-- section:a -->\nx\n'
  mkdir -p "$TMP/zx"
  refute "zones: broken render refused" ts zones "$TMP/zx" "$TMP/zx.seeds" "$TMP/zxo"
  refute "zones: missing seeds dir refused" ts zones "$TMP/zx" "$TMP/nope.seeds" "$TMP/zxo2"

  # --- real renders: a fresh project has nothing to sync -------------------------------
  render zr docs-only private --seeds
  render zr.seeds docs-only private --seeds
  check "zones on a fresh docs-only render" eval 'ts zones "$TMP/zr" "$TMP/zr.seeds" "$TMP/zro" > "$TMP/zr1.tsv"'
  check "fresh docs-only: every zone identical" all_zones zr1 identical
  check "fresh docs-only: registry head listed" zone_is zr1 section overrides-head identical
  check "fresh docs-only: no graphiti zone without graphiti" no_zone zr1 claude-graphiti
  check "fresh docs-only: nothing written" only_block_files zro

  # The split of claude-conventions (F-075c): a project synced with the single zone of
  # before — the zones of today joined, as the template had them.
  zs_old() {  # FROM TO
    awk '
      /^<!-- \/section:claude-conventions -->$/ { next }
      /^<!-- \/?section:claude-(git|license|toolchain) -->$/ { next }
      /^<!-- section:claude-privacy -->$/ { next }
      /^<!-- \/section:claude-privacy -->$/ { print "<!-- /section:claude-conventions -->"; next }
      { print }' "$1" > "$2"
  }
  # no_blank FILE — FILE without its empty lines, for comparing text.
  no_blank() { grep -v '^$' "$1"; }
  mkdir -p "$TMP/zsp/.claude/template-base"
  zs_old "$TMP/zr.seeds/CLAUDE.md" "$TMP/zsp/CLAUDE.md"
  cp "$TMP/zsp/CLAUDE.md" "$TMP/zsp/.claude/template-base/CLAUDE.md.seed"
  check "split: zones on the single conventions zone runs" \
    eval 'ts zones "$TMP/zsp" "$TMP/zr.seeds" "$TMP/zspo" > "$TMP/zsp.tsv"'
  check "split: the conventions zone differs" zone_is zsp section claude-conventions differs
  for zs_z in claude-git claude-license claude-toolchain claude-privacy; do
    check "split: $zs_z is new" zone_is zsp section "$zs_z" new
  done
  check "split: all taken, the same text as a fresh project" eval \
    '[ "$(no_blank "$TMP/zspo/CLAUDE.md")" = "$(no_blank "$TMP/zr.seeds/CLAUDE.md")" ]'
  # An override line keeps the single zone; the new zones would repeat its lines.
  mkdir -p "$TMP/zso/.claude/template-base"
  awk '{ print } $0 == "<!-- section:claude-conventions -->" { print "<!-- override: own -->" }' \
    "$TMP/zsp/CLAUDE.md" > "$TMP/zso/CLAUDE.md"
  cp "$TMP/zsp/CLAUDE.md" "$TMP/zso/.claude/template-base/CLAUDE.md.seed"
  check "split: an overridden conventions zone runs" \
    eval 'ts zones "$TMP/zso" "$TMP/zr.seeds" "$TMP/zsoo" > "$TMP/zso.tsv"'
  check "split: the overridden zone stays protected" zone_is zso section claude-conventions override
  for zs_z in claude-git claude-license claude-toolchain claude-privacy; do
    check "split, overridden: $zs_z still comes" zone_is zso section "$zs_z" new
  done
  # Opted out of the single zone: the new zones go behind claude-startup.
  mkdir -p "$TMP/zsx/.claude/template-base"
  awk '$0 == "<!-- section:claude-conventions -->" { skip = 1 } !skip { print }
    $0 == "<!-- /section:claude-conventions -->" { skip = 0 }' "$TMP/zsp/CLAUDE.md" > "$TMP/zsx/CLAUDE.md"
  cp "$TMP/zsp/CLAUDE.md" "$TMP/zsx/.claude/template-base/CLAUDE.md.seed"
  check "split: an opted-out conventions zone runs" \
    eval 'ts zones "$TMP/zsx" "$TMP/zr.seeds" "$TMP/zsxo" > "$TMP/zsx.tsv"'
  check "split: the single zone stays opted out" zone_is zsx section claude-conventions opted-out
  check "split: the new zones behind claude-startup, in render order" eval 'awk "
    /^<!-- \/section:claude-startup -->\$/ { s = NR }
    /^<!-- section:claude-git -->\$/ { g = NR }
    /^<!-- section:claude-license -->\$/ { l = NR }
    /^<!-- section:claude-toolchain -->\$/ { t = NR }
    /^<!-- section:claude-privacy -->\$/ { p = NR }
    /^<!-- section:claude-workflow -->\$/ { w = NR }
    END { exit !(s && s < g && g < l && l < t && t < p && p < w) }" "$TMP/zsxo/CLAUDE.md"'
  render zg docs-only private --seeds OPTIONAL=graphiti
  render zg.seeds docs-only private --seeds OPTIONAL=graphiti
  check "zones with graphiti" eval 'ts zones "$TMP/zg" "$TMP/zg.seeds" "$TMP/zgo" > "$TMP/zg1.tsv"'
  check "graphiti zone identical" zone_is zg1 section claude-graphiti identical
  # Graphiti switched on later: the seed base of the old answers lacks its zone.
  cp -R "$TMP/zr" "$TMP/zgp"
  check "seed base of a project without graphiti" \
    eval 'ts snapshot --seeds "$TMP/zgp" "$TMP/zr.seeds" CLAUDE.md > /dev/null'
  check "zones after switching graphiti on" \
    eval 'ts zones "$TMP/zgp" "$TMP/zg.seeds" "$TMP/zgn" > "$TMP/zgn.tsv"'
  check "graphiti switched on: its zone is new" zone_is zgn section claude-graphiti new
  check "graphiti switched on: other zones identical" zone_is zgn section claude-startup identical -
  cp "$TMP/zgn/CLAUDE.md" "$TMP/zgp/CLAUDE.md"
  check "zones after inserting the graphiti zone" \
    eval 'ts zones "$TMP/zgp" "$TMP/zg.seeds" "$TMP/zgn2" > "$TMP/zgn2.tsv"'
  check "graphiti inserted: its zone is identical" zone_is zgn2 section claude-graphiti identical -
  # Graphiti and the startup zone both missing, as in a migration: each lands where the
  # template has it — graphiti under the title, startup at the end of its section.
  mkdir -p "$TMP/zgm"
  awk '/^<!-- section:(claude-graphiti|claude-startup) -->$/ { skip = 1 } !skip { print }
    /^<!-- \/section:(claude-graphiti|claude-startup) -->$/ { skip = 0 }' \
    "$TMP/zg/CLAUDE.md" > "$TMP/zgm/CLAUDE.md"
  check "two missing zones of a real render run" \
    eval 'ts zones "$TMP/zgm" "$TMP/zg.seeds" "$TMP/zgmo" claude-graphiti claude-startup > /dev/null'
  check "real render: graphiti under the title, startup at the end of its section" eval 'awk "
    /^# / && !t { t = NR }
    /^<!-- section:claude-graphiti -->\$/ { g = NR }
    /^## Overview\$/ { o = NR }
    /^## Status & where to start\$/ { s = NR }
    /^<!-- section:claude-startup -->\$/ { u = NR }
    /^<!-- section:claude-conventions -->\$/ { c = NR }
    END { exit !(t && t < g && g < o && s < u && u < c) }" "$TMP/zgmo/CLAUDE.md"'
  # The head zone of features/INDEX.md opted out by deleting its markers, without a seed
  # base, next to a zone of the project's own: its text stands, so it is bare.
  mkdir -p "$TMP/zph/features"
  awk '$0 != "<!-- section:index-head -->" && $0 != "<!-- /section:index-head -->"' \
    "$TMP/zr/features/INDEX.md" > "$TMP/zph/features/INDEX.md"
  printf '\n<!-- section:index-notes -->\nOwn.\n<!-- /section:index-notes -->\n' >> "$TMP/zph/features/INDEX.md"
  { cat "$TMP/zr/features/INDEX.md"; printf '\n<!-- section:index-notes -->\nOwn.\n<!-- /section:index-notes -->\n'; } \
    > "$TMP/zph.expected"
  check "zones on a head zone without markers" \
    eval 'ts zones "$TMP/zph" "$TMP/zr.seeds" "$TMP/zpho" index-head > "$TMP/zph.tsv"'
  check "head zone without markers is bare" zone_is zph section index-head bare -
  check "head zone by name: its markers back around the text, nothing else" \
    cmp -s "$TMP/zpho/features/INDEX.md" "$TMP/zph.expected"
  check "graphiti inserted: before the startup zone" eval 'awk "
    /^<!-- section:claude-graphiti -->\$/ { g = NR }
    /^<!-- section:claude-startup -->\$/ { s = NR }
    END { exit !(g && g < s) }" "$TMP/zgp/CLAUDE.md"'
  render zt ts-node private --seeds
  render zt.seeds ts-node private --seeds
  check "zones on a fresh ts-node render" eval 'ts zones "$TMP/zt" "$TMP/zt.seeds" "$TMP/zto" > "$TMP/zt1.tsv"'
  check "fresh ts-node: every block identical" all_zones zt1 identical
  check "fresh ts-node: module fragment listed" zone_is zt1 fragment ts-node identical
  check "fresh ts-node: language fragment listed" zone_is zt1 fragment typescript-lang identical

  # A registry head that mentions the override comment inside a line is not protected.
  awk '/<!-- \/section:overrides-head -->/ { print "Inside a zone, `<!-- override: reason -->` protects it." } { print }' \
    "$TMP/zr/.claude/convention-overrides.md" > "$TMP/zr-head" \
    && mv "$TMP/zr-head" "$TMP/zr/.claude/convention-overrides.md"
  check "zones after editing the registry head" \
    eval 'ts zones "$TMP/zr" "$TMP/zr.seeds" "$TMP/zro2" > "$TMP/zr2.tsv"'
  check "old registry head: differs, not override" zone_is zr2 section overrides-head differs "+0 -1"
  check "old registry head: result is the rendered file" \
    cmp -s "$TMP/zro2/.claude/convention-overrides.md" "$TMP/zr.seeds/.claude/convention-overrides.md"
}
