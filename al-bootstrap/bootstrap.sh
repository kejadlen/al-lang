#!/usr/bin/env bash
# Runs the bootstrap stages from a seed: a compiled Al compiler checked in as
# al-bootstrap/seed.fnl. It also compiles the other Al programs, such as the
# show program (al-bootstrap/show.fnl), with the seed and checks that their
# checked-in Fennel is current, and runs the example programs in
# al-bootstrap/examples.fnl with the compiler it ends with. The programs'
# source is the `al export` files in al-bootstrap/programs; the README there
# says how to edit them.
# The justfile's bootstrap and reseed recipes run the bootstrap and
# regenerate commands, and the tests in al-bootstrap/tests/bootstrap.fnl and
# al-bootstrap/tests/cli-programs.fnl run the commands on modified copies.
#
# In the first two commands, AL is the `al` binary and DIR an al-bootstrap
# directory: DIR/programs/compiler.al.fnl is the compiler's source and
# DIR/seed.fnl its generated Fennel, and each other program NAME in
# `programs` below (the shared program, the show program, the checker, the
# export program, the outline program, the edit program, the store, and the
# CLI) has its source in DIR/programs/NAME.al.fnl and its generated Fennel
# in DIR/NAME.fnl. AL is bin/al, the Al CLI.
#
# The seed and other programs `require` the shared program, and a compiled
# program loads the shared.fnl next to it: each command runs fennel with
# the program's directory on the path. So check and reseed first copy a
# shared.fnl into OUT, for the compilers they write there: check the one
# next to SEED, and reseed the one next to DEST.
#
#   bootstrap.sh bootstrap AL DIR OUT
#       What `just bootstrap` runs. Empties OUT, imports the programs into
#       a fresh OUT/al.db, and exports them to OUT/compiler.fnl and
#       OUT/NAME-tree.fnl. Then runs check on the compiler with DIR/seed.fnl,
#       check-program on each other program with DIR/seed.fnl and
#       DIR/NAME.fnl, and the compiled checker on every program's tree.
#
#   bootstrap.sh regenerate AL DIR OUT FROM
#       What `just reseed` runs. Exports the programs as bootstrap does,
#       and compiles the shared program with FROM into DIR/shared.fnl.
#       Then runs reseed on the compiler from FROM into DIR/seed.fnl and
#       program on the shared program with the new seed, and repeats from
#       the new seed until DIR/shared.fnl stops changing. Last, it runs
#       program on each other program with the new seed into DIR/NAME.fnl.
#
#   bootstrap.sh check SEED TREE OUT
#       Compiles TREE (the compiler, as `al export` prints it) with SEED to
#       get OUT/stage1.fnl, then stage1 -> stage2.fnl and stage2 ->
#       stage3.fnl. Fails unless stage2 equals stage3 (the fixed point),
#       stage2 equals SEED (the seed is current), and examples passes on
#       stage2.
#
#   bootstrap.sh reseed FROM TREE OUT DEST
#       Compiles TREE with FROM, then with each result in turn, until a
#       compiler compiles TREE to itself. Unless examples fails on that
#       compiler, writes it to DEST with a generated-file header.
#
#   bootstrap.sh examples COMPILER
#       Compiles each program in al-bootstrap/examples.fnl with COMPILER
#       and runs it (run-examples.fnl does both). Fails unless each gives
#       the value or the error that the file expects.
#
#   bootstrap.sh check-program COMPILER TREE OUT GENERATED
#       Compiles TREE, another Al program such as the show program, with
#       COMPILER into OUT. Fails unless OUT equals GENERATED, the program's
#       checked-in Fennel (the generated file is current).
#
#   bootstrap.sh program COMPILER TREE OUT DEST SOURCE
#       Compiles TREE with COMPILER into OUT and writes it to DEST with a
#       generated-file header naming SOURCE, the file the program is
#       written in.
#
# Comparisons ignore the header: the leading lines of a file that start
# with ";;". Headers name sources by their path in the repository, whatever
# DIR is, so regenerating in a copy gives the same files.
#
# When the seed can't compile the compiler
#
# A compiler change that uses something the seed's compiler doesn't handle,
# such as a new node kind, can't be compiled by the old seed: its output
# fails to load. Land such a change in two steps. First teach the compiler
# the new feature without using it in the compiler's own source, and run
# `just reseed`, so the seed learns the feature. Then use it and reseed
# again. To start from a compiler other than the seed, pass it to reseed:
# `just reseed path/to/compiler.fnl`.
#
# The old seed can also compile a change wrong without failing. Then reseed
# takes an extra round, or settles on a wrong compiler. When the compiler
# learned to compile i64::MIN as (- -9223372036854775807 1), its own source
# used that literal, which the old seed compiled to -9223372036854775808, a
# float. The reseed took three rounds instead of two, because only the
# second compiler emitted the new spelling, and it came out right only
# because Lua compares an integer and a float exactly, so the first still
# recognized i64::MIN. Had the change compared the literal's int->string
# instead, stage1 would never recognize it, would compile the compiler
# exactly as the old seed did, and that would be a fixed point that
# compiles i64::MIN to a float. The fixed-point check compares the compiler
# only with itself, so it can't see a mistake that the compiler keeps when
# it compiles itself. So reseed and bootstrap also run the examples in
# al-bootstrap/examples.fnl with the compiler they end with, and fail
# naming each example whose value is wrong. The examples catch only what
# they exercise, so add one for each new compiler feature or edge case.
#
# When the examples fail, either the change is wrong or the old seed
# compiled it wrong. A tests/bootstrap.fnl test makes the second case, and
# the same change reseeded from a correct seed passes. If the change is
# right, land it in two steps as above: first write it without the
# construct that the old seed gets wrong (for i64::MIN, compare with
# (< value -9223372036854775807)), reseed, then use the construct and
# reseed again.
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
driver=$here/driver.fnl
# A seed one compiler change behind needs at most three rounds: the old
# seed compiles the new compiler, the result compiles it again, and that
# result compiles it to itself. The second round already gives the fixed
# point unless the change alters what the compiler emits for its own
# source. Needing more than a few means the output never settles.
max_rounds=5

