#include <onnxruntime/core/session/onnxruntime_c_api.h>
#include <emscripten.h>

#include <cmath>
#include <cstdio>
#include <cstdlib>

// onnxruntime/python/datasets/mul_1.onnx: Y = X * [[1, 2], [3, 4], [5, 6]].
static constexpr unsigned char model[] = {
    0x08, 0x03, 0x12, 0x06, 0x63, 0x68, 0x65, 0x6e, 0x74, 0x61, 0x3a, 0x70,
    0x0a, 0x15, 0x0a, 0x01, 0x58, 0x0a, 0x01, 0x57, 0x12, 0x01, 0x59, 0x1a,
    0x05, 0x6d, 0x75, 0x6c, 0x5f, 0x31, 0x22, 0x03, 0x4d, 0x75, 0x6c, 0x12,
    0x08, 0x6d, 0x75, 0x6c, 0x20, 0x74, 0x65, 0x73, 0x74, 0x2a, 0x23, 0x08,
    0x03, 0x08, 0x02, 0x10, 0x01, 0x22, 0x18, 0x00, 0x00, 0x80, 0x3f, 0x00,
    0x00, 0x00, 0x40, 0x00, 0x00, 0x40, 0x40, 0x00, 0x00, 0x80, 0x40, 0x00,
    0x00, 0xa0, 0x40, 0x00, 0x00, 0xc0, 0x40, 0x42, 0x01, 0x57, 0x5a, 0x13,
    0x0a, 0x01, 0x58, 0x12, 0x0e, 0x0a, 0x0c, 0x08, 0x01, 0x12, 0x08, 0x0a,
    0x02, 0x08, 0x03, 0x0a, 0x02, 0x08, 0x02, 0x62, 0x13, 0x0a, 0x01, 0x59,
    0x12, 0x0e, 0x0a, 0x0c, 0x08, 0x01, 0x12, 0x08, 0x0a, 0x02, 0x08, 0x03,
    0x0a, 0x02, 0x08, 0x02, 0x42, 0x04, 0x0a, 0x00, 0x10, 0x07,
};

static const OrtApi* api;

[[noreturn]] static void fail(const char* message) {
    std::fprintf(stderr, "%s\n", message);
    EM_ASM({ globalThis.webgpuTestResult = false; });
    std::exit(1);
}

static void check(OrtStatus* status) {
    if (status) {
        std::fprintf(stderr, "ONNX Runtime: %s\n", api->GetErrorMessage(status));
        api->ReleaseStatus(status);
        fail("WebGPU inference failed");
    }
}

int main() {
    api = OrtGetApiBase()->GetApi(ORT_API_VERSION);
    OrtEnv* env = nullptr;
    OrtSessionOptions* options = nullptr;
    OrtSession* session = nullptr;
    OrtMemoryInfo* memory = nullptr;
    OrtValue* input = nullptr;
    OrtValue* output = nullptr;

    check(api->CreateEnv(ORT_LOGGING_LEVEL_WARNING, "webgpu-test", &env));
    check(api->CreateSessionOptions(&options));
    check(api->SetIntraOpNumThreads(options, 1));
    check(api->SetInterOpNumThreads(options, 1));
    check(api->AddSessionConfigEntry(options, "session.disable_cpu_ep_fallback", "1"));
    check(api->SessionOptionsAppendExecutionProvider(options, "WebGPU", nullptr, nullptr, 0));
    check(api->CreateSessionFromArray(env, model, sizeof(model), options, &session));

    float x[] = {1, 2, 3, 4, 5, 6};
    const int64_t shape[] = {3, 2};
    check(api->CreateCpuMemoryInfo(OrtArenaAllocator, OrtMemTypeDefault, &memory));
    check(api->CreateTensorWithDataAsOrtValue(memory, x, sizeof(x), shape, 2,
                                               ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT, &input));
    const char* input_names[] = {"X"};
    const char* output_names[] = {"Y"};
    check(api->Run(session, nullptr, input_names, &input, 1, output_names, 1, &output));

    OrtTensorTypeAndShapeInfo* output_shape = nullptr;
    size_t output_size = 0;
    check(api->GetTensorTypeAndShape(output, &output_shape));
    check(api->GetTensorShapeElementCount(output_shape, &output_size));
    api->ReleaseTensorTypeAndShapeInfo(output_shape);
    if (output_size != 6) fail("Incorrect WebGPU output size");

    float* y = nullptr;
    check(api->GetTensorMutableData(output, reinterpret_cast<void**>(&y)));
    for (int i = 0; i < 6; ++i) {
        if (!(std::fabs(y[i] - x[i] * x[i]) <= 1e-5f)) fail("Incorrect WebGPU output");
    }

    api->ReleaseValue(output);
    api->ReleaseValue(input);
    api->ReleaseMemoryInfo(memory);
    api->ReleaseSession(session);
    api->ReleaseSessionOptions(options);
    api->ReleaseEnv(env);
    std::puts("WebGPU inference passed with CPU fallback disabled");
    EM_ASM({ globalThis.webgpuTestResult = true; });
    return 0;
}
