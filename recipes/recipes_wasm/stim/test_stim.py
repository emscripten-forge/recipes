import numpy as np
import stim


def test_uses_polyfill_build():
    import stim._detect_machine_architecture as march

    assert march._UNSTABLE_detect_march() == "polyfill"


def test_bell_pair_measurements_agree():
    circuit = stim.Circuit("""
        H 0
        CNOT 0 1
        M 0 1
    """)
    shots = circuit.compile_sampler(seed=1).sample(shots=1000)
    assert shots.shape == (1000, 2)
    assert np.array_equal(shots[:, 0], shots[:, 1])
    assert 0 < shots[:, 0].sum() < 1000


def test_noiseless_surface_code_has_no_detection_events():
    circuit = stim.Circuit.generated(
        "surface_code:rotated_memory_z", distance=3, rounds=3
    )
    events = circuit.compile_detector_sampler(seed=1).sample(shots=100)
    assert events.shape == (100, circuit.num_detectors)
    assert not events.any()


def test_noisy_repetition_code_detector_error_model():
    circuit = stim.Circuit.generated(
        "repetition_code:memory",
        distance=5,
        rounds=5,
        after_clifford_depolarization=0.01,
    )
    dem = circuit.detector_error_model(decompose_errors=True)
    assert dem.num_detectors == circuit.num_detectors
    assert dem.num_observables == 1
    assert circuit.compile_detector_sampler(seed=1).sample(shots=1000).any()


def test_tableau_simulator():
    sim = stim.TableauSimulator()
    sim.h(0)
    sim.cnot(0, 1)
    assert sim.peek_observable_expectation(stim.PauliString("XX")) == 1
    assert sim.peek_observable_expectation(stim.PauliString("ZZ")) == 1
    assert sim.peek_observable_expectation(stim.PauliString("ZI")) == 0