usage() {
    echo "usage: bootstrap.sh bootstrap AL DIR OUT" >&2
    echo "       bootstrap.sh regenerate AL DIR OUT FROM" >&2
    echo "       bootstrap.sh check SEED TREE OUT" >&2
    echo "       bootstrap.sh reseed FROM TREE OUT DEST" >&2
    echo "       bootstrap.sh check-program COMPILER TREE OUT GENERATED" >&2
    echo "       bootstrap.sh program COMPILER TREE OUT DEST SOURCE" >&2
    echo "       bootstrap.sh examples COMPILER" >&2
    exit 2
}

# body FILE: FILE without its header.
body() {
    awk 'started || !/^;;/ { started = 1; print }' "$1"
}

# same A B: whether A and B are equal, ignoring headers.
same() {
    cmp -s <(body "$1") <(body "$2")
}

# fennel_for PROGRAM ARGS...: runs fennel ARGS... with PROGRAM's directory
# on the path, so a compiled program loads the shared.fnl next to it.
fennel_for() {
    local dir
    dir=$(dirname "$1")
    shift
    fennel --add-fennel-path "$dir/?.fnl" "$@"
}

# use_shared FROM OUT: copies the shared.fnl next to FROM into OUT, for the
# compilers written there, unless FROM has none.
use_shared() {
    local shared
    shared=$(dirname "$1")/shared.fnl
    if [[ -f $shared ]]; then
        cp "$shared" "$2/shared.fnl"
    fi
}

# stage COMPILER TREE OUTPUT: compiles TREE with COMPILER into OUTPUT.
stage() {
    if [[ ! -f $1 ]]; then
        echo "bootstrap: $1 does not exist" >&2
        return 1
    fi
    if ! fennel_for "$1" "$driver" "$1" "$2" >"$3"; then
        echo "bootstrap: $1 failed to compile $2 (Fennel's error is above)." >&2
        echo "If the compiler now uses something $1 can't compile, see" >&2
        echo "\"When the seed can't compile the compiler\" in al-bootstrap/bootstrap.sh." >&2
        return 1
    fi
}

