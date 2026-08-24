#!/bin/sh

TOOL="$1"
OUTPUT="$2"
INPUT="$3"

if test "x$TOOL" = x -o "x$OUTPUT" = x -o "x$INPUT" = x; then
	echo "usage: $0 <tool> <output> <input>"
	exit 1
fi

PREFIX=$(echo ${OUTPUT} | sed -e 's:\.cpp$::')

# clean up after ourselves
trap "rm -f ${PREFIX}.tmp" EXIT TERM HUP INT

TOOL_NAME=$(basename "${TOOL}")

case "${TOOL_NAME}" in
bison*)
	MAJOR_VER=$(${TOOL} --version | grep bison | sed -e "s;.* ;;" -e "s;\..*;;")
	if test "${MAJOR_VER}" -ge "3"; then
		TOOL_OPTS="--warnings=deprecated,other,error=conflicts-sr,error=conflicts-rr"
	fi
	# Fail on the tool's own exit status. The output files are committed
	# in-tree, so testing that they exist passes even when the tool never
	# ran -- and the prepend below then stacks a second guard line onto the
	# committed file, dirtying the checkout on every generate.
	${TOOL} -d "${TOOL_OPTS}" -o "${OUTPUT}" "${INPUT}" || exit 1
	test -f "${PREFIX}.hpp" || exit 1
	test -f "${PREFIX}.cpp" || exit 1
	if test "$(head -n 1 "${PREFIX}.hpp")" != "/* clang-format off */"; then
		echo "/* clang-format off */" | cat - "${PREFIX}.hpp" >"${PREFIX}.tmp"
		cp "${PREFIX}.tmp" "${PREFIX}.hpp"
	fi
	;;
flex*)
	${TOOL} -L -o "${OUTPUT}" "${INPUT}" || exit 1
	test -f "${PREFIX}.cpp" || exit 1
	;;
*)
	echo "Unknown tool: ${TOOL_NAME}"
	exit 1
	;;
esac

if test "$(head -n 1 "${PREFIX}.cpp")" = "/* clang-format off */"; then
	sed 's/[[:space:]]*$//' "${PREFIX}.cpp" >"${PREFIX}.tmp"
else
	echo "/* clang-format off */" | cat - "${PREFIX}.cpp" | sed 's/[[:space:]]*$//' >"${PREFIX}.tmp"
fi
# ensure file ends with exactly one newline
printf '%s\n' "$(cat "${PREFIX}.tmp")" >"${PREFIX}.cpp"
