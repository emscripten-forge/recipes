// CPython on the browser main thread with WebGPU: no pyjs, no kernel.
// WebGPU is emdawnwebgpu, linked in here and resolved by cffi through dlopen(NULL).
// The page puts the packages (/site.zip) and /main.py into the filesystem; main() unpacks the
// packages. The page then calls run_main(), which runs /main.py; it can be called again, the interpreter and its imports are kept.
#include <Python.h>
#include <emscripten.h>
#include <webgpu/webgpu.h>
#include <cstdlib>

// _webgpu_yield.sleep([seconds]): suspends the wasm stack (JSPI) so that WebGPU callbacks
// run and the canvas is presented. Called with a duration (time.sleep, a frame of an
// animation) it raises KeyboardInterrupt if the page asked to stop; internal waits, which
// pass none, are never interrupted.
static PyObject* yield_sleep(PyObject*, PyObject* args)
{
    double seconds = 0.001;
    if (!PyArg_ParseTuple(args, "|d", &seconds))
        return nullptr;
    emscripten_sleep(static_cast<unsigned int>(seconds * 1000));
    if (PyTuple_GET_SIZE(args) && EM_ASM_INT({ const stop = Module.stopRequested; Module.stopRequested = false; return stop ? 1 : 0; }))
    {
        PyErr_SetNone(PyExc_KeyboardInterrupt);
        return nullptr;
    }
    Py_RETURN_NONE;
}

static PyMethodDef yield_methods[] = {
    { "sleep", yield_sleep, METH_VARARGS, "Return control to the browser." },
    { nullptr, nullptr, 0, nullptr }
};

static PyModuleDef yield_module = { PyModuleDef_HEAD_INIT, "_webgpu_yield", nullptr, -1, yield_methods };

static PyObject* init_yield()
{
    return PyModule_Create(&yield_module);
}

// wgpu-native extensions that wgpu-py calls at import time and Dawn does not have.
extern "C"
{
    EMSCRIPTEN_KEEPALIVE uint32_t wgpuGetVersion()
    {
        return 0x1d000101;  // what wgpu-py 0.33 expects: 29.0.1.1
    }
    EMSCRIPTEN_KEEPALIVE void wgpuSetLogCallback(void (*)(int, WGPUStringView, void*), void*)
    {
    }
    EMSCRIPTEN_KEEPALIVE void wgpuSetLogLevel(int)
    {
    }
}

// Returns 0 on success; the traceback of a failure goes to stderr.
extern "C" EMSCRIPTEN_KEEPALIVE int run_main()
{
    EM_ASM({ Module.stopRequested = false; });
    return PyRun_SimpleString(
        "try:\n"
        "    runpy.run_path('/main.py', run_name='__main__')\n"
        "finally:\n"
        "    sys.stdout.flush()\n");
}

int main()
{
    setenv("FONTCONFIG_FILE", "/etc/fonts/fonts.conf", 0);  // written by python-webgpu-site
    PyImport_AppendInittab("_webgpu_yield", init_yield);
    Py_Initialize();
    return PyRun_SimpleString(
        "import asyncio, os, runpy, site, sys, time, zipfile, _webgpu_yield\n"
        "with zipfile.ZipFile('/site.zip') as archive:\n"
        "    archive.extractall('/')\n"
        "os.remove('/site.zip')\n"
        // the directory did not exist when Python started
        "site.addsitedir(f'/lib/python3.{sys.version_info.minor}/site-packages')\n"
        // a blocking sleep would freeze the page; this one lets the browser draw
        "time.sleep = _webgpu_yield.sleep\n"
        // there is no socketpair here; the self-pipe only serves other threads, and there are none
        "class MainLoop(asyncio.SelectorEventLoop):\n"
        "    _make_self_pipe = _close_self_pipe = _write_to_self = lambda self: None\n"
        "asyncio.set_event_loop(MainLoop())\n"
        "sys.argv = ['/main.py']\n"
        // Import-time noise that means nothing in a page. Elsewhere packages are compiled
        // at install time, so their SyntaxWarnings are never seen; there is no ffmpeg
        // program, no Jupyter and no psutil here.
        "import logging, warnings\n"
        "warnings.filterwarnings('ignore', category=SyntaxWarning)\n"
        "warnings.filterwarnings('ignore', message=\"Couldn't find ffmpeg|IProgress not found\")\n"
        "logging.getLogger('IPython.core.kitty').setLevel(logging.CRITICAL)\n");
}
