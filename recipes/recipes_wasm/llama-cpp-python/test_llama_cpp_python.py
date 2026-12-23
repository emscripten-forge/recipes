from importlib.metadata import version

import pytest


def test_llama_cpp_version():
    import llama_cpp

    assert llama_cpp.__version__ == version("llama-cpp-python")


def test_llama_cpp_system_info():
    import llama_cpp

    llama_cpp.llama_backend_init()
    assert "CPU" in llama_cpp.llama_print_system_info().decode()


def test_llama_cpp_missing_model():
    from llama_cpp import Llama

    with pytest.raises(ValueError):
        Llama(model_path="/does/not/exist.gguf", verbose=False)
