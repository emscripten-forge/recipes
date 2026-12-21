from qiskit import QuantumCircuit, transpile
from qiskit.primitives import StatevectorSampler
from qiskit.quantum_info import Statevector
from qiskit.transpiler import CouplingMap


def bell():
    qc = QuantumCircuit(2)
    qc.h(0)
    qc.cx(0, 1)
    return qc


def test_statevector():
    probs = Statevector(bell()).probabilities_dict()
    assert set(probs) == {"00", "11"}
    assert abs(probs["00"] - 0.5) < 1e-9


def test_sampler():
    qc = bell()
    qc.measure_all()
    result = StatevectorSampler(seed=42).run([qc], shots=100).result()
    counts = result[0].data.meas.get_counts()
    assert set(counts) <= {"00", "11"}
    assert sum(counts.values()) == 100


def test_transpile():
    qc = QuantumCircuit(5)
    qc.h(0)
    for i in range(1, 5):
        qc.cx(0, i)
    out = transpile(
        qc,
        coupling_map=CouplingMap.from_line(5),
        basis_gates=["cx", "rz", "sx", "x"],
        optimization_level=3,
        seed_transpiler=1,
    )
    assert set(out.count_ops()) <= {"cx", "rz", "sx", "x"}
