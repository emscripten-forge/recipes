"""Run the C++ WebGPU inference test; use --require-gpu to reject a skip."""

import argparse
import asyncio
import functools
import http.server
import os
import sys
import threading

from playwright.async_api import async_playwright


async def run(url, require_gpu):
    flags = ["--enable-unsafe-webgpu"]
    if sys.platform.startswith("linux"):
        flags += ["--enable-features=Vulkan", "--use-angle=vulkan", "--disable-vulkan-surface"]
    async with async_playwright() as p:
        browser = await p.chromium.launch(headless=True, args=flags)
        try:
            page = await browser.new_page()
            page.on("console", lambda message: print(message.text, flush=True))
            page.on("pageerror", lambda error: print(f"Browser error: {error}", flush=True))
            await page.goto(url)
            adapter = await page.evaluate("""async () => {
                if (!navigator.gpu) return null;
                const adapter = await navigator.gpu.requestAdapter({powerPreference: 'high-performance'});
                if (!adapter) return null;
                return {
                    vendor: adapter.info?.vendor,
                    architecture: adapter.info?.architecture,
                    fallback: adapter.info?.isFallbackAdapter ?? adapter.isFallbackAdapter,
                };
            }""")
            if adapter is None or adapter.get("fallback") is not False:
                message = "No hardware WebGPU adapter available"
                if require_gpu:
                    raise RuntimeError(message)
                print(f"SKIP: {message}", flush=True)
                return
            print(f"WebGPU adapter: {adapter}", flush=True)
            if not await page.evaluate("typeof WebAssembly.Suspending === 'function'"):
                raise RuntimeError("WebGPU test requires browser JSPI support")
            await page.goto(f"{url}/webgpu_test.html")
            await page.wait_for_function("globalThis.webgpuTestResult !== undefined", timeout=120000)
            if not await page.evaluate("globalThis.webgpuTestResult"):
                raise RuntimeError("C++ WebGPU inference failed")
        finally:
            await browser.close()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--require-gpu", action="store_true")
    args = parser.parse_args()
    handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=os.getcwd())
    handler.log_message = lambda *args: None
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    try:
        asyncio.run(run(f"http://127.0.0.1:{server.server_port}", args.require_gpu))
    finally:
        server.shutdown()
        server.server_close()


if __name__ == "__main__":
    main()
