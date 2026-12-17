class_name Perf
extends RefCounted

# DES-01, DES-02, DES-03: metas de desempenho e cálculo de percentil.
const FRAME_P99_MS := 18
const TICK_AVG_MS := 2
const LONG_RUN_MAX_SECONDS := 120


static func percentile(samples: PackedFloat64Array, fraction: float) -> float:
	if samples.is_empty():
		return 0.0
	# Ordena uma cópia para não alterar o vetor recebido.
	var ordered := samples.duplicate()
	ordered.sort()
	var rank := clampi(ceili(fraction * float(ordered.size())), 1, ordered.size())
	return ordered[rank - 1]