check() {
    local seed=$1 tree=$2 out=$3
    use_shared "$seed" "$out"
    stage "$seed" "$tree" "$out/stage1.fnl" || return 1
    stage "$out/stage1.fnl" "$tree" "$out/stage2.fnl" || return 1
    stage "$out/stage2.fnl" "$tree" "$out/stage3.fnl" || return 1
    if ! same "$out/stage2.fnl" "$out/stage3.fnl"; then
        echo "bootstrap: $out/stage2.fnl and $out/stage3.fnl differ, so the compiler has no fixed point" >&2
        return 1
    fi
    if ! same "$out/stage2.fnl" "$seed"; then
        echo "bootstrap: $seed is stale: the compiler compiles itself to $out/stage2.fnl, not to the seed." >&2
        echo "Run \`just reseed\` to regenerate the seed, and commit it with the compiler change." >&2
        return 1
    fi
    echo "bootstrap: the seed, stage2.fnl, and stage3.fnl are identical ($out)"
    examples "$out/stage2.fnl"
}

# examples COMPILER: runs the examples with COMPILER.
examples() {
    if ! fennel_for "$1" "$here/run-examples.fnl" "$1" "$here/examples.fnl"; then
        echo "bootstrap: $1 compiles the compiler to itself, but it compiles" >&2
        echo "the examples above (al-bootstrap/examples.fnl) wrong. Either the compiler change" >&2
        echo "is wrong, or the compiler it started from compiled the change wrong and the" >&2
        echo "mistake carried over to the fixed point. See \"When the seed can't compile the" >&2
        echo "compiler\" in al-bootstrap/bootstrap.sh." >&2
        return 1
    fi
}

reseed() {
    local from=$1 tree=$2 out=$3 dest=$4
    local current=$from round next
    use_shared "$dest" "$out"
    for ((round = 1; round <= max_rounds; round++)); do
        next=$out/reseed$round.fnl
        stage "$current" "$tree" "$next" || return 1
        if same "$current" "$next"; then
            if ! examples "$next"; then
                echo "reseed: not writing $dest" >&2
                return 1
            fi
            {
                echo ";; Generated by \`just reseed\`. Do not edit."
                echo ";;"
                echo ";; The self-hosted Al compiler (al-bootstrap/programs/compiler.al.fnl)"
                echo ";; compiled to Fennel by itself. \`just bootstrap\` starts from this file and"
                echo ";; fails when it no longer matches what the compiler compiles itself to."
                body "$next"
            } >"$out/seed.fnl"
            cp "$out/seed.fnl" "$dest"
            echo "reseed: wrote $dest (fixed point after $round round(s))"
            return 0
        fi
        current=$next
    done
    echo "reseed: no fixed point after $max_rounds rounds: each compiler compiled the compiler to something new ($out/reseed*.fnl)" >&2
    return 1
}

check_program() {
    local compiler=$1 tree=$2 out=$3 generated=$4
    stage "$compiler" "$tree" "$out" || return 1
    if [[ ! -f $generated ]] || ! same "$out" "$generated"; then
        echo "bootstrap: $generated is stale: compiling its program with $compiler gives $out, which differs." >&2
        echo "Run \`just reseed\` to regenerate it, and commit it with the change." >&2
        return 1
    fi
    echo "bootstrap: $generated is current ($out)"
}

program() {
    local compiler=$1 tree=$2 out=$3 dest=$4 source=$5
    stage "$compiler" "$tree" "$out" || return 1
    {
        echo ";; Generated by \`just reseed\`. Do not edit."
        echo ";;"
        echo ";; The Al program in $source,"
        echo ";; compiled to Fennel by the seed. \`just bootstrap\` fails when it no longer"
        echo ";; matches what the seed compiles the program to."
        body "$out"
    } >"$out.with-header"
    cp "$out.with-header" "$dest"
    echo "reseed: wrote $dest"
}

# The Al programs besides the compiler. Each NAME has its source in
# DIR/programs/NAME.al.fnl and its Fennel, compiled by the seed, in
# DIR/NAME.fnl.
programs=(shared show check export outline edit store cli)

