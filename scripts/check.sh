#!/usr/bin/env bash
# Formatação + lint + testes. Imprime só falhas e um resumo (economiza tokens).
# Uso: bash scripts/check.sh [filtro-de-arquivo-de-teste]
cd "$(dirname "$0")/.." || exit 1
fail=0
if ! out=$(stylua --check src tests 2>&1); then
	echo "[stylua] arquivos fora do padrão — rode: stylua src tests"
	echo "$out" | grep -E '^Diff in' | head -10
	fail=1
fi
if ! out=$(selene src 2>&1); then
	echo "[selene]"
	echo "$out" | grep -E '^(error|warning)' -A3 | head -40
	fail=1
fi
# Chamada encadeada acidental: "f()\n(x)" vira f()(x) em Luau (já derrubou 3 serviços).
if out=$(grep -rnE '\)\((ReplicatedStorage|remotes|game|workspace|Players|script)' src); then
	echo "[encadeamento] linha começando com '(' grudou na chamada anterior; use 'local x = ...':"
	echo "$out" | head -5
	fail=1
fi
out=$(lune run tests/run "$@" 2>&1)
rc=$?
echo "$out" | tail -40
[ $rc -ne 0 ] && fail=1
[ $fail -eq 0 ] && echo "CHECK OK"
exit $fail
