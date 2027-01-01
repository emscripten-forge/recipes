"""Run the same matrix multiplication on Wasm CPU and WebGPU."""

import statistics
import struct
import time

import numpy as np

import iree.runtime as rt
from iree.compiler.api import Output, Session, Source
from iree.runtime.webgpu import get_webgpu_device


MODEL = b"""module @matmul_test {
  func.func @matmul(%a: tensor<512x512xf32>, %b: tensor<512x512xf32>)
      -> tensor<512x512xf32> {
    %result = stablehlo.dot %a, %b : (tensor<512x512xf32>, tensor<512x512xf32>)
        -> tensor<512x512xf32>
    return %result : tensor<512x512xf32>
  }
}"""


def compile_matmul(flags):
    with Session() as session:
        session.set_flags(
            "--iree-input-type=stablehlo",
            "--iree-execution-model=async-external",
            "--iree-opt-const-eval=false",
            *flags,
        )
        with session.invocation() as invocation, Source.wrap_buffer(session, MODEL) as source:
            invocation.enable_console_diagnostics()
            assert invocation.parse_source(source)
            assert invocation.execute()
            with Output.open_membuffer() as output:
                invocation.output_vm_bytecode(output)
                return bytes(output.map_memory())


async def main():
    rng = np.random.default_rng(0)
    a = rng.uniform(-1, 1, (512, 512)).astype(np.float32)
    b = rng.uniform(-1, 1, (512, 512)).astype(np.float32)
    expected = a @ b
    times = {}
    for target in ("CPU", "WebGPU"):
        if target == "CPU":
            config = rt.Config("local-sync")
            flags = [
                "--iree-hal-target-device=local",
                "--iree-hal-local-target-device-backends=llvm-cpu",
                f"--iree-llvmcpu-target-triple=wasm{struct.calcsize('P') * 8}-unknown-emscripten",
                "--iree-llvmcpu-target-cpu-features=+simd128",
            ]
        else:
            config = rt.Config(device=await get_webgpu_device())
            flags = ["--iree-hal-target-device=webgpu"]
        binary = compile_matmul(flags)
        context = rt.SystemContext(config=config)
        context.add_vm_module(rt.VmModule.copy_buffer(config.vm_instance, binary))
        with rt.AsyncSession(config.device) as session:
            matmul = session.bind(context.modules.matmul_test.matmul, abi="coarse-fences")
            left = await session.upload(a)
            right = await session.upload(b)
            result = await matmul(left, right)  # Warm up before timing.
            np.testing.assert_allclose(
                await session.download(result), expected, rtol=1e-4, atol=1e-4
            )
            samples = []
            for _ in range(3):
                start = time.perf_counter()
                result = await matmul(left, right)
                samples.append(time.perf_counter() - start)
            times[target] = statistics.median(samples)
            print(f"{target}: {times[target] * 1000:.2f} ms (warmed execution)", flush=True)
    print(f"CPU/WebGPU time ratio: {times['CPU'] / times['WebGPU']:.2f}x", flush=True)