# export_programs AL DIR OUT: empties OUT, imports DIR's programs into a
# fresh OUT/al.db, and exports them to OUT/compiler.fnl and
# OUT/NAME-tree.fnl for each of the other programs, the trees the stages
# compile. Compiling the export of what was imported, not the source file
# itself, checks that the source loads and keeps the stages' input in one
# layout.
export_programs() {
    local al=$1 dir=$2 out=$3 name tree id
    rm -rf "$out"
    mkdir -p "$out"
    for name in compiler "${programs[@]}"; do
        tree=$(tree_of "$out" "$name")
        if ! id=$("$al" --db "$out/al.db" import "$dir/programs/$name.al.fnl"); then
            echo "bootstrap: couldn't import $dir/programs/$name.al.fnl (al's error is above)" >&2
            return 1
        fi
        "$al" --db "$out/al.db" export "$id" >"$tree" || return 1
    done
}

# tree_of OUT NAME: where export_programs writes program NAME's tree.
tree_of() {
    if [[ $2 == compiler ]]; then
        echo "$1/compiler.fnl"
    else
        echo "$1/$2-tree.fnl"
    fi
}

# check_trees CHECKER OUT: runs CHECKER, the compiled checker, on each
# program's tree in OUT, and fails unless it accepts them all.
check_trees() {
    local checker=$1 out=$2 name tree result
    for name in compiler "${programs[@]}"; do
        tree=$(tree_of "$out" "$name")
        if ! result=$(fennel_for "$checker" "$driver" "$checker" "$tree"); then
            echo "bootstrap: $checker failed on $tree (Fennel's error is above)" >&2
            return 1
        fi
        if [[ -n $result ]]; then
            echo "bootstrap: $checker rejects $tree: $result" >&2
            return 1
        fi
    done
    echo "bootstrap: $checker accepts the compiler and the other programs"
}

bootstrap() {
    local al=$1 dir=$2 out=$3 name
    export_programs "$al" "$dir" "$out" || return 1
    check "$dir/seed.fnl" "$out/compiler.fnl" "$out" || return 1
    for name in "${programs[@]}"; do
        check_program "$dir/seed.fnl" "$out/$name-tree.fnl" "$out/$name.fnl" "$dir/$name.fnl" ||
            return 1
    done
    check_trees "$out/check.fnl" "$out"
}

# shared_program COMPILER OUT DIR: compiles the shared program's tree in OUT
# with COMPILER into DIR/shared.fnl.
shared_program() {
    program "$1" "$2/shared-tree.fnl" "$2/shared.fnl" "$3/shared.fnl" \
        "al-bootstrap/programs/shared.al.fnl"
}

regenerate() {
    local al=$1 dir=$2 out=$3 from=$4 name pass
    export_programs "$al" "$dir" "$out" || return 1
    shared_program "$from" "$out" "$dir" || return 1
    for ((pass = 1; ; pass++)); do
        reseed "$from" "$out/compiler.fnl" "$out" "$dir/seed.fnl" || return 1
        cp "$dir/shared.fnl" "$out/shared-before.fnl"
        shared_program "$dir/seed.fnl" "$out" "$dir" || return 1
        if same "$out/shared-before.fnl" "$dir/shared.fnl"; then
            break
        fi
        if ((pass == max_rounds)); then
            echo "regenerate: no fixed point after $max_rounds passes: each seed compiled the shared program to a new $dir/shared.fnl" >&2
            return 1
        fi
        from=$dir/seed.fnl
    done
    for name in "${programs[@]}"; do
        [[ $name == shared ]] && continue
        program "$dir/seed.fnl" "$out/$name-tree.fnl" "$out/$name.fnl" "$dir/$name.fnl" \
            "al-bootstrap/programs/$name.al.fnl" || return 1
    done
}

case "${1-}" in
bootstrap)
    [[ $# -eq 4 ]] || usage
    bootstrap "$2" "$3" "$4"
    ;;
regenerate)
    [[ $# -eq 5 ]] || usage
    regenerate "$2" "$3" "$4" "$5"
    ;;
check)
    [[ $# -eq 4 ]] || usage
    check "$2" "$3" "$4"
    ;;
reseed)
    [[ $# -eq 5 ]] || usage
    reseed "$2" "$3" "$4" "$5"
    ;;
check-program)
    [[ $# -eq 5 ]] || usage
    check_program "$2" "$3" "$4" "$5"
    ;;
program)
    [[ $# -eq 6 ]] || usage
    program "$2" "$3" "$4" "$5" "$6"
    ;;
examples)
    [[ $# -eq 2 ]] || usage
    examples "$2"
    ;;
*) usage ;;
esac
