// Drives the real canvas-host library through the worker-side lifecycle (attach, ready,
// register, events, resize, binary sends, stop), so every EM_JS helper runs with real pointer
// arguments.
// Package tests only see that the library links; under MEMORY64 a helper that mishandles its
// pointers links fine and fails on the first call. runtime_test.cjs plays the notebook page.
#include <canvas_host/canvas_host.hpp>

#include <emscripten.h>

// What the EM_JS helpers call. A MAIN_MODULE kernel links all JS library functions; a plain
// executable only the declared ones.
EM_JS_DEPS(harness_deps, "$UTF8ToString,$stringToUTF8");

#include <cstddef>
#include <exception>
#include <memory>
#include <string>
#include <vector>

namespace
{
std::unique_ptr<canvas_host::Canvas> g_canvas;
std::string g_text; // the last string handed to JavaScript

// Runs one step and returns "" on success or the exception text.
template <class Step>
const char* run(Step&& step)
{
    try
    {
        step();
        g_text.clear();
    }
    catch (const std::exception& error)
    {
        g_text = error.what();
    }
    return g_text.c_str();
}
} // namespace

extern "C"
{
EMSCRIPTEN_KEEPALIVE const char* h_attach()
{
    return run(
        []
        {
            canvas_host::WorkerConfig config;
            config.width = 320;
            config.height = 200;
            config.canvas_id = "harness";
            config.display = false; // no notebook output, so no xeus kernel is needed
            config.log_stream = nullptr;
            g_canvas = std::make_unique<canvas_host::Canvas>(canvas_host::attach_worker(config));
        });
}

EMSCRIPTEN_KEEPALIVE int h_ready() { return g_canvas->ready(); }
EMSCRIPTEN_KEEPALIVE int h_has_error() { return g_canvas->has_error(); }
EMSCRIPTEN_KEEPALIVE const char* h_error()
{
    g_text = g_canvas->error();
    return g_text.c_str();
}
EMSCRIPTEN_KEEPALIVE int h_pixel_width() { return g_canvas->pixel_width(); }
EMSCRIPTEN_KEEPALIVE int h_pixel_height() { return g_canvas->pixel_height(); }
EMSCRIPTEN_KEEPALIVE double h_dpr() { return g_canvas->device_pixel_ratio(); }
EMSCRIPTEN_KEEPALIVE const char* h_register()
{
    return run([] { g_canvas->register_canvas(); });
}
EMSCRIPTEN_KEEPALIVE const char* h_start_events()
{
    return run([] { g_canvas->start_events(); });
}
EMSCRIPTEN_KEEPALIVE const char* h_sync_size(int width, int height)
{
    return run([&] { g_canvas->sync_size(width, height); });
}

// Sends `size` bytes (fill, fill + 1, ...) as a control message. Route 0 is a type the page
// receives over the BroadcastChannel; route 1 is the type of the direct port the page offers.
// Returns 1 when sent, 0 when the direct window is full and -1 on an error.
EMSCRIPTEN_KEEPALIVE int h_send_binary(int route, int size, int fill)
{
    try
    {
        std::vector<unsigned char> bytes(static_cast<std::size_t>(size));
        for (int i = 0; i < size; ++i)
        {
            bytes[i] = static_cast<unsigned char>(fill + i);
        }
        const nlohmann::json metadata{{"type", route == 0 ? "plot" : "direct"}};
        return g_canvas->try_send_binary(metadata, bytes.data(), bytes.size()) ? 1 : 0;
    }
    catch (const std::exception& error)
    {
        g_text = error.what();
        return -1;
    }
}

// The next queued event line, "" when the queue is empty, or "!" followed by the error.
EMSCRIPTEN_KEEPALIVE const char* h_poll_event()
{
    try
    {
        std::string line;
        g_text = g_canvas->poll_event(line) ? line : std::string();
    }
    catch (const std::exception& error)
    {
        g_text = std::string("!") + error.what();
    }
    return g_text.c_str();
}

EMSCRIPTEN_KEEPALIVE void h_stop()
{
    g_canvas->stop();
    g_canvas.reset();
}
}

int main() { return 0; }
