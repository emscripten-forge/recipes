#include "llama.h"

#include <cstdio>
#include <string>
#include <vector>

static int g_failures = 0;

static void check(bool cond, const char * what) {
    if (!cond) {
        std::printf("FAIL: %s\n", what);
        ++g_failures;
    }
}

int main(int argc, char ** argv) {
    if (argc < 2) {
        std::printf("usage: test_llama <vocab.gguf>\n");
        return 1;
    }

    llama_backend_init();
    std::printf("%s\n", llama_print_system_info());

    llama_model_params mparams = llama_model_default_params();
    mparams.vocab_only = true;

    llama_model * model = llama_model_load_from_file(argv[1], mparams);
    check(model != nullptr, "llama_model_load_from_file returned null");

    if (model != nullptr) {
        const llama_vocab * vocab = llama_model_get_vocab(model);

        const int32_t n_vocab = llama_vocab_n_tokens(vocab);
        std::printf("n_vocab=%d\n", n_vocab);
        check(n_vocab == 32000, "expected 32000 tokens in the llama-spm vocab");

        const std::string text = "Hello world, this is llama.cpp in WebAssembly!";

        std::vector<llama_token> tokens(text.size() + 2);
        const int32_t n_tokens = llama_tokenize(vocab, text.c_str(), (int32_t) text.size(),
                                                tokens.data(), (int32_t) tokens.size(), false, false);
        std::printf("n_tokens=%d\n", n_tokens);
        check(n_tokens > 0, "llama_tokenize failed");

        if (n_tokens > 0) {
            std::string out(text.size() * 2, '\0');
            const int32_t n_chars = llama_detokenize(vocab, tokens.data(), n_tokens,
                                                     out.data(), (int32_t) out.size(), false, false);
            check(n_chars >= 0, "llama_detokenize failed");
            out.resize(n_chars >= 0 ? n_chars : 0);
            std::printf("detokenized=\"%s\"\n", out.c_str());
            check(out == text, "detokenized text does not match the input");
        }

        llama_model_free(model);
    }

    llama_backend_free();

    if (g_failures != 0) {
        std::printf("%d check(s) failed\n", g_failures);
        return 1;
    }

    std::printf("All llama.cpp checks passed\n");
    return 0;
}
